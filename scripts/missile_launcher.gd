extends Node
## Missile launcher (LIFTED): fires at the assist mark under the nose
## (dumbfire straight when nothing is marked). Pooled missiles + explosion
## bursts (PERFORMANCE.md). Silent for now — audio waits for 4.2.
##
## Since 3.3 a REGULAR SLOT ITEM (WEAPONS_SPEC §2.1): granted with real ammo
## by abducting the right military vehicle, fires on RB only while it owns the
## offensive slot, and the slot empties at zero — no fallback weapon.
## Input buffered in _process; _physics_process consumes.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const MISSILE_SCENE := preload("res://scenes/weapons/missile.tscn")
const POOL_SIZE := 12   # doubled: one pull now launches a PAIR (2026-07-27)
const EXPLOSION_POOL := 3
const MUZZLE_OFFSET := 2.5

var _want_fire := false
var _cooldown := 0.0
var _missiles: Array[Node3D] = []
var _explosions: Array[CPUParticles3D] = []
var _burst_mat: StandardMaterial3D
var _tinted := false     # identity paint applied yet? (see machine_gun — the
                         # owner isn't registered with GameState at _ready)

@onready var player: CharacterBody3D = get_parent()
@onready var aim: Node = get_parent().get_node("AimSystem")
@onready var slots: Node = get_parent().get_node("ItemSlots")


func _ready() -> void:
	for i in POOL_SIZE:
		var m: Node3D = MISSILE_SCENE.instantiate()
		m.top_level = true
		m.exploded.connect(_on_exploded)
		add_child(m)
		m.deactivate()
		_missiles.append(m)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.35, 0.35, 0.35)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(1.0, 0.6, 0.2)
	burst_mesh.material = _burst_mat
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
	# held, not tapped: RT is the one trigger, so a loaded launcher hoses at
	# its own cooldown for as long as you hold it (and as long as it lasts)
	_want_fire = Input.is_action_pressed("fire_gun")


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _want_fire and slots.offensive_is("missile") \
			and not player.is_wrecked() and _cooldown == 0.0:
		_fire()
		_cooldown = Tuning.missile_cooldown


func _fire() -> void:
	slots.consume_offensive()
	if not _tinted:
		_tinted = true
		var c := ArtPipeline.body_color(player)
		for m in _missiles:
			m.set_look(c)
		_burst_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.4)

	var dir: Vector3 = aim.aim_dir
	# point-and-shoot (AIMING_SPEC §4/§6): the LOS-validated assist mark is the
	# missile's launch target — no lock-on state, just "what the nose is on".
	# Homing stays weak and drops the target when cover breaks LOS (missile.gd).
	var target: Node3D = null
	if Tuning.missile_point_and_shoot and is_instance_valid(aim.highlighted_target):
		target = aim.highlighted_target

	# TNG fires them in PAIRS (2026-07-27 user call): missile_salvo torpedoes for
	# the ONE round consumed above. #0 flies the normal lazy pursuit; every one
	# after it is WILD — off the aim line, blind for half a second, then a hard
	# swoop back onto the same target. Same target, two arrival angles.
	var right := dir.cross(Vector3.UP)
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	var muzzle := player.global_position + dir * MUZZLE_OFFSET
	var n: int = maxi(Tuning.missile_salvo, 1)
	for i in n:
		# spread the tubes across the nose: -half .. +half
		var lateral := 0.0 if n < 2 else (float(i) / float(n - 1) - 0.5) * Tuning.missile_spread
		var missile := _next_missile()
		missile.activate(muzzle + right * lateral, dir, target, player, i > 0)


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
		node.take_hit(Tuning.missile_damage, player)  # kill credit (3.4)
		# missile = small stagger + decaying speed dip, damage w/o control loss
		# (GAME_SPEC); gun stays chip-only. Guards keep bare dummies valid.
		if node is Node3D and node.has_method("apply_shove"):
			var away: Vector3 = node.global_position - explode_position
			if away.length() > 0.01:
				node.apply_shove(away.normalized() * Tuning.missile_stagger)
		if node.has_method("apply_speed_penalty"):
			node.apply_speed_penalty(Tuning.weapon_hit_speed_penalty)
