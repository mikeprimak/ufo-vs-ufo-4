extends Node
## Headless behaviour probe for the 2026-07-31 round-5 item changes. Not a look
## test (that's _shot_saucer) — this drives the three items that changed BEHAVIOUR
## and asserts what the user asked for actually happens:
##   · gravity well: props orbit inward, and they FALL when it expires (the
##     release-before-hide bug — the whole point of the fix);
##   · gravity well: a saucer parked outside the radius is dragged in and CANNOT
##     leave under its own power;
##   · decoy: emerges BELOW the owner before it runs out to the side.
## Prints PASS/FAIL lines and quits; run headless.

const STEP := 1.0 / 60.0

var _fails := 0


func _ready() -> void:
	# scene comes from the first user arg — weapons4_test is the item bench but
	# ships WITHOUT rivals, so the yank probe needs a real arena passed in
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "res://tests/weapons4_test.tscn"
	var scene: Node = (load(path) as PackedScene).instantiate()
	add_child(scene)
	for i in 40:
		await get_tree().process_frame
	var player: Node3D = get_tree().get_nodes_in_group("player")[0]
	await _probe_well(player)
	await _probe_yank(player)
	await _probe_decoy(player)
	print("PROBE %s (%d failures)" % ["FAIL" if _fails > 0 else "PASS", _fails])
	get_tree().quit()


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("  %s %s %s" % ["ok  " if ok else "FAIL", name, detail])


func _probe_well(player: Node3D) -> void:
	print("gravity well:")
	var well: Node = player.get_node("GravityWellItem")
	var props := get_tree().get_nodes_in_group("abductable")
	var prop: Node3D = null
	# the closest prop ahead of the player is the one the lob will land on top of
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	var landing: Vector3 = player.global_position + fwd.normalized() * Tuning.gravity_well_range
	var best := INF
	for p in props:
		var p3 := p as Node3D
		var d: float = p3.global_position.distance_to(landing)
		if d < best:
			best = d
			prop = p3
	if prop == null or best > Tuning.gravity_well_radius:
		print("  skip — no abductable within the well's reach of the landing point")
		return
	var start_y := prop.global_position.y
	var start_bearing: float = atan2(prop.global_position.x - landing.x,
			prop.global_position.z - landing.z)
	well.activate()
	# through the lob and most of the pull
	var t := 0.0
	while t < Tuning.gravity_well_lob_s + Tuning.gravity_well_s * 0.6:
		t += STEP
		await get_tree().physics_frame
	var centre_d: float = prop.global_position.distance_to(landing)
	_check("prop pulled in", centre_d < best, "%.1f -> %.1f" % [best, centre_d])
	var airborne := prop.global_position.y
	_check("prop lifted off the ground", airborne > start_y + 2.0,
			"y %.1f (started %.1f)" % [airborne, start_y])
	var bearing: float = atan2(prop.global_position.x - landing.x,
			prop.global_position.z - landing.z)
	_check("prop orbited", absf(angle_difference(start_bearing, bearing)) > 0.25,
			"%.2f rad swept" % absf(angle_difference(start_bearing, bearing)))
	# ...then past expiry, plus long enough for the fall to land
	while t < Tuning.gravity_well_lob_s + Tuning.gravity_well_s + 3.0:
		t += STEP
		await get_tree().physics_frame
	_check("prop fell back to earth", prop.global_position.y < start_y + 1.0,
			"y %.1f (fell from %.1f)" % [prop.global_position.y, airborne])


## "They should not be able to resist" is an inequality (yank > max_move_speed),
## so the test has to actually resist: a rival is parked at the rim and then
## shoved outward at FULL max speed every frame — the best any saucer can do —
## and it still has to end up at the centre.
func _probe_yank(player: Node3D) -> void:
	print("gravity well — the yank:")
	var rival: Node3D = null
	for c in GameState.combatants():
		if c != player and is_instance_valid(c):
			rival = c
			break
	if rival == null:
		print("  skip — no rival in this scene")
		return
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	var landing: Vector3 = player.global_position + fwd.normalized() * Tuning.gravity_well_range
	var well: Node = player.get_node("GravityWellItem")
	well.activate()
	var t := 0.0
	while t < Tuning.gravity_well_lob_s + 0.1:
		t += STEP
		await get_tree().physics_frame
	var centre: Vector3 = landing
	centre.y = rival.global_position.y
	rival.global_position = centre + Vector3(Tuning.gravity_well_radius - 1.0, 0.0, 0.0)
	var out := Vector3.RIGHT * Tuning.max_move_speed
	while t < Tuning.gravity_well_lob_s + Tuning.gravity_well_s * 0.8:
		t += STEP
		rival.global_position += out * STEP    # full-throttle escape attempt, every frame
		await get_tree().physics_frame
	var flat := Vector2(rival.global_position.x - centre.x, rival.global_position.z - centre.z)
	_check("saucer cannot outrun the well", flat.length() < Tuning.gravity_well_radius * 0.5,
			"%.1fu from centre (rim was %.1f)" % [flat.length(), Tuning.gravity_well_radius - 1.0])


func _probe_decoy(player: Node3D) -> void:
	print("decoy:")
	var item: Node = player.get_node("DecoyItem")
	var owner_y := player.global_position.y
	item.activate()
	var decoy: Node3D = null
	for n in get_tree().get_nodes_in_group("targets"):
		if n != player and (n as Node).get_script() != null \
				and String((n as Node).name).to_lower().contains("decoy"):
			decoy = n
	if decoy == null:
		_check("decoy found", false)
		return
	var t := 0.0
	var lowest := INF
	while t < 0.4:
		t += STEP
		await get_tree().physics_frame
		lowest = minf(lowest, decoy.global_position.y)
	_check("emerged from BENEATH", lowest < owner_y - 1.0,
			"dipped to %.1f vs owner %.1f" % [lowest, owner_y])
	var flat_at_emerge := Vector2(decoy.global_position.x, decoy.global_position.z)
	var owner_flat := Vector2(player.global_position.x, player.global_position.z)
	_check("stayed under the hull while emerging",
			flat_at_emerge.distance_to(owner_flat) < 3.0,
			"%.1fu out" % flat_at_emerge.distance_to(owner_flat))
	while t < 3.0:
		t += STEP
		await get_tree().physics_frame
	var flat_later := Vector2(decoy.global_position.x, decoy.global_position.z)
	_check("then ran out to the side",
			flat_later.distance_to(owner_flat) > flat_at_emerge.distance_to(owner_flat) + 4.0,
			"%.1fu out" % flat_later.distance_to(owner_flat))
