extends Node
## Mothership Strike — offensive slot item (2026-07-31 user spec): call the
## fleet. A wide continuous beam drops FROM ORBIT onto the point you were
## aiming at, burns for strike_s, and slowly CREEPS along your aim line —
## everyone in the arena has to run from it, you included (no owner exemption:
## you called an orbital weapon into a knife fight, respect it).
##
## Fairness is the wind-up: for strike_windup_s the target ring glows on the
## ground BEFORE the beam lands — the same telegraph philosophy as the sniper's
## painted victim. The beam is vertical, so ground cover doesn't block it (this
## is area denial like the mine, not a sightline weapon — you beat it with your
## feet, not with walls). Damage is ticked (strike_tick_*): standing in it is
## death, crossing it is a scare.
##
## One script serves player and rival: RB fires it at the aim line's landing
## point; the brain calls try_fire(enemy). Code-built FX, no lights
## (PERFORMANCE.md): two nested unshaded cylinders (identity sheath + hot
## core), a base ring, one burst node.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const BEAM_TOP := 140.0        # u above the impact the column reaches — "from space" at any camera angle
const CORE_FRAC := 0.45        # hot white core radius as a fraction of the sheath
const RING_PULSE_HZ := 5.0

var _windup_t := 0.0           # > 0 = target ring painted, beam not yet down
var _burn_t := 0.0             # > 0 = the beam is live
var _at := Vector3.ZERO        # impact point (rides the terrain as it creeps)
var _creep_dir := Vector3.FORWARD
var _tick_cd := 0.0
var _tinted := false

var _sheath: MeshInstance3D
var _sheath_mat: StandardMaterial3D
var _core: MeshInstance3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _burst: CPUParticles3D
var _hum: AudioStreamPlayer3D = null
var _hum_anchor: Node3D

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")
@onready var _aim: Node = get_parent().get_node_or_null("AimSystem")

var _queued := false


func _ready() -> void:
	_sheath_mat = StandardMaterial3D.new()
	_sheath_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sheath_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sheath_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_sheath_mat.albedo_color = Color(1.0, 0.5, 0.3, 0.30)
	var sheath_mesh := CylinderMesh.new()
	sheath_mesh.top_radius = 1.0
	sheath_mesh.bottom_radius = 1.0
	sheath_mesh.height = 1.0
	sheath_mesh.radial_segments = 16
	sheath_mesh.rings = 1
	sheath_mesh.material = _sheath_mat
	_sheath = MeshInstance3D.new()
	_sheath.mesh = sheath_mesh
	_sheath.top_level = true
	_sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheath.visible = false
	add_child(_sheath)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.55)
	var core_mesh := CylinderMesh.new()
	core_mesh.top_radius = CORE_FRAC
	core_mesh.bottom_radius = CORE_FRAC
	core_mesh.height = 1.0
	core_mesh.radial_segments = 12
	core_mesh.rings = 1
	core_mesh.material = core_mat
	_core = MeshInstance3D.new()
	_core.mesh = core_mesh
	_core.top_level = true
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core.visible = false
	add_child(_core)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(1.0, 0.5, 0.3, 0.0)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.8
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	ring_mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.35, 0.35, 0.35)
	var burst_mat := StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.albedo_color = Color(1.0, 0.7, 0.3)
	burst_mesh.material = burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 40
	_burst.lifetime = 0.6
	_burst.spread = 180.0
	_burst.initial_velocity_min = 14.0
	_burst.initial_velocity_max = 34.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)

	_hum_anchor = Node3D.new()
	_hum_anchor.top_level = true
	add_child(_hum_anchor)


func _process(delta: float) -> void:
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun"):
		_queued = true
	# the wind-up ring throbs — unmistakably "get out of this circle"
	if _windup_t > 0.0:
		var throb := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.001 * TAU * RING_PULSE_HZ)
		_ring_mat.albedo_color.a = 0.55 * throb
	elif _burn_t > 0.0:
		_ring_mat.albedo_color.a = 0.45
		# the beam breathes a little; the last second thins out as it dies
		_sheath_mat.albedo_color.a = 0.30 * clampf(_burn_t / 0.8, 0.25, 1.0) \
				* (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.02))


