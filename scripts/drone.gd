extends Area3D
## One swarm drone (4.2 — WEAPONS_SPEC §2.3): a scaled-down COPY of its
## owner's saucer (the owner's Visual is duplicated at first activation, so the
## identity colour comes for free) that follows the swarm's formation point,
## fires simple hitscan lasers at nearby enemy saucers, and dies to almost
## anything: very low HP (in "targets" while active, so guns/missiles/assist
## all treat it as a real target — the machine gun's anti-drone role), OR an
## enemy saucer making contact (the ram counter — free, no damage either way).
##
## An Area3D on purpose: tracer/missile rays hit areas (collide_with_areas),
## but move_and_slide ignores them — a drone can be shot but never acts as a
## wall, and hover/whisker/LOS probes (bodies-only rays) never see it.
## Owned/recycled by drone_swarm.gd — never freed at runtime.

const BEAM_TIME := 0.12       # s the laser flash lives
const SPAWN_JITTER := 1.0     # u of scatter at deploy so four drones don't stack

var active := false
var owner_body: CharacterBody3D = null   # friendly fire: the owner can never hurt its own drones

var _hp := 0.0
var _laser_cd := 0.0
var _beam_t := 0.0

var _visual: Node3D = null
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _puff: CPUParticles3D

@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	# laser flash: one thin unshaded box stretched drone→hit, faded fast
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.albedo_color = Color(1.0, 0.35, 0.85, 0.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.06, 0.06, 1.0)
	mesh.material = _beam_mat
	_beam = MeshInstance3D.new()
	_beam.mesh = mesh
	_beam.top_level = true
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)

	var puff_mesh := BoxMesh.new()
	puff_mesh.size = Vector3(0.15, 0.15, 0.15)
	var puff_mat := StandardMaterial3D.new()
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.albedo_color = Color(0.9, 0.9, 0.95)
	puff_mesh.material = puff_mat
	_puff = CPUParticles3D.new()
	_puff.emitting = false
	_puff.one_shot = true
	_puff.explosiveness = 1.0
	_puff.amount = 10
	_puff.lifetime = 0.3
	_puff.spread = 180.0
	_puff.initial_velocity_min = 4.0
	_puff.initial_velocity_max = 10.0
	_puff.gravity = Vector3.ZERO
	_puff.mesh = puff_mesh
	_puff.top_level = true
	add_child(_puff)


func setup(body: CharacterBody3D) -> void:
	owner_body = body


func activate(at: Vector3) -> void:
	if _visual == null:
		_build_visual()
	if not active:
		global_position = at + Vector3(
				randf_range(-SPAWN_JITTER, SPAWN_JITTER), 0.0,
				randf_range(-SPAWN_JITTER, SPAWN_JITTER))
	_hp = Tuning.drone_health
	_laser_cd = randf_range(0.0, Tuning.drone_laser_interval)  # desync the volley
	active = true
	visible = true
	_shape.set_deferred("disabled", false)
	add_to_group("targets")
	set_physics_process(true)


## Quiet end (lifetime expiry / owner wreck): no puff — they just blink out.
func expire() -> void:
	_deactivate()


## Violent end (shot down / rammed): the puff marks the kill.
func die() -> void:
	_puff.global_position = global_position
	_puff.restart()
	_deactivate()


func _deactivate() -> void:
	active = false
	visible = false
	_beam.visible = false
	_shape.set_deferred("disabled", true)
	remove_from_group("targets")
	set_physics_process(false)


## Swarm interface: chase the formation point, exponential so the drones trail
## the owner's motion instead of riding it rigidly.
func fly_toward(point: Vector3, delta: float) -> void:
	global_position = global_position.lerp(
			point, 1.0 - exp(-Tuning.drone_follow_lerp * delta))
	if is_instance_valid(owner_body):
		rotation.y = owner_body.rotation.y  # the copy flies in formation, same heading


## Weapons contract (shared with every "targets" member). The owner's own fire
## never hurts its drones — attacker-checked, so stray magnetized shots pass.
func take_hit(damage: float, attacker: Node = null) -> void:
	if not active or attacker == owner_body:
		return
	_hp -= damage
	if _hp <= 0.0:
		die()


func _physics_process(delta: float) -> void:
	if _beam_t > 0.0:
		_beam_t = maxf(_beam_t - delta, 0.0)
		_beam_mat.albedo_color.a = 0.85 * (_beam_t / BEAM_TIME)
		_beam.visible = _beam_t > 0.0

	# the ram counter (§2.3): any enemy saucer making contact destroys the
	# drone — free, no damage dealt, no damage taken. Distance check, not
	# physics: areas don't collide with bodies in move_and_slide.
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == owner_body or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		if global_position.distance_to(e.global_position) <= Tuning.drone_ram_radius:
			die()
			return

	_laser_cd -= delta
	if _laser_cd <= 0.0:
		_laser_cd = Tuning.drone_laser_interval
		_try_laser()


## Simple laser (§2.3): nearest enemy saucer in range, LOS-gated (§1 — cover
## defeats drones too), hitscan. A shielded target deflects it away (the
## bubble flashes, no damage) — drones never pop shields.
func _try_laser() -> void:
	var target := _nearest_enemy()
	if target == null:
		return
	var query := PhysicsRayQueryParameters3D.create(
			global_position, target.global_position)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider != target:
		return  # something between us — no shot through cover (or through the owner)
	var hit_pos: Vector3 = hit.position if not hit.is_empty() else target.global_position
	_flash_beam(hit_pos)
	if target.has_method("bullet_deflect") \
			and target.bullet_deflect(hit_pos, global_position) != Vector3.ZERO:
		return  # shield ate it
	if target.has_method("take_hit"):
		target.take_hit(Tuning.drone_laser_damage, owner_body)  # kill credit → the owner


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d := Tuning.drone_laser_range * Tuning.drone_laser_range
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == owner_body or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best = e
			best_d = d
	return best


func _flash_beam(to: Vector3) -> void:
	var span := to - global_position
	var length := span.length()
	if length < 0.1:
		return
	_beam.global_position = global_position + span * 0.5
	var up := Vector3.UP if absf(span.normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	_beam.look_at(to, up)
	_beam.scale = Vector3(1.0, 1.0, length)
	_beam_t = BEAM_TIME
	_beam.visible = true


## §2.3: "visually scaled-down copies of the player's own saucer, retaining
## the identity colour" — duplicate the owner's Visual tree (meshes are
## shared, so this is cheap) and shrink it. Built lazily on first deploy.
func _build_visual() -> void:
	var src := owner_body.get_node_or_null("Visual") if owner_body else null
	if src != null:
		_visual = src.duplicate()
	else:
		var fallback := MeshInstance3D.new()  # bare harness bodies have no Visual
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.9
		mesh.bottom_radius = 1.4
		mesh.height = 0.5
		fallback.mesh = mesh
		_visual = fallback
	_visual.scale = Vector3.ONE * 0.35
	add_child(_visual)
