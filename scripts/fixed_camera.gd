extends Camera3D
## Fixed-orientation follow camera (GAME_SPEC §5). Follows the target's position
## with a small lag; orientation is set ONCE in _ready and never changes —
## "push left = go left on screen" must always hold. Angle/distance lifted from
## the racer (Tuning.cam_*).

@export var target_path: NodePath

var _target: Node3D
var _offset: Vector3


func _ready() -> void:
	_target = get_node(target_path)
	fov = Tuning.cam_fov
	_offset = Vector3(0.0, Tuning.cam_height, Tuning.cam_distance)
	global_position = _target.global_position + _offset
	look_at(_target.global_position, Vector3.UP)  # the only orientation write, ever


func _physics_process(delta: float) -> void:
	var goal := _target.global_position + _offset
	var weight := 1.0 - exp(-delta / maxf(Tuning.cam_lag, 0.001))
	global_position = global_position.lerp(goal, weight)
