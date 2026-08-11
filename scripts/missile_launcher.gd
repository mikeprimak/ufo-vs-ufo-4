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
## THE MAGAZINE SHUFFLE (H6, HARVEST_SPEC §11.1): each torpedo grant is 3
## rounds, EXACTLY ONE of which is the lesser (wild) missile — its position
## rolled once per grant, never per shot. A per-shot 50/50 could make a pickup
## a dud twice over; the shuffle means you never know WHICH pull is the weak
## one, but the grant as a whole is never cheated. Rolled lazily on the first
## round of a fresh magazine (see _fire).
var _wild_at := -1
## Torpedoes waiting on their tube (2026-07-28): {t, target, index}. Dormant
## while missile_salvo is 1 (H6 — one projectile per pull); kept intact as the
## salvo's revive path.
var _pending: Array[Dictionary] = []
var _missiles: Array[Node3D] = []
var _explosions: Array[CPUParticles3D] = []
var _burst_mat: StandardMaterial3D
var _tinted := false     # identity paint applied yet? (see machine_gun — the
                         # owner isn't registered with GameState at _ready)

@onready var player: CharacterBody3D = get_parent()
@onready var aim: Node = get_parent().get_node("AimSystem")
@onready var slots: Node = get_parent().get_node("ItemSlots")
@onready var _energy: Node = get_parent().get_node_or_null("EnergySystem")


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
	# its own cooldown for as long as you hold it (and as long as it lasts).
	# ⚡ Energy mode: the torpedo gets its OWN trigger (RMB / RT) — five
	# functions need five inputs, and the gun keeps fire_gun.
	_want_fire = Input.is_action_pressed(
			"fire_torpedo" if Tuning.items_energy_based else "fire_gun")


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_run_pending(delta)
	if _want_fire and _loaded() \
			and not player.is_wrecked() and _cooldown == 0.0 \
			and not (player.has_method("is_stunned") and player.is_stunned()):
		_fire()
		_cooldown = Tuning.missile_cooldown


## ⚡ Energy mode: "loaded" means the battery can cover a torpedo. Pickup mode:
## the slot decides, as ever.
func _loaded() -> bool:
	if Tuning.items_energy_based:
		return _energy != null and _energy.can_pay(Tuning.energy_torpedo_cost)
	return slots.offensive_is("missile")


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
	# which round of the magazine is this? (0-based, read BEFORE the consume).
	# The first round of a fresh grant rolls the shuffle: one of the
	# item_missile_rounds pulls is the lesser missile, position unknowable.
	# In the sandbox ammo never drains, so every shot is "round 0" and the wild
	# odds collapse to 1-in-3 per pull — acceptable there.
	var wild := false
	if Tuning.items_energy_based:
		# ⚡ no magazine → no shuffle: every torpedo is the true round, priced in
		# energy. pay_fire is the cloak's fire-reveal chokepoint here.
		_energy.pay_fire(Tuning.energy_torpedo_cost)
	else:
		var shot_i: int = maxi(Tuning.item_missile_rounds - slots.offensive_ammo, 0)
		if shot_i == 0:
			_wild_at = randi() % maxi(Tuning.item_missile_rounds, 1)
		wild = shot_i == _wild_at
		slots.consume_offensive()
	if not _tinted:
		_tinted = true
		# H6 (HARVEST_SPEC §10): the torpedo is RED, whoever fires it — weapon
		# colour, not identity. The white-hot core is missile.gd's half.
		var c := ArtPipeline.weapon_color("missile")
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

	# ONE projectile per pull since H6 (§11.1 — the TNG pair is retired; the
	# salvo loop below survives as the revive path and does nothing at salvo 1).
	# Whether THIS pull is the lesser missile comes from the magazine shuffle,
	# not from a second tube: same wild flight (slow, off-line, lazy pursuit),
	# new reason to fly it.
	var n: int = maxi(Tuning.missile_salvo, 1)
	_launch(0, dir, target, wild)
	for i in range(1, n):
		_pending.append({
			"t": Tuning.missile_wild_delay_s * float(i),
			"target": target,
			"index": i,
		})


## One torpedo out of tube `index`. `wild` = the lesser missile (H6: decided by
## the magazine shuffle for tube 0; any revived extra tube is wild by nature).
func _launch(index: int, dir: Vector3, target: Node3D, wild := false) -> void:
	var right := dir.cross(Vector3.UP)
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	var n: int = maxi(Tuning.missile_salvo, 1)
	# spread the tubes across the nose: -half .. +half
	var lateral := 0.0 if n < 2 else (float(index) / float(n - 1) - 0.5) * Tuning.missile_spread
	var muzzle := player.global_position + dir * MUZZLE_OFFSET + right * lateral
	var is_wild := wild or index > 0
	_next_missile().activate(muzzle, dir, target, player, is_wild)
	# the lesser round thumps lower — the gamble is audible at the trigger
	Sfx.play("torpedo", muzzle, 0.92 if is_wild else 1.0)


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
		node.take_hit(Tuning.missile_damage, player, "missile")  # kill credit (3.4)
		# missile = small stagger + decaying speed dip, damage w/o control loss
		# (GAME_SPEC); gun stays chip-only. Guards keep bare dummies valid.
		if node is Node3D and node.has_method("apply_shove"):
			var away: Vector3 = node.global_position - explode_position
			if away.length() > 0.01:
				node.apply_shove(away.normalized() * Tuning.missile_stagger)
		if node.has_method("apply_speed_penalty"):
			node.apply_speed_penalty(Tuning.weapon_hit_speed_penalty)
