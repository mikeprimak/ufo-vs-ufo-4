extends Node3D
## One pooled homing missile (LIFTED, GAME_SPEC §10): slow enough to watch,
## lazy enough to miss — the anticipation weapon. Pursues the target it was
## fired with (the assist mark at launch); dumbfires straight otherwise.
## Cover is real: pursuit AND retargeting drop any target without LOS (§6).
## Painted in the SHOOTER'S identity colour (2026-07-27) — see set_look().
## The chaff counter was CUT with the item itself (2026-07-27 user call):
## cover and the cloak are what beat a missile now.
## Owned/recycled by missile_launcher.gd. Silent for now (audio waits for 4.2 —
## the donor's rising engine pitch comes back then).

signal exploded(position: Vector3, collider: Object)

var _dir := Vector3.FORWARD
var _target: Node3D = null
var _life := 0.0
var _excludes: Array[RID] = []
var _shooter: Node3D = null   # never retargets onto whoever fired it
var _retarget_cd := 0.0

var _looked := false

@onready var trail: CPUParticles3D = $Trail


## Identity paint (2026-07-27): the missile body and its exhaust take the
## SHOOTER'S colour. material_override on the hull and a duplicated trail mesh —
## the scene's baked sub-resources are shared by every saucer's pool, so tinting
## them in place would repaint everybody's missiles at once.
func set_look(color: Color) -> void:
	if _looked:
		return
	_looked = true
	var body_mat := StandardMaterial3D.new()
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	body_mat.albedo_color = color.lerp(Color(1, 1, 1), 0.35)
	$Mesh.material_override = body_mat
	var trail_mesh: Mesh = trail.mesh.duplicate()
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.albedo_color = color
	trail_mesh.material = trail_mat
	trail.mesh = trail_mesh


func activate(from: Vector3, dir: Vector3, target: Node3D, shooter: CollisionObject3D) -> void:
	global_position = from
	_dir = dir
	_target = target
	_life = Tuning.missile_lifetime
	# the shooter's own drones (4.2) hunt the shooter's target — exclude them
	# from the flight ray so the swarm never soaks its owner's missile
	_excludes = [shooter.get_rid()]
	var swarm := shooter.get_node_or_null("DroneSwarm")
	if swarm:
		_excludes.append_array(swarm.drone_rids())
	_shooter = shooter
	_retarget_cd = Tuning.missile_retarget_interval
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(from + dir, up)
	visible = true
	trail.emitting = true
	set_physics_process(true)


func deactivate() -> void:
	visible = false
	trail.emitting = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_retarget_cd -= delta
	if _retarget_cd <= 0.0:
		_retarget_cd = Tuning.missile_retarget_interval
		# LOS audit (AIMING_SPEC §6): a missile that follows a target around a
		# mesa is a bug, not a feature — cover breaks the pursuit. Checked at
		# the scan cadence, not per frame (perf).
		if is_instance_valid(_target) and not _clear_los(_target):
			_target = null
		_scan_nose_cone()

	# lazy pursuit: bend toward the target, capped at the (slow) turn rate.
	# Protect this slowness — it's what makes watching the missile a moment.
	# Targets contract: a dead target leaves the "targets" group -> fly straight.
	if is_instance_valid(_target) and _target.is_in_group("targets"):
		var to_target := (_target.global_position - global_position).normalized()
		var angle := _dir.angle_to(to_target)
		var axis := _dir.cross(to_target)
		if angle > 0.001 and axis.length() > 0.0001:
			var max_turn := deg_to_rad(Tuning.missile_turn_rate_deg) * delta
			_dir = _dir.rotated(axis.normalized(), minf(angle, max_turn)).normalized()

	var step := _dir * Tuning.missile_speed * delta
	var next := global_position + step
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 0xFFFFFFFF, _excludes)
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		exploded.emit(result.position, result.collider)
		deactivate()
		return

	global_position = next
	var up := Vector3.UP if absf(_dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(global_position + _dir, up)

	_life -= delta
	if _life <= 0.0:  # fizzle in the air — the "it missed" beat
		exploded.emit(global_position, null)
		deactivate()


## Opportunist homing: anything crossing the nose cone that's a clearly
## better target (or the only one, if we lost/never had one) gets picked up
## mid-flight. The bias hysteresis stops flip-flopping between two marks.
func _scan_nose_cone() -> void:
	var have_current := is_instance_valid(_target) and _target.is_in_group("targets")
	var current_dist := global_position.distance_to(_target.global_position) \
			if have_current else INF
	var cone_cos := cos(deg_to_rad(Tuning.missile_retarget_cone_deg))
	var best: Node3D = null
	var best_dist := INF
	for t in get_tree().get_nodes_in_group("targets"):
		var t3 := t as Node3D
		if t3 == null or t3 == _target or t3 == _shooter:
			continue
		if t3.get("owner_body") == _shooter:
			continue  # never re-home onto the shooter's own drones (4.2)
		if t3.has_method("is_cloaked") and t3.is_cloaked():
			continue  # cloaked saucers can't be acquired (4.4)
		var to_t := t3.global_position - global_position
		var dist := to_t.length()
		if dist > Tuning.missile_retarget_range or dist < 0.01:
			continue
		if to_t.dot(_dir) / dist < cone_cos:  # outside the nose cone
			continue
		if dist < best_dist and _clear_los(t3):  # never acquire through cover (§6)
			best = t3
			best_dist = dist
	if best == null:
		return
	# switch when meaningfully closer than the current mark — or targetless
	if not have_current or best_dist < current_dist * Tuning.missile_retarget_bias:
		_target = best


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			global_position, target.global_position, 0xFFFFFFFF, _excludes)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target
