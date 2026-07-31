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
## Torpedoes waiting on their tube (2026-07-28): {t, target, index}. The pair no
## longer leaves in the same instant — see _fire.
var _pending: Array[Dictionary] = []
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
	_run_pending(delta)
	if _want_fire and slots.offensive_is("missile") \
			and not player.is_wrecked() and _cooldown == 0.0 \
			and not (player.has_method("is_stunned") and player.is_stunned()):
		_fire()
		_cooldown = Tuning.missile_cooldown


## The delayed tubes. Each one launches from where the saucer is NOW and along
## the aim line it has NOW — that is the point of a second tube rather than a
## second barrel: the ship has moved and turned a little in the interval, so the
## two torpedoes leave on visibly different lines even before either corrects.
## A dead shooter's pending tube is dropped (no ghost launches off a wreck).
func _run_pending(delta: float) -> void:
	if _pending.is_empty():
		return
	var still: Array[Dictionary] = []
	for p in _pending:
		p["t"] -= delta
		if p["t"] > 0.0:
			still.append(p)
			continue
		if player.is_wrecked():
			continue
		if player.has_method("is_stunned") and player.is_stunned():
			continue  # the second tube is electronics too (2026-07-31 EMP)
		var dir: Vector3 = aim.aim_dir
		var target: Node3D = p["target"]
		if not is_instance_valid(target):
			target = null
		elif target.has_method("is_cloaked") and target.is_cloaked():
			target = null  # cloaked between the tubes — the second torpedo launches blind (2026-07-31)
		_launch(p["index"], dir, target)
	_pending = still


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
	# the ONE round consumed above. #0 leaves immediately on the normal lazy
	# pursuit; every one after it is WILD and QUEUED — 2026-07-28 user rework,
	# because two torpedoes leaving the same tube in the same frame, one of them
	# 40° off the nose, read as a faulty gun. They leave on their own beat now
	# (missile_wild_delay_s each), barely off the line, slow, and accelerate as
	# they correct. See missile.gd's header.
	var n: int = maxi(Tuning.missile_salvo, 1)
	_launch(0, dir, target)
	for i in range(1, n):
		_pending.append({
			"t": Tuning.missile_wild_delay_s * float(i),
			"target": target,
			"index": i,
		})


## One torpedo out of tube `index` (0 = the straight one, anything else wild).
func _launch(index: int, dir: Vector3, target: Node3D) -> void:
	var right := dir.cross(Vector3.UP)
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	var n: int = maxi(Tuning.missile_salvo, 1)
	# spread the tubes across the nose: -half .. +half
	var lateral := 0.0 if n < 2 else (float(index) / float(n - 1) - 0.5) * Tuning.missile_spread
	var muzzle := player.global_position + dir * MUZZLE_OFFSET + right * lateral
	_next_missile().activate(muzzle, dir, target, player, index > 0)
	# every tube thumps on ITS beat — the delayed second launch should be heard
	# as a second launch, exactly like it now reads
	Sfx.play("torpedo", muzzle, 1.0 if index == 0 else 0.92)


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
