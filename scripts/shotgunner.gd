extends "res://scripts/human.gd"
## Shotgunner (1.9 — GAME_SPEC §9): an ARMED human — the fun choice: abduct it
## (neutralize + score, exactly like any human — it inherits human.gd, so the
## beam/rise/voomp all just work) or shoot it (one hit, no score). Root is a
## StaticBody3D so bullets connect; it joins BOTH groups: "humans" (grabbable,
## via super) and "targets" (shootable/lockable — the §6a "or ground target").
## Fires a pellet cone up at the player at close range: hovering low over one
## mid-dwell is exactly the §6-beam vulnerable moment. Silent (4.2).

const TRACER_SCENE := preload("res://scenes/weapons/gun_tracer.tscn")

var _fire_cd := 0.0
var _dead := false

var _pellets: Array[Node3D] = []

@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	super()
	add_to_group("targets")
	for i in Tuning.shotgunner_pellets + 1:
		var t: Node3D = TRACER_SCENE.instantiate()
		t.top_level = true
		t.hit.connect(_on_pellet_hit)
		add_child(t)
		t.deactivate()
		_pellets.append(t)
	_fire_cd = randf() * Tuning.shotgunner_fire_interval  # desync a group
	# IT DOES NOT RUN (2026-08-10). It patrols like everyone else, but a nearby
	# abduction does not scatter it — this is the one abductable that shoots
	# back (§9), and a gunman who flees is simply a different character. The
	# contrast is also the read: when the field bolts, the one still standing
	# there is the one about to shoot you.
	panics = false


## Being taken is a personal defeat for the one abductable that could fight back.
func voice_lines() -> Array:
	return Lines.SHOTGUNNER


## Shot = dead, no score for anyone. Grabbing is the scoring route (§9).
func take_hit(_damage: float, _attacker: Node = null, _weapon := "") -> void:
	if _dead or _beaming:
		return
	_dead = true
	remove_from_group("targets")
	remove_from_group("humans")
	_shape.set_deferred("disabled", true)
	_body.visible = false
	queue_free()


## Grabbed: stop being a threat mid-rise — no shooting on the way up, and
## bullets pass through (you can't "steal" a kill from someone's beam).
func begin_abduct(puller: Node3D) -> void:
	super(puller)
	remove_from_group("targets")
	_shape.set_deferred("disabled", true)


func _physics_process(delta: float) -> void:
	if _dead or _beaming or _dropping:
		return
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	if _fire_cd > 0.0:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or (player.has_method("is_wrecked") and player.is_wrecked()):
		return
	if player.has_method("is_cloaked") and player.is_cloaked():
		return  # the cloak (4.4) blinds ground forces too
	var to_p := player.global_position - global_position
	if to_p.length() > Tuning.shotgunner_range:
		return
	_fire_cd = Tuning.shotgunner_fire_interval
	# one volley: a cone of pellets — some hit, some don't, that's the spread
	var dir := to_p.normalized()
	var muzzle := global_position + Vector3.UP * 1.4 + dir * 0.6
	for i in Tuning.shotgunner_pellets:
		var d := dir
		var perp := d.cross(Vector3.UP)
		if perp.length() < 0.01:
			perp = d.cross(Vector3.RIGHT)
		perp = perp.normalized().rotated(d, randf() * TAU)
		d = d.rotated(perp, randf() * deg_to_rad(Tuning.shotgunner_spread_deg)).normalized()
		_next_pellet().activate(muzzle, d, self)


func _next_pellet() -> Node3D:
	for t in _pellets:
		if not t.visible:
			return t
	return _pellets[0]


func _on_pellet_hit(_hit_position: Vector3, collider: Object) -> void:
	var node := collider as Node
	if node and node.is_in_group("targets") and node.has_method("take_hit"):
		node.take_hit(Tuning.shotgunner_pellet_damage, self)  # unregistered — kills credit nobody
