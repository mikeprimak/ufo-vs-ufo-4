extends Node
## Radial blast (4.2 — WEAPONS_SPEC §2.4): the panic button. Instant, no aim —
## every saucer inside radial_radius takes a missile-class hit and is shoved
## outward; the skill is entirely in WHEN. One script serves player and rival:
## on a saucer in the "player" group RB fires it (input buffered in _process),
## the rival brain calls try_fire() instead. LOS-gated per target (§1 hard
## constraint — a wall between you blocks the wave). A shielded saucer absorbs
## the DAMAGE (missile-class, so the bubble pops) but the shove still lands —
## the shockwave is mass, not a projectile. Silent until the audio phase.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const RING_TIME := 0.5        # s the leading wave lives
## Starting opacity. Kept LOW on purpose (screenshot-tuned): a 16u-radius wave
## covered most of the screen from a 9u chase camera, and additive blending
## stacks where the two waves and the debris overlap — at 0.95 the blast
## whited out the entire fight, which is the one moment you most need to see.
## Dropped again at the round-4 radius bump (16 → 24u): the same alpha over a
## 50%-wider wave is 50% more screen, and the constraint was screen coverage.
const RING_ALPHA := 0.30
const INNER_TIME := 0.66      # s the trailing wave lives — slower, gives the blast depth
const INNER_FRAC := 0.68      # trailing wave's share of the leading wave's reach
const TUBE := 0.19            # torus tube radius at unit scale (outer 1.0 - inner 0.62, halved)

var _queued := false
var _cooldown := 0.0
var _ring_t := 0.0
var _inner_t := 0.0
var _tinted := false

var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _inner: MeshInstance3D
var _inner_mat: StandardMaterial3D
var _burst: CPUParticles3D
var _burst_mat: StandardMaterial3D

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")


func _ready() -> void:
	# code-built blast FX (pool style, PERFORMANCE.md — unshaded meshes +
	# ADDITIVE blend for the hot flash look, zero lights).
	#
	# 2026-07-27 USER RETUNE — the blast is now PURELY HORIZONTAL. The shock
	# SPHERE is deleted (it was the vertical half, and it read as a mushroom
	# cloud on a weapon that only ever hits things beside you) and the debris is
	# flattened into the ground plane. What replaces it is thickness: TWO fat
	# torus waves, a fast leading edge and a slower trailing one, each with a
	# real vertical bite (radial_ring_thickness), so the wave has depth without
	# ever climbing. The shape now matches the hitbox — the damage was always a
	# flat disc (out.y is zeroed below), the FX just didn't say so.
	_ring_mat = _wave_material()
	_ring = _make_wave(_ring_mat)
	_inner_mat = _wave_material()
	_inner = _make_wave(_inner_mat)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.42, 0.42, 0.42)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(1.0, 0.7, 0.25)
	_burst_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst_mesh.material = _burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 44
	_burst.lifetime = 0.5
	_burst.direction = Vector3(1.0, 0.0, 0.0)
	_burst.spread = 180.0
	_burst.flatness = 1.0     # THE no-vertical rule: debris is pinned to the X/Z plane
	_burst.initial_velocity_min = 20.0
	_burst.initial_velocity_max = 46.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)


func _wave_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.6, 0.2, 0.0)
	return m


## One wave: a FAT torus (a wide tube, not a hoop) laid flat. Scaling x/z grows
## the ring AND its radial thickness together; scaling y alone sets how deep the
## slab bites vertically — which is exactly the "thicker, wider, deeper" ask.
func _make_wave(mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.62
	mesh.outer_radius = 1.0
	mesh.rings = 24            # low-poly on purpose — it lives for half a second
	mesh.ring_segments = 8
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	if _ring_t > 0.0:
		_ring_t = maxf(_ring_t - delta, 0.0)
		_grow(_ring, _ring_mat, _ring_t, RING_TIME, 1.0, RING_ALPHA)
	if _inner_t > 0.0:
		_inner_t = maxf(_inner_t - delta, 0.0)
		_grow(_inner, _inner_mat, _inner_t, INNER_TIME, INNER_FRAC, RING_ALPHA * 0.55)
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun"):
		_queued = true


## Ease-out: the wave leaps to most of its reach instantly, then coasts — the
## snap is the punch. Vertical scale is FIXED (never grows), so the slab spreads
## outward and never upward.
func _grow(mesh: MeshInstance3D, mat: StandardMaterial3D, t: float, span: float,
		frac: float, alpha: float) -> void:
	var x := 1.0 - t / span
	var grown := 1.0 - (1.0 - x) * (1.0 - x)
	var reach: float = Tuning.radial_radius * Tuning.radial_ring_reach * frac
	# subtract the tube's own radial half-width so the ring's OUTER edge lands on
	# the reach, instead of its centreline overshooting past it
	var r := maxf(reach * grown / (1.0 + TUBE), 0.5)
	mesh.scale = Vector3(r, Tuning.radial_ring_thickness, r)
	mat.albedo_color.a = alpha * (t / span)
	mesh.visible = t > 0.0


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
			and _cooldown == 0.0 \
			and not (body.has_method("is_stunned") and body.is_stunned())


func _fire() -> void:
	_slots.consume_offensive()
	if not _tinted:
		# H6 (HARVEST_SPEC §10): the wave is BLAST YELLOW for every firer —
		# yellow ring going off next to you = area damage, get out of the disc
		_tinted = true
		var c := ArtPipeline.weapon_color("radial")
		_ring_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
		_inner_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
		var debris := c.lerp(Color(1, 1, 1), 0.4)
		_burst_mat.albedo_color = Color(debris.r, debris.g, debris.b, 0.8)
	_cooldown = Tuning.radial_cooldown
	_ring.global_position = body.global_position
	_ring_t = RING_TIME
	_inner.global_position = body.global_position
	_inner_t = INNER_TIME
	_burst.global_position = body.global_position
	_burst.restart()
	Sfx.play("blast", body.global_position)
	# a blast that MISSED you still went off next to you — damage_dealt can't
	# report that, which is why this is one of the three explicit shake calls
	Juice.boom(body.global_position, Tuning.shake_boom_trauma)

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
			e.take_hit(Tuning.radial_damage * _falloff(d), body, "radial")  # kill credit (3.4)
		if e.has_method("apply_shove"):
			e.apply_shove(out * Tuning.radial_knockback)


## Distance falloff (2026-07-31 round 4 user ruling: "does it do less damage the
## further out the impact is? it should"). Full radial_damage at the hull,
## falling linearly to radial_falloff_min at the rim — so the panic button is
## worth aiming with your BODY: shoving into someone before you pop it is now a
## real decision. The SHOVE is deliberately NOT scaled: the knockback is the
## escape half of the weapon, and an escape that weakens with distance would
## make the rim shove useless exactly when you need the space.
func _falloff(d: float) -> float:
	var x: float = clampf(d / maxf(Tuning.radial_radius, 0.001), 0.0, 1.0)
	return lerpf(1.0, Tuning.radial_falloff_min, x)


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			body.global_position, target.global_position, 0xFFFFFFFF,
			[body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target
