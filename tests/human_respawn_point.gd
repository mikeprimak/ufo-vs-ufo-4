extends Node3D
## TEST fixture (3.2 swipe practice): endlessly respawns a human at this
## node's position, a beat after each abduction. Pool-NEUTRAL inside a match:
## each replacement is a brand-new human materialized from nowhere, so it
## refunds the +1 the abduction just drained (scores still tally — farming
## the fixture is the point, it's practice).

const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")

@export var respawn_delay := 2.0

var _human: Node3D = null
var _was_alive := false
var _cd := 0.0


func _process(delta: float) -> void:
	if is_instance_valid(_human):
		_was_alive = true
		return
	if _was_alive:  # just got voomped — start the beat, keep the pool honest
		_was_alive = false
		_cd = respawn_delay
		if GameState.match_running:
			GameState.humans_remaining += 1
			GameState.changed.emit()
	_cd -= delta
	if _cd <= 0.0:
		_human = HUMAN_SCENE.instantiate()
		add_child(_human)
		_human.global_position = global_position
