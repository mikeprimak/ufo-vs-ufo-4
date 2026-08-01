extends Node
## Headless behaviour probe for the juice bus (2026-08-01 — camera shake +
## hit-stop). A boot proves nothing here: every path in juice.gd only runs on an
## EVENT, so this fires them and asserts the results.
##
## KEPT, and it earns its keep twice. The assertions guard the things that would
## fail silently — that the shake reaches the CAMERA rather than just the trauma
## number, that it never introduces roll, that a distant boom contributes nothing,
## and that a hit-stop unfreezes in REAL time rather than in the slow time it
## caused. And the `~~` block at the end prints the **peak swing in degrees per
## event class**, which is the number the dials were actually set from: the
## trauma-squared curve plus noise that rarely samples near its own extreme means
## `shake_max_deg` is a ceiling that is never reached, so the ladder cannot be
## worked out on paper. Any "shake too strong / too weak" note is retuned against
## this readout.
##
## `Godot --headless --path . tests/_probe_juice.tscn`

const STEP := 1.0 / 60.0

var _fails := 0


func _ready() -> void:
	var scene: Node = (load("res://tests/arena_test.tscn") as PackedScene).instantiate()
	add_child(scene)
	for i in 40:
		await get_tree().process_frame
	var player: Node3D = get_tree().get_nodes_in_group("player")[0]
	var cam: Camera3D = _find_cam(scene)
	_check("listener registered", cam != null)
	await _probe_shake(player, cam)
	await _probe_falloff(player)
	await _probe_stop()
	await _measure_peaks(player, cam)
	print("PROBE %s (%d failures)" % ["FAIL" if _fails > 0 else "PASS", _fails])
	get_tree().quit()


## ⚑ THE CHASE CAMERA SPECIFICALLY, not "the first Camera3D in the tree". Since
## 2026-08-01 the results screen carries a second one — the 3D saucer portrait's,
## inside its own SubViewport — and grabbing that instead made "shake reaches the
## camera" fail against a perfectly working shake. Identified by its script,
## which is the thing that is actually true about it.
const ChaseCamera := preload("res://scripts/chase_camera.gd")


func _find_cam(n: Node) -> Camera3D:
	for c in n.find_children("*", "Camera3D", true, false):
		if c.get_script() == ChaseCamera:
			return c
	return null


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("  %s %s %s" % ["ok  " if ok else "FAIL", name, detail])


## Damage the player and confirm (a) trauma appears, sized by the hit,
## (b) it reaches the CAMERA's basis, (c) it never introduces roll, (d) it decays.
func _probe_shake(player: Node3D, cam: Camera3D) -> void:
	Juice.reset()
	Juice.set_listener(cam)
	var hp: Node = player.get_node("Health")
	hp.take_hit(2.0, null)
	var small: float = Juice.shake_angles().length()
	Juice.reset()
	Juice.set_listener(cam)
	hp.take_hit(25.0, null)
	var big: float = Juice.shake_angles().length()
	_check("graze < full hit", small > 0.0 and big > small * 2.0,
			"%.5f vs %.5f rad" % [small, big])

	# does it actually move the camera? sample the basis over a few frames
	var before: Basis = cam.global_transform.basis
	var moved := 0.0
	var max_roll := 0.0
	for i in 8:
		await get_tree().physics_frame
		var b: Basis = cam.global_transform.basis
		moved = maxf(moved, (b.z - before.z).length())
		max_roll = maxf(max_roll, absf(b.x.y))
	_check("shake reaches the camera", moved > 0.0005, "%.5f" % moved)
	# the horizon must stay flat: the camera's RIGHT vector has no y component
	_check("no roll (horizon flat)", max_roll < 0.0005, "%.6f" % max_roll)

	# decay: gone within ~1s
	for i in 70:
		await get_tree().physics_frame
	_check("trauma decays to nothing", Juice.shake_angles() == Vector2.ZERO)


## A bang across the arena must contribute NOTHING; the same bang at the ear
## must contribute in full.
func _probe_falloff(player: Node3D) -> void:
	Juice.reset()
	Juice.set_listener(player)
	Juice.boom(player.global_position + Vector3(500, 0, 0), 1.0)
	_check("distant boom ignored", Juice.shake_angles() == Vector2.ZERO)
	Juice.boom(player.global_position, Tuning.shake_boom_trauma)
	_check("close boom felt", Juice.shake_angles().length() > 0.0)
	Juice.reset()


## Hit-stop: freezes, then restores itself in REAL time (its own countdown must
## not be slowed by the slowdown it caused).
func _probe_stop() -> void:
	Juice.reset()
	Juice.hit_stop(Tuning.hit_stop_s)
	_check("time_scale drops", is_equal_approx(Engine.time_scale, Tuning.hit_stop_scale),
			"%.3f" % Engine.time_scale)
	var t0: int = Time.get_ticks_msec()
	while Engine.time_scale < 1.0 and Time.get_ticks_msec() - t0 < 2000:
		await get_tree().process_frame
	var took: int = Time.get_ticks_msec() - t0
	_check("time_scale restores", is_equal_approx(Engine.time_scale, 1.0))
	_check("restores in real time", took < int(Tuning.hit_stop_s * 1000.0) + 120,
			"%d ms" % took)
	# and the transition wipe clears it even mid-freeze
	Juice.hit_stop(2.0)
	Juice.reset()
	_check("reset() unfreezes", is_equal_approx(Engine.time_scale, 1.0))


## The numbers I actually tuned by: peak DEGREES of camera swing per event class,
## and how long each takes to die. Printed, not asserted — this is the dial
## readout, and a shake is judged in degrees, not in trauma units.
func _measure_peaks(player: Node3D, cam: Camera3D) -> void:
	for e in [["graze (2 dmg)", Tuning.shake_hit_min_trauma],
			["full hit (25 dmg)", Tuning.shake_hit_trauma],
			["sniper recoil", Tuning.shake_sniper_trauma],
			["mine/radial", Tuning.shake_boom_trauma],
			["wreck at your hull", Tuning.shake_death_trauma]]:
		Juice.reset()
		Juice.set_listener(cam)
		Juice.add_trauma(e[1])
		var peak := 0.0
		var frames := 0
		while Juice.shake_angles() != Vector2.ZERO and frames < 300:
			peak = maxf(peak, rad_to_deg(Juice.shake_angles().length()))
			frames += 1
			await get_tree().physics_frame
		print("  ~~   %-20s peak %.2f°  settles in %.2fs" % [e[0], peak, frames * STEP])
	Juice.reset()
