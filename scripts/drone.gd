extends Area3D
## One swarm drone (4.2 — WEAPONS_SPEC §2.3, 2026-07-24 playtest retunes): a
## small COPY of its owner's saucer (the owner's Visual duplicated at
## drone_scale, so the identity colour comes for free) that HUNTS the nearest
## enemy saucer (user ruling — attack dogs, not escorts): it flies to a
## chaotic buzz point on a standoff ring around its prey, re-rolled on its
## own clock — no formation. With no enemy inside drone_seek_range it falls
## back to buzzing around the owner. It fires simple hitscan lasers and it is
## FRAGILE, three ways (user ruling — no lifetime):
##   ONE weapon hit · ONE enemy-saucer contact (the ram counter, free) ·
##   its own empty magazine (drone_shot_budget lasers, then it's spent).
## Every death EXPLODES, same burst language as a wrecked saucer.
##
## An Area3D on purpose: tracer/missile rays hit areas (collide_with_areas),
## but move_and_slide ignores them — a drone can be shot but never acts as a
## wall, and hover/whisker/LOS probes (bodies-only rays) never see it.
## Owned/recycled by drone_swarm.gd — never freed at runtime.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const BEAM_TIME := 0.12       # s the laser flash lives

var active := false
var owner_body: CharacterBody3D = null   # friendly fire: the owner can never hurt its own drones

var _falling := false         # EMP'd (2026-07-31): dead electronics, ballistic drop
var _fall_v := 0.0
var _life := 0.0              # s left (2026-07-31 user ruling: drones die 6s after release)
var _shots_left := 0
var _laser_cd := 0.0
var _beam_t := 0.0
var _muster_t := 0.0                # linger-at-the-hull time left before the hunt begins
var _offset_dir := Vector3.FORWARD  # this drone's private buzz bearing (unit XZ)
var _offset_lift := 0.0             # its private height jitter
var _wander_cd := 0.0               # counts down to the next re-roll

var _visual: Node3D = null
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _burst: CPUParticles3D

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

	# death burst — the saucer wreck's explosion language, scaled down
	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.25, 0.25, 0.25)
	var burst_mat := StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.albedo_color = Color(1.0, 0.6, 0.2)
	burst_mesh.material = burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 24
	_burst.lifetime = 0.6
	_burst.spread = 180.0
	_burst.initial_velocity_min = 8.0
	_burst.initial_velocity_max = 20.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)
	visible = false
	set_physics_process(false)  # pooled drones are DEAD until activate() —
	# without this they fly (and shoot!) invisibly from world origin


func setup(body: CharacterBody3D) -> void:
	owner_body = body


func activate(at: Vector3) -> void:
	if _visual == null:
		_build_visual()
	global_position = at
	# identity paint (2026-07-27): the drone already wears the owner's hull, so
	# its laser wears the owner's colour too — a swarm reads as ONE saucer's
	# damage no matter who it's chewing on
	var c := ArtPipeline.body_color(owner_body)
	_beam_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
	_shots_left = Tuning.drone_shot_budget
	_life = Tuning.drone_lifetime_s    # the 6s clock (2026-07-31) — a fourth way to die
	_muster_t = Tuning.drone_muster_s  # a beat at the hull before the hunt — the send-off reads
	_laser_cd = randf_range(0.3, Tuning.drone_laser_interval)  # desync the volley
	var ang := randf() * TAU  # fresh full-random bearing per release
	_offset_dir = Vector3(cos(ang), 0.0, sin(ang)) * randf_range(0.4, 1.2)
	_roll_wander()
	_falling = false
	active = true
	visible = true
	_shape.set_deferred("disabled", false)
	add_to_group("targets")
	add_to_group("ufo_targets")   # a saucer's own craft IS an acquirable mark (health.gd header)
	set_physics_process(true)


