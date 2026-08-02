extends Node3D
## THE RAM IMPACT (2026-08-01 user ask: "add ram damage and animations").
##
## Ramming was the quietest thing in the game. It shoved, it chipped 5 damage,
## both hulls rocked — and that was the entire event: no bang, no debris, nothing
## at the point of contact. Two saucers weighing into each other at full speed
## looked like two saucers passing close, which is why nobody rammed on purpose.
##
## This is the missing half. One node, built lazily by whichever body lands the
## first ram of its life and reused for every ram after that:
##   · a SPARK BURST at the actual contact point (`col.get_position()`, not the
##     hull centre — the sparks come off the corner that hit);
##   · a SHOCK RING, one flat additive disc punched out along the impact normal
##     and faded over shock_s. It is what sells the direction of the blow, which
##     a symmetric spray of chips cannot.
## Both are in the RAMMER'S identity colour, because everything a saucer emits is
## (CLAUDE.md's one-colour rule) — a hit landing on you in someone else's colour
## says who just put it there, which is the same information the tracers carry.
##
## Deliberately NOT here: hit-stop (JUICE §4.3 reserves it for a kill you
## finished and your own death) and a full-screen anything (PERFORMANCE.md). The
## camera kick and the hull splatch already exist and both fire off the damage —
## this only adds what happens in the WORLD at the point of contact.
##
## Cost: one CPUParticles3D + one unshaded quad per saucer, both `top_level` so
## they stay where the hit was while the hulls carry on, and neither is created
## until that saucer actually rams something.

const RING_S := 0.22          # the shock ring's whole life, seconds
const CHIPS := 22

var _burst: CPUParticles3D
var _chip_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _ring_t := 0.0


func _ready() -> void:
	_chip_mat = StandardMaterial3D.new()
	_chip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_chip_mat.albedo_color = Color(1, 1, 1)
	var chip := BoxMesh.new()
	chip.size = Vector3(0.14, 0.14, 0.14)
	chip.material = _chip_mat

	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = CHIPS
	_burst.lifetime = 0.4
	_burst.spread = 180.0
	_burst.initial_velocity_min = 6.0
	_burst.initial_velocity_max = 18.0
	_burst.gravity = Vector3(0.0, -8.0, 0.0)   # chips fall — they are torn metal, not light
	_burst.scale_amount_min = 0.5
	_burst.scale_amount_max = 1.3
	_burst.mesh = chip
	_burst.top_level = true
	add_child(_burst)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # readable from either side
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = quad
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	set_process(false)


## Fire one impact. `at` is the contact point, `normal` faces back toward the
## rammer (the same one move_and_slide hands the ram code), `power` is 0..1 —
## how hard the hit was, which scales the spray and the ring the same way the
## damage curve scales the damage.
func flash(at: Vector3, normal: Vector3, color: Color, power: float) -> void:
	var hot: Color = color.lerp(Color(1, 1, 1), 0.45)
	_chip_mat.albedo_color = hot
	_ring_mat.albedo_color = Color(hot.r, hot.g, hot.b, 0.0)   # alpha rides _process
	_burst.amount = maxi(int(CHIPS * (0.45 + 0.55 * power)), 6)
	_burst.initial_velocity_max = 10.0 + 16.0 * power
	_burst.global_position = at
	_burst.restart()

	_ring.global_position = at + normal * 0.15   # off the hull so it does not z-fight
	var up := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	_ring.look_at(at + normal * 1.15, up)        # the disc faces the way the blow came from
	_ring.scale = Vector3.ONE * (1.2 + 2.6 * power)
	_ring.visible = true
	_ring_t = RING_S
	set_process(true)


## The ring grows and fades out; nothing ticks once it is gone.
func _process(delta: float) -> void:
	_ring_t = maxf(_ring_t - delta, 0.0)
	if _ring_t <= 0.0:
		_ring.visible = false
		set_process(false)
		return
	var k: float = 1.0 - _ring_t / RING_S        # 0 at the hit, 1 at the end
	_ring.scale += Vector3.ONE * (10.0 * delta)
	_ring_mat.albedo_color.a = 0.7 * (1.0 - k) * (1.0 - k)
