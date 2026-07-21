extends Node
## Aim truth (GAME_SPEC §4: nose-aim — facing = aim, center crosshair). The aim
## line runs from the SAUCER through the world point under the crosshair.
## Target HIGHLIGHT (GAME_SPEC §6a): a targetable in range and near the facing
## cone goes red = "lockable" — generous on purpose; lock-on (1.3) locks the
## highlighted target. Screen-space ranking LIFTED from the racer's lock scan.
## Weapons read aim_dir / highlighted_target from here — this node owns aim truth.

var reticle_pos := Vector2.ZERO       # screen px — the aim point ahead of the nose
var aim_dir := Vector3.FORWARD        # world-space, from the saucer (facing + pitch)
var target_screen := Vector2.ZERO
var highlighted_target: Node3D = null
var highlight_time := 0.0             # s since highlight acquired (bracket anim)

var camera: Camera3D = null           # resolved lazily — the chase camera may
                                      # enter the tree after the player
@onready var player: CharacterBody3D = get_parent()


func _process(delta: float) -> void:
	if camera == null:
		camera = get_viewport().get_camera_3d()
		if camera == null:
			return

	# true nose-aim: aim = facing (yaw) tilted by look pitch — no camera math
	var flat_fwd := -player.global_transform.basis.z
	flat_fwd.y = 0.0
	flat_fwd = flat_fwd.normalized()
	var right := player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	aim_dir = flat_fwd.rotated(right, player.look_pitch)

	# the crosshair sits OUT IN FRONT of the saucer (user call): project the
	# far end of the aim line back onto the screen
	var aim_point := player.global_position + aim_dir * Tuning.aim_line_length
	reticle_pos = camera.unproject_position(aim_point)

	_update_highlight(delta)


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
