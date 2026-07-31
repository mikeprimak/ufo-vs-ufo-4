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


## Deploy (from the defensive slot): the copy peels away BEHIND you — spawning
## it at your exact position parked a solid body inside your collider, and the
## contact resolution read as a ram (2026-07-31 user report: "when I launch a
## decoy, my ship tilts / wobbles"). 6u clears the widest hull pairing.
func activate() -> void:
	var back := body.global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	_decoy.activate(body.global_position + back * 6.0)
