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

var reticle_pos := Vector2.ZERO       # screen px — facing projected ahead (crosshair)
var aim_dir := Vector3.FORWARD        # world-space horizontal facing
var highlighted_target: Node3D = null # the assist mark — invisible, LOS-clear

var camera: Camera3D = null           # resolved lazily — the chase camera may
                                      # enter the tree after the player

@onready var player: CharacterBody3D = get_parent()


func _process(_delta: float) -> void:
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

	# the crosshair sits OUT IN FRONT of the saucer: project the far end of
	# the aim line back onto the screen (drifts near center as the camera lags)
	var aim_point := player.global_position + aim_dir * Tuning.aim_line_length
	reticle_pos = camera.unproject_position(aim_point)

	_update_highlight()


## The assist mark: smallest horizontal bearing off the nose wins, inside the
## assist cone + range. Bearing is HORIZONTAL on purpose — a tank below or a
## plane above marks the same as a saucer, and the weapons layer supplies the
## elevation. One LOS ray gates the winner: no line of sight, no mark.
func _update_highlight() -> void:
	var best: Node3D = null
	var best_bearing := deg_to_rad(Tuning.assist_cone_deg)
	for t in get_tree().get_nodes_in_group("targets"):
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
		to_t.y = 0.0
		if to_t.length() < 0.01:
			continue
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
