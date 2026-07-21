extends Node
## Decoupled reticle aim (LIFTED from the racer — the keystone lift). The
## reticle is a screen-space point (right stick / mouse); the aim line runs from
## the SAUCER through the world point under the reticle, so flying one way and
## aiming another just works. Weapons read aim_dir / locked_target from here —
## this node owns aim truth. Sits as a child of the player body.

var reticle_pos := Vector2.ZERO       # screen px
var aim_dir := Vector3.FORWARD        # world-space, from the saucer
var near_point := Vector3.ZERO        # world points on the aim line
var far_point := Vector3.ZERO
var near_screen := Vector2.ZERO       # projections the HUD draws
var far_screen := Vector2.ZERO
var target_screen := Vector2.ZERO
var locked_target: Node3D = null
var lock_time := 0.0                  # s since lock acquired (bracket anim)

var _vel := Vector2.ZERO              # stick-driven reticle velocity (smoothed)
var _mouse_delta := Vector2.ZERO      # buffered raw mouse motion
var _prev_target_screen := Vector2.ZERO
var _centered := false                # first-frame recenter done

var camera: Camera3D = null           # resolved lazily — the fixed camera may
                                      # enter the tree after the player
@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	reticle_pos = get_viewport().get_visible_rect().size / 2.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_delta += event.relative
	elif event.is_action_pressed("pause"):
		# until a real pause menu exists, Esc frees the mouse; click recaptures
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if camera == null:
		camera = get_viewport().get_camera_3d()
		if camera == null:
			return

	# start dead-center: _ready runs before the window size settles, and mouse
	# motion during scene load would drift the reticle — recenter on frame one
	if not _centered:
		_centered = true
		reticle_pos = get_viewport().get_visible_rect().size / 2.0
		_mouse_delta = Vector2.ZERO
		_vel = Vector2.ZERO

	# stick: non-linear response (fine aim at small tilt), settle-decel on velocity
	# so the reticle eases to rest instead of overshooting
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var curved := Vector2.ZERO
	if stick.length() > 0.0:
		curved = stick.normalized() * pow(stick.length(), Tuning.aim_response_exponent)
	var desired := curved * Tuning.reticle_speed_px * Tuning.aim_sensitivity
	_vel = _vel.lerp(desired, 1.0 - exp(-Tuning.aim_settle_lerp * delta))
	reticle_pos += _vel * delta

	# mouse: applied raw — mouse users supply their own smoothing
	reticle_pos += _mouse_delta * Tuning.mouse_aim_scale * Tuning.aim_sensitivity
	_mouse_delta = Vector2.ZERO

	# tracking assist: follow a fraction of the bracketed target's screen motion
	if is_instance_valid(locked_target):
		var ts := camera.unproject_position(locked_target.global_position)
		reticle_pos += (ts - _prev_target_screen) * Tuning.tracking_assist
		_prev_target_screen = ts

	var rect := get_viewport().get_visible_rect()
	var m := Tuning.reticle_margin_px
	reticle_pos = reticle_pos.clamp(Vector2(m, m), rect.size - Vector2(m, m))

	# aim line: saucer -> world point under the reticle
	var aim_target := camera.project_position(reticle_pos, Tuning.aim_line_length)
	aim_dir = (aim_target - player.global_position).normalized()
	near_point = player.global_position + aim_dir * Tuning.aim_line_length * Tuning.near_reticle_t
	far_point = player.global_position + aim_dir * Tuning.aim_line_length * Tuning.far_reticle_t
	near_screen = camera.unproject_position(near_point)
	far_screen = camera.unproject_position(far_point)

	_update_lock(delta)


func _update_lock(delta: float) -> void:
	# lock is screen-space (targets that LOOK aligned lock at any depth) + in range
	var best: Node3D = null
	var best_d := INF
	for t in get_tree().get_nodes_in_group("targets"):
		var t3 := t as Node3D
		# entities join "targets" so one contract serves player and AI — never lock self
		if t3 == null or t3 == player or camera.is_position_behind(t3.global_position):
			continue
		# lock reaches far past gun range (lock_range) — the long missile launch
		if player.global_position.distance_to(t3.global_position) > Tuning.lock_range:
			continue
		var ts := camera.unproject_position(t3.global_position)
		var d := _dist_to_segment(ts, near_screen, far_screen)
		if d <= Tuning.lock_radius_px and d < best_d:
			best = t3
			best_d = d

	if best != locked_target:
		locked_target = best
		lock_time = 0.0
		if best:
			_prev_target_screen = camera.unproject_position(best.global_position)
			target_screen = _prev_target_screen
	elif is_instance_valid(locked_target):
		lock_time += delta
		target_screen = camera.unproject_position(locked_target.global_position)


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq == 0.0:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)
