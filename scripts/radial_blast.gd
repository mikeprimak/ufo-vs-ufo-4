extends Node
## Radial blast (4.2 — WEAPONS_SPEC §2.4): the panic button. Instant, no aim —
## every saucer inside radial_radius takes a missile-class hit and is shoved
## outward; the skill is entirely in WHEN. One script serves player and rival:
## on a saucer in the "player" group RB fires it (input buffered in _process),
## the rival brain calls try_fire() instead. LOS-gated per target (§1 hard
## constraint — a wall between you blocks the wave). A shielded saucer absorbs
## the DAMAGE (missile-class, so the bubble pops) but the shove still lands —
## the shockwave is mass, not a projectile. Silent until the audio phase.

const RING_TIME := 0.5        # s the expanding ring lives
const RING_ALPHA := 0.9       # starting opacity (additive — reads as a flash)
const SHOCK_TIME := 0.3       # s the shock sphere lives — faster than the ring
const SHOCK_FRAC := 0.6       # sphere expands to this fraction of the ring's reach

var _queued := false
var _cooldown := 0.0
var _ring_t := 0.0
var _shock_t := 0.0

var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _shock: MeshInstance3D
var _shock_mat: StandardMaterial3D
var _burst: CPUParticles3D

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")


func _ready() -> void:
	# code-built blast FX (pool style, PERFORMANCE.md — unshaded meshes +
	# ADDITIVE blend for the hot flash look, zero lights): a fat expanding
	# torus ring, a shock SPHERE that races ahead of it and dies first, and a
	# one-shot debris burst. All top_level — the blast stays where it happened.
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(1.0, 0.6, 0.2, 0.0)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.7
	ring_mesh.outer_radius = 1.0
	ring_mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	_shock_mat = StandardMaterial3D.new()
	_shock_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shock_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shock_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shock_mat.albedo_color = Color(1.0, 0.85, 0.5, 0.0)
	var shock_mesh := SphereMesh.new()
	shock_mesh.radius = 1.0
	shock_mesh.height = 2.0
	shock_mesh.material = _shock_mat
	_shock = MeshInstance3D.new()
	_shock.mesh = shock_mesh
	_shock.top_level = true
	_shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shock.visible = false
	add_child(_shock)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.3, 0.3, 0.3)
	var burst_mat := StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.albedo_color = Color(1.0, 0.7, 0.25)
	burst_mesh.material = burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 36
	_burst.lifetime = 0.45
	_burst.spread = 180.0
	_burst.initial_velocity_min = 18.0
	_burst.initial_velocity_max = 40.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)


func _process(delta: float) -> void:
	if _ring_t > 0.0:
		_ring_t = maxf(_ring_t - delta, 0.0)
		# ease-out: the ring leaps to most of its reach instantly, then coasts —
		# the snap is the punch
		var x := 1.0 - _ring_t / RING_TIME
		var grown := 1.0 - (1.0 - x) * (1.0 - x)
		var r := maxf(Tuning.radial_radius * grown, 0.5)
		_ring.scale = Vector3(r, 1.0, r)
		_ring_mat.albedo_color.a = RING_ALPHA * (_ring_t / RING_TIME)
		_ring.visible = _ring_t > 0.0
	if _shock_t > 0.0:
		_shock_t = maxf(_shock_t - delta, 0.0)
		var x2 := 1.0 - _shock_t / SHOCK_TIME
		var grown2 := 1.0 - (1.0 - x2) * (1.0 - x2)
		var r2 := maxf(Tuning.radial_radius * SHOCK_FRAC * grown2, 0.5)
		_shock.scale = Vector3(r2, r2, r2)
		_shock_mat.albedo_color.a = 0.7 * (_shock_t / SHOCK_TIME)
		_shock.visible = _shock_t > 0.0
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun"):
		_queued = true


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	var want := _queued
	_queued = false
	if want and _can_fire():
		_fire()


## Brain interface (rival): fire if the slot allows it right now.
func try_fire() -> void:
	if _can_fire():
		_fire()


func _can_fire() -> bool:
	return _slots.offensive_is("radial") and not body.is_wrecked() \
			and _cooldown == 0.0


func _fire() -> void:
	_slots.consume_offensive()
	_cooldown = Tuning.radial_cooldown
	_ring.global_position = body.global_position
	_ring_t = RING_TIME
	_shock.global_position = body.global_position
	_shock_t = SHOCK_TIME
	_burst.global_position = body.global_position
	_burst.restart()

	var center := body.global_position
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == body or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		var out := e.global_position - center
		out.y = 0.0
		var d := out.length()
		if d > Tuning.radial_radius or not _clear_los(e):
			continue
		out = out / d if d > 0.01 else Vector3.FORWARD
		# shield rule: the bubble absorbs the missile-class DAMAGE (and pops),
		# but the shockwave's shove is mass, not a projectile — it still lands
		if not (e.has_method("missile_blocked") and e.missile_blocked()) \
				and e.has_method("take_hit"):
			e.take_hit(Tuning.radial_damage, body)  # kill credit (3.4)
		if e.has_method("apply_shove"):
			e.apply_shove(out * Tuning.radial_knockback)


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			body.global_position, target.global_position, 0xFFFFFFFF,
			[body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target
