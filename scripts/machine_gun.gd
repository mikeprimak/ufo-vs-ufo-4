extends Node
## Machine gun (LIFTED from the racer, GAME_SPEC §10): hold-to-fire stream
## along the aim line. Tracers and hitsparks are pooled up front
## (PERFORMANCE.md — no spawn/free during play). Silent for now — all audio
## waits for the audio phase (placeholder SFX rejected in playtest).
##
## Since 3.3 a REGULAR SLOT ITEM (WEAPONS_SPEC §2.2): granted with real ammo
## by abducting the right military vehicle, fires on RB only while it owns the
## offensive slot, and the slot empties when the rounds run out. No energy
## gauge, no fallback weapon — an empty slot fires nothing.
## Input buffered in _process; _physics_process fires.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const TRACER_SCENE := preload("res://scenes/weapons/gun_tracer.tscn")
const TRACER_POOL := 24
const SPARK_POOL := 8

var _firing := false
var _cooldown := 0.0
## The stream has a beginning and an end now (2026-08-01 sound punch-up): a
## mechanical spin-up under the first round, a wind-down tail when the stream
## dies — by release, dry slot, stun or wreck, all of which simply stop _fire
## from running, which is exactly what the timeout below watches for.
var _stream_open := false
var _last_shot := -10.0
## Where the barrel is pointing INSIDE the spread cone, in radians off the aim
## line (x = yaw, y = pitch). 2026-07-28 user call: the old code re-rolled this
## from scratch every shot, so the stream jumped left-right-left like a machine
## teleporting its barrel. It's a random WALK now — each shot steps a short way
## from wherever the last one went, so the scatter is a continuous drift.
var _barrel := Vector2.ZERO
var _tracers: Array[Node3D] = []
var _sparks: Array[CPUParticles3D] = []
var _spark_mat: StandardMaterial3D
var _tinted := false                     # identity paint applied to the pool yet?
var _flash: MeshInstance3D               # muzzle pop, one shared billboard
var _flash_mat: StandardMaterial3D
var _flash_t := 0.0

@onready var player: CharacterBody3D = get_parent()
@onready var aim: Node = get_parent().get_node("AimSystem")
@onready var slots: Node = get_parent().get_node("ItemSlots")


func _ready() -> void:
	for i in TRACER_POOL:
		var t: Node3D = TRACER_SCENE.instantiate()
		t.top_level = true
		t.hit.connect(_on_tracer_hit)
		add_child(t)
		t.deactivate()
		_tracers.append(t)

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.16, 0.16, 0.16)
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color(1.0, 0.95, 0.6)
	spark_mesh.material = _spark_mat
	for i in SPARK_POOL:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 18
		p.lifetime = 0.28
		p.spread = 180.0
		p.initial_velocity_min = 8.0
		p.initial_velocity_max = 22.0
		p.gravity = Vector3.ZERO
		p.mesh = spark_mesh
		p.top_level = true
		add_child(p)
		_sparks.append(p)

	# muzzle pop (2026-07-27): a single additive blob that blinks at the nose on
	# every shot — at 18/s it reads as a continuous flare while you hold RB
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_mat.albedo_color = Color(1, 1, 1, 0.0)
	# small on purpose (screenshot-tuned): the muzzle sits 2u ahead of the hull
	# and the chase camera is only 9u back, so anything larger became a haze
	# sitting permanently over the crosshair while you held the trigger
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.3
	flash_mesh.height = 0.6
	flash_mesh.radial_segments = 8
	flash_mesh.rings = 4
	flash_mesh.material = _flash_mat
	_flash = MeshInstance3D.new()
	_flash.mesh = flash_mesh
	_flash.top_level = true
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	add_child(_flash)


## Weapon paint (H6, HARVEST_SPEC §10 — supersedes the 2026-07-27 identity
## paint): the machine gun is GREEN whoever fires it. Colour answers WHAT now,
## not who. Still applied lazily on the first shot — the pool is built before
## Tuning/ArtPipeline matter, and one resolve site beats twenty-four.
func _apply_identity() -> void:
	_tinted = true
	var c := ArtPipeline.weapon_color("machine_gun")
	for t in _tracers:
		t.set_look(c)
	_spark_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.55)
	_flash_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)


func _process(delta: float) -> void:
	_firing = Input.is_action_pressed("fire_gun")
	if _flash_t > 0.0:
		_flash_t = maxf(_flash_t - delta, 0.0)
		var k := _flash_t / Tuning.gun_muzzle_flash_s
		_flash_mat.albedo_color.a = 0.55 * k
		_flash.scale = Vector3.ONE * (0.6 + 0.5 * k)
		_flash.visible = _flash_t > 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _stream_open and _now() - _last_shot > 1.2 / Tuning.gun_fire_rate:
		_stream_open = false
		Sfx.play("gun_tail", player.global_position)
	# barrel settles back to the aim line between bursts, so a fresh trigger pull
	# always opens near the centre instead of resuming a stale drift
	if not _firing and _barrel != Vector2.ZERO:
		_barrel = _barrel.lerp(Vector2.ZERO, minf(Tuning.gun_spread_settle * delta, 1.0))
	if player.is_wrecked():
		return
	if player.has_method("is_stunned") and player.is_stunned():
		return  # EMP'd (2026-07-31): the trigger is as dead as the stick
	if not slots.offensive_is("machine_gun"):
		return  # the slot decides who owns RB — empty slot = nothing fires
	if _firing and _cooldown == 0.0:
		_fire()
		_cooldown = 1.0 / Tuning.gun_fire_rate


