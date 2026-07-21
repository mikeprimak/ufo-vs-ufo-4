extends CharacterBody3D
## Player saucer — omnidirectional twin-stick movement, fixed hover height.
## NO facing, no turn-to-face, ever (GAME_SPEC §4): push a direction = move that
## direction on screen. Analog throttle = stick magnitude. Zero input = hover.
## Written fresh for the arena; the donor's flight model is excluded (LIFT_MAP §6).

const RAY_UP := 60.0                     # terrain probe span above/below the saucer
const RAY_DOWN := 120.0

var _move_input := Vector2.ZERO          # buffered in _process, consumed in physics
var _bob_time := 0.0

@onready var _visual: Node3D = $Visual


func _process(_delta: float) -> void:
	# get_vector applies the per-action deadzone and caps magnitude at 1,
	# so analog creep (small tilt = slow) comes through unmodified.
	_move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _physics_process(delta: float) -> void:
	# --- Horizontal: camera is fixed-orientation, so input maps straight to world XZ.
	var desired := Vector3(_move_input.x, 0.0, _move_input.y) * Tuning.max_move_speed
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if _move_input.length_squared() < 0.001:
		flat *= exp(-Tuning.stop_damping * delta)  # crisp stop — hover, no drift
	else:
		flat = flat.move_toward(desired, Tuning.move_accel * delta)

	# --- Vertical: hold hover_height above whatever terrain is below (contour-follow).
	var ground_y := _probe_ground_y()
	var lift := 0.0
	if not is_nan(ground_y):
		var target_y := ground_y + Tuning.hover_height
		lift = (target_y - global_position.y) * Tuning.terrain_follow_lerp

	velocity = Vector3(flat.x, lift, flat.z)
	move_and_slide()
	_update_visual(delta, flat)


func _probe_ground_y() -> float:
	# NAN = nothing below (off an edge); caller holds current height.
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


func _update_visual(delta: float, flat_vel: Vector3) -> void:
	# Cosmetic only — lean into the travel direction; the body never rotates.
	var frac := flat_vel / Tuning.max_move_speed
	var tilt := deg_to_rad(Tuning.cosmetic_tilt_max_deg)
	var goal := Vector3(tilt * frac.z, 0.0, -tilt * frac.x)
	_visual.rotation = _visual.rotation.lerp(goal, 1.0 - exp(-8.0 * delta))
	# Idle hover bob, fading out with speed so travel stays clean.
	_bob_time += delta
	var bob_scale: float = 1.0 - 0.7 * clampf(frac.length(), 0.0, 1.0)
	_visual.position.y = Tuning.hover_bob_amplitude * bob_scale \
			* sin(TAU * Tuning.hover_bob_hz * _bob_time)
