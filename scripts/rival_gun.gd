extends Node
## Rival machine gun (1.8) — same pooled tracers and activate() contract as the
## player's gun (LIFT_MAP §5d/§5e), driven by the brain instead of input: the
## rival script hands it a target (or null = hold fire) and it fires in bursts
## with deliberate aim error — moderate, misses often (GAME_SPEC §14).
## Since 3.6: if the owner has an ItemSlots sibling (rival saucers), the gun is
## slot-gated and pays ammo per shot — rivals arm themselves by abduction,
## same economy as the player. PLANES have no slots and keep infinite ammo
## (ground forces live outside the item economy). Silent — audio waits for 4.2.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const TRACER_SCENE := preload("res://scenes/weapons/gun_tracer.tscn")
const TRACER_POOL := 12
const SPARK_POOL := 4

var _target: Node3D = null
var _cooldown := 0.0
var _burst_left := 0.0   # s left in the current burst
var _rest_left := 0.0    # s of trigger discipline between bursts
## Same stream grammar as the player's gun (2026-08-01 sound punch-up): spin-up
## under the first round of a burst, wind-down tail when the burst dies.
var _stream_open := false
var _last_shot := -10.0

var _tracers: Array[Node3D] = []
var _sparks: Array[CPUParticles3D] = []
var _spark_mat: StandardMaterial3D
var _tinted := false     # identity paint applied to the pool yet? (see machine_gun)

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node_or_null("ItemSlots")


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


## Weapon paint (H6, HARVEST_SPEC §10 — supersedes the 2026-07-27 identity
## paint): a rival's machine gun is the SAME green as yours. "Who is shooting
## me" retired in favour of "what is being fired at me" — dodge or eat it.
func _apply_identity() -> void:
	_tinted = true
	var c := ArtPipeline.weapon_color("machine_gun")
	for t in _tracers:
		t.set_look(c)
	_spark_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.55)


## Brain interface: a valid target = shoot at it (burst pattern applies);
## null = hold fire and reset the trigger.
func set_target(target: Node3D) -> void:
	if target == null and _target != null:
		_burst_left = 0.0
		_rest_left = 0.0
	_target = target


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _stream_open and _now() - _last_shot > 1.2 / Tuning.gun_fire_rate:
		_stream_open = false
		Sfx.play("gun_tail", body.global_position)
	if not is_instance_valid(_target):
		return
	if body.has_method("is_stunned") and body.is_stunned():
		return  # EMP'd (2026-07-31): the burst holds until the electronics reboot
	if _slots != null and not _slots.offensive_is("machine_gun"):
		return  # slot-gated (3.6): dry or holding something else = no fire

	if _burst_left > 0.0:
		_burst_left -= delta
		if _burst_left <= 0.0:
			_rest_left = Tuning.rival_gun_rest_s
		elif _cooldown == 0.0:
			_fire()
			_cooldown = 1.0 / Tuning.gun_fire_rate
	else:
		_rest_left -= delta
		if _rest_left <= 0.0:
			_burst_left = Tuning.rival_gun_burst_s


func _fire() -> void:
	if _slots != null:
		_slots.consume_offensive()
	if not _tinted:
		_apply_identity()
	var dir: Vector3 = (_target.global_position - body.global_position).normalized()
	# deliberate scatter ON TOP of the gun's own spread — the rival's whole
	# accuracy model; no target leading, so movers dodge naturally
	var error := Tuning.rival_aim_error_deg + Tuning.gun_spread_deg
	var perp := dir.cross(Vector3.UP)
	if perp.length() < 0.01:
		perp = dir.cross(Vector3.RIGHT)
	perp = perp.normalized().rotated(dir, randf() * TAU)
	dir = dir.rotated(perp, randf() * deg_to_rad(error)).normalized()

	var tracer := _next_tracer()
	var muzzle := body.global_position + dir * Tuning.gun_muzzle_offset
	tracer.activate(muzzle, dir, body)
	if not _stream_open:
		_stream_open = true
		Sfx.play("gun_start", muzzle)
	_last_shot = _now()
	Sfx.play("gun", muzzle, randf_range(0.94, 1.06))


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _next_tracer() -> Node3D:
	for t in _tracers:
		if not t.visible:
			return t
	return _tracers[0]


func _on_tracer_hit(hit_position: Vector3, collider: Object) -> void:
	for p in _sparks:
		if not p.emitting:
			p.global_position = hit_position
			p.restart()
			break
	var node := collider as Node
	if node and node.is_in_group("targets") and node.has_method("take_hit"):
		node.take_hit(Tuning.gun_damage, body, "machine_gun")  # kill credit (3.4)
