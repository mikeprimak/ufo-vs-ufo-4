extends Node
## Drone swarm (4.2 — WEAPONS_SPEC §2.3, 2026-07-24 playtest retune): RB
## releases drone_count mini-copies of the owner's saucer ONE BY ONE out of
## the hull's underside (drone_release_interval apart). They buzz around the
## owner chaotically and fight until spent — each drone dies to one hit, one
## ram, or its own empty magazine (drone.gd); there is NO swarm lifetime
## anymore (user ruling — the shot budget bounds the entities instead).
## One script serves player and rival: in the "player" group RB deploys
## (input buffered in _process); the rival brain calls deploy() after paying
## the slot itself.
##
## The global owner cap of two (§2.3) is enforced at the beam's grant routing
## (tractor_beam.gd + GameState.drone_owners) — holding the item unfired
## counts, and has_live() below is the flying half of that census.

const DRONE_SCENE := preload("res://scenes/weapons/drone.tscn")
const RELEASE_DROP := 1.5     # drones emerge this far below the hull

var _queued := false
var _release_left := 0        # drones still waiting to exit the hull
var _release_cd := 0.0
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
	if want and _slots.offensive_is("drone_swarm") and not body.is_wrecked() \
			and not (body.has_method("is_stunned") and body.is_stunned()):
		_slots.consume_offensive()
		deploy()

	if _release_left <= 0:
		return
	if body.is_wrecked():
		_release_left = 0  # the hull that was releasing them is gone
		return
	_release_cd -= delta
	if _release_cd > 0.0:
		return
	_release_cd = Tuning.drone_release_interval
	for d in _drones:
		if not d.active:
			d.activate(body.global_position + Vector3.DOWN * RELEASE_DROP)
			break
	_release_left -= 1


## Start the staggered release (the slot was already paid). Re-deploying
## while drones still fly just tops the swarm back up — active drones keep
## their magazines; only hull slots with a dead drone re-release.
func deploy() -> void:
	_release_left = Tuning.drone_count
	_release_cd = 0.0


## The owner's weapons exclude its own drones from their flight rays (the
## swarm hunts the owner's TARGET now — without this it soaks the stream).
func drone_rids() -> Array[RID]:
	var out: Array[RID] = []
	for d in _drones:
		out.append(d.get_rid())
	return out


## The cap census (GameState.drone_owners) and the rival's "am I armed"
## check — a swarm still exiting the hull counts.
func has_live() -> bool:
	return live_count() > 0


## How many drones this swarm still has in the world, counting the ones queued
## to come out of the hull. The HUD shows this (2026-07-29 user report: "how do
## drones work? it's not clear in game") — pressing RB emptied the slot and then
## nothing on screen said anything more about it, so the four seconds of release
## and muster before the swarm engages read as the button having done nothing.
func live_count() -> int:
	var n := _release_left
	for d in _drones:
		if d.active:
			n += 1
	return n
