extends Node
## Decoy — defensive slot item (4.4, WEAPONS_SPEC §3.6): deploys one
## patrolling copy of the owner's saucer (decoy.gd — the body does the work).
## One decoy per owner, pooled; re-deploying while it still flies moves the
## patrol here and refreshes it. High value, low cost: the owner's own mesh,
## no new assets, and it pollutes the information layer.

const DECOY_SCENE := preload("res://scenes/weapons/decoy.tscn")

var _decoy: Node3D

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	_decoy = DECOY_SCENE.instantiate()
	_decoy.top_level = true
	add_child(_decoy)
	_decoy.setup(body)


## Deploy (from the defensive slot): the copy DROPS OUT FROM UNDER YOU and then
## runs off to one side (2026-07-31 round 5 user spec — supersedes round 4's
## appears-beside-you, which superseded round 3's behind-you). Behind was off
## screen entirely; beside was visible but it was a SPAWN — two saucers that were
## never one. Underneath is a launch: the copy is inside your hull, sinks out of
## it, and only then separates, so for half a second there is genuinely one
## saucer where there are two. decoy.gd owns the emerge; this just picks the side.
## The side is rolled per deploy — a decoy that always came out the left would
## just be read as an item tell.
func activate() -> void:
	var side := body.global_transform.basis.x
	side.y = 0.0
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	if randf() < 0.5:
		side = -side
	_decoy.activate(body.global_position, side)
