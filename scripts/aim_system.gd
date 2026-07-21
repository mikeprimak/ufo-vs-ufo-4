extends Node
## Aim truth (revised for unified nose-aim): the crosshair IS screen center —
## facing = aim, turned by the right stick/mouse via the player body. The aim
## line runs from the SAUCER through the world point under the crosshair.
## Target detection + lock bracket LIFTED from the racer, scanning the
## "targets" group in screen space — this feeds lock-on (next step).
## Weapons read aim_dir / locked_target from here — this node owns aim truth.

var reticle_pos := Vector2.ZERO       # screen px — always the viewport center
var aim_dir := Vector3.FORWARD        # world-space, from the saucer
var near_point := Vector3.ZERO        # world points on the aim line
var far_point := Vector3.ZERO
var near_screen := Vector2.ZERO       # projections (lock segment + HUD)
var far_screen := Vector2.ZERO
var target_screen := Vector2.ZERO
var locked_target: Node3D = null
var lock_time := 0.0                  # s since lock acquired (bracket anim)

var camera: Camera3D = null           # resolved lazily — the chase camera may
                                      # enter the tree after the player
@onready var player: CharacterBody3D = get_parent()


func _process(delta: float) -> void:
	if camera == null:
		camera = get_viewport().get_camera_3d()
		if camera == null:
			return

	reticle_pos = get_viewport().get_visible_rect().size / 2.0

	# aim line: saucer -> world point under the center crosshair
	var aim_target := camera.project_position(reticle_pos, Tuning.aim_line_length)
	aim_dir = (aim_target - player.global_position).normalized()
	near_point = player.global_position + aim_dir * Tuning.aim_line_length * Tuning.lock_segment_near_t
	far_point = player.global_position + aim_dir * Tuning.aim_line_length * Tuning.lock_segment_far_t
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
			target_screen = camera.unproject_position(best.global_position)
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
