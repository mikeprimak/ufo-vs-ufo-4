extends Node
## Scatter Beam — offensive slot item (2026-07-31 user spec): a shotgun made of
## lasers. One trigger pull throws scatter_count individual short-range bolts
## across a cone — not a filled wall of light, a SPRAY of distinct beams like
## shot leaving a barrel — so at close range one blast can rake several targets
## at once. Range-limited (scatter_range) on purpose: this is the knife-fight
## answer the arsenal didn't have.
##
## Hitscan per bolt, LOS is the ray itself (§1 — a wall eats every bolt that
## hits it). Elevation follows the assist mark like every forward weapon
## (2026-07-28 ruling): the CONE's centreline pitches to the mark, then the
## bolts scatter around it. A shielded target deflects bolts (no damage, the
## bubble flashes) — pellets never pop shields, same rule as the drone lasers.
## One script serves player and rival (try_fire(target)). Pooled beam flashes
## in the RAINBOW since H6 (HARVEST_SPEC §10.1 — the shotgun is multicoloured
## by rule, a category rather than a hue), no lights (PERFORMANCE.md).
##
## ⚑ THE BOLT LOOK IS A 2026-07-31 ROUND-4 REBUILD (user: "make the lasers
## remain on screen longer… can the lasers degrade from their posterior to their
## front when they fade? It just looks like a weapon from a 1980s video game").
## It was 25 identical alpha-blended sticks that all appeared and all vanished
## together in 0.14s — one frame of static geometry, which is exactly the 1980s
## read: no travel, no life, no variation. Four changes, no new draw calls:
##   · LONGER — BEAM_TIME 0.14 → 0.42s, and each bolt gets its OWN span
##     (×0.8–1.25), so the volley frays out instead of switching off;
##   · TAIL-FIRST RETRACT — the head stays pinned at the impact point while the
##     tail runs forward to meet it (the user's "posterior to front"). A hitscan
##     bolt now READS as a bolt that flew: you see it leave, and what leaves the
##     screen last is the hit, not the muzzle;
##   · ADDITIVE + TAPER — bolts blend hot where they overlap (a 25-bolt cone is
##     brightest in its middle, for free) and thin as they die;
##   · A MUZZLE FLASH and FOUR spark bursts instead of one — a shotgun blast
##     lights the barrel and speckles the wall, not a single tidy point.
## All still zero lights, zero shaders, zero textures (PERFORMANCE.md).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const BEAM_TIME := 0.42        # s a bolt lives (round 4: "remain on screen longer" — was 0.14)
const MUZZLE_OFFSET := 2.4
const MUZZLE_TIME := 0.12      # s the barrel flash lives
const SPARKS := 4              # impact burst nodes, round-robin — a spray speckles cover

var _queued := false
var _cooldown := 0.0
var _tinted := false

var _beams: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _beam_t: Array[float] = []
var _beam_span: Array[float] = []      # per-bolt life, so the volley frays out
var _beam_from: Array[Vector3] = []    # muzzle end — the one that retracts
var _beam_to: Array[Vector3] = []      # impact end — pinned
var _beam_w: Array[float] = []         # per-bolt thickness jitter
var _sparks: Array[CPUParticles3D] = []
var _spark_mats: Array[StandardMaterial3D] = []
var _si := 0
var _muzzle: MeshInstance3D
var _muzzle_mat: StandardMaterial3D
var _muzzle_t := 0.0

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")
@onready var _aim: Node = get_parent().get_node_or_null("AimSystem")


