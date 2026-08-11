extends Node3D
## Headless probe for THE CROWD (2026-08-10 — human.gd's wander + panic).
## Run: godot --headless --path . tests/_probe_crowd.tscn
##
## What this is FOR: a walking crowd is the one feature a screenshot cannot
## judge — a still frame of a walker and a still frame of a statue are the same
## picture — and the failure modes are all invisible-until-they-aren't (props
## drifting off their district, panic never ending, a vehicle joining in, the
## camera cull freezing the whole map). So the behaviour is asserted in numbers
## here and the LOOK is judged in the game.
##
## Builds its own world: a floor to raycast onto and a camera, because
## _in_view() gates every bit of movement on somebody being near enough to see
## it, and a probe with no camera would measure a field of frozen statues.

const HUMAN := preload("res://scenes/ground/human.tscn")
const VEHICLE := preload("res://scenes/ground/civilian_vehicle.tscn")
const LIVESTOCK := preload("res://scenes/ground/livestock.tscn")

var _fails := 0


func _ready() -> void:
	_build_world()
	var people: Array[Node3D] = []
	for i in 8:
		var h: Node3D = HUMAN.instantiate()
		add_child(h)
		h.global_position = Vector3(float(i) * 3.0 - 10.0, 0.0, 0.0)
		people.append(h)
	var cow: Node3D = LIVESTOCK.instantiate()
	add_child(cow)
	cow.global_position = Vector3(0.0, 0.0, 6.0)
	var car: Node3D = VEHICLE.instantiate()
	add_child(car)
	car.global_position = Vector3(6.0, 0.0, 6.0)

	# HOME IS CLAIMED ON THE FIRST STEP, not in _ready — district_regen
	# add_child()s before it positions, so _ready always sees the origin
	await _run(0.1)
	_check(people[0]._home.distance_to(people[0].global_position) < 0.5,
			"home is where the spawner put it, not the origin")
	_check(car.wanders == false and car.panics == false,
			"a parked vehicle neither wanders nor panics (ECONOMY_V2 3.3)")
	_check(cow.wanders and cow.panics, "livestock graze and stampede")

	# ── WANDER ────────────────────────────────────────────────────────────────
	var start: Array[Vector3] = []
	for p in people:
		start.append(p.global_position)
	await _run(6.0)

	var moved := 0
	var strayed := 0
	for i in people.size():
		if people[i].global_position.distance_to(start[i]) > 0.25:
			moved += 1
		if people[i].global_position.distance_to(people[i]._home) \
				> Tuning.walker_wander_radius + 1.0:
			strayed += 1
	_check(moved >= 4, "the field walks: %d/8 moved in 6s" % moved)
	_check(strayed == 0, "nobody leaves their patch (%d strayed)" % strayed)
	_check(car.global_position.distance_to(Vector3(6.0, 0.0, 6.0)) < 0.01,
			"the parked car has not moved a millimetre")

	# poses actually swap — the meta is what ModelLib.set_pose writes
	var posed := 0
	for p in people:
		if p.has_meta("pose_now"):
			posed += 1
	_check(posed == people.size(), "every person carries a pose set")

	# ── PANIC ─────────────────────────────────────────────────────────────────
	# take the one on the end; the rest are inside panic_radius of it
	var victim: Node3D = people[0]
	var witness: Node3D = people[1]
	var far_off: Node3D = people[7]      # 21u away — just inside, so move it out
	far_off.global_position = Vector3(0.0, 0.0, 400.0)
	far_off._home = far_off.global_position
	var w_before := witness.global_position

	victim.begin_abduct(self)             # `self` stands in for the saucer
	_check(witness._panic > 0.0, "a neighbour panics when the beam takes someone")
	_check(far_off._panic == 0.0, "someone across the map does not")
	_check(ModelLib_pose(witness) == "look",
			"hands in the air first — the LookingUp pose, not the run")
	_check(ModelLib_pose(victim) == "cover",
			"the specimen itself covers up as it goes")

	# the FREEZE: nothing moves during panic_freeze_s, and that is the point
	await _run(Tuning.panic_freeze_s * 0.6)
	_check(witness.global_position.distance_to(w_before) < 0.05,
			"it FREEZES before it runs (the read that makes it fright, not physics)")

	# …then it runs, and it runs AWAY
	var v_pos := victim.global_position
	await _run(1.2)
	var before_d := w_before.distance_to(v_pos)
	var after_d := witness.global_position.distance_to(v_pos)
	_check(after_d > before_d + 1.0,
			"it flees the beam (%.1fu -> %.1fu)" % [before_d, after_d])

	# and it calms down again rather than running forever
	await _run(Tuning.panic_run_s + 0.5)
	_check(witness._panic == 0.0, "the panic ends")
	_check(ModelLib_pose(witness) != "run", "and it stops running")

	# ── THE CULL ──────────────────────────────────────────────────────────────
	# far_off is 400u out, well past walker_active_range: it must be frozen
	var f_before := far_off.global_position
	await _run(3.0)
	_check(far_off.global_position.distance_to(f_before) < 0.01,
			"a walker past walker_active_range stops thinking entirely")

	# ── HANDS OFF WHEN SOMETHING ELSE IS CARRYING YOU ─────────────────────────
	# the gravity well hoists props by writing global_position every frame; the
	# staggered ground snap used to yank them straight back down (the real bug
	# _probe_items caught: a 0.1u lift where the well wanted 2u+)
	var lifted: Node3D = people[2]
	await _run(0.1)
	for i in 40:                          # hold it up, exactly as the well does
		lifted.global_position = Vector3(lifted.global_position.x, 5.0,
				lifted.global_position.z)
		await get_tree().process_frame
	_check(lifted.global_position.y > 4.0,
			"a walker held aloft is not dragged back to the terrain (y %.1f)"
			% lifted.global_position.y)

	# ── THE SPILL stays put ───────────────────────────────────────────────────
	# a falter pile is a contested prize (H5); it must not scatter
	var pile: Node3D = HUMAN.instantiate()
	add_child(pile)
	pile.global_position = Vector3(0.0, 6.0, -20.0)
	pile.begin_drop(Vector3(0.0, 0.0, -20.0))
	await _run(1.2)
	var p_at := pile.global_position
	pile.panic(Vector3(0.0, 0.0, -18.0), false)   # refused: a drop never flees
	await _run(1.0)
	_check(pile.global_position.distance_to(p_at) < 0.6,
			"a spilled pile does not run away from the scramble")

	if _fails == 0:
		print("PROBE PASS (0 failures)")
	else:
		print("PROBE FAIL (%d failures)" % _fails)
	get_tree().quit(_fails)


func ModelLib_pose(n: Node3D) -> String:
	return String(n.get_meta("pose_now")) if n.has_meta("pose_now") else ""


## A floor to land on and a camera to be seen by — _in_view() gates all motion.
func _build_world() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200.0, 2.0, 1200.0)
	shape.shape = box
	shape.position = Vector3(0.0, -1.0, 0.0)
	floor_body.add_child(shape)
	add_child(floor_body)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 8.0, 12.0)
	cam.current = true
	add_child(cam)


func _run(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		t += get_process_delta_time()
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if what == "":
		return
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
