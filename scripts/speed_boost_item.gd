extends Node
## Speed boost — defensive slot item (4.4, WEAPONS_SPEC §3.2).
##
## 2026-07-27 USER REWORK: this is no longer a Mario Kart MUSHROOM (a short
## shove of raw speed you point in one direction and ride out). It is Mario
## Kart STAR mode — a long window where the whole saucer is simply BETTER:
##   speed  ×boost_speed_mult   (lower peak than the old mushroom...)
##   accel  ×boost_accel_mult   (...but you reach and change it far faster)
##   turn   ×boost_turn_mult    (turn IS aim, §3 — so you out-aim too)
##   contact deals boost_ram_damage instead of the ram chip
## for item_boost_s (8s, was 3). The point of the change: the mushroom was a
## disengage button you pressed once and forgot; star mode is a window you get
## to PLAY inside — chase, duel, ram, and abduct better for eight seconds.
## The body's movement code reads is_boosting() / handling_mult(); the chase
## camera reads cam_sell(). Silent, like everything, until the audio phase.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const AURA_HZ := 3.5

var _t := 0.0
var _size := 1.0                       # the owner's profile scale — a Mothership's halo is bigger
var _aura: MeshInstance3D = null
var _aura_mat: StandardMaterial3D = null

@onready var body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	_t = maxf(_t - delta, 0.0)
	if body.is_wrecked():
		_t = 0.0


func _process(delta: float) -> void:
	# the star tell: a pulsing additive shell in the owner's identity colour, so
	# a boosted saucer is legible as "powered up" to everyone in the fight —
	# eight seconds is long enough that it has to be readable, not just felt.
	if _aura == null:
		return
	if _t <= 0.0:
		_aura.visible = false
		return
	_aura.visible = true
	var pulse := 0.5 + 0.5 * sin(TAU * AURA_HZ * _t)
	_aura_mat.albedo_color.a = 0.22 + 0.26 * pulse
	_aura.scale = Vector3(_size * (1.0 + 0.10 * pulse), _size,
			_size * (1.0 + 0.10 * pulse))
	_aura.rotate_y(delta * 2.2)


## Deploy (from the defensive slot). Re-deploying mid-boost just restarts it.
func activate() -> void:
	_t = Tuning.item_boost_s
	if _aura == null:
		_build_aura()
	# the glass whirr (reserved for special states), pitched UP — surging
	Sfx.play("special", (get_parent() as Node3D).global_position, 1.15)


func is_boosting() -> bool:
	return _t > 0.0


## Handling multiplier for accel and turn — 1.0 when idle, so callers can
## multiply unconditionally. Speed uses boost_speed_mult directly (it's a
## different, gentler number: star mode is more about control than top end).
func accel_mult() -> float:
	return Tuning.boost_accel_mult if _t > 0.0 else 1.0


func turn_mult() -> float:
	return Tuning.boost_turn_mult if _t > 0.0 else 1.0


## Camera contract (chase_camera's boost sell — donor dials, kept pre-wired
## since the 3.3 gauge cull exactly for this item).
func cam_sell() -> float:
	return 1.0 if _t > 0.0 else 0.0


func _build_aura() -> void:
	var visual: Node3D = body.get_node_or_null("Visual")
	if visual == null:
		return
	_size = visual.scale.x
	_aura_mat = StandardMaterial3D.new()
	_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aura_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_aura_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c := ArtPipeline.body_color(body)
	_aura_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
	# a flat HALO RING around the rim, not an enveloping bubble: the first pass
	# was a sphere and it swallowed the saucer whole on screen — you could not
	# see your own ship, which is a bad trade for an eight-second buff
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.55
	mesh.outer_radius = 2.2
	mesh.rings = 20
	mesh.ring_segments = 6
	mesh.material = _aura_mat
	_aura = MeshInstance3D.new()
	_aura.mesh = mesh
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura.visible = false
	# parented to the BODY, not the Visual: the wipeout tumble spins the Visual,
	# and a cloak swaps material_override across everything under it
	body.add_child(_aura)
