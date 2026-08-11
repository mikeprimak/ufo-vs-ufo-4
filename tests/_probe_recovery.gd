extends Node
## Headless probe for the 2026-08-10 change set — run:
##   --headless tests/_probe_recovery.tscn -- res://tests/arena_test.tscn
##
## Four unrelated user asks that happen to share one commit, each with a
## failure mode you cannot see by playing for thirty seconds:
##   1. per-item magazines — a desync between the grant and the HUD's pip
##      denominator looks like a HUD bug days later;
##   2. the sniper keeps its focus through damage — the old interrupt was a
##      one-line signal connection, and re-adding one is easy;
##   3. the recovery beam — the respawn must still take exactly respawn_delay
##      and must LAND you on the recovery point, or the arrival is either free
##      downtime or a saucer parked in the sky;
##   4. the bank column stands on the LAND — the bug was a raycast catching a
##      roof, which only shows when the drift happens to cross a building.
## Prints PASS/FAIL lines and quits.

const STEP := 1.0 / 60.0

var _fails := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "res://tests/arena_test.tscn"
	var scene: Node = (load(path) as PackedScene).instantiate()
	add_child(scene)
	for i in 40:
		await get_tree().process_frame
	var player: Node3D = get_tree().get_nodes_in_group("player")[0]
	_probe_ammo(player)
	await _probe_sniper_focus(player)
	await _probe_recovery(player)
	_probe_bank_base(scene)
	print("PROBE %s (%d failures)" % ["FAIL" if _fails > 0 else "PASS", _fails])
	get_tree().quit()


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("  %s %s %s" % ["ok  " if ok else "FAIL", name, detail])


# ---- 1. the magazines, and the ONE map both slots read -----------------------

func _probe_ammo(player: Node3D) -> void:
	print("magazines:")
	var want := {
		"missile": 3, "machine_gun": 100, "sniper": 1, "scatter": 2, "radial": 2,
		"shield": 1, "boost": 1, "cloak": 2, "mine": 1, "emp": 1,
	}
	for id in want:
		_check("%s = %d" % [id, want[id]], Tuning.item_full_ammo(id) == want[id],
				"got %d" % Tuning.item_full_ammo(id))
	# the grant has to come from that same map, not a second constant — this is
	# the assertion that would have caught the flat item_defensive_charges
	var slots: Node = player.get_node("ItemSlots")
	slots.offensive_id = ""
	slots.defensive_id = ""
	slots.grant_defensive("shield")
	_check("a granted shield carries 1 deploy", slots.defensive_ammo == 1,
			"got %d" % slots.defensive_ammo)
	slots.defensive_id = ""
	slots.grant_defensive("cloak")
	_check("a granted cloak carries 2", slots.defensive_ammo == 2,
			"got %d" % slots.defensive_ammo)


# ---- 2. damage no longer breaks the sniper's focus ---------------------------

func _probe_sniper_focus(player: Node3D) -> void:
	print("sniper focus:")
	var sniper: Node = player.get_node_or_null("SniperLaser")
	if sniper == null:
		print("  skip — no SniperLaser in this scene")
		return
	var slots: Node = player.get_node("ItemSlots")
	slots.grant_offensive("sniper", Tuning.item_full_ammo("sniper"))
	sniper.try_fire(null)
	await get_tree().physics_frame
	_check("charge started", sniper.is_charging())
	# a chip hit from anywhere — the exact case the 08-01 interrupt cancelled on
	player.get_node("Health").take_hit(4.0, null, "machine_gun")
	for i in 4:
		await get_tree().physics_frame
	_check("focus survives damage", sniper.is_charging())
	# ...and the things that DO end it still do
	sniper._cancel()
	await get_tree().physics_frame
	_check("a cancel still ends it", not sniper.is_charging())
	slots.offensive_id = ""
	slots.offensive_ammo = 0


# ---- 3. the recovery beam ----------------------------------------------------