func _physics_process(delta: float) -> void:
	var want := _queued
	_queued = false
	if want and _can_fire():
		_fire(_aim_point())

	if _windup_t > 0.0:
		_windup_t = maxf(_windup_t - delta, 0.0)
		if _windup_t <= 0.0:
			_ignite()
		return
	if _burn_t <= 0.0:
		return
	_burn_t = maxf(_burn_t - delta, 0.0)
	if _burn_t <= 0.0:
		_shutdown()
		return
	# the creep: crawl the impact point along the called-in line, riding terrain
	_at += _creep_dir * Tuning.strike_creep * delta
	_at.y = _ground_y(_at)
	_place_column()
	_tick_cd -= delta
	if _tick_cd <= 0.0:
		_tick_cd = Tuning.strike_tick_interval
		_burn_targets()


## Rival brain entry: call the strike down on this enemy.
func try_fire(target: Node3D) -> void:
	if _can_fire() and is_instance_valid(target):
		_fire(target.global_position)


func _can_fire() -> bool:
	return _slots.offensive_is("mothership") and not body.is_wrecked() \
			and _windup_t <= 0.0 and _burn_t <= 0.0 \
			and not (body.has_method("is_stunned") and body.is_stunned())


## Where the strike lands for the PLAYER: the aim line's landing point — the
## same truth the crosshair shows (assist mark first, then terrain).
func _aim_point() -> Vector3:
	if _aim != null:
		var m = _aim.highlighted_target   # untyped: freed-mid-frame guard
		if is_instance_valid(m):
			return m.global_position
	var fwd := -body.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var from := body.global_position + fwd * 2.0
	var to := body.global_position + fwd * Tuning.aim_line_length
	var query := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else to


func _fire(target_point: Vector3) -> void:
	_slots.consume_offensive()
	if not _tinted:
		_tinted = true
		var c := ArtPipeline.body_color(body)
		_sheath_mat.albedo_color = Color(c.r, c.g, c.b, 0.30)
		_ring_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
	_at = target_point
	_at.y = _ground_y(_at)
	var creep := target_point - body.global_position
	creep.y = 0.0
	_creep_dir = creep.normalized() if creep.length() > 0.5 else Vector3.FORWARD
	_windup_t = Tuning.strike_windup_s
	_ring.global_position = _at + Vector3.UP * 0.4
	_ring.scale = Vector3(Tuning.strike_radius, 2.0, Tuning.strike_radius)
	_ring.visible = true
	Sfx.play("special", _at, 0.6)   # the fleet acknowledges — low, ominous


func _ignite() -> void:
	_burn_t = Tuning.strike_s
	_tick_cd = 0.0
	_place_column()
	_sheath.visible = true
	_core.visible = true
	_burst.global_position = _at
	_burst.restart()
	Sfx.play("blast", _at, 0.8, 1.0)
	_hum_anchor.global_position = _at
	if _hum == null:
		_hum = Sfx.attach_loop(_hum_anchor, "beam_loop")
	_hum.pitch_scale = 0.6      # the abduction hum an octave down — a much bigger beam
	_hum.play()


func _shutdown() -> void:
	_sheath.visible = false
	_core.visible = false
	_ring.visible = false
	if _hum != null:
		_hum.stop()


func _place_column() -> void:
	var centre := _at + Vector3.UP * (BEAM_TOP * 0.5)
	_sheath.global_position = centre
	_sheath.scale = Vector3(Tuning.strike_radius, BEAM_TOP, Tuning.strike_radius)
	_core.global_position = centre
	_core.scale = Vector3(Tuning.strike_radius, BEAM_TOP, Tuning.strike_radius)
	_ring.global_position = _at + Vector3.UP * 0.4
	_hum_anchor.global_position = _at


func _burn_targets() -> void:
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or not is_instance_valid(e):
			continue  # NO owner exemption — you run from your own strike too
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		var flat := e.global_position - _at
		flat.y = 0.0
		if flat.length() > Tuning.strike_radius:
			continue
		if e.has_method("take_hit"):
			e.take_hit(Tuning.strike_tick_damage, body)  # kill credit → the caller


func _ground_y(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(
			Vector3(at.x, at.y + 80.0, at.z), Vector3(at.x, at.y - 120.0, at.z),
			0xFFFFFFFF, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else at.y
