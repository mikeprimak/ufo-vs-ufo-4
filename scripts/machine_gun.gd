extends Node
## Machine gun (LIFTED from the racer, GAME_SPEC §10): hold-to-fire stream
## along the aim line. Tracers and hitsparks are pooled up front
## (PERFORMANCE.md — no spawn/free during play). Silent for now — all audio
## waits for 4.2 (placeholder SFX rejected in playtest).
## Input buffered in _process; _physics_process fires.

const TRACER_SCENE := preload("res://scenes/weapons/gun_tracer.tscn")
const TRACER_POOL := 24
const SPARK_POOL := 8
const MUZZLE_OFFSET := 2.0  # spawn just outside the saucer's own collider

var ammo := 0

var _firing := false
var _cooldown := 0.0
var _tracers: Array[Node3D] = []
var _sparks: Array[CPUParticles3D] = []

@onready var player: CharacterBody3D = get_parent()
@onready var aim: Node = get_parent().get_node("AimSystem")
@onready var ammo_label: Label = get_node("../AimSystem/UI/AmmoLabel")


func _ready() -> void:
	ammo = Tuning.gun_start_ammo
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
	if player.is_wrecked():
		return
	if _firing and ammo > 0 and _cooldown == 0.0:
		_fire()
		_cooldown = 1.0 / Tuning.gun_fire_rate


func _fire() -> void:
	if not Tuning.infinite_ammo:
		ammo -= 1
	_update_label()

	var dir: Vector3 = aim.aim_dir
	# bullet magnetism (aim-assist layer): shots leave slightly bent toward the
	# locked — or red-highlighted — target, so near-misses connect (GAME_SPEC:
	# generous hits). Same slerp structure as the donor's stickiness bias.
	var mark: Node3D = aim.locked_target if is_instance_valid(aim.locked_target) \
			else aim.highlighted_target
	if is_instance_valid(mark):
		var to_target: Vector3 = \
				(mark.global_position - player.global_position).normalized()
		dir = dir.slerp(to_target, Tuning.bullet_magnetism)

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


## Ammo crate pickup (2.2): refill toward the cap.
func add_ammo(amount: int) -> void:
	ammo = mini(ammo + amount, Tuning.gun_ammo_cap)
	_update_label()


func _update_label() -> void:
	ammo_label.text = "GUN ∞" if Tuning.infinite_ammo else "GUN %d" % ammo