## Every drone death is loud (user ruling): the wreck burst plays whether it
## was shot, rammed, spent its magazine, or lost its owner.
func die() -> void:
	_burst.global_position = global_position
	_burst.restart()
	Sfx.play("boom", global_position, 1.8, 0.35)  # small craft, small pop — same language
	active = false
	_falling = false
	visible = false
	_beam.visible = false
	_shape.set_deferred("disabled", true)
	remove_from_group("targets")
	remove_from_group("ufo_targets")
	set_physics_process(false)


## Weapons contract (shared with every "targets" member): ONE hit from anyone
## but the owner destroys the drone — no HP pool (user ruling).
func take_hit(_damage: float, attacker: Node = null, _weapon := "") -> void:
	if not active or attacker == owner_body:
		return
	die()


## EMP (2026-07-31): the electronics are gone — the drone drops like the brick
## it now is and DIES on the ground (still shootable and rammable on the way
## down; die() covers every exit). Explosion on impact, same language as ever.
func emp_fall() -> void:
	if not active or _falling:
		return
	_falling = true
	_fall_v = 0.0
	_beam.visible = false


func _physics_process(delta: float) -> void:
	if not is_instance_valid(owner_body) \
			or (owner_body.has_method("is_wrecked") and owner_body.is_wrecked()):
		die()  # the swarm dies with its owner — no leaderless formations
		return

	if _falling:  # EMP'd: ballistic, no hunting, no shooting — just the drop
		_fall_v += 26.0 * delta
		global_position.y -= _fall_v * delta
		var query := PhysicsRayQueryParameters3D.create(
				global_position + Vector3.UP * 0.5,
				global_position + Vector3.DOWN * 0.5)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() or global_position.y < -50.0:
			die()   # dead on arrival — the burst plays where it hit
		return

	# the 6s lifetime (2026-07-31 user ruling — joins the hit, the ram and the
	# empty magazine as ways out; every exit still explodes via die())
	_life -= delta
	if _life <= 0.0:
		die()
		return

	if _beam_t > 0.0:
		_beam_t = maxf(_beam_t - delta, 0.0)
		_beam_mat.albedo_color.a = 0.85 * (_beam_t / BEAM_TIME)
		_beam.visible = _beam_t > 0.0

	# hunt (2026-07-31 user ruling: "drones should not hover around me, they
	# should go hunting" — the seek RANGE is gone): anchor on the nearest enemy
	# anywhere on the map, at standoff range — inside laser reach, outside its
	# ram radius. With no enemy alive at all the drone PROWLS — a random walk
	# outward from wherever it is, never an escort orbit around the owner. The
	# buzz stays chaotic: a private bearing re-rolled on this drone's own clock.
	_wander_cd -= delta
	if _wander_cd <= 0.0:
		_roll_wander()
	_muster_t = maxf(_muster_t - delta, 0.0)
	var prey: Node3D = null
	if _muster_t <= 0.0:
		prey = _nearest_enemy(INF)
	var point: Vector3
	if prey != null:
		point = prey.global_position + _offset_dir * Tuning.drone_standoff \
				+ Vector3.UP * _offset_lift
	else:
		point = global_position + _offset_dir * Tuning.drone_wander_radius * 2.0
	# soft chase with a hard cruise cap (user retune — the flight must be
	# WATCHABLE): eases in near the point, never faster than drone_speed
	var to_p := point - global_position
	var step := to_p * (1.0 - exp(-Tuning.drone_follow_lerp * delta))
	var max_step := Tuning.drone_speed * delta
	if step.length() > max_step:
		step = step.normalized() * max_step
	global_position += step
	if prey != null:  # face the hunt, not the owner's heading
		var to_prey := prey.global_position - global_position
		if Vector2(to_prey.x, to_prey.z).length() > 0.5:
			rotation.y = atan2(-to_prey.x, -to_prey.z)
	else:
		rotation.y = owner_body.rotation.y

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


