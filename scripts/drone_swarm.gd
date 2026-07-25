extends Node
## Drone swarm (4.2 — WEAPONS_SPEC §2.3): RB releases four mini-copies of the
## owner's saucer that FOLLOW it — damage travels with you, so bringing the
## swarm to bear means closing distance. Drones lase nearby enemies and die to
## fire or a ram (drone.gd). One script serves player and rival: in the
## "player" group RB deploys (input buffered in _process); the rival brain
## calls deploy() after paying the slot itself.
##
## Entity budgets (§2.3, BOTH load-bearing on integrated graphics): the
## ~15s lifetime lives here; the global owner cap of two is enforced at the
## beam's grant routing (tractor_beam.gd + GameState.drone_owners) — holding
## the item unfired counts, so has_live() below is half of that census.

const DRONE_SCENE := preload("res://scenes/weapons/drone.tscn")

var _queued := false
var _life := 0.0
var _spin := 0.0
var _drones: Array[Node3D] = []

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")


func _ready() -> void:
	for i in Tuning.drone_count:
		var d: Node3D = DRONE_SCENE.instantiate()
		d.top_level = true
		add_child(d)
		d.setup(body)
		_drones.append(d)


func _process(_delta: float) -> void:
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun"):
		_queued = true


func _physics_process(delta: float) -> void:
	var want := _queued
	_queued = false
	if want and _slots.offensive_is("drone_swarm") and not body.is_wrecked():
		_slots.consume_offensive()
		deploy()

	if not has_live():
		return
	_life -= delta
	if _life <= 0.0 or body.is_wrecked():
		# lifetime expiry (§2.3) — and a wrecked owner takes its swarm with it
		# (a leaderless formation orbiting a crash site reads as a bug)
		for d in _drones:
			if d.active:
				d.expire()
		return
	_spin += deg_to_rad(Tuning.drone_orbit_deg) * delta
	for i in _drones.size():
		if not _drones[i].active:
			continue
		var ang := _spin + TAU * float(i) / float(_drones.size())
		var point := body.global_position + Vector3(
				cos(ang) * Tuning.drone_orbit_radius,
				Tuning.drone_hover_lift,
				sin(ang) * Tuning.drone_orbit_radius)
		_drones[i].fly_toward(point, delta)


## Release the swarm (the slot was already paid). Re-deploying while drones
## still fly refreshes the formation: dead drones return, the clock resets.
func deploy() -> void:
	_life = Tuning.drone_lifetime
	for d in _drones:
		d.activate(body.global_position)


## The cap census (GameState.drone_owners) and the rival's "am I armed" check.
func has_live() -> bool:
	for d in _drones:
		if d.active:
			return true
	return false
