extends Node
## Chaff — defensive slot item (4.4, WEAPONS_SPEC §3.5): for chaff_s, homing
## missiles within chaff_radius of the user LOSE their lock and cannot
## re-acquire it — a narrow, deliberate counter to the game's signature
## weapon (missile.gd asks chaff_protects() each retarget tick). Visual: a
## glittering shed of foil around the saucer while it runs — the victim's
## missiles going dumb is the readable payoff.

var _t := 0.0

var _glitter: CPUParticles3D

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.1, 0.1, 0.1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.9, 1.0)
	mesh.material = mat
	_glitter = CPUParticles3D.new()
	_glitter.emitting = false
	_glitter.amount = 24
	_glitter.lifetime = 0.8
	_glitter.spread = 180.0
	_glitter.initial_velocity_min = 3.0
	_glitter.initial_velocity_max = 7.0
	_glitter.gravity = Vector3(0, -4.0, 0)
	_glitter.mesh = mesh
	add_child(_glitter)


## Deploy (from the defensive slot). Re-deploying restarts the clock.
func activate() -> void:
	_t = Tuning.chaff_s
	_glitter.emitting = true


## Missile contract: is this saucer currently unlockable from `from`?
func chaff_protects(from: Vector3) -> bool:
	return _t > 0.0 \
			and from.distance_to(body.global_position) <= Tuning.chaff_radius


func _physics_process(delta: float) -> void:
	_t = maxf(_t - delta, 0.0)
	if body.is_wrecked():
		_t = 0.0
	if _t <= 0.0 and _glitter.emitting:
		_glitter.emitting = false
