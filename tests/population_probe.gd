extends Node3D
## Population probe — loads arena_test headless and reports what actually
## exists after one second (kept as a real test after the 3.6 empty-arena bug:
## exit codes and script-error greps both missed it). Exit 0 = the arena is
## stocked; nonzero = something silently failed to spawn.
## Since 4.5 it also audits the §5 DISTRIBUTION rules — the same class of
## invisible misconfiguration: the arena would run fine with every jeep
## carrying the wrong weapon.

const ARENA_TEST := preload("res://tests/arena_test.tscn")
const ARENA_SCRIPT := preload("res://scripts/sector51_arena.gd")
const MIN_ABDUCTABLE := 40   # abundance ruling: WAY more than this should exist


func _ready() -> void:
	var scene: Node = ARENA_TEST.instantiate()
	add_child(scene)
	_report.call_deferred()


func _report() -> void:
	await get_tree().create_timer(1.0).timeout
	var abductable := get_tree().get_nodes_in_group("abductable")
	var kinds := {}
	var by_district := {}   # district -> {offensive: n, defensive: n}
	var off_ids := {}
	var def_ids := {}
	var maze_snipers := 0
	var range_snipers := 0
	for a in abductable:
		if not a.has_method("yield_kind"):
			continue
		var k: String = a.yield_kind()
		kinds[k] = kinds.get(k, 0) + 1
		if k != "offensive" and k != "defensive":
			continue
		var a3 := a as Node3D
		var d: String = ARENA_SCRIPT.district_at(
				Vector2(a3.global_position.x, a3.global_position.z))
		if not by_district.has(d):
			by_district[d] = {}
		by_district[d][k] = by_district[d].get(k, 0) + 1
		var id: String = a.item_id
		if k == "offensive":
			off_ids[id] = true
			if id == "sniper":
				if d == "mesa_maze":
					maze_snipers += 1
				elif d == "test_range":
					range_snipers += 1
		else:
			def_ids[id] = true

	var stocked: bool = abductable.size() >= MIN_ABDUCTABLE \
			and kinds.get("offensive", 0) > 0 and kinds.get("defensive", 0) > 0 \
			and kinds.get("health", 0) > 0
	# §5 rules the arena can silently break: the maze must never stock a
	# sniper, the range is its home, and abundance = every district still
	# carries both slot types despite the bias
	var spread_ok := true
	for d in by_district:
		if by_district[d].get("offensive", 0) < 1 or by_district[d].get("defensive", 0) < 1:
			spread_ok = false
	var distribution_ok: bool = maze_snipers == 0 and range_snipers >= 1 \
			and off_ids.size() >= 4 and def_ids.size() >= 5 and spread_ok
	var ok := stocked and distribution_ok
	print("[population_probe] %s — abductable=%d kinds=%s districts=%s " % [
			"PASS" if ok else "FAIL", abductable.size(), str(kinds), str(by_district)],
			"maze_snipers=%d range_snipers=%d off_ids=%d def_ids=%d combatants=%d match=%s" % [
			maze_snipers, range_snipers, off_ids.size(), def_ids.size(),
			GameState.combatants().size(), GameState.match_running])
	get_tree().quit(0 if ok else 1)