func _probe_recovery(player: Node3D) -> void:
	print("recovery beam:")
	var health: Node = player.get_node("Health")
	var saw_recovering := [false]
	var saw_regenerated := [false]
	health.recovering.connect(func(): saw_recovering[0] = true)
	health.regenerated.connect(func(): saw_regenerated[0] = true)
	var start_pos := player.global_position
	while not health.wrecked:
		health.take_hit(40.0, null, "machine_gun")
		await get_tree().physics_frame
	_check("a notch knocked the saucer down", health.wrecked)

	# run the downtime, sampling the moment the beam starts
	var t := 0.0
	var beam_pos := Vector3.INF
	var beam_found := false
	while not saw_regenerated[0] and t < Tuning.respawn_delay + 1.0:
		t += STEP
		await get_tree().physics_frame
		if saw_recovering[0] and beam_pos == Vector3.INF:
			beam_pos = player.global_position
			beam_found = _live_beams() > 0
	_check("recovering fired", saw_recovering[0])
	_check("regenerated fired", saw_regenerated[0])
	_check("downtime unchanged (~%.1fs)" % Tuning.respawn_delay,
			absf(t - Tuning.respawn_delay) < 0.25, "took %.2fs" % t)
	_check("a beam went up with it", beam_found)
	_check("the hull formed high in the column",
			beam_pos.y > player.global_position.y + Tuning.recovery_beam_height * 0.5,
			"formed at y %.1f, landed at %.1f" % [beam_pos.y, player.global_position.y])
	_check("it moved to a recovery point", player.global_position.distance_to(start_pos) > 1.0)
	_check("and it is FLYING, not falling or parked in the sky",
			not player.is_wrecked() and absf(player.global_position.y
					- _hover_y(player)) < 3.0,
			"y %.1f vs hover %.1f" % [player.global_position.y, _hover_y(player)])
	# the FX tidies itself up — a beam per falter that never frees is a leak
	var wait := 0.0
	while _live_beams() > 0 and wait < 3.0:
		wait += STEP
		await get_tree().physics_frame
	_check("the beam freed itself", _live_beams() == 0)


func _live_beams() -> int:
	var n := 0
	for node in get_tree().root.find_children("*", "Node3D", true, false):
		var s: Script = (node as Node).get_script()
		if s != null and s.resource_path.ends_with("recovery_beam.gd"):
			n += 1
	return n


func _hover_y(player: Node3D) -> float:
	var arena := _arena()
	if arena == null:
		return player.global_position.y
	return arena.ground_height(player.global_position.x, player.global_position.z) \
			+ Tuning.hover_height


# ---- 4. the bank column stands on the land, not on the roofs -----------------

func _probe_bank_base(scene: Node) -> void:
	print("bank column base:")
	var arena := _arena()
	var banks := get_tree().get_nodes_in_group("bank")
	if arena == null or banks.is_empty():
		print("  skip — no arena/bank in this scene")
		return
	var bank: Node3D = banks[0]
	# find a building the old centre-ray would have climbed
	var space := bank.get_world_3d().direct_space_state
	var tested := 0
	for o in get_tree().get_nodes_in_group("arena_obstacle"):
		var body := o as Node3D
		if body == null:
			continue
		var at := body.global_position
		var terrain: float = arena.ground_height(at.x, at.z)
		var q := PhysicsRayQueryParameters3D.create(
				Vector3(at.x, 90.0, at.z), Vector3(at.x, -120.0, at.z))
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.position.y < terrain + 4.0:
			continue        # not tall enough to have shown the bug
		var got: float = bank._ground_y(at)
		_check("column ignores a %.0fu roof" % (hit.position.y - terrain),
				absf(got - terrain) < 0.01,
				"base %.1f, terrain %.1f, roof %.1f" % [got, terrain, hit.position.y])
		tested += 1
		if tested >= 3:
			break
	if tested == 0:
		print("  skip — no obstacle tall enough to test against")
		return
	# ...and the disc as a whole sits at the LOWEST land it covers, so no edge floats
	var at2: Vector3 = bank.global_position
	var lowest: float = arena.ground_height(at2.x, at2.z)
	for i in 8:
		var a := TAU * float(i) / 8.0
		lowest = minf(lowest, arena.ground_height(
				at2.x + cos(a) * Tuning.bank_radius, at2.z + sin(a) * Tuning.bank_radius))
	_check("the disc sits on the lowest ground it covers",
			absf(bank._base_y() - lowest) < 0.01,
			"base %.2f vs lowest %.2f" % [bank._base_y(), lowest])


func _arena() -> Node:
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n.has_method("ground_height"):
			return n
	return null
