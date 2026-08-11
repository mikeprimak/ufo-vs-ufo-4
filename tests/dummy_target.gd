extends StaticBody3D
## Test-scene dummy that takes weapon hits: flashes white on damage, "wrecks"
## at zero (drops out of the "targets" group so missiles fly straight and the
## lock releases — the LIFT_MAP §5a contract), then pops back after a beat.
## The real wreck/regen model is step 1.6 — this is just enough scaffolding to
## prove shredding. Optional side-to-side patrol (travel > 0) for lead/track.

const FLASH_TIME := 0.08

@export var health := 30.0    # test scaffolding — real entities use Tuning.max_health (1.6)
@export var respawn_s := 2.0
@export var travel := 0.0     # >0 = patrol half-span, units
@export var period := 7.0     # seconds per full back-and-forth

var _flash_left := 0.0
var _down_left := 0.0
var _t := 0.0
var _base_mat: Material
var _flash_mat := StandardMaterial3D.new()

@onready var _origin: Vector3 = global_position
@onready var _mesh: MeshInstance3D = $Mesh
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _max_health := health


func _ready() -> void:
	add_to_group("targets")
	add_to_group("ufo_targets")   # the harness dummy stands in for a saucer
	_base_mat = _mesh.get_surface_override_material(0)
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1, 1, 1)


func take_hit(damage: float, _attacker: Node = null, _weapon := "") -> void:
	if _down_left > 0.0:
		return
	health -= damage
	_flash_left = FLASH_TIME
	_mesh.set_surface_override_material(0, _flash_mat)
	if health <= 0.0:
		_down_left = respawn_s
		remove_from_group("targets")  # missiles stop chasing a corpse (§5a)
		remove_from_group("ufo_targets")
		visible = false
		_shape.set_deferred("disabled", true)


func _physics_process(delta: float) -> void:
	if travel > 0.0 and _down_left <= 0.0:
		_t += delta
		global_position.x = _origin.x + travel * sin(TAU * _t / period)

	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_mesh.set_surface_override_material(0, _base_mat)

	if _down_left > 0.0:
		_down_left -= delta
		if _down_left <= 0.0:
			health = _max_health
			add_to_group("targets")
			add_to_group("ufo_targets")
			visible = true
			_shape.set_deferred("disabled", false)
