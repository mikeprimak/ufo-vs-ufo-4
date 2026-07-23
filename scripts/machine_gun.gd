extends Node
## Machine gun (LIFTED from the racer, GAME_SPEC §10): hold-to-fire stream
## along the aim line. Tracers and hitsparks are pooled up front
## (PERFORMANCE.md — no spawn/free during play). Silent for now — all audio
## waits for 4.2 (placeholder SFX rejected in playtest).
##
## The DEFAULT weapon: never runs out of ammo — each shot costs ENERGY off the
## shared boost/shield gauge instead (one meter for everything you hold down).
## Overheating locks the trigger for the stall, same as boost and shield.
## RT is the only fire button: a loaded pickup weapon takes the trigger, and
## the gun quietly takes it back when that weapon runs dry.
## Input buffered in _process; _physics_process fires.

const TRACER_SCENE := preload("res://scenes/weapons/gun_tracer.tscn")
const TRACER_POOL := 24
const SPARK_POOL := 8
const MUZZLE_OFFSET := 2.0  # spawn just outside the saucer's own collider

var _firing := false
var _cooldown := 0.0
var _tracers: Array[Node3D] = []
var _sparks: Array[CPUParticles3D] = []

@onready var player: CharacterBody3D = get_parent()
@onready var aim: Node = get_parent().get_node("AimSystem")
@onready var boost: Node = get_parent().get_node("HeatBoost")
@onready var pickup_weapon: Node = get_parent().get_node("MissileLauncher")
@onready var ammo_label: Label = get_node("../AimSystem/UI/AmmoLabel")


func _ready() -> void:
	_update_label()

	for i in TRACER_POOL:
		var t: Node3D = TRACER_SCENE.instantiate()
		t.top_level = true
		t.hit.connect(_on_tracer_hit)
		add_child(t)
		t.deactivate()
		_tracers.append(t)

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.12, 0.12, 0.12)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color = Color(1.0, 0.95, 0.6)
	spark_mesh.material = spark_mat
	for i in SPARK_POOL:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 14
		p.lifetime = 0.25
		p.spread = 180.0
		p.initial_velocity_min = 8.0
		p.initial_velocity_max = 18.0
		p.gravity = Vector3.ZERO
		p.mesh = spark_mesh
		p.top_level = true
		add_child(p)
		_sparks.append(p)


func _process(_delta: float) -> void:
	_firing = Input.is_action_pressed("fire_gun")


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_update_label()
	if player.is_wrecked():
		return
	if pickup_weapon.has_ammo():
		return  # a loaded pickup owns the trigger
	if boost.overheat_left > 0.0:
		return  # stalled: no gun either — one meter, one penalty
	if _firing and _cooldown == 0.0:
		_fire()
		_cooldown = 1.0 / Tuning.gun_fire_rate


func _fire() -> void:
	boost.add_heat(Tuning.gun_heat_per_shot)

	var dir: Vector3 = aim.aim_dir
	# bullet magnetism (AIMING_SPEC §4b): shots leave bent toward the assist
	# mark so near-misses connect. The mark is LOS-validated by AimSystem, so
	# magnetism can never curve a shot at a target behind cover (§4b hard
	# constraint). Horizontal bend is capped; ELEVATION is fully automatic —
	# facing has no vertical axis, so tanks below and planes above are reached
	# by the assist, not a pitch stick.
	var mark: Node3D = aim.highlighted_target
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

	# real-gun spread: each shot smeared inside a narrow cone — reads as a
	# stream, and at range the scatter gives grazing hits on movers
	if Tuning.gun_spread_deg > 0.0:
		var perp := dir.cross(Vector3.UP)
		if perp.length() < 0.01:
			perp = dir.cross(Vector3.RIGHT)
		perp = perp.normalized().rotated(dir, randf() * TAU)
		dir = dir.rotated(perp, randf() * deg_to_rad(Tuning.gun_spread_deg)).normalized()

	var tracer := _next_tracer()
	tracer.activate(player.global_position + dir * MUZZLE_OFFSET, dir, player)


func _next_tracer() -> Node3D:
	for t in _tracers:
		if not t.visible:
			return t
	return _tracers[0]  # stream outran the pool — steal the oldest


func _on_tracer_hit(hit_position: Vector3, collider: Object) -> void:
	_spawn_spark(hit_position)
	var node := collider as Node
	if node and node.is_in_group("targets") and node.has_method("take_hit"):
		node.take_hit(Tuning.gun_damage)


func _spawn_spark(spark_position: Vector3) -> void:
	for p in _sparks:
		if not p.emitting:
			p.global_position = spark_position
			p.restart()
			return
	_sparks[0].global_position = spark_position
	_sparks[0].restart()


## Active-weapon readout: whichever weapon currently owns RT. The gun is the
## floor you always fall back to, so it shows infinite.
func _update_label() -> void:
	var text := "MSL %d" % pickup_weapon.missiles if pickup_weapon.has_ammo() else "GUN ∞"
	if text != ammo_label.text:  # only touch the Label when it actually changed
		ammo_label.text = text
