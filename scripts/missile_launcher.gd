extends Node
## Missile launcher (LIFTED): tap to fire at the locked target (dumbfire
## straight if nothing is locked). Pooled missiles + explosion bursts
## (PERFORMANCE.md). Silent for now — audio waits for 4.2.
## Input buffered in _process; _physics_process consumes.

const MISSILE_SCENE := preload("res://scenes/weapons/missile.tscn")
const POOL_SIZE := 6
const EXPLOSION_POOL := 3
const MUZZLE_OFFSET := 2.5

var missiles := 0

var _want_fire := false
var _cooldown := 0.0
var _missiles: Array[Node3D] = []
var _explosions: Array[CPUParticles3D] = []

@onready var player: CharacterBody3D = get_parent()
@onready var aim: Node = get_parent().get_node("AimSystem")
@onready var missile_label: Label = get_node("../AimSystem/UI/MissileLabel")


func _ready() -> void:
	missiles = Tuning.missile_start_count
	_update_label()

	for i in POOL_SIZE:
		var m: Node3D = MISSILE_SCENE.instantiate()
		m.top_level = true
		m.exploded.connect(_on_exploded)
		add_child(m)
		m.deactivate()
		_missiles.append(m)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.35, 0.35, 0.35)
	var burst_mat := StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.albedo_color = Color(1.0, 0.6, 0.2)
	burst_mesh.material = burst_mat
	for i in EXPLOSION_POOL:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 32
		p.lifetime = 0.5
		p.spread = 180.0
		p.initial_velocity_min = 12.0
		p.initial_velocity_max = 30.0
		p.gravity = Vector3.ZERO
		p.mesh = burst_mesh
		p.top_level = true
		add_child(p)
		_explosions.append(p)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("fire_missile"):
		_want_fire = true


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _want_fire:
		_want_fire = false
		if player.is_wrecked():
			return
		if missiles > 0 and _cooldown == 0.0:
			_fire()
			_cooldown = Tuning.missile_cooldown


func _fire() -> void:
	if not Tuning.infinite_ammo:
		missiles -= 1
	_update_label()

	var dir: Vector3 = aim.aim_dir
	var target: Node3D = aim.locked_target if is_instance_valid(aim.locked_target) else null
	var missile := _next_missile()
	missile.activate(player.global_position + dir * MUZZLE_OFFSET, dir, target, player)


func _next_missile() -> Node3D:
	for m in _missiles:
		if not m.visible:
			return m
	return _missiles[0]


func _on_exploded(explode_position: Vector3, collider: Object) -> void:
	for p in _explosions:
		if not p.emitting:
			p.global_position = explode_position
			p.restart()
			break

	var node := collider as Node
	if node and node.has_method("missile_blocked") and node.missile_blocked():
		return  # shield ate it — boom played above, nothing gets through
	if node and node.is_in_group("targets") and node.has_method("take_hit"):
		node.take_hit(Tuning.missile_damage)
		# missile = small stagger + decaying speed dip, damage w/o control loss
		# (GAME_SPEC); gun stays chip-only. Guards keep bare dummies valid.
		if node is Node3D and node.has_method("apply_shove"):
			var away: Vector3 = node.global_position - explode_position
			if away.length() > 0.01:
				node.apply_shove(away.normalized() * Tuning.missile_stagger)
		if node.has_method("apply_speed_penalty"):
			node.apply_speed_penalty(Tuning.weapon_hit_speed_penalty)


## Missile crate pickup (2.2): refill toward the cap.
func add_missiles(amount: int) -> void:
	missiles = mini(missiles + amount, Tuning.missile_cap)
	_update_label()


func _update_label() -> void:
	missile_label.text = "MSL ∞" if Tuning.infinite_ammo else "MSL %d" % missiles
