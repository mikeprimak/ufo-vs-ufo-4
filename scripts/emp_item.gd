extends Node
## EMP — defensive slot item (2026-07-31 user spec): the radial blast's shape
## with a DISABLE payload instead of damage. One pulse, no aim, instant:
##   · every OTHER saucer inside emp_radius is SHUT DOWN for emp_stun_s — it
##     floats in place, dead stick, dead trigger, dead beam (apply_emp on the
##     body; the bodies own what "shut down" means);
##   · every drone inside the radius — ANYONE'S, your own included: a pulse
##     doesn't check registrations — falls out of the sky and dies on the
##     ground (drone.emp_fall);
##   · zero damage. The kill it sets up still has to be earned with a weapon.
## LOS-gated per target like the radial blast (§1 hard constraint). A shield
## does NOT stop it — the bubble stops projectiles, and this washes through.
##
## THE LOOK IS ELECTRICITY, NOT EXPLOSION (2026-07-31 user note: "make the EMP
## pulse more visually distinct from the area blast"). The radial blast is two
## fat smooth torus waves + flat debris — so the EMP is everything that isn't:
##   · a THIN expanding ring that STROBES (hard on/off flicker, ~17 Hz) instead
##     of fading smoothly — flicker is the universal "electrical" tell;
##   · LIGHTNING SPOKES — a dozen thin jagged rays out of the hull, re-rolled
##     every frame so they crackle, reaching only as far as the ring has got;
##   · no debris, no fireball. Nothing burns; everything shorts.
## Still identity-coloured (washed toward white — a spark is mostly white-hot),
## still unshaded meshes only, no lights (PERFORMANCE.md).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const FX_TIME := 0.45
const STROBE_S := 0.055        # full on/off period of the flicker
const SPOKES := 12
const RING_ALPHA := 0.65
const SPOKE_ALPHA := 0.8

var _fx_t := 0.0
var _tinted := false

var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _spokes: Array[MeshInstance3D] = []
var _spoke_mat: StandardMaterial3D
var _centre := Vector3.ZERO

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(0.7, 0.85, 1.0, 0.0)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.9     # THIN — the radial's waves are fat; this is a wire
	mesh.outer_radius = 1.0
	mesh.rings = 32
	mesh.ring_segments = 4
	mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	_spoke_mat = StandardMaterial3D.new()
	_spoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spoke_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spoke_mat.albedo_color = Color(0.9, 0.95, 1.0, 0.0)
	for i in SPOKES:
		var s_mesh := BoxMesh.new()
		s_mesh.size = Vector3(0.07, 0.07, 1.0)
		s_mesh.material = _spoke_mat
		var s := MeshInstance3D.new()
		s.mesh = s_mesh
		s.top_level = true
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		add_child(s)
		_spokes.append(s)


## Deploy (from the defensive slot): the pulse is instant — the whole skill,
## like the radial blast, is WHEN.
func activate() -> void:
	if not _tinted:
		_tinted = true
		# H6 (HARVEST_SPEC §10.1): the pulse is EMP CYAN for every deployer —
		# cyan, never shield blue, so the two electric-looking defensives can't
		# be mistaken for each other
		var c := ArtPipeline.weapon_color("emp")
		# washed toward white: a spark is mostly white-hot
		var hot := c.lerp(Color(1, 1, 1), 0.45)
		_ring_mat.albedo_color = Color(hot.r, hot.g, hot.b, 0.0)
		_spoke_mat.albedo_color = Color(hot.r, hot.g, hot.b, 0.0)
	var at := body.global_position
	_centre = at
	_fx_t = FX_TIME
	Sfx.play("blast", at, 1.5, 0.7)   # the blast voice, up a fifth — electric, not explosive
	Sfx.play("special", at, 1.3)

	# saucers: shut down, no damage — the bodies own the state
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == body or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		var out := e.global_position - at
		out.y = 0.0
		if out.length() > Tuning.emp_radius or not _clear_los(e):
			continue
		if e.has_method("apply_emp"):
			e.apply_emp(Tuning.emp_stun_s)
			Sfx.play("special", e.global_position, 1.6)   # the victim's lights popping

	# drones: anything electronic falls out of the sky — ownership doesn't
	# matter to a pulse (your own swarm fries too; deploy accordingly)
	for t in get_tree().get_nodes_in_group("targets"):
		var d := t as Node3D
		if d == null or not is_instance_valid(d) or not d.has_method("emp_fall"):
			continue
		if d.global_position.distance_to(at) <= Tuning.emp_radius:
			d.emp_fall()


func _process(delta: float) -> void:
	if _fx_t <= 0.0:
		return
	_fx_t = maxf(_fx_t - delta, 0.0)
	if _fx_t <= 0.0:
		_ring.visible = false
		for s in _spokes:
			s.visible = false
		return
	var x := 1.0 - _fx_t / FX_TIME
	var grown := 1.0 - (1.0 - x) * (1.0 - x)
	var reach: float = maxf(Tuning.emp_radius * grown, 0.5)
	# THE STROBE: hard on/off, not a fade — flicker is the electrical signature
	var lit := fmod(_fx_t, STROBE_S) > STROBE_S * 0.45
	var die_out := clampf(_fx_t / (FX_TIME * 0.4), 0.0, 1.0)  # only the tail fades
	_ring.global_position = _centre
	_ring.scale = Vector3(reach, 2.0, reach)
	_ring_mat.albedo_color.a = (RING_ALPHA if lit else 0.10) * die_out
	_ring.visible = true
	# THE CRACKLE: every frame each spoke re-rolls its bearing and jitter, so
	# the rays never hold still — lightning, not spears
	_spoke_mat.albedo_color.a = (SPOKE_ALPHA if lit else 0.05) * die_out
	for s in _spokes:
		var yaw := randf() * TAU
		var len := reach * randf_range(0.55, 1.0)
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var tip := _centre + dir * len + Vector3.UP * randf_range(-1.4, 1.4)
		var mid := _centre.lerp(tip, 0.5)
		s.global_position = mid
		var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		s.look_at(tip, up)
		s.scale = Vector3(1.0, 1.0, _centre.distance_to(tip))
		s.visible = true


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			body.global_position, target.global_position, 0xFFFFFFFF,
			[body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target
