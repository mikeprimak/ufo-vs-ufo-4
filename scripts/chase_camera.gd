extends Camera3D
## Follow-behind chase camera, LIFTED/adapted from the racer: sits behind the
## saucer's facing, swings behind on turns via positional lag, banks gently
## with the turn, and never lets geometry sit between camera and saucer.
## Adapted for the arena: scene-level node with an exported target (was a
## player child); the player's look_pitch orbits the rig up/down; racer
## flow-FOV stripped. Boost sell (2.1) kept behind a null-guard.

@export var target_path: NodePath

var player: CharacterBody3D
var boost: Node

var _bank := 0.0
var _sell := 0.0  # 0..1 eased boost read: pulls back + widens FOV


## The exponential ease alone has a sharp onset (you can SEE the pull-out
## begin) — smoothstep reshapes it into an S-curve, zero-velocity at both
## ends, so the camera motion has no definitive start/stop moment.
func _sell_shaped() -> float:
	return smoothstep(0.0, 1.0, _sell)


func _ready() -> void:
	player = get_node(target_path)
	boost = player.get_node_or_null("HeatBoost")
	fov = Tuning.cam_fov
	global_position = _desired_position()
	look_at(_focus(), Vector3.UP)


func _physics_process(delta: float) -> void:
	# boost sell: the camera, not the saucer, is what makes boost FEEL fast
	var target_sell: float = boost.cam_sell() if boost else 0.0
	_sell = lerpf(_sell, target_sell, 1.0 - exp(-Tuning.boost_cam_ease * delta))
	fov = Tuning.cam_fov + Tuning.boost_fov_add_deg * _sell_shaped()

	# positional lag is what swings the camera behind on turns
	var k := 1.0 - exp(-delta / maxf(Tuning.cam_lag, 0.001))
	global_position = global_position.lerp(_desired_position(), k)
	_clip_to_geometry()

	look_at(_focus(), Vector3.UP)
	# never fully overhead (gimbal safety)
	var clamp_rad := deg_to_rad(Tuning.cam_pitch_clamp_deg)
	rotation.x = clampf(rotation.x, -clamp_rad, clamp_rad)

	# camera's own life: gentle bank with the turn, smoothed on turn-catchup time
	var bank_k := 1.0 - exp(-delta / maxf(Tuning.cam_turn_catchup, 0.001))
	_bank = lerpf(_bank, -player.look_intent.x * deg_to_rad(Tuning.cam_bank_max_deg), bank_k)
	rotation.z = _bank


func _focus() -> Vector3:
	return player.global_position + Vector3.UP * 0.5


## Terrain must never sit between camera and saucer — pull in to just in front
## of the obstruction. Instant pull-in (a wall in the shot is wrong NOW);
## pull-out rides the normal lag lerp, so it eases back on its own.
## Ray hits bodies only, so saucers/pickups (Areas) never yank the camera.
func _clip_to_geometry() -> void:
	var focus := _focus()
	var query := PhysicsRayQueryParameters3D.create(
		focus, global_position, 0xFFFFFFFF, [player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var dir: Vector3 = global_position - focus
	if dir.length_squared() < 0.0001:
		return
	var dist: float = maxf(focus.distance_to(hit.position) - Tuning.cam_clip_margin,
		Tuning.cam_clip_min_dist)
	global_position = focus + dir.normalized() * dist


## Teleport with the player (relocate/regen) — kill the lag so the camera
## doesn't swoosh across the map to catch up.
func snap_behind() -> void:
	global_position = _desired_position()
	look_at(_focus(), Vector3.UP)


func _desired_position() -> Vector3:
	# behind the FACING (yaw only), then orbited by the player's look pitch —
	# pitch up drops the camera to look up, pitch down rises it overhead
	var back: Vector3 = player.global_transform.basis.z
	back.y = 0.0
	back = back.normalized()
	var right: Vector3 = player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var dist: float = Tuning.cam_distance * (1.0 + Tuning.boost_cam_pullback * _sell_shaped())
	var offset: Vector3 = back * dist + Vector3.UP * Tuning.cam_height
	return player.global_position + offset.rotated(right, player.look_pitch)
