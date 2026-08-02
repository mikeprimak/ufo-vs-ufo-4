extends Node
## Aim truth (AIMING_SPEC.md): the saucer's FACING is the aim — steering aims,
## weapons fire along the nose, horizontal only. No lock-on, no vertical axis,
## no reticle that moves independently of facing (§7).
##
## What survives from the old lock-on system is target detection: the best
## target near the aim bearing becomes the INVISIBLE assist mark
## (highlighted_target) that feeds steering friction, bullet magnetism, and
## missile point-and-shoot. The mark is LOS-VALIDATED here, once, for every
## consumer — a target behind cover gets no assist of any kind, which is what
## makes the arena's cover real (§4b hard constraint).
##
## CROSSHAIR HEIGHT (2026-07-26 user call): the crosshair used to project the
## aim line at the PLAYER'S OWN ALTITUDE, so over rolling terrain a rival up a
## mesa sat well above it — the shot connected (elevation to the mark is
## automatic) but the aim READ as impossible and you wouldn't take it. The
## crosshair now sits where the shot will actually land. Its X is still pure
## facing — §7's "never moves independently of facing" holds horizontally, and
## horizontal is the only axis you aim; only the HEIGHT follows, which is the
## axis the game was already flying for you.

var reticle_pos := Vector2.ZERO       # screen px — facing (x) + real shot height (y)
var aim_dir := Vector3.FORWARD        # world-space horizontal facing
var highlighted_target: Node3D = null # the assist mark — invisible, LOS-clear

var camera: Camera3D = null           # resolved lazily — the chase camera may
                                      # enter the tree after the player

var _reticle_y := 0.0                 # smoothed crosshair height (screen px)
var _has_y := false

@onready var player: CharacterBody3D = get_parent()


func _process(delta: float) -> void:
	if camera == null:
		camera = get_viewport().get_camera_3d()
		if camera == null:
			return

	if player.is_wrecked():  # aim sleeps through the wreck downtime
		highlighted_target = null
		return

	# facing = aim, flat on the hover plane
	var flat_fwd := -player.global_transform.basis.z
	flat_fwd.y = 0.0
	aim_dir = flat_fwd.normalized()

	_update_highlight()  # the mark decides where the shot lands, so refresh first

	# the crosshair sits OUT IN FRONT of the saucer: project the far end of
	# the aim line back onto the screen (drifts near center as the camera lags)
	var aim_point := player.global_position + aim_dir * Tuning.aim_line_length
	var flat_screen := camera.unproject_position(aim_point)
	var land := _shot_landing_point(aim_point)
	var want_y := flat_screen.y
	if not camera.is_position_behind(land):
		want_y = camera.unproject_position(land).y
	if not _has_y:
		_reticle_y = want_y
		_has_y = true
	else:
		# ease, never snap — a hard jump between a mesa top and the valley
		# behind it would read as the crosshair twitching on its own
		_reticle_y = lerpf(_reticle_y, want_y,
				1.0 - exp(-Tuning.reticle_elevation_lerp * delta))
	reticle_pos = Vector2(flat_screen.x, _reticle_y)


## Where this shot actually ends up. In order: the assist mark (weapons bend
## elevation straight to it), then whatever the aim line hits — so with nothing
## marked the crosshair rides the ground/mesa ahead instead of floating at your
## own altitude. Falls back to the flat aim point over open air.
func _shot_landing_point(aim_point: Vector3) -> Vector3:
	var mark = highlighted_target  # untyped for the same freed-mid-frame reason
	if is_instance_valid(mark) and player.global_position.distance_to(
			mark.global_position) <= Tuning.bullet_magnet_range:
		return mark.global_position
	var from := player.global_position + aim_dir * 2.0  # clear of our own hull
	var query := PhysicsRayQueryParameters3D.create(from, aim_point, 0xFFFFFFFF,
			[player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else aim_point


## The assist mark: smallest horizontal bearing off the nose wins, inside the
## assist cone + range. Bearing is HORIZONTAL on purpose — a saucer hovering low
## marks the same as one at your height, and the weapons layer supplies the
## elevation. One LOS ray gates the winner: no line of sight, no mark.
##
## `assist_max_pitch_deg` is the one elevation rule (2026-07-26): a target
## almost directly underneath you has a horizontal bearing of ~0°, so it BEAT
## the saucer you were actually shooting at and your bullets elevated into the
## dirt. The visible crosshair made this obvious — it dived at the clutter.
func _update_highlight() -> void:
	var best: Node3D = null
	var best_bearing := deg_to_rad(Tuning.assist_cone_deg)
	# "ufo_targets", NOT "targets" (2026-08-01 — see health.gd's group header):
	# the assist mark is what the torpedo launches at and what the crosshair
	# elevates onto, so a shotgunner in the group meant your homing missile could
	# be dispatched at a man with a shotgun. Only saucer-class craft here now.
	for t in get_tree().get_nodes_in_group("ufo_targets"):
		if not is_instance_valid(t):
			continue  # freed this frame but still listed (drones/decoys die mid-frame)
		var t3 := t as Node3D
		# entities join "targets" so one contract serves player and AI — never target self
		if t3 == null or t3 == player:
			continue
		if t3.get("owner_body") == player:
			continue  # your own drones (4.2) orbit the nose — they never steal the mark
		if t3.has_method("is_cloaked") and t3.is_cloaked():
			continue  # no assist onto an invisible saucer (4.4 — the cloak holds)
		var to_t := t3.global_position - player.global_position
		var dist := to_t.length()
		if dist > Tuning.highlight_range or dist < 0.01:
			continue
		var rise := to_t.y
		to_t.y = 0.0
		if to_t.length() < 0.01:
			continue
		if absf(atan2(rise, to_t.length())) > deg_to_rad(Tuning.assist_max_pitch_deg):
			continue  # too steep to be what you're aiming at
		var bearing := aim_dir.angle_to(to_t.normalized())
		if bearing < best_bearing:
			best = t3
			best_bearing = bearing
	if best != null and not _clear_los(best):
		best = null  # cover defeats the assist — by design, not by accident
	highlighted_target = best


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			player.global_position, target.global_position, 0xFFFFFFFF,
			[player.get_rid()])
	# this node is a plain Node — the ray runs in the player's world
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target
