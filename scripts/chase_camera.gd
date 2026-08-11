extends Camera3D
## Follow-behind chase camera, LIFTED/adapted from the racer: sits behind the
## saucer's facing at a FIXED pitch (AIMING_SPEC §5 — no vertical aim, no mode
## changes) and swings behind on turns via positional lag. No roll, ever: the
## horizon stays flat. Geometry never blocks the shot. Boost sell (2.1) kept
## behind a null-guard.
## ONE approved exception (WEAPONS_SPEC §2.5, user-approved 2026-07-24): the
## sniper laser's zoomed charge view — while SniperLaser.camera_hold() the
## camera blends to a true forward view from the saucer along the firing axis
## (level horizon, zero lag, narrow FOV) over ~0.2s, and blends back the same
## way afterwards. The crosshair centres itself for free: the aim point
## projects to screen centre when the camera sits on the aim line.
## Note it is camera_hold(), NOT is_charging(): the zoom outlives the shot by
## sniper_shot_hold_s so you actually watch the beam land (2026-07-29 user
## report). The weapon's control penalties still end at the trigger.

@export var target_path: NodePath

var player: CharacterBody3D
var boost: Node
var beam: Node
var sniper: Node

var _sell := 0.0  # 0..1 eased boost read: pulls back + widens FOV
var _breath_t := 0.0  # slow idle FOV breathing clock
var _beam_blend := 0.0  # 0..1 eased beam zoom-out (keeps the grab in frame)
var _zoom_blend := 0.0  # 0..1 sniper zoom exception (§2.5)


## The exponential ease alone has a sharp onset (you can SEE the pull-out
## begin) — smoothstep reshapes it into an S-curve, zero-velocity at both
## ends, so the camera motion has no definitive start/stop moment.
func _sell_shaped() -> float:
	return smoothstep(0.0, 1.0, _sell)


func _ready() -> void:
	player = get_node(target_path)
	# the pre-wired boost sell finds its item (4.4) — same cam_sell() contract
	# the dead HeatBoost system used
	boost = player.get_node_or_null("SpeedBoostItem")
	beam = player.get_node_or_null("TractorBeam")
	sniper = player.get_node_or_null("SniperLaser")
	# THE RECOVERY BEAM CUTS, IT DOES NOT SWOOSH (2026-08-10). A recovery puts the
	# saucer at the top of a beam on the far side of the arena; lagging the camera
	# across that gap is a half-second smear that arrives after the interesting
	# part. Deferred so it lands AFTER the body has teleported, whichever order
	# the two handlers happen to be connected in.
	var hp: Node = player.get_node_or_null("Health")
	if hp != null and hp.has_signal("recovering"):
		hp.recovering.connect(func(): call_deferred("snap_behind"))
	# doppler listener half (6.4): the missile whoosh carries it; free otherwise
	doppler_tracking = Camera3D.DOPPLER_TRACKING_PHYSICS_STEP
	fov = Tuning.cam_fov
	# explicit far plane (PERFORMANCE_AUDIT item 5): the default 4000 meant the
	# frustum never culled anything by distance in a ~905u arena
	far = Tuning.camera_far
	# the juice bus attenuates booms by distance and this is the ear (JUICE §4.2)
	Juice.set_listener(self)
	global_position = _desired_position()
	_orient()


func _physics_process(delta: float) -> void:
	# boost sell: the camera, not the saucer, is what makes boost FEEL fast
	var target_sell: float = boost.cam_sell() if boost else 0.0
	_sell = lerpf(_sell, target_sell, 1.0 - exp(-Tuning.boost_cam_ease * delta))

	# beam zoom (playtest call): while dwelling/pulling, ease back so the
	# human under the saucer is framed instead of lost off the bottom
	var beaming_now: bool = beam != null and beam.is_engaged()
	_beam_blend = move_toward(_beam_blend, 1.0 if beaming_now else 0.0,
			Tuning.cam_beam_blend * delta)

	var speed_frac: float = clampf(
		Vector2(player.velocity.x, player.velocity.z).length() / Tuning.max_move_speed,
		0.0, 1.0)
	var turn_frac: float = clampf(player.look_rate / Tuning.turn_rate_deg, 0.0, 1.0)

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
	_apply_sniper_zoom(delta)
	_apply_shake()


## JUICE_SPEC §4.2, applied LAST so it rides over the settled pose (including the
## sniper zoom) rather than being lerped away by it. Rotation only — the position
## is already clipped against geometry by this point, and nudging it afterwards
## is how a shake puts the camera through a mesa.
##
## Pitch turns about the camera's OWN x and yaw about the WORLD up, so neither
## axis can leak roll into the picture: the horizon stays flat through the shake,
## which is this camera's standing contract (see the header) and §2's clarity
## governor agreeing with it.
func _apply_shake() -> void:
	var s: Vector2 = Juice.shake_angles()
	if s.is_zero_approx():
		return
	var b := global_transform.basis
	global_transform.basis = b.rotated(Vector3.UP, s.y).rotated(b.x, s.x).orthonormalized()


## The §2.5 exception, applied OVER the normal pose so the blend-in and
## blend-out both read as motion (~0.2s each way, fast but visibly happening
## to you). Zero lag and a level horizon while zoomed — the charge view IS
## the aim line, which settles the spec's open camera question in-engine.
func _apply_sniper_zoom(delta: float) -> void:
	var charging: bool = sniper != null and sniper.camera_hold()
	_zoom_blend = move_toward(_zoom_blend, 1.0 if charging else 0.0,
			delta / maxf(Tuning.sniper_cam_blend_s, 0.01))
	if _zoom_blend <= 0.0:
		return
	var t := smoothstep(0.0, 1.0, _zoom_blend)
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var zoom_pos: Vector3 = player.global_position + fwd * 1.5 + Vector3.UP * 0.8
	var zoom_xform := Transform3D(Basis.looking_at(fwd, Vector3.UP), zoom_pos)
	global_transform = global_transform.interpolate_with(zoom_xform, t)
	fov = lerpf(fov, Tuning.sniper_zoom_fov, t)


func _orient() -> void:
	# fixed framing: look at the saucer from behind-and-above — pitch falls out
	# of distance/height and never changes mode (AIMING_SPEC §5)
	look_at(_focus(), Vector3.UP)
	# never fully overhead (gimbal safety); horizon stays flat — no roll
	var clamp_rad := deg_to_rad(Tuning.cam_pitch_clamp_deg)
	rotation.x = clampf(rotation.x, -clamp_rad, clamp_rad)
	rotation.z = 0.0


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
	_orient()


func _desired_position() -> Vector3:
	# behind the FACING (yaw only), fixed height — the one camera the game has
	var back: Vector3 = player.global_transform.basis.z
	back.y = 0.0
	back = back.normalized()
	# beam framing (user call): while beaming, pull the camera BACK only — a
	# zoom-out brings the human under the saucer into frame without tilting the
	# view, so the player's aim/perspective stays put (no camera pitch swing)
	var dist: float = Tuning.cam_distance * (1.0 + Tuning.boost_cam_pullback * _sell_shaped()) \
			* (1.0 + Tuning.cam_beam_zoom_out * _beam_blend)
	return player.global_position + back * dist + Vector3.UP * Tuning.cam_height
