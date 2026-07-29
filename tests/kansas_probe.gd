extends Node3D
## Kansas probe — loads the KANSAS arena ALONE (no player, no rivals) and audits
## what actually got built. Same charter as tests/crucible_probe.gd: an arena
## with loot inside a barn, cover shorter than hover height, a respawn point in a
## silo, or — the one this arena can uniquely get wrong — a gate through the ring
## with a grain elevator parked in it, all run fine and exit 0. Greps can't see
## any of that.
##
## Standalone on purpose: it depends on nothing but the arena, so it still runs
## while combat scripts are mid-edit.
##
## It also audits the BLUE PALETTE contract, which is the other thing this arena
## introduced and the other thing that fails silently: a palette that didn't
## declare itself just renders in the last world's colours.

const ARENA := preload("res://scenes/arena/kansas.tscn")
const ARENA_SCRIPT := preload("res://scripts/kansas_arena.gd")
const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const MIN_ABDUCTABLE := 40

var _arena: Node3D


func _ready() -> void:
	_arena = ARENA.instantiate()
	add_child(_arena)
	_report.call_deferred()


func _report() -> void:
	await get_tree().create_timer(1.0).timeout
	var fails: Array[String] = []

	# --- the palette declared itself ----------------------------------------
	if ArtPipeline.palette != ArtPipeline.PALETTE_BLUE:
		fails.append("arena did not declare the blue palette")

	# --- population + the §5 distribution bias -------------------------------
	var abductable := get_tree().get_nodes_in_group("abductable")
	var kinds := {}
	var by_district := {}
	var off_ids := {}
	var def_ids := {}
	var barnyard_snipers := 0
	var open_snipers := 0            # center + elevators: where §5 says they live
	var buried := 0
	var center_loot := 0
	var ring_loot := 0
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
		if d == "center":
			center_loot += 1
		else:
			ring_loot += 1
		if k != "offensive" and k != "defensive":
			continue
		if not by_district.has(d):
			by_district[d] = {}
		by_district[d][k] = by_district[d].get(k, 0) + 1
		var id: String = a.item_id
		if k == "offensive":
			off_ids[id] = true
			if id == "sniper":
				if d == "barnyard":
					barnyard_snipers += 1
				elif d == "center" or d == "elevators":
					open_snipers += 1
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
	if barnyard_snipers > 0:
		fails.append("%d snipers in the barnyard (§5: never)" % barnyard_snipers)
	if open_snipers < 1:
		fails.append("no sniper in the open districts (§5: their home)")
	if off_ids.size() < 4 or def_ids.size() < 5:
		fails.append("thin item spread %d/%d" % [off_ids.size(), def_ids.size()])
	if buried > 0:
		fails.append("%d abductables outside the play circle" % buried)

	# --- SPEC §6: the open middle must be the DENSEST ground in the arena.
	# Counting loot isn't enough — the middle is a quarter of the ring's area, so
	# compare per unit area. If this ever inverts, the arena's central premise
	# ("the best loot pulls you into the open") is silently gone.
	var c_area := PI * pow(92.0, 2.0)
	var r_area := PI * (pow(206.0, 2.0) - pow(98.0, 2.0))
	var c_density := center_loot / c_area
	var r_density := ring_loot / r_area
	if c_density < r_density * 1.8:
		fails.append("centre not meaningfully denser than the ring (%.4f vs %.4f)"
				% [c_density * 1000.0, r_density * 1000.0])

	# --- geometry: is the cover actually cover? ------------------------------
	# ARENA_SECTOR_51 §1: anything that does not clear hover_height is not an
	# obstruction, it is scenery you fly straight over. In this arena that rule
	# also runs the other way — fences and hay bales are DECOR and must never
	# have acquired a collider, or they would read as ground.
	var obstacles := get_tree().get_nodes_in_group("arena_obstacle")
	var short_cover := 0
	var clearance := 999.0
	var center_blockers := 0
	var footprints: Array[Dictionary] = []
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
		var half := 0.0
		var e := Vector2(4.0, 4.0)
		if cs.shape is BoxShape3D:
			var box := cs.shape as BoxShape3D
			half = box.size.y * 0.5
			e = Vector2(box.size.x, box.size.z) * 0.5
		elif cs.shape is CylinderShape3D:
			var cyl := cs.shape as CylinderShape3D
			half = cyl.height * 0.5
			e = Vector2(cyl.radius, cyl.radius)
		var top := body.global_position.y + half
		var over: float = top - _arena.ground_height(
				body.global_position.x, body.global_position.z)
		clearance = minf(clearance, over)
		if over < Tuning.hover_height + 3.0:
			short_cover += 1
		var b := body.global_transform.basis
		var flat := Vector2(body.global_position.x, body.global_position.z)
		footprints.append({c = flat, e = e, yaw = atan2(-b.x.z, b.x.x)})
		# THE CENTRE MUST STAY OPEN (spec §2). The one sanctioned exception is
		# the windmill landmark at the origin — anything else in there means
		# somebody "just broke up the space a bit" and killed the arena's idea.
		if flat.length() < 92.0 - 10.0 and flat.length() > 4.0:
			center_blockers += 1
	if short_cover > 0:
		fails.append("%d obstacles shorter than hover cover" % short_cover)
	if center_blockers > 0:
		fails.append("%d obstacles inside the OPEN middle" % center_blockers)

	# --- THE GATES: each of the four ways through the ring must actually be
	# --- flyable. This is the failure this arena invents, and it is invisible
	# --- from a screenshot taken anywhere else.
	var blocked_gates: Array[String] = []
	for o in ARENA_SCRIPT.OPENINGS:
		var a := deg_to_rad(float(o))
		var dir := Vector2(sin(a), -cos(a))
		var perp := Vector2(dir.y, -dir.x)
		var blocked := false
		var r := 92.0
		while r <= 210.0 and not blocked:
			var p: Vector2 = dir * r
			for f in footprints:
				var local: Vector2 = (p - f.c).rotated(f.yaw)
				var gap := Vector2(maxf(absf(local.x) - f.e.x, 0.0),
						maxf(absf(local.y) - f.e.y, 0.0)).length()
				if gap < 11.0:              # a saucer plus real clearance
					blocked = true
					break
			r += 4.0
		if blocked:
			blocked_gates.append(str(o))
		# and the corridor either side of the centreline should be open too
		for off: float in [-9.0, 9.0]:
			var rr := 92.0
			while rr <= 210.0:
				var q: Vector2 = dir * rr + perp * off
				for f in footprints:
					var loc: Vector2 = (q - f.c).rotated(f.yaw)
					if Vector2(maxf(absf(loc.x) - f.e.x, 0.0),
							maxf(absf(loc.y) - f.e.y, 0.0)).length() < 2.0:
						if not blocked_gates.has(str(o)):
							blocked_gates.append(str(o))
						break
				rr += 6.0
	if not blocked_gates.is_empty():
		fails.append("gates blocked: %s" % str(blocked_gates))

	# --- respawn points must be on open ground ------------------------------
	var spawns := get_tree().get_nodes_in_group("respawn_point")
	var blocked_spawns := 0
	for s in spawns:
		var sp := (s as Node3D).global_position
		for f in footprints:
			var local: Vector2 = (Vector2(sp.x, sp.z) - f.c).rotated(f.yaw)
			var gap := Vector2(maxf(absf(local.x) - f.e.x, 0.0),
					maxf(absf(local.y) - f.e.y, 0.0)).length()
			if gap < 8.0:
				blocked_spawns += 1
				break
	if spawns.size() < 4:
		fails.append("only %d respawn points" % spawns.size())
	if blocked_spawns > 0:
		fails.append("%d respawn points inside cover" % blocked_spawns)

	# --- terrain is a surface, not a cliff -----------------------------------
	# Kansas is meant to be FLAT (spec §3): this is a much tighter bound than the
	# Crucible's, because a hill here would be a bug, not a design choice.
	var steepest := 0.0
	var step := 4.0
	var r2 := 0.0
	while r2 <= Tuning.arena_radius:
		var a2 := 0.0
		while a2 < TAU:
			var p := Vector2(cos(a2), sin(a2)) * r2
			var h0: float = _arena.ground_height(p.x, p.y)
			var h1: float = _arena.ground_height(p.x + step, p.y)
			var h2: float = _arena.ground_height(p.x, p.y + step)
			steepest = maxf(steepest, maxf(absf(h1 - h0), absf(h2 - h0)) / step)
			a2 += 0.2
		r2 += 6.0
	if steepest > 0.25:                       # ~14° — Kansas, not the Rockies
		fails.append("terrain slope %.2f too steep for plains" % steepest)

	var ok := fails.is_empty()
	print("[kansas_probe] %s — abductable=%d kinds=%s districts=%s" % [
			"PASS" if ok else "FAIL", abductable.size(), str(kinds), str(by_district)])
	print("[kansas_probe] obstacles=%d min_cover_clearance=%.1f respawns=%d " % [
			obstacles.size(), clearance, spawns.size()],
			"centre/ring loot=%d/%d (density x%.1f) barnyard_snipers=%d open_snipers=%d " % [
			center_loot, ring_loot, c_density / maxf(r_density, 0.0001),
			barnyard_snipers, open_snipers],
			"off_ids=%d def_ids=%d steepest=%.3f gates_open=%d/4" % [
			off_ids.size(), def_ids.size(), steepest, 4 - blocked_gates.size()])
	if not ok:
		print("[kansas_probe] FAILURES: %s" % str(fails))
	get_tree().quit(0 if ok else 1)
