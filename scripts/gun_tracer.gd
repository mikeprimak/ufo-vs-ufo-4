extends Node3D
## One pooled machine-gun tracer (LIFTED, re-skinned 2026-07-27). Moves along
## its line and segment-raycasts each physics step so fast shots can't tunnel
## through thin targets. Owned/recycled by machine_gun.gd — never freed.
##
## THE LOOK (user call: "larger, thicker, longer laser beams"): two nested
## unshaded boxes built in code — a hot near-white CORE inside an ADDITIVE
## sheath in the SHOOTER'S identity colour, so a stream reads as a fat glowing
## bolt and you can tell at a glance who is firing it. Two draw calls per live
## tracer, no lights, no textures, no transparency sorting worth caring about
## (PERFORMANCE.md). Sizes are Tuning dials, not constants — they're feel.

signal hit(position: Vector3, collider: Object)

var _dir := Vector3.FORWARD
var _traveled := 0.0
var _excludes: Array[RID] = []
var _shooter: CollisionObject3D = null  # a shield's revenge shot aims back here

var _core: MeshInstance3D = null
var _glow: MeshInstance3D = null


## Identity paint (2026-07-27): called once per pooled tracer by the gun that
## owns it, the first time that gun fires (the owner isn't registered with
## GameState yet at _ready, so the colour can't be resolved any earlier).
func set_look(color: Color) -> void:
	if _core == null:
		_core = _make_bolt(Tuning.gun_tracer_width, Tuning.gun_tracer_length, false)
		_glow = _make_bolt(Tuning.gun_tracer_width * Tuning.gun_tracer_glow_scale,
				Tuning.gun_tracer_length * 1.08, true)
	# the core stays mostly white-hot so the bolt has a bright centre; the
	# sheath carries the identity hue at full saturation
	_bolt_color(_core, color.lerp(Color(1, 1, 1), 0.72))
	_bolt_color(_glow, Color(color.r, color.g, color.b, 0.5))


## One bolt mesh. Two 2026-07-27 user fixes live here:
##
## 1. IT GREW OUT OF THE MIDDLE OF YOUR OWN SAUCER. The mesh was centred on the
##    node, so half of a 7u bolt spawned BEHIND the muzzle — i.e. inside the
##    hull, where an additive material read as a bright bar through your own
##    ship. The mesh is now pushed a full half-length FORWARD (-Z is travel), so
##    a bolt begins at the muzzle and only ever extends away from you.
## 2. ROUNDER EDGES. Boxes read as rectangular prisms up close. A low-segment
##    capsule costs ~70 tris more per live bolt and NOT ONE extra draw call —
##    free at this scale (PERFORMANCE.md). `gun_tracer_round` reverts it.
func _make_bolt(width: float, length: float, additive: bool) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if additive:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var mi := MeshInstance3D.new()
	if Tuning.gun_tracer_round:
		var caps := CapsuleMesh.new()
		caps.radius = width * 0.5
		caps.height = maxf(length, width * 1.01)  # height INCLUDES the two caps
		caps.radial_segments = Tuning.gun_tracer_sides
		caps.rings = 1
		caps.material = mat
		mi.mesh = caps
		mi.rotation.x = -PI * 0.5  # a capsule stands on +Y; travel is -Z
	else:
		var box := BoxMesh.new()
		box.size = Vector3(width, width, length)
		box.material = mat
		mi.mesh = box
	mi.position.z = -length * 0.5  # grow FORWARD from the muzzle, never back into the hull
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _bolt_color(mi: MeshInstance3D, color: Color) -> void:
	(mi.mesh.material as StandardMaterial3D).albedo_color = color


func activate(from: Vector3, dir: Vector3, shooter: CollisionObject3D) -> void:
	global_position = from
	_dir = dir
	_traveled = 0.0
	# the shooter's own DRONES (4.2) hunt the shooter's target — exclude them
	# from the flight ray too, or the swarm soaks its owner's stream mid-duel
	_excludes = [shooter.get_rid()]
	var swarm := shooter.get_node_or_null("DroneSwarm")
	if swarm:
		_excludes.append_array(swarm.drone_rids())
	_shooter = shooter
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(from + dir, up)
	visible = true
	set_physics_process(true)


func deactivate() -> void:
	visible = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var step := _dir * Tuning.gun_projectile_speed * delta
	var next := global_position + step
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 0xFFFFFFFF, _excludes)
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		if _try_deflect(result):
			return
		hit.emit(result.position, result.collider)
		deactivate()
		return
	# generous hitboxes (AIMING_SPEC §4c): the PLAYER's stream also captures
	# near-misses passing within a small pad of a target — enemies keep honest
	# ballistics (they have deliberate aim error instead of help)
	if is_instance_valid(_shooter) and _shooter.is_in_group("player"):
		var graze := _capture_near_miss(next)
		if not graze.is_empty():
			if _try_deflect(graze):  # a shielded target still deflects grazes
				return
			hit.emit(graze.position, graze.collider)
			deactivate()
			return
	global_position = next
	_traveled += step.length()
	if _traveled >= Tuning.aim_line_length:  # gun range = aim-line reach
		deactivate()


## Nearest target whose center passes within hit_capture_radius of this step's
## flight segment — the code-level "inflated hitbox" (no physics-shape changes,
## so rams and wall clearances stay exact). Same {position, collider} shape as
## a ray result, so the deflect path treats a graze like any other contact.
func _capture_near_miss(next: Vector3) -> Dictionary:
	var best := {}
	var best_d := Tuning.hit_capture_radius
	# "ufo_targets" since 2026-08-01 (see health.gd's group header): magnetism is
	# targeting, so it obeys the same UFOs-only rule as the assist mark. A
	# shotgunner is still killed by a round that physically arrives — it just no
	# longer bends rounds off the saucer you were shooting at.
	for t in get_tree().get_nodes_in_group("ufo_targets"):
		var t3 := t as Node3D
		if t3 == null or t3 == _shooter or t3.is_in_group("player"):
			continue
		if t3.get("owner_body") == _shooter:
			continue  # own drones (4.2) fly the same airspace — no self-capture
		var p := Geometry3D.get_closest_point_to_segment(
				t3.global_position, global_position, next)
		var d := p.distance_to(t3.global_position)
		if d < best_d:
			best = {"position": p, "collider": t3}
			best_d = d
	return best


## Shield ricochet (wired for real in 2.1): ask the collider before
## connecting. On a deflect the bullet keeps flying — fresh range, now
## excluding the DEFLECTOR (so the revenge roll can legally hit the shooter).
func _try_deflect(result: Dictionary) -> bool:
	var col: Object = result.collider
	if col == null or not col.has_method("bullet_deflect"):
		return false
	var shooter_pos: Vector3 = _shooter.global_position \
			if is_instance_valid(_shooter) else global_position - _dir * 50.0
	var new_dir: Vector3 = col.bullet_deflect(result.position, shooter_pos)
	if new_dir == Vector3.ZERO:
		return false
	_dir = new_dir
	_traveled = 0.0
	_excludes = [(col as CollisionObject3D).get_rid()]
	global_position = result.position + new_dir * 0.1
	var up := Vector3.UP if absf(new_dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(global_position + new_dir, up)
	return true
