extends Node3D
## Swipe practice sandbox (3.2): a parked rival (hold_position) hovers over a
## human spawn point that respawns endlessly — fly through the rival while its
## catch is mid-transit to practice the steal, as many times as you like.
## Spawn point/delay are TEST scaffolding, not gameplay numbers.

const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const SPAWN_POINT := Vector3(0.0, 0.06, -20.0)  # directly under the parked rival
const RESPAWN_DELAY := 2.0                       # s after each abduction — a beat to reset your approach

var _human: Node3D = null
var _was_alive := false
var _respawn_cd := 0.0


func _process(delta: float) -> void:
	if is_instance_valid(_human):
		_was_alive = true
		return
	if _was_alive:  # just got voomped (by either saucer) — start the beat
		_was_alive = false
		_respawn_cd = RESPAWN_DELAY
	_respawn_cd -= delta
	if _respawn_cd <= 0.0:
		_human = HUMAN_SCENE.instantiate()
		add_child(_human)
		_human.global_position = SPAWN_POINT
