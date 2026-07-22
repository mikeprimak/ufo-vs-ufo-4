extends Node
## Aim truth + lock-on (GAME_SPEC §6a — the combat core).
## Free: nose-aim (facing + look pitch); a targetable in range and near the
## facing cone highlights red = "lockable" (generous on purpose). LB locks it,
## Zelda Z-target style: aim trains on the target and the crosshair rides it;
## auto-face + target-relative movement live in player_ufo.gd; the camera
## frames both. Right stick flicks switch targets; LB again (or death, or
## leaving lock_break_range) releases. Weapons read aim_dir / locked_target /
## highlighted_target from here — this node owns aim truth.

var reticle_pos := Vector2.ZERO       # screen px — aim point ahead, or the target when locked
var aim_dir := Vector3.FORWARD        # world-space, from the saucer
var target_screen := Vector2.ZERO
var highlighted_target: Node3D = null # red = lockable (free aim only)
var highlight_time := 0.0
var locked_target: Node3D = null      # the Z-target
var lock_time := 0.0                  # s since lock (bracket anim)

var camera: Camera3D = null           # resolved lazily — the chase camera may
                                      # enter the tree after the player
var _switch_armed := true             # stick must settle before the next flick-switch
var _wheel_switch := 0                # buffered kb/mouse switch: -1 left, +1 right

@onready var player: CharacterBody3D = get_parent()


## Keyboard/mouse target-switch gesture (1.4 call): mouse wheel while locked —
## wheel up = switch left, wheel down = switch right. Stick flick stays the
## gamepad gesture. Buffered here, consumed in _process.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_target_left"):
		_wheel_switch = -1
	elif event.is_action_pressed("switch_target_right"):
		_wheel_switch = 1


func _process(delta: float) -> void:
	if camera == null:
		camera = get_viewport().get_camera_3d()
		if camera == null:
			return

	if player.is_wrecked():  # aim sleeps through the wreck downtime
		if is_instance_valid(locked_target):
			_release()
		highlighted_target = null
		return

	# DEV: with lock-on off, LB does nothing — combat stays pure manual aim.
	# The highlight (red bracket) still runs below, so aim assist has a target.
	if not Tuning.dev_no_lock_on and Input.is_action_just_pressed("lock_on"):
		if is_instance_valid(locked_target):
			_release()
		else:
			_acquire()

	# auto-release: freed, dead (left the "targets" group), or out of range
	if locked_target != null and (not is_instance_valid(locked_target)
			or not locked_target.is_in_group("targets")
			or player.global_position.distance_to(locked_target.global_position)
				> Tuning.lock_break_range):
		_release()

	if is_instance_valid(locked_target):
		# aim trains on the target; the crosshair rides it
		aim_dir = (locked_target.global_position - player.global_position).normalized()
		target_screen = camera.unproject_position(locked_target.global_position)
		reticle_pos = target_screen
		lock_time += delta
		highlighted_target = null  # bracket duty passes to the lock
		highlight_time = 0.0
		_flick_switch()
		if _wheel_switch != 0:
			_switch_toward(Vector2(_wheel_switch, 0.0))
			_wheel_switch = 0
		return

	_wheel_switch = 0  # wheel only means "switch" while locked — drop stale input

	# --- free aim: nose-aim = facing (yaw) tilted by look pitch — no camera math
	var flat_fwd := -player.global_transform.basis.z
	flat_fwd.y = 0.0
	flat_fwd = flat_fwd.normalized()
	var right := player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	aim_dir = flat_fwd.rotated(right, player.look_pitch)

	# the crosshair sits OUT IN FRONT of the saucer: project the far end of
	# the aim line back onto the screen
	var aim_point := player.global_position + aim_dir * Tuning.aim_line_length
	reticle_pos = camera.unproject_position(aim_point)

	_update_highlight(delta)


## LB with nothing highlighted still tries the nearest target in range —
## acquisition stays generous (GAME_SPEC §6a).
func _acquire() -> void:
	var t := highlighted_target
	if t == null:
		t = _nearest_target(Tuning.highlight_range)
	if t != null:
		locked_target = t
		lock_time = 0.0
		target_screen = camera.unproject_position(t.global_position)


func _release() -> void:
	locked_target = null
	lock_time = 0.0


func _nearest_target(within: float) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for t in get_tree().get_nodes_in_group("targets"):
		var t3 := t as Node3D
		if t3 == null or t3 == player:
			continue
		var d := player.global_position.distance_to(t3.global_position)
		if d < best_d and d <= within:
			best = t3
			best_d = d
	return best


## Right stick while locked = switch targets: flick toward the next one.
func _flick_switch() -> void:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() < Tuning.lock_switch_rearm:
		_switch_armed = true
		return
	if not _switch_armed or stick.length() < Tuning.lock_switch_flick:
		return
	_switch_armed = false
	_switch_toward(stick.normalized())


## Screen-space pick — nearest candidate roughly in the given direction.
func _switch_toward(flick: Vector2) -> void:
	var best: Node3D = null
	var best_d := INF
	for t in get_tree().get_nodes_in_group("targets"):
		var t3 := t as Node3D
		if t3 == null or t3 == player or t3 == locked_target:
			continue
		if player.global_position.distance_to(t3.global_position) > Tuning.lock_break_range:
			continue
		if camera.is_position_behind(t3.global_position):
			continue
		var offset := camera.unproject_position(t3.global_position) - target_screen
		if offset.length() < 1.0:
			continue
		if offset.normalized().dot(flick) < Tuning.lock_switch_dir_dot:
			continue  # not in the flick direction
		if offset.length() < best_d:
			best = t3
			best_d = offset.length()
	if best != null:
		locked_target = best
		lock_time = 0.0
		target_screen = camera.unproject_position(best.global_position)


func _update_highlight(delta: float) -> void:
	# gate: in range + inside the facing cone + on screen; rank: nearest the
	# crosshair in screen space (the lifted screen-space idea — what LOOKS
	# closest to your sights highlights, regardless of depth)
	var best: Node3D = null
	var best_d := INF
	var cone_cos := cos(deg_to_rad(Tuning.highlight_cone_deg))
	for t in get_tree().get_nodes_in_group("targets"):
		var t3 := t as Node3D
		# entities join "targets" so one contract serves player and AI — never target self
		if t3 == null or t3 == player or camera.is_position_behind(t3.global_position):
			continue
		var to_t := t3.global_position - player.global_position
		var dist := to_t.length()
		if dist > Tuning.highlight_range or dist < 0.01:
			continue
		if to_t.dot(aim_dir) / dist < cone_cos:  # outside the facing cone
			continue
		var d := camera.unproject_position(t3.global_position).distance_to(reticle_pos)
		if d < best_d:
			best = t3
			best_d = d

	if best != highlighted_target:
		highlighted_target = best
		highlight_time = 0.0
		if best:
			target_screen = camera.unproject_position(best.global_position)
	elif is_instance_valid(highlighted_target):
		highlight_time += delta
		target_screen = camera.unproject_position(highlighted_target.global_position)
