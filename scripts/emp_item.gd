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
## LOS-gated per target like the radial blast (§1 hard constraint): a wall
## between you eats the pulse. A shield does NOT stop it — the bubble stops
## projectiles, and this is not one; it washes through.
## One script serves player and rival (activate() contract). Code-built FX,
## no lights (PERFORMANCE.md): one expanding wave + a white pop, in the
## owner's identity colour like everything else it emits.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const RING_TIME := 0.4
const RING_ALPHA := 0.5
const TUBE := 0.16

var _ring_t := 0.0
var _tinted := false

var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _burst: CPUParticles3D
var _burst_mat: StandardMaterial3D

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(0.7, 0.85, 1.0, 0.0)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.68
	mesh.outer_radius = 1.0
	mesh.rings = 24
	mesh.ring_segments = 6
	mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.22, 0.22, 0.22)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(0.85, 0.95, 1.0)
	burst_mesh.material = _burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 30
	_burst.lifetime = 0.35
	_burst.direction = Vector3(1.0, 0.0, 0.0)
	_burst.spread = 180.0
	_burst.flatness = 1.0     # the pulse lives on the hover plane, like the radial
	_burst.initial_velocity_min = 24.0
	_burst.initial_velocity_max = 50.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)


## Deploy (from the defensive slot): the pulse is instant — the whole skill,
## like the radial blast, is WHEN.
func activate() -> void:
	if not _tinted:
		_tinted = true
		var c := ArtPipeline.body_color(body)
		_ring_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
		_burst_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.7)
	var at := body.global_position
	_ring.global_position = at
	_ring_t = RING_TIME
	_burst.global_position = at
	_burst.restart()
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
	if _ring_t <= 0.0:
		return
	_ring_t = maxf(_ring_t - delta, 0.0)
	var x := 1.0 - _ring_t / RING_TIME
	var grown := 1.0 - (1.0 - x) * (1.0 - x)
	var r: float = maxf(Tuning.emp_radius * grown / (1.0 + TUBE), 0.5)
	_ring.scale = Vector3(r, 3.0, r)
	_ring_mat.albedo_color.a = RING_ALPHA * (_ring_t / RING_TIME)
	_ring.visible = _ring_t > 0.0


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			body.global_position, target.global_position, 0xFFFFFFFF,
			[body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target