func _ready() -> void:
	for i in Tuning.scatter_count:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# ADDITIVE (round 4): where bolts cross they build, so a 25-bolt cone has
		# a hot dense middle and a thin fringe without a second mesh or a shader
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.0, 0.5, 0.3, 0.0)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.24, 0.24, 1.0)   # 2026-07-31 round 3: "thicker" (was 0.09)
		mesh.material = mat
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_beams.append(m)
		_mats.append(mat)
		_beam_t.append(0.0)
		_beam_span.append(BEAM_TIME)
		_beam_from.append(Vector3.ZERO)
		_beam_to.append(Vector3.ZERO)
		_beam_w.append(1.0)

	for i in SPARKS:
		var spark_mesh := BoxMesh.new()
		spark_mesh.size = Vector3(0.16, 0.16, 0.16)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = Color(1.0, 0.9, 0.6)
		spark_mesh.material = sm
		var sp := CPUParticles3D.new()
		sp.emitting = false
		sp.one_shot = true
		sp.explosiveness = 1.0
		sp.amount = 10          # four small bursts read wider than one big one
		sp.lifetime = 0.34
		sp.spread = 180.0
		sp.initial_velocity_min = 8.0
		sp.initial_velocity_max = 24.0
		sp.gravity = Vector3.ZERO
		sp.mesh = spark_mesh
		sp.top_level = true
		add_child(sp)
		_sparks.append(sp)
		_spark_mats.append(sm)

	# the barrel flash: one additive blob at the muzzle that swells and dies
	_muzzle_mat = StandardMaterial3D.new()
	_muzzle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_muzzle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_muzzle_mat.albedo_color = Color(1.0, 0.8, 0.6, 0.0)
	var mz := SphereMesh.new()
	mz.radius = 0.7
	mz.height = 1.4
	mz.radial_segments = 8
	mz.rings = 4
	mz.material = _muzzle_mat
	_muzzle = MeshInstance3D.new()
	_muzzle.mesh = mz
	_muzzle.top_level = true
	_muzzle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muzzle.visible = false
	add_child(_muzzle)


func _process(delta: float) -> void:
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun"):
		_queued = true
	for i in _beams.size():
		if _beam_t[i] <= 0.0:
			continue
		_beam_t[i] = maxf(_beam_t[i] - delta, 0.0)
		if _beam_t[i] <= 0.0:
			_beams[i].visible = false
			continue
		_shape_bolt(i, 1.0 - _beam_t[i] / _beam_span[i])
	if _muzzle_t > 0.0:
		_muzzle_t = maxf(_muzzle_t - delta, 0.0)
		var mu := 1.0 - _muzzle_t / MUZZLE_TIME
		_muzzle_mat.albedo_color.a = 0.85 * (1.0 - mu) * (1.0 - mu)
		_muzzle.scale = Vector3.ONE * (0.6 + 1.6 * mu)
		_muzzle.visible = _muzzle_t > 0.0


