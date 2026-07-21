extends Node3D
## One pooled machine-gun tracer (LIFTED verbatim). Moves along its line and
## segment-raycasts each physics step so fast shots can't tunnel through thin
## targets. Owned/recycled by machine_gun.gd — never freed at runtime.

signal hit(position: Vector3, collider: Object)

var _dir := Vector3.FORWARD
var _traveled := 0.0
var _exclude: RID
var _shooter: CollisionObject3D = null  # a shield's revenge shot aims back here


func activate(from: Vector3, dir: Vector3, shooter: CollisionObject3D) -> void:
	global_position = from
	_dir = dir
	_traveled = 0.0
	_exclude = shooter.get_rid()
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
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 0xFFFFFFFF, [_exclude])
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		if _try_deflect(result):
			return
		hit.emit(result.position, result.collider)
		deactivate()
		return
	global_position = next
	_traveled += step.length()
	if _traveled >= Tuning.aim_line_length:  # gun range = aim-line reach
		deactivate()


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
	_exclude = (col as CollisionObject3D).get_rid()
	global_position = result.position + new_dir * 0.1
	var up := Vector3.UP if absf(new_dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(global_position + new_dir, up)
	return true
