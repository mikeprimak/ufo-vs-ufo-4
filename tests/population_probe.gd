extends Node3D
## Population probe — loads arena_test headless and reports what actually
## exists after one second (kept as a real test after the 3.6 empty-arena bug:
## exit codes and script-error greps both missed it). Exit 0 = the arena is
## stocked; nonzero = something silently failed to spawn.

const ARENA_TEST := preload("res://tests/arena_test.tscn")
const MIN_ABDUCTABLE := 40   # abundance ruling: WAY more than this should exist


func _ready() -> void:
	var scene: Node = ARENA_TEST.instantiate()
	add_child(scene)
	_report.call_deferred()


func _report() -> void:
	await get_tree().create_timer(1.0).timeout
	var abductable := get_tree().get_nodes_in_group("abductable")
	var kinds := {}
	for a in abductable:
		if a.has_method("yield_kind"):
			var k: String = a.yield_kind()
			kinds[k] = kinds.get(k, 0) + 1
	var ok: bool = abductable.size() >= MIN_ABDUCTABLE \
			and kinds.get("offensive", 0) > 0 and kinds.get("defensive", 0) > 0 \
			and kinds.get("health", 0) > 0
	print("[population_probe] %s — abductable=%d kinds=%s combatants=%d match=%s" % [
			"PASS" if ok else "FAIL", abductable.size(), str(kinds),
			GameState.combatants().size(), GameState.match_running])
	get_tree().quit(0 if ok else 1)
