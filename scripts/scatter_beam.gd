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
## in the owner's identity colour, no lights (PERFORMANCE.md).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const BEAM_TIME := 0.14        # s a bolt's flash lives — a bang, not a beam
const MUZZLE_OFFSET := 2.4

var _queued := false
var _cooldown := 0.0
var _tinted := false

var _beams: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _beam_t: Array[float] = []
var _spark: CPUParticles3D
var _spark_mat: StandardMaterial3D

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")
@onready var _aim: Node = get_parent().get_node_or_null("AimSystem")


func _ready() -> void:
	for i in Tuning.scatter_count:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.16, 0.16, 0.16)
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(1.0, 0.9, 0.6)
	spark_mesh.material = _spark_mat
	_spark = CPUParticles3D.new()
	_spark.emitting = false
	_spark.one_shot = true
	_spark.explosiveness = 1.0
	_spark.amount = 26
	_spark.lifetime = 0.3
	_spark.spread = 180.0
	_spark.initial_velocity_min = 10.0
	_spark.initial_velocity_max = 26.0
	_spark.gravity = Vector3.ZERO
	_spark.mesh = spark_mesh
	_spark.top_level = true
	add_child(_spark)


func _process(delta: float) -> void:
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun"):
		_queued = true
	for i in _beams.size():
		if _beam_t[i] <= 0.0:
			continue
		_beam_t[i] = maxf(_beam_t[i] - delta, 0.0)
		_mats[i].albedo_color.a = 0.9 * (_beam_t[i] / BEAM_TIME)
		_beams[i].visible = _beam_t[i] > 0.0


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
		_tinted = true
		var c := ArtPipeline.body_color(body)
		for mat in _mats:
			mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
		_spark_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.55)

	# the cone's centreline: the facing — pitched to the assist mark (player) or
	# the handed target (rival), because elevation is never the skill test
	var dir := _centreline(target)
	var from := body.global_position + dir * MUZZLE_OFFSET
	Sfx.play("blast", from, 1.8, 0.6)   # one bark for the whole volley
	Sfx.play("gun", from, 0.7)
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
		_spark.global_position = end   # one shared burst node — it restarts at the last hit
		_spark.restart()
		var node := hit.collider as Node
		if node and node.is_in_group("targets") and node.has_method("take_hit"):
			# shielded targets deflect pellets — no damage, never pops the bubble
			if not (node.has_method("bullet_deflect")
					and node.bullet_deflect(end, from) != Vector3.ZERO):
				node.take_hit(Tuning.scatter_pellet_damage, body)  # kill credit (3.4)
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


func _flash(i: int, from: Vector3, to: Vector3) -> void:
	var span := to - from
	var length := span.length()
	if length < 0.1:
		return
	var beam := _beams[i]
	beam.global_position = from + span * 0.5
	var up := Vector3.UP if absf(span.normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	beam.look_at(to, up)
	beam.scale = Vector3(1.0, 1.0, length)
	_beam_t[i] = BEAM_TIME
	beam.visible = true
