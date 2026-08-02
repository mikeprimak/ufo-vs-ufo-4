extends Node3D
## Crucible probe — loads THE CRUCIBLE arena ALONE (no player, no rivals) and
## audits what actually got built. Same charter as tests/population_probe.gd:
## an arena with loot inside a wall, cover shorter than hover height, or a
## respawn point inside a column runs fine and exits 0 — greps can't see it.
## Standalone on purpose: it depends on nothing but the arena, so it still runs
## while combat scripts are mid-edit.

const ARENA := preload("res://scenes/arena/crucible.tscn")
const ARENA_SCRIPT := preload("res://scripts/crucible_arena.gd")
const MIN_ABDUCTABLE := 40

var _arena: Node3D


func _ready() -> void:
	_arena = ARENA.instantiate()
	add_child(_arena)
	_report.call_deferred()


func _report() -> void:
	await get_tree().create_timer(1.0).timeout
	var fails: Array[String] = []

	# --- population + the §5 distribution bias -------------------------------
	var abductable := get_tree().get_nodes_in_group("abductable")
	var kinds := {}
	var by_district := {}
	var off_ids := {}
	var def_ids := {}
	var lattice_snipers := 0
	var gallery_snipers := 0
	var buried := 0
	for a in abductable:
		if not a.has_method("yield_kind"):
			continue
		var a3 := a as Node3D
		var flat := Vector2(a3.global_position.x, a3.global_position.z)
		var d: String = ARENA_SCRIPT.district_at(flat)
		var k: String = a.yield_kind()
		kinds[k] = kinds.get(k, 0) + 1
		if flat.length() > Tuning.arena_radius:
			buried += 1                      # outside the play circle = unreachable loot
		if k != "offensive" and k != "defensive":
			continue
		if not by_district.has(d):
			by_district[d] = {}
		by_district[d][k] = by_district[d].get(k, 0) + 1
		var id: String = a.item_id
		if k == "offensive":
			off_ids[id] = true
			if id == "sniper":
				if d == "lattice":
					lattice_snipers += 1
				elif d == "gallery":
					gallery_snipers += 1
		else:
			def_ids[id] = true

	if abductable.size() < MIN_ABDUCTABLE:
		fails.append("only %d abductables" % abductable.size())
	for want in ["offensive", "defensive", "health"]:
		if kinds.get(want, 0) < 1:
			fails.append("no %s loot" % want)
	for d in by_district:
		if by_district[d].get("offensive", 0) < 1 or by_district[d].get("defensive", 0) < 1:
			fails.append("district %s missing a slot type" % d)
	if by_district.size() < 5:
		fails.append("only %d districts stocked" % by_district.size())
	if lattice_snipers > 0:
		fails.append("%d snipers in the lattice (§5: never)" % lattice_snipers)
	if gallery_snipers < 1:
		fails.append("no sniper in the gallery (§5: its home)")
	if off_ids.size() < 4 or def_ids.size() < 5:
		fails.append("thin item spread %d/%d" % [off_ids.size(), def_ids.size()])
	if buried > 0:
		fails.append("%d abductables outside the play circle" % buried)

	# --- geometry: is the cover actually cover? ------------------------------
	# ARENA_SECTOR_51 §1: anything that does not clear hover_height is not an
	# obstruction, it is scenery you fly straight over.
	var obstacles := get_tree().get_nodes_in_group("arena_obstacle")
	var short_cover := 0
	var clearance := 999.0
	for o in obstacles:
		var body := o as StaticBody3D
		if body == null:
			continue
		var cs: CollisionShape3D = null
		for c in body.get_children():
			if c is CollisionShape3D:
				cs = c
		# invisible passage-edge colliders are exempt — identified by the
		# builder's meta tag since the decor merge (audit item 4) removed
		# per-body MeshInstances, so "has no mesh" no longer distinguishes them
		if body.has_meta("invisible_collider") or cs == null:
			continue
		var half := 0.0
		if cs.shape is BoxShape3D:
			half = (cs.shape as BoxShape3D).size.y * 0.5
		elif cs.shape is CylinderShape3D:
			half = (cs.shape as CylinderShape3D).height * 0.5
		elif cs.shape is SphereShape3D:
			half = (cs.shape as SphereShape3D).radius
		var top := body.global_position.y + half
		var over: float = top - _arena.ground_height(
				body.global_position.x, body.global_position.z)
		clearance = minf(clearance, over)
		if over < Tuning.hover_height + 3.0:
			short_cover += 1
	if short_cover > 0:
		fails.append("%d obstacles shorter than hover cover" % short_cover)

	# --- respawn points must be on open deck --------------------------------
	var spawns := get_tree().get_nodes_in_group("respawn_point")
	var blocked_spawns := 0
	# measured against the REAL collision shapes in the tree, not the builder's
	# own bookkeeping — the point is to catch the builder being wrong
	for s in spawns:
		var sp := (s as Node3D).global_position
		for o in obstacles:
			var body := o as StaticBody3D
			if body == null:
				continue
			var cs: CollisionShape3D = null
			for c in body.get_children():
				if c is CollisionShape3D:
					cs = c
			if cs == null:
				continue
			var e := Vector2(4.0, 4.0)
			if cs.shape is BoxShape3D:
				e = Vector2((cs.shape as BoxShape3D).size.x,
						(cs.shape as BoxShape3D).size.z) * 0.5
			elif cs.shape is CylinderShape3D:
				var rad: float = (cs.shape as CylinderShape3D).radius
				e = Vector2(rad, rad)
			var b := body.global_transform.basis
			var yaw := atan2(-b.x.z, b.x.x)
			var local := (Vector2(sp.x, sp.z) - Vector2(body.global_position.x,
					body.global_position.z)).rotated(yaw)
			var gap := Vector2(maxf(absf(local.x) - e.x, 0.0),
					maxf(absf(local.y) - e.y, 0.0)).length()
			if gap < 8.0:
				blocked_spawns += 1
				break
	if spawns.size() < 4:
		fails.append("only %d respawn points" % spawns.size())
	if blocked_spawns > 0:
		fails.append("%d respawn points inside cover" % blocked_spawns)

	# --- terrain is a surface, not a cliff -----------------------------------
	# sample the deck on a grid: the steepest ramp a saucer meets must stay
	# glide-able (terrain-following breaks down on near-vertical steps)
	var steepest := 0.0
	var step := 4.0
	var r := 0.0
	while r <= Tuning.arena_radius:
		var a := 0.0
		while a < TAU:
			var p := Vector2(cos(a), sin(a)) * r
			var h0: float = _arena.ground_height(p.x, p.y)
			var h1: float = _arena.ground_height(p.x + step, p.y)
			var h2: float = _arena.ground_height(p.x, p.y + step)
			steepest = maxf(steepest, maxf(absf(h1 - h0), absf(h2 - h0)) / step)
			a += 0.2
		r += 6.0
	if steepest > 1.1:                        # ~48° — past this the deck reads as a wall
		fails.append("terrain slope %.2f too steep" % steepest)

	var ok := fails.is_empty()
	print("[crucible_probe] %s — abductable=%d kinds=%s districts=%s" % [
			"PASS" if ok else "FAIL", abductable.size(), str(kinds), str(by_district)])
	print("[crucible_probe] obstacles=%d min_cover_clearance=%.1f respawns=%d " % [
			obstacles.size(), clearance, spawns.size()],
			"lattice_snipers=%d gallery_snipers=%d off_ids=%d def_ids=%d steepest=%.2f" % [
			lattice_snipers, gallery_snipers, off_ids.size(), def_ids.size(), steepest])
	if not ok:
		print("[crucible_probe] FAILURES: %s" % str(fails))
	get_tree().quit(0 if ok else 1)
