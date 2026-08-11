extends CharacterBody3D
## Rammable hover dummy (step 1.7 test scaffolding) — the rival's PHYSICAL
## skeleton before its brain arrives at 1.8: hovers at beam height, reuses the
## Health component (wreck/regen + "targets" contract for free), takes shoves,
## and while its shove window is live a wall contact = rammed-into-a-wall
## damage (GAME_SPEC §8 — shoving rivals into walls is the ram kill). Flashes
## white on damage like the static dummies.

const RAY_UP := 60.0
const RAY_DOWN := 120.0
const FLASH_TIME := 0.08

var _knockback := Vector3.ZERO  # same decaying shove channel as the player (§3d)
var _ram_window := 0.0          # s left in which a wall contact counts as a slam
var _flash_left := 0.0
var _base_mat: Material
var _flash_mat := StandardMaterial3D.new()

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _health: Node = $Health


func _ready() -> void:
	_health.died.connect(_on_died)
	_health.regenerated.connect(_on_regenerated)
	_base_mat = _mesh.get_surface_override_material(0)
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1, 1, 1)


## Body-level damage entry (§5b pattern) — weapons and rams talk to the body.
func take_hit(damage: float, attacker: Node = null, weapon := "") -> void:
	if _health.wrecked:
		return
	_flash_left = FLASH_TIME
	_mesh.set_surface_override_material(0, _flash_mat)
	_health.take_hit(damage, attacker, weapon)


## Any real shove opens the slam window — being bounced into a wall is the
## kill, whoever supplied the bounce (ram or missile stagger, GAME_SPEC §8).
func apply_shove(impulse: Vector3) -> void:
	_knockback += impulse
	_ram_window = Tuning.ram_kill_window


func _physics_process(delta: float) -> void:
	if _health.wrecked:
		velocity = Vector3.ZERO
		return
	_ram_window = maxf(_ram_window - delta, 0.0)
	_knockback *= exp(-Tuning.knockback_decay * delta)

	# hold hover height like the player — no drive of its own until 1.8
	var ground_y := _probe_ground_y()
	var lift := 0.0
	if not is_nan(ground_y):
		lift = (ground_y + Tuning.hover_height - global_position.y) \
				* Tuning.terrain_follow_lerp
	velocity = Vector3(_knockback.x, lift, _knockback.z)
	move_and_slide()

	# the slam: wall-ish contact (not the ground) while the shove window is live
	if _ram_window > 0.0:
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			var other := col.get_collider()
			if absf(col.get_normal().y) < 0.5 \
					and not (other and other.has_method("apply_shove")):
				_ram_window = 0.0
				take_hit(Tuning.ram_wall_damage)
				break

	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_mesh.set_surface_override_material(0, _base_mat)


func _on_died() -> void:
	_knockback = Vector3.ZERO
	_ram_window = 0.0
	visible = false
	_shape.set_deferred("disabled", true)


func _on_regenerated() -> void:
	visible = true
	_shape.set_deferred("disabled", false)
	_mesh.set_surface_override_material(0, _base_mat)


func _probe_ground_y() -> float:
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN
