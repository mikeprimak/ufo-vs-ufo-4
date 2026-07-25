extends Node3D
## One pooled machine-gun tracer (LIFTED verbatim). Moves along its line and
## segment-raycasts each physics step so fast shots can't tunnel through thin
## targets. Owned/recycled by machine_gun.gd — never freed at runtime.

signal hit(position: Vector3, collider: Object)

var _dir := Vector3.FORWARD
var _traveled := 0.0
var _excludes: Array[RID] = []
var _shooter: CollisionObject3D = null  # a shield's revenge shot aims back here


func activate(from: Vector3, dir: Vector3, shooter: CollisionObject3D) -> void:
	global_position = from
	_dir = dir
	_traveled = 0.0
	# the shooter's own DRONES (4.2) hunt the shooter's target — exclude them
	# from the flight ray too, or the swarm soaks its owner's stream mid-duel
	_excludes = [shooter.get_rid()]
	var swarm := shooter.get_node_or_null("DroneSwarm")
	if swarm:
		_excludes.append_array(swarm.drone_rids())
	_shooter = shooter
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(from + dir, up)
	visible = true
	set_physics_process(true)


func deactivate() -> void:
	visible = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var step := _dir * Tuning.gun_projectile_speed * delta
	var next := global_position + step
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 0xFFFFFFFF, _excludes)
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		if _try_deflect(result):
			return
		hit.emit(result.position, result.collider)
		deactivate()
		return
	# generous hitboxes (AIMING_SPEC §4c): the PLAYER's stream also captures
	# near-misses passing within a small pad of a target — enemies keep honest
	# ballistics (they have deliberate aim error instead of help)
	if is_instance_valid(_shooter) and _shooter.is_in_group("player"):
		var graze := _capture_near_miss(next)
		if not graze.is_empty():
			if _try_deflect(graze):  # a shielded target still deflects grazes
				return
			hit.emit(graze.position, graze.collider)
			deactivate()
			return
	global_position = next
	_traveled += step.length()
	if _traveled >= Tuning.aim_line_length:  # gun range = aim-line reach
		deactivate()


## Nearest target whose center passes within hit_capture_radius of this step's
## flight segment — the code-level "inflated hitbox" (no physics-shape changes,
## so rams and wall clearances stay exact). Same {position, collider} shape as
## a ray result, so the deflect path treats a graze like any other contact.
func _capture_near_miss(next: Vector3) -> Dictionary:
	var best := {}
	var best_d := Tuning.hit_capture_radius
	for t in get_tree().get_nodes_in_group("targets"):
		var t3 := t as Node3D
		if t3 == null or t3 == _shooter or t3.is_in_group("player"):
			continue
		if t3.get("owner_body") == _shooter:
			continue  # own drones (4.2) fly the same airspace — no self-capture
		var p := Geometry3D.get_closest_point_to_segment(
				t3.global_position, global_position, next)
		var d := p.distance_to(t3.global_position)
		if d < best_d:
			best = {"position": p, "collider": t3}
			best_d = d
	return best


## Shield ricochet (wired for real in 2.1): ask the collider before
## connecting. On a deflect the bullet keeps flying — fresh range, now
## excluding the DEFLECTOR (so the revenge roll can legally hit the shooter).
func _try_deflect(result: Dictionary) -> bool:
	var col: Object = result.collider
	if col == null or not col.has_method("bullet_deflect"):
		return false
	var shooter_pos: Vector3 = _shooter.global_position \
			if is_instance_valid(_shooter) else global_position - _dir * 50.0
	var new_dir: Vector3 = col.bullet_deflect(result.position, shooter_pos)
	if new_dir == Vector3.ZERO:
		return false
	_dir = new_dir
	_traveled = 0.0
	_excludes = [(col as CollisionObject3D).get_rid()]
	global_position = result.position + new_dir * 0.1
	var up := Vector3.UP if absf(new_dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(global_position + new_dir, up)
	return true