## One live bolt at age `u` (0 = just fired, 1 = gone). The HEAD is pinned to
## where the shot landed; the TAIL runs forward to meet it (u² — it holds its
## length for a beat, then whips shut), the stick thins, and the alpha holds
## bright before falling away. That combination is what turns a hitscan line
## into something that reads as having TRAVELLED.
func _shape_bolt(i: int, u: float) -> void:
	var to: Vector3 = _beam_to[i]
	var tail: Vector3 = _beam_from[i].lerp(to, u * u)
	var span := to - tail
	var length := span.length()
	var beam := _beams[i]
	if length < 0.05:
		beam.visible = false
		return
	beam.global_position = tail + span * 0.5
	var up := Vector3.UP if absf(span.normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	beam.look_at(to, up)
	var w: float = _beam_w[i] * (1.0 - 0.55 * u)
	beam.scale = Vector3(w, w, length)
	_mats[i].albedo_color.a = 0.85 * pow(1.0 - u, 0.5)
	beam.visible = true


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	var want := _queued
	_queued = false
	if want and _can_fire():
		_fire(null)


## Rival brain entry: one blast toward this enemy, if the slot allows it.
func try_fire(target: Node3D) -> void:
	if _can_fire():
		_fire(target)


func _can_fire() -> bool:
	return _slots.offensive_is("scatter") and not body.is_wrecked() \
			and _cooldown == 0.0 \
			and not (body.has_method("is_stunned") and body.is_stunned())


func _fire(target: Node3D) -> void:
	_slots.consume_offensive()
	_cooldown = Tuning.scatter_cooldown
	if not _tinted:
		# H6 (HARVEST_SPEC §10.1): the shotgun is the RAINBOW — every bolt its
		# own hue, cycling the scatter palette, so the spray reads as a CATEGORY
		# rather than a colour. Sparks and muzzle stay white-hot: they are the
		# §10.4 core, the bolts are the glow.
		_tinted = true
		for i in _mats.size():
			var c := ArtPipeline.scatter_color(i)
			_mats[i].albedo_color = Color(c.r, c.g, c.b, 0.0)
		for sm in _spark_mats:
			sm.albedo_color = Color(1.0, 0.97, 0.9)
		_muzzle_mat.albedo_color = Color(1.0, 0.95, 0.85, 0.0)

	# the cone's centreline: the facing — pitched to the assist mark (player) or
	# the handed target (rival), because elevation is never the skill test
	var dir := _centreline(target)
	var from := body.global_position + dir * MUZZLE_OFFSET
	# ONE dedicated voice (round 4: "I dont like the sound. Try again"). It used
	# to borrow the radial blast pitched up plus a machine-gun round, which is
	# why it landed as a generic thump — the weapon that throws 25 distinct
	# beams sounded like one explosion. `scatter` is a swarm of micro-zaps.
	Sfx.play("scatter", from, randf_range(0.96, 1.05))
	_muzzle.global_position = from
	_muzzle_t = MUZZLE_TIME
	var cone := deg_to_rad(Tuning.scatter_cone_deg)
	var excludes: Array[RID] = [body.get_rid()]
	var swarm := body.get_node_or_null("DroneSwarm")
	if swarm:
		excludes.append_array(swarm.drone_rids())
	for i in Tuning.scatter_count:
		# uniform over the cone's disc — sqrt keeps the middle from clumping
		var ang := randf() * TAU
		var off := sqrt(randf()) * cone
		var bolt_dir := _offset_dir(dir, Vector2(cos(ang) * off, sin(ang) * off))
		_cast_bolt(i, from, bolt_dir, excludes)


func _cast_bolt(i: int, from: Vector3, dir: Vector3, excludes: Array[RID]) -> void:
	var to := from + dir * Tuning.scatter_range
	var query := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, excludes)
	query.collide_with_areas = true   # drones are areas — a spray should shred a swarm
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	var end := to
	if hit:
		end = hit.position
		# round-robin over four burst nodes: with one shared node only the LAST
		# bolt's impact ever showed, so a spray raking a wall sparked once
		_sparks[_si].global_position = end
		_sparks[_si].restart()
		_si = (_si + 1) % SPARKS
		var node := hit.collider as Node
		if node and node.is_in_group("targets") and node.has_method("take_hit"):
			# shielded targets deflect pellets — no damage, never pops the bubble
			if not (node.has_method("bullet_deflect")
					and node.bullet_deflect(end, from) != Vector3.ZERO):
				node.take_hit(Tuning.scatter_pellet_damage, body, "scatter")  # kill credit (3.4)
	_flash(i, from, end)


func _centreline(target: Node3D) -> Vector3:
	var dir := -body.global_transform.basis.z
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var mark: Node3D = target
	if mark == null and _aim != null:
		var m = _aim.highlighted_target   # untyped: freed-mid-frame guard
		if is_instance_valid(m):
			mark = m
	if mark != null and is_instance_valid(mark):
		var to_m := mark.global_position - body.global_position
		if to_m.length() > 0.5 and to_m.length() <= Tuning.scatter_range * 1.5:
			# pitch only — bearing stays the skill test (AIMING_SPEC §4)
			var sin_p: float = clampf(to_m.normalized().y, -0.6, 0.6)
			var cos_p := sqrt(maxf(1.0 - sin_p * sin_p, 0.0))
			dir = Vector3(dir.x * cos_p, sin_p, dir.z * cos_p).normalized()
	return dir


## (yaw, pitch) offset in the frame of `dir` — same math as the machine gun's
## barrel walk, shotgunned.
func _offset_dir(dir: Vector3, off: Vector2) -> Vector3:
	var right := dir.cross(Vector3.UP)
	if right.length() < 0.01:
		right = dir.cross(Vector3.RIGHT)
	right = right.normalized()
	var up := right.cross(dir).normalized()
	return dir.rotated(up, off.x).rotated(right, off.y).normalized()


## Arm a bolt: remember its two ends and roll its own life and thickness, then
## let _shape_bolt drive it. The per-bolt jitter is the whole difference between
## "25 lasers" and "one lattice that switches off" — 25 sticks sharing one clock
## is read by the eye as a single object.
func _flash(i: int, from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 0.1:
		return
	_beam_from[i] = from
	_beam_to[i] = to
	_beam_span[i] = BEAM_TIME * randf_range(0.8, 1.25)
	_beam_w[i] = randf_range(0.75, 1.3)
	_beam_t[i] = _beam_span[i]
	_shape_bolt(i, 0.0)
