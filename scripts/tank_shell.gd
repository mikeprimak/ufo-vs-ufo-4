extends Node3D
## One pooled tank shell (1.9): a slow, visible ball you can SEE coming and
## dodge — the tank's whole threat model (GAME_SPEC §9: aimed shots you can
## dodge). Dumbfire: aimed at where the saucer WAS; movement is the counter.
## Segment-raycasts between frames like gun_tracer (§5e discipline). Owned and
## recycled by tank.gd — never freed at runtime. Mesh built in code.

signal hit(position: Vector3, collider: Object)

var _dir := Vector3.FORWARD
var _traveled := 0.0
var _exclude: RID


func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.35
	mesh.height = 0.7
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.5, 0.1)
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	deactivate()


func activate(from: Vector3, dir: Vector3, shooter: CollisionObject3D) -> void:
	global_position = from
	_dir = dir
	_traveled = 0.0
	_exclude = shooter.get_rid()
	visible = true
	set_physics_process(true)


func deactivate() -> void:
	visible = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var step := _dir * Tuning.tank_shell_speed * delta
	var next := global_position + step
	var query := PhysicsRayQueryParameters3D.create(
			global_position, next, 0xFFFFFFFF, [_exclude])
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		hit.emit(result.position, result.collider)
		deactivate()
		return
	global_position = next
	_traveled += step.length()
	if _traveled >= Tuning.tank_range * 1.5:  # sailed past everything — fizzle
		deactivate()
