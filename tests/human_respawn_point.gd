extends Node3D
## TEST fixture (3.2 swipe practice, swipe_test only): endlessly respawns a
## human at this node's position, a beat after each abduction — an infinite
## practice snack. (Its 2.3-era pool refund died with pool scoring at 3.4.)

const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")

@export var respawn_delay := 2.0

var _human: Node3D = null
var _was_alive := false
var _cd := 0.0


func _process(delta: float) -> void:
	if is_instance_valid(_human):
		_was_alive = true
		return
	if _was_alive:  # just got voomped — start the beat
		_was_alive = false
		_cd = respawn_delay
	_cd -= delta
	if _cd <= 0.0:
		_human = HUMAN_SCENE.instantiate()
		add_child(_human)
		_human.global_position = global_position