func _roll_wander() -> void:
	# ROTATE the current bearing instead of re-rolling it outright: successive
	# buzz points stay on the same side of the anchor, so the path ORBITS the
	# prey instead of cutting through its ram radius (chaos, not suicide —
	# a full-random re-roll had drones crossing the target and dying on it)
	_offset_dir = _offset_dir.rotated(Vector3.UP, randf_range(-1.2, 1.2))
	_offset_dir = _offset_dir.normalized() * randf_range(0.4, 1.2)
	_offset_lift = Tuning.drone_hover_lift + randf_range(-1.5, 1.5)
	_wander_cd = Tuning.drone_wander_interval * randf_range(0.5, 1.5)


## Simple laser (§2.3): nearest enemy saucer in range, LOS-gated (§1 — cover
## defeats drones too), hitscan. A shielded target deflects it away (the
## bubble flashes, no damage) — drones never pop shields. Each shot spends
## the magazine; the last one detonates the drone (user ruling — the shot
## budget is the drone's lifetime now).
func _try_laser() -> void:
	var target := _nearest_enemy(Tuning.drone_laser_range)
	if target == null:
		return
	var query := PhysicsRayQueryParameters3D.create(
			global_position, target.global_position)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider != target:
		return  # something between us — no shot through cover (or through the owner)
	var hit_pos: Vector3 = hit.position if not hit.is_empty() else target.global_position
	_flash_beam(hit_pos)
	Sfx.play("gun", global_position, 1.35, 0.4)  # a smaller gun, up a third and quiet
	if not (target.has_method("bullet_deflect")
			and target.bullet_deflect(hit_pos, global_position) != Vector3.ZERO) \
			and target.has_method("take_hit"):
		target.take_hit(Tuning.drone_laser_damage, owner_body, "drone_swarm")  # kill credit → the owner
	_shots_left -= 1
	if _shots_left <= 0:
		die()


func _nearest_enemy(reach: float) -> Node3D:
	var best: Node3D = null
	var best_d := reach * reach
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == owner_body or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		if e.has_method("is_cloaked") and e.is_cloaked():
			continue  # drones can't see through a cloak either (4.4)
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
		_sanitize_copy(_visual)
	else:
		var fallback := MeshInstance3D.new()  # bare harness bodies have no Visual
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.9
		mesh.bottom_radius = 1.4
		mesh.height = 0.5
		fallback.mesh = mesh
		_visual = fallback
	_visual.scale = Vector3.ONE * Tuning.drone_scale
	add_child(_visual)


## ALWAYS A CLEAN SAUCER (2026-07-31 user ruling: "drones, decoys should not
## have shields, cloaks — they should always just look like a normal ufo").
## The duplicate inherits the owner's moment-of-copy state: an active shield
## parks its bubble under Visual, and a cloak leaves a ghost material_override
## (or the Visual outright hidden). Strip the stranger, clear the overrides,
## repaint through the pipeline — the copy is the owner's hull on a good day.
func _sanitize_copy(copy: Node3D) -> void:
	copy.visible = true
	var bubble := copy.get_node_or_null("ShieldBubble")
	if bubble != null:
		copy.remove_child(bubble)
		bubble.free()
	_strip_ghost(copy)
	_clear_overrides(copy)
	ArtPipeline.paint_saucer(owner_body, copy, ArtPipeline.body_color(owner_body))


## A cloaked owner's Visual is a hidden hull plus a visible GhostShell
## (cloak_item.gd, 2026-07-31) — copying that verbatim gives a drone made of one
## transparent silhouette. Drop the shell, switch the real parts back on.
func _strip_ghost(copy: Node3D) -> void:
	var shell := copy.get_node_or_null("GhostShell")
	if shell != null:
		copy.remove_child(shell)
		shell.free()
	for n in copy.get_children():
		if n is Node3D:
			n.visible = true


func _clear_overrides(node: Node) -> void:
	if node is GeometryInstance3D:
		node.material_override = null
	for child in node.get_children():
		_clear_overrides(child)