func _fire() -> void:
	slots.consume_offensive()
	if not _tinted:
		_apply_identity()

	var dir: Vector3 = aim.aim_dir
	# bullet magnetism (AIMING_SPEC §4b): shots leave bent toward the assist
	# mark so near-misses connect. The mark is LOS-validated by AimSystem, so
	# magnetism can never curve a shot at a target behind cover (§4b hard
	# constraint). Horizontal bend is capped; ELEVATION is fully automatic —
	# facing has no vertical axis, so tanks below and planes above are reached
	# by the assist, not a pitch stick.
	var mark = aim.highlighted_target  # untyped: a mark freed this frame would
	                                   # error on a TYPED assign before the guard
	if is_instance_valid(mark) and player.global_position.distance_to(
			mark.global_position) <= Tuning.bullet_magnet_range:
		var to_target: Vector3 = \
				(mark.global_position - player.global_position).normalized()
		var flat_to := Vector3(to_target.x, 0.0, to_target.z)
		if flat_to.length() > 0.01:
			flat_to = flat_to.normalized()
			var bearing_err := atan2(dir.cross(flat_to).y, dir.dot(flat_to))
			var max_bend := deg_to_rad(Tuning.bullet_magnet_angle_deg)
			var bend := clampf(bearing_err * Tuning.bullet_magnetism, -max_bend, max_bend)
			var bent := dir.rotated(Vector3.UP, bend)
			var sin_p := to_target.y
			var cos_p := sqrt(maxf(1.0 - sin_p * sin_p, 0.0))
			dir = Vector3(bent.x * cos_p, sin_p, bent.z * cos_p)

	dir = _walk_barrel(dir)

	# clear of the WIDEST saucer's collider (a Mothership's rim is 1.82u), because
	# the bolt now grows forward from exactly here — see gun_tracer._make_bolt
	var muzzle := player.global_position + dir * Tuning.gun_muzzle_offset
	if not _stream_open:
		_stream_open = true
		Sfx.play("gun_start", muzzle)   # the spin-up, under the first round
	_last_shot = _now()
	Sfx.play("gun", muzzle, randf_range(0.94, 1.06))  # jitter or 10 rounds/s reads as a buzzer
	var tracer := _next_tracer()
	tracer.activate(muzzle, dir, player)
	_flash.global_position = muzzle
	_flash_t = Tuning.gun_muzzle_flash_s


## THE BARREL WALK (2026-07-28 user call: "the aim should travel — each bullet
## moved within the cone from the last bullet's fired aim, like a machinegunner
## whose barrel moves through the cone bullet by bullet, not one side, fire, the
## other side, fire"). Three lines of behaviour:
##   · step — a small random nudge from wherever the last shot went, so
##     consecutive rounds are always NEIGHBOURS;
##   · recentre — a gentle pull back toward the aim line, so the walk can't do a
##     drunkard's escape and camp the rim of the cone;
##   · clamp — the cone is still an absolute limit, so nothing changes about how
##     accurate the weapon is, only about the ORDER the rounds arrive in.
func _walk_barrel(dir: Vector3) -> Vector3:
	var cone := deg_to_rad(Tuning.gun_spread_deg)
	if cone <= 0.0:
		return dir
	_barrel += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * cone * Tuning.gun_spread_step
	_barrel *= Tuning.gun_spread_recentre
	if _barrel.length() > cone:
		_barrel = _barrel.normalized() * cone
	return _offset_dir(dir, _barrel)


## Apply a (yaw, pitch) offset in the frame of `dir`. Rotations rather than a
## tangent nudge so the result is exact at any cone size.
func _offset_dir(dir: Vector3, off: Vector2) -> Vector3:
	var right := dir.cross(Vector3.UP)
	if right.length() < 0.01:
		right = dir.cross(Vector3.RIGHT)
	right = right.normalized()
	var up := right.cross(dir).normalized()
	return dir.rotated(up, off.x).rotated(right, off.y).normalized()


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _next_tracer() -> Node3D:
	for t in _tracers:
		if not t.visible:
			return t
	return _tracers[0]  # stream outran the pool — steal the oldest


func _on_tracer_hit(hit_position: Vector3, collider: Object) -> void:
	_spawn_spark(hit_position)
	var node := collider as Node
	if node and node.is_in_group("targets") and node.has_method("take_hit"):
		node.take_hit(Tuning.gun_damage, player, "machine_gun")  # kill credit (3.4)


func _spawn_spark(spark_position: Vector3) -> void:
	for p in _sparks:
		if not p.emitting:
			p.global_position = spark_position
			p.restart()
			return
	_sparks[0].global_position = spark_position
	_sparks[0].restart()
