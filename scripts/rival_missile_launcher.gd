extends Node
## Rival missile launcher (3.6) — the brain-driven mirror of the player's
## missile_launcher.gd: same pooled missile.tscn (weak, slow, LOS-dropping),
## same slot gating and per-shot ammo cost, but fired by an AI decision
## instead of input. Firing cadence lives in the brain (rival_missile_interval
## — slower than the player's trigger so a loaded rival is dangerous, not a
## turret). Silent — audio waits for Phase 6.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const MISSILE_SCENE := preload("res://scenes/weapons/missile.tscn")
const POOL_SIZE := 6    # doubled with the salvo (2026-07-27) — rivals fire pairs too
const EXPLOSION_POOL := 2
const MUZZLE_OFFSET := 2.5

var _missiles: Array[Node3D] = []
var _explosions: Array[CPUParticles3D] = []
var _burst_mat: StandardMaterial3D
var _tinted := false
var _pending: Array[Dictionary] = []    # delayed second tube — see the player's launcher

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")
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


## The rival's copy of the magazine shuffle (H6, HARVEST_SPEC §11.1) — you face
## the weapon you use, so a rival's torpedo grant must gamble exactly like
## yours: 3 rounds, one lesser missile, position rolled per grant.
var _wild_at := -1


## Brain interface: fire one at the target if the slot allows it.
func try_fire(target: Node3D) -> void:
	if not _slots.offensive_is("missile") or not is_instance_valid(target):
		return
	var wild := false
	if Tuning.items_energy_based:
		# ⚡ the torpedo pays its own, bigger price — consume_offensive is the
		# gun's till in this mode (see rival_slots). No magazine, no shuffle.
		if _energy != null:
			_energy.pay_fire(Tuning.energy_torpedo_cost)
	else:
		var shot_i: int = maxi(Tuning.item_missile_rounds - _slots.offensive_ammo, 0)
		if shot_i == 0:
			_wild_at = randi() % maxi(Tuning.item_missile_rounds, 1)
		wild = shot_i == _wild_at
		_slots.consume_offensive()
	if not _tinted:
		_tinted = true      # H6: torpedo RED (weapon colour, HARVEST_SPEC §10)
		var c := ArtPipeline.weapon_color("missile")
		for m in _missiles:
			m.set_look(c)
		_burst_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.4)
	# one projectile per pull since H6 (§11.1); the salvo loop is the pair's
	# revive path and does nothing at salvo 1
	var n: int = maxi(Tuning.missile_salvo, 1)
	_launch(0, target, wild)
	for i in range(1, n):
		_pending.append({"t": Tuning.missile_wild_delay_s * float(i), "target": target,
				"index": i})


func _physics_process(delta: float) -> void:
	if _pending.is_empty():
		return
	var still: Array[Dictionary] = []
	for p in _pending:
		p["t"] -= delta
		if p["t"] > 0.0:
			still.append(p)
		elif not body.is_wrecked() and is_instance_valid(p["target"]):
			_launch(p["index"], p["target"])
	_pending = still


## One torpedo out of tube `index`, aimed from wherever the saucer is right now.
## `wild` = the lesser missile (H6: the magazine shuffle's call for tube 0).
func _launch(index: int, target: Node3D, wild := false) -> void:
	var dir := (target.global_position - body.global_position).normalized()
	var right := dir.cross(Vector3.UP)
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	var n: int = maxi(Tuning.missile_salvo, 1)
	var lateral := 0.0 if n < 2 else (float(index) / float(n - 1) - 0.5) * Tuning.missile_spread
	var muzzle := body.global_position + dir * MUZZLE_OFFSET + right * lateral
	var is_wild := wild or index > 0
	_next_missile().activate(muzzle, dir, target, body, is_wild)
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
		return  # a shield ate it — boom played above, nothing gets through
	if node and node.is_in_group("targets") and node.has_method("take_hit"):
		node.take_hit(Tuning.missile_damage, body, "missile")  # kill credit (3.4)
		if node is Node3D and node.has_method("apply_shove"):
			var away: Vector3 = node.global_position - explode_position
			if away.length() > 0.01:
				node.apply_shove(away.normalized() * Tuning.missile_stagger)
		if node.has_method("apply_speed_penalty"):
			node.apply_speed_penalty(Tuning.weapon_hit_speed_penalty)
