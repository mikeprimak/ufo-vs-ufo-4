extends Node
## Mine — defensive slot item (4.4, WEAPONS_SPEC §3.3): dropped in place,
## hovers, stays put, detonates when ANY saucer comes near. CLEARLY visible by
## design (§3.3 — area denial, not ambush): a dark sphere with a blinking
## beacon in its owner's identity colour. mine_pool live mines per owner; a
## further deploy recycles the oldest — the entity budget.
##
## 2026-07-27 USER RETUNE — the mine is now genuinely DANGEROUS TERRAIN:
## trigger radius nearly doubled (9u), blast reach nearly doubled (14u), and
## OWNER IMMUNITY IS GONE. Whoever wanders in sets it off and eats it, the
## person who dropped it included. mine_arm_s is the only grace: leave before
## it wakes up. That makes a dropped mine a commitment instead of a free
## trailing weapon, and turns a mined lane into ground both of you must respect.
## Kill credit still goes to the owner (a self-kill credits nobody — Health
## ignores attacker == victim). Code-built, pooled, no lights (PERFORMANCE.md).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const BLINK_HZ := 2.5

var _mines: Array[Node3D] = []      # visual roots, pooled
var _armed: Array[float] = []       # per-mine arm countdown; INF = inactive
var _next := 0                      # recycle cursor
var _burst: CPUParticles3D
var _burst_mat: StandardMaterial3D
var _beacon_mats: Array[StandardMaterial3D] = []
var _blink_t := 0.0
var _color := Color(1.0, 0.15, 0.1)   # owner identity, resolved on first deploy
var _tinted := false

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	for i in Tuning.mine_pool:
		var root := Node3D.new()
		root.top_level = true
		root.visible = false
		var shell := MeshInstance3D.new()
		var shell_mesh := SphereMesh.new()
		shell_mesh.radius = 0.55
		shell_mesh.height = 1.1
		var shell_mat := StandardMaterial3D.new()
		shell_mat.albedo_color = Color(0.16, 0.16, 0.18)
		shell_mat.metallic = 0.6
		shell_mesh.material = shell_mat
		shell.mesh = shell_mesh
		root.add_child(shell)
		var beacon := MeshInstance3D.new()
		var beacon_mesh := SphereMesh.new()
		beacon_mesh.radius = 0.16
		beacon_mesh.height = 0.32
		var beacon_mat := StandardMaterial3D.new()
		beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beacon_mat.albedo_color = Color(1.0, 0.15, 0.1)
		beacon_mesh.material = beacon_mat
		beacon.mesh = beacon_mesh
		beacon.position.y = 0.6
		root.add_child(beacon)
		_beacon_mats.append(beacon_mat)
		add_child(root)
		_mines.append(root)
		_armed.append(INF)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.3, 0.3, 0.3)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(1.0, 0.55, 0.2)
	burst_mesh.material = _burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 32
	_burst.lifetime = 0.5
	_burst.spread = 180.0
	_burst.initial_velocity_min = 12.0
	_burst.initial_velocity_max = 30.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)


## Deploy (from the defensive slot): drop a mine right here, hovering where
## the saucer was. Inert for mine_arm_s so you can leave without eating it.
func activate() -> void:
	if not _tinted:
		_tinted = true      # identity paint (2026-07-27): whose mine is this?
		_color = ArtPipeline.body_color(body)
		_burst_mat.albedo_color = _color.lerp(Color(1, 1, 1), 0.4)
	var i := _next
	_next = (_next + 1) % _mines.size()
	_mines[i].global_position = body.global_position
	_mines[i].visible = true
	_armed[i] = Tuning.mine_arm_s
	Sfx.play("mine_drop", _mines[i].global_position)


func _process(delta: float) -> void:
	# the deliberate visibility (§3.3): beacons blink in unison, readable far off
	_blink_t += delta
	var on := 0.5 + 0.5 * signf(sin(TAU * BLINK_HZ * _blink_t))
	for m in _beacon_mats:
		m.albedo_color = _color.lerp(Color(1, 1, 1), 0.55 * on)


func _physics_process(delta: float) -> void:
	for i in _mines.size():
		if not _mines[i].visible:
			continue
		if _armed[i] > 0.0:
			if _armed[i] != INF:
				_armed[i] = maxf(_armed[i] - delta, 0.0)
			continue
		# armed: ANY saucer in trigger range sets it off — including the one that
		# dropped it (2026-07-27 ruling; no `e == body` skip here on purpose)
		for c in GameState.combatants():
			var e := c as Node3D
			if e == null or not is_instance_valid(e):
				continue
			if e.has_method("is_wrecked") and e.is_wrecked():
				continue
			if _mines[i].global_position.distance_to(e.global_position) \
					<= Tuning.mine_trigger_radius:
				_detonate(i)
				break


func _detonate(i: int) -> void:
	var at: Vector3 = _mines[i].global_position
	_mines[i].visible = false
	_armed[i] = INF
	_burst.global_position = at
	_burst.restart()
	Sfx.play("boom", at, 1.1, 0.85)
	for c in GameState.combatants():
		var e := c as Node3D
		# no owner exemption in the blast either — your own mine hurts you
		if e == null or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		var out := e.global_position - at
		var d := out.length()
		if d > Tuning.mine_radius:
			continue
		out.y = 0.0
		out = out.normalized() if out.length() > 0.01 else Vector3.FORWARD
		# missile-class hit: a shield absorbs it and pops (3.3 rule)
		if not (e.has_method("missile_blocked") and e.missile_blocked()) \
				and e.has_method("take_hit"):
			e.take_hit(Tuning.mine_damage, body)  # kill credit → the owner
		if e.has_method("apply_shove"):
			e.apply_shove(out * Tuning.mine_knockback)
