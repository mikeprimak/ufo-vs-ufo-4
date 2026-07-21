extends Node
## Energy shield (LIFTED per LIFT_MAP §2): hold shield to bounce machine-gun
## fire — bullets do no damage and ricochet in random directions, with a
## shield_reflect_chance of snapping back in a narrow cone at the shooter.
## Missiles (and tank shells — same weight class, 2.1 call) are blocked too:
## they detonate on the bubble — the block is felt, not silent. Drains the
## SAME heat reserve as boost (heat_boost owns the gauge, §5c); maxing it
## overheats exactly like boost — the shared-edge tradeoff IS the design.
## Silent for now (the donor's energy ping returns at 4.2).
## Input buffered in _process (intent); _physics_process consumes.

const BUBBLE_ALPHA := 0.20      # resting shell opacity
const FLASH_ALPHA_ADD := 0.35   # extra opacity at full deflect-flash
const FLASH_DECAY := 5.0        # /s flash fade

var active := false

var _intent := false
var _flash := 0.0
var _bubble: MeshInstance3D
var _mat: StandardMaterial3D

@onready var player: CharacterBody3D = get_parent()
@onready var boost: Node = get_parent().get_node("HeatBoost")


func _ready() -> void:
	# code-built bubble (matches the FX-pool style): unlit transparent sphere
	# on the Visual child, so it bobs with the saucer and hides on wreck
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.4, 0.9, 1.0, BUBBLE_ALPHA)
	var mesh := SphereMesh.new()
	mesh.radius = Tuning.shield_radius
	mesh.height = Tuning.shield_radius * 2.0
	mesh.material = _mat
	_bubble = MeshInstance3D.new()
	_bubble.mesh = mesh
	_bubble.visible = false
	player.get_node("Visual").add_child.call_deferred(_bubble)


func _process(delta: float) -> void:
	_intent = Input.is_action_pressed("shield")
	_flash = maxf(_flash - FLASH_DECAY * delta, 0.0)
	_mat.albedo_color.a = BUBBLE_ALPHA + FLASH_ALPHA_ADD * _flash


func _physics_process(delta: float) -> void:
	active = _intent and boost.overheat_left <= 0.0 and not player.is_wrecked()
	if active:
		boost.add_heat(Tuning.shield_heat_per_s * delta)
		if boost.overheat_left > 0.0:  # drained the reserve dry this tick
			active = false
	_bubble.visible = active


## Called (via player bullet_deflect) when a tracer hits us while shielded.
## Returns the ricochet direction, or ZERO when the shield is down.
func deflect_dir(hit_pos: Vector3, shooter_pos: Vector3) -> Vector3:
	if not active:
		return Vector3.ZERO
	_flash = 1.0

	# the revenge roll: straight back at the shooter, smeared in a narrow cone
	var to_shooter := shooter_pos - hit_pos
	if randf() < Tuning.shield_reflect_chance and to_shooter.length() > 0.5:
		return _smear(to_shooter.normalized(), Tuning.shield_reflect_cone_deg)

	# otherwise: any random direction that flies AWAY from the bubble
	var out := hit_pos - player.global_position
	out = out.normalized() if out.length() > 0.01 else Vector3.UP
	var rnd := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	rnd = rnd.normalized() if rnd.length() > 0.01 else out
	if rnd.dot(out) < 0.0:  # keep it in the outward hemisphere
		rnd = -rnd
	return rnd


## Called (via player missile_blocked) when a missile or tank shell lands on
## us. True while the shield is up: the boom plays but nothing gets through.
func absorb_missile() -> bool:
	if not active:
		return false
	_flash = 1.0
	return true


static func _smear(dir: Vector3, cone_deg: float) -> Vector3:
	var perp := dir.cross(Vector3.UP)
	if perp.length() < 0.01:
		perp = dir.cross(Vector3.RIGHT)
	perp = perp.normalized().rotated(dir, randf() * TAU)
	return dir.rotated(perp, randf() * deg_to_rad(cone_deg)).normalized()
