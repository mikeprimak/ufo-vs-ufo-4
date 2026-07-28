extends Node
## Shield — the placeholder DEFENSIVE slot item (3.3; WEAPONS_SPEC §3.1).
## Deployed from the defensive slot on LB (the slot empties on activation —
## §3.1); no gauge, no drain, no hold. Once up it PERSISTS: bullets ricochet
## forever — shield_reflect_chance of snapping straight back at the shooter, so
## emptying a machine gun into a shielded saucer feeds it all back — and a
## missile-class hit (missile / sniper / blast / mine) is absorbed but POPS the bubble
## ("persistent until it takes damage"; bullets never got through, so they
## never count). Rams and swipes still land — the shield stops projectiles,
## not mass (ADDENDUM §5.4). Silent until the audio phase, like everything.

const BUBBLE_ALPHA := 0.20      # resting shell opacity
const FLASH_ALPHA_ADD := 0.35   # extra opacity at full deflect-flash
const FLASH_DECAY := 5.0        # /s flash fade

var active := false

var _flash := 0.0
var _bubble: MeshInstance3D
var _mat: StandardMaterial3D

@onready var player: CharacterBody3D = get_parent()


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
	_flash = maxf(_flash - FLASH_DECAY * delta, 0.0)
	_mat.albedo_color.a = BUBBLE_ALPHA + FLASH_ALPHA_ADD * _flash
	_bubble.visible = active and not player.is_wrecked()


## Deploy (from the defensive slot). Re-deploying while already up just
## refreshes — harmless.
func activate() -> void:
	active = true
	_flash = 1.0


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


## Called (via player missile_blocked) when a missile-class hit lands on
## us. True while the shield is up: the boom plays, nothing gets through — and
## the hit is what finally breaks the bubble.
func absorb_missile() -> bool:
	if not active:
		return false
	_flash = 1.0
	active = false
	return true


static func _smear(dir: Vector3, cone_deg: float) -> Vector3:
	var perp := dir.cross(Vector3.UP)
	if perp.length() < 0.01:
		perp = dir.cross(Vector3.RIGHT)
	perp = perp.normalized().rotated(dir, randf() * TAU)
	return dir.rotated(perp, randf() * deg_to_rad(cone_deg)).normalized()
