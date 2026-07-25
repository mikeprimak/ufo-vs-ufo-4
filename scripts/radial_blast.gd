extends Node
## Radial blast (4.2 — WEAPONS_SPEC §2.4): the panic button. Instant, no aim —
## every saucer inside radial_radius takes a missile-class hit and is shoved
## outward; the skill is entirely in WHEN. One script serves player and rival:
## on a saucer in the "player" group RB fires it (input buffered in _process),
## the rival brain calls try_fire() instead. LOS-gated per target (§1 hard
## constraint — a wall between you blocks the wave). A shielded saucer absorbs
## the DAMAGE (missile-class, so the bubble pops) but the shove still lands —
## the shockwave is mass, not a projectile. Silent until the audio phase.

const RING_TIME := 0.4        # s the expanding ring visual lives
const RING_ALPHA := 0.55      # starting opacity, fades to zero over RING_TIME

var _queued := false
var _cooldown := 0.0
var _ring_t := 0.0

var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")


func _ready() -> void:
	# code-built expanding ring (FX-pool style): one unshaded transparent torus,
	# top_level so it stays at the blast point while the saucer flies on
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(1.0, 0.75, 0.3, 0.0)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.85
	mesh.outer_radius = 1.0
	mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


func _process(delta: float) -> void:
	if _ring_t > 0.0:
		_ring_t = maxf(_ring_t - delta, 0.0)
		var grown := 1.0 - _ring_t / RING_TIME
		var r := maxf(Tuning.radial_radius * grown, 0.5)
		_ring.scale = Vector3(r, 1.0, r)
		_ring_mat.albedo_color.a = RING_ALPHA * (_ring_t / RING_TIME)
		_ring.visible = _ring_t > 0.0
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
