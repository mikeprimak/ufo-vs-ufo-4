extends Node
## Victim-side hit feedback (2026-07-27 user call: "make it much more obvious
## when your shot connects with someone — this is a reward moment").
##
## When this saucer takes damage its hull FLASHES, in the ATTACKER'S identity
## colour. That last part is the whole design: in a five-way furball the flash
## doesn't just say "that one got hurt", it says "YOU hurt that one" to the one
## player whose colour it is, and "someone else is working on it" to everybody
## else. A killing blow flashes longer and blows out to white.
##
## Implementation is one unshaded ADDITIVE shell sized to the hull — a single
## extra draw call, and only while a flash is actually running (PERFORMANCE.md).
## It is deliberately NOT parented under Visual: the death wipeout spins that
## node, the cloak swaps material_override across everything under it, and both
## the decoy and the drones DUPLICATE it (they'd each inherit a flash shell).
## So it rides top_level and is moved to the body each frame it's visible.
##
## Wired through GameState.damage_dealt — the one signal every damage source in
## the game passes through (Health.take_hit) — so no weapon needs to know FX
## exist, including ones added later.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const BASE_RADIUS := 1.75   # hull radius the shell is drawn at profile size 1.0

var _t := 0.0
var _span := 0.0            # this flash's full duration (kills last longer)
var _shell: MeshInstance3D
var _mat: StandardMaterial3D

@onready var body: Node3D = get_parent()


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = Color(1, 1, 1, 0.0)
	var mesh := SphereMesh.new()
	mesh.radius = BASE_RADIUS
	mesh.height = BASE_RADIUS * 1.25   # flattened toward the saucer's proportions
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = _mat
	_shell = MeshInstance3D.new()
	_shell.mesh = mesh
	_shell.top_level = true
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.visible = false
	add_child(_shell)
	GameState.damage_dealt.connect(_on_damage)


func _on_damage(attacker: Node, victim: Node, _amount: float, lethal: bool) -> void:
	if victim != body:
		return
	var c := ArtPipeline.body_color(attacker) if attacker != null \
			else Color(1.0, 0.35, 0.3)      # terrain/anonymous damage: plain hot red
	if lethal:
		c = c.lerp(Color(1, 1, 1), 0.5)     # the kill blows out toward white
	_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
	_span = Tuning.hit_flash_kill_s if lethal else Tuning.hit_flash_s
	_t = _span


func _process(delta: float) -> void:
	if _t <= 0.0:
		return
	_t = maxf(_t - delta, 0.0)
	var k := _t / _span
	_shell.global_position = body.global_position
	# scale is per-profile: a Mothership's flash has to cover a Mothership
	var size := 1.0
	var visual: Node3D = body.get_node_or_null("Visual")
	if visual != null:
		size = visual.scale.x
	_shell.scale = Vector3.ONE * size * Tuning.hit_flash_scale * (1.0 + 0.35 * (1.0 - k))
	_mat.albedo_color.a = 0.9 * k
	_shell.visible = _t > 0.0
