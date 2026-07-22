extends Camera3D
## Follow-behind chase camera, LIFTED/adapted from the racer: sits behind the
## saucer's facing — always above it, never below (user call) — and swings
## behind on turns via positional lag. No roll, ever: the horizon stays flat.
## Looking DOWN orbits the camera up and over; looking UP tilts the view only,
## the camera holds its behind-and-above post. Geometry never blocks the shot.
## Boost sell (2.1) kept behind a null-guard.

@export var target_path: NodePath

var player: CharacterBody3D
var boost: Node
var aim: Node
var beam: Node

var _sell := 0.0  # 0..1 eased boost read: pulls back + widens FOV
var _breath_t := 0.0  # slow idle FOV breathing clock
var _lock_blend := 0.0  # 0..1 eased lock-on framing (zoom out + focus toward target)
var _beam_blend := 0.0  # 0..1 eased beam dip (orbit up-and-over so the grab stays in frame)


## The exponential ease alone has a sharp onset (you can SEE the pull-out
## begin) — smoothstep reshapes it into an S-curve, zero-velocity at both
## ends, so the camera motion has no definitive start/stop moment.
func _sell_shaped() -> float:
	return smoothstep(0.0, 1.0, _sell)


func _ready() -> void:
	player = get_node(target_path)
	boost = player.get_node_or_null("HeatBoost")
	aim = player.get_node_or_null("AimSystem")
	beam = player.get_node_or_null("TractorBeam")
	fov = Tuning.cam_fov
	global_position = _desired_position()
	_orient()


func _physics_process(delta: float) -> void:
	# boost sell: the camera, not the saucer, is what makes boost FEEL fast
	var target_sell: float = boost.cam_sell() if boost else 0.0
	_sell = lerpf(_sell, target_sell, 1.0 - exp(-Tuning.boost_cam_ease * delta))

	# lock-on framing (§6a): ease toward a slightly pulled-back view whose
	# focus leans toward the target, so player + target stay readable together
	var locked_now := aim != null and is_instance_valid(aim.locked_target)
	_lock_blend = move_toward(_lock_blend, 1.0 if locked_now else 0.0,
			Tuning.cam_lock_blend * delta)

	# beam dip (playtest call): while dwelling/pulling, ease into an orbit-up
	# so the human under the saucer is framed instead of lost off the bottom
	var beaming_now: bool = beam != null and beam.is_engaged()
	_beam_blend = move_toward(_beam_blend, 1.0 if beaming_now else 0.0,
			Tuning.cam_beam_blend * delta)

	var speed_frac: float = clampf(
		Vector2(player.velocity.x, player.velocity.z).length() / Tuning.max_move_speed,
		0.0, 1.0)
	var turn_frac: float = clampf(player.look_rate / Tuning.look_yaw_speed_deg, 0.0, 1.0)

	# idle breathing: a barely-there slow FOV sway when calm, gone in action
	_breath_t += delta
	var breath: float = Tuning.cam_breath_fov_deg \
			* sin(TAU * Tuning.cam_breath_hz * _breath_t) \
			* (1.0 - maxf(speed_frac, turn_frac))
	fov = Tuning.cam_fov + Tuning.boost_fov_add_deg * _sell_shaped() + breath

	# positional lag is what swings the camera behind on turns — but it
	# TIGHTENS as the saucer slows/stops turning, so camera and crosshair
	# settle together with the ship instead of stopping a beat later (no
	# double-stop snap, user call)
	var lag: float = lerpf(Tuning.cam_lag_rest, Tuning.cam_lag, maxf(speed_frac, turn_frac))
	var k := 1.0 - exp(-delta / maxf(lag, 0.001))
	global_position = global_position.lerp(_desired_position(), k)
	_clip_to_geometry()
	_orient()


func _orient() -> void:
	look_at(_focus(), Vector3.UP)
	# looking UP doesn't move the camera below the saucer — it tilts the view
	# instead, so the crosshair still reaches planes at height
	rotation.x += maxf(player.look_pitch, 0.0)
	# never fully overhead (gimbal safety); horizon stays flat — no roll
	var clamp_rad := deg_to_rad(Tuning.cam_pitch_clamp_deg)
	rotation.x = clampf(rotation.x, -clamp_rad, clamp_rad)
	rotation.z = 0.0


func _focus() -> Vector3:
	var focus := player.global_position + Vector3.UP * 0.5
	if _lock_blend > 0.0 and aim != null and is_instance_valid(aim.locked_target):
		focus = focus.lerp(aim.locked_target.global_position,
				Tuning.cam_lock_focus_bias * _lock_blend)
	return focus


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
	_orient()


func _desired_position() -> Vector3:
	# behind the FACING (yaw only). Looking DOWN (negative pitch) orbits the
	# camera up and over the saucer; looking UP leaves the position alone —
	# the camera stays above-and-behind, never below (user call).
	var back: Vector3 = player.global_transform.basis.z
	back.y = 0.0
	back = back.normalized()
	var right: Vector3 = player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	# beam framing (user call): while beaming, pull the camera BACK only — a
	# zoom-out brings the human under the saucer into frame without tilting the
	# view, so the player's aim/perspective stays put (no camera pitch swing)
	var dist: float = Tuning.cam_distance * (1.0 + Tuning.boost_cam_pullback * _sell_shaped()) \
			* (1.0 + Tuning.combat_zoom_out * _lock_blend) \
			* (1.0 + Tuning.cam_beam_zoom_out * _beam_blend)
	var offset: Vector3 = back * dist + Vector3.UP * Tuning.cam_height
	var orbit_pitch: float = minf(player.look_pitch, 0.0)
	return player.global_position + offset.rotated(right, orbit_pitch)
