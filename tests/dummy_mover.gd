extends StaticBody3D
## Test-scene dummy that patrols side to side — something for lock-on to track
## and for weapons (1.4) to lead. Static body is fine until things need physics.

@export var travel := 18.0    # half-span of the patrol, units
@export var period := 7.0     # seconds per full back-and-forth

var _t := 0.0
@onready var _origin: Vector3 = global_position


func _physics_process(delta: float) -> void:
	_t += delta
	global_position.x = _origin.x + travel * sin(TAU * _t / period)
