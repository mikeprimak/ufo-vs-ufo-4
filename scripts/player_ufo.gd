extends CharacterBody3D
## Player saucer — standard dual-stick 3D shooter controls on a hovering disc
## (CLAUDE.md load-bearing): left stick/WASD = move fwd/back + strafe relative
## to facing; right stick/mouse = look, turning saucer + camera together
## (facing = aim, unified). Fixed hover height above terrain, no manual
## altitude. Revised from the earlier omnidirectional scheme — hover, analog
## creep, terrain-follow, and cosmetic tilt kept.

const RAY_UP := 60.0                     # terrain probe span above/below the saucer
const RAY_DOWN := 120.0

var look_pitch := 0.0                    # rad; camera/aim pitch (the disc stays level)
var look_intent := Vector2.ZERO          # smoothed look input — the camera banks off .x

var _move_input := Vector2.ZERO          # buffered in _process, consumed in physics
var _look_stick := Vector2.ZERO
var _mouse_delta := Vector2.ZERO         # buffered raw mouse motion
var _bob_time := 0.0

@onready var _visual: Node3D = $Visual


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_delta += event.relative
	elif event.is_action_pressed("pause"):
		# until a real pause menu exists, Esc frees the mouse; click recaptures
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	# get_vector applies the per-action deadzone and caps magnitude at 1,
	# so analog creep (small tilt = slow) comes through unmodified.
	_move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_look_stick = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")


func _physics_process(delta: float) -> void:
	_apply_look(delta)

	# --- Horizontal: input is facing-relative (x = strafe, y = fwd/back).
	var flat_basis := Basis(Vector3.UP, rotation.y)
	var desired := flat_basis * Vector3(_move_input.x * Tuning.strafe_speed,
			0.0, _move_input.y * Tuning.max_move_speed)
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


## Right stick / mouse: yaw turns the whole body (camera follows behind);
## pitch is stored for the camera rig + aim — the saucer itself stays level.
func _apply_look(delta: float) -> void:
	var curved := Vector2.ZERO
	if _look_stick.length() > 0.0:
		curved = _look_stick.normalized() \
				* pow(_look_stick.length(), Tuning.look_response_exponent)
	var yaw_delta := -curved.x * deg_to_rad(Tuning.look_yaw_speed_deg) \
			* Tuning.aim_sensitivity * delta
	var pitch_delta := -curved.y * deg_to_rad(Tuning.look_pitch_speed_deg) \
			* Tuning.aim_sensitivity * delta
	# mouse: applied raw — mouse users supply their own smoothing
	yaw_delta += -_mouse_delta.x * deg_to_rad(Tuning.mouse_look_deg_per_px) \
			* Tuning.aim_sensitivity
	pitch_delta += -_mouse_delta.y * deg_to_rad(Tuning.mouse_look_deg_per_px) \
			* Tuning.aim_sensitivity
	_mouse_delta = Vector2.ZERO

	rotation.y = wrapf(rotation.y + yaw_delta, -PI, PI)
	look_pitch = clampf(look_pitch + pitch_delta,
			deg_to_rad(Tuning.look_pitch_min_deg), deg_to_rad(Tuning.look_pitch_max_deg))
	look_intent = look_intent.lerp(curved, 1.0 - exp(-8.0 * delta))


func _probe_ground_y() -> float:
	# NAN = nothing below (off an edge); caller holds current height.
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


func _update_visual(delta: float, flat_vel: Vector3) -> void:
	# Cosmetic only — lean into the travel direction, in the body's local frame
	# (the body yaws with look, so tilt rides on top of facing).
	var local_vel := flat_vel * Basis(Vector3.UP, rotation.y)
	var frac := local_vel / Tuning.max_move_speed
	var tilt := deg_to_rad(Tuning.cosmetic_tilt_max_deg)
	var goal := Vector3(tilt * frac.z, 0.0, -tilt * frac.x)
	_visual.rotation = _visual.rotation.lerp(goal, 1.0 - exp(-8.0 * delta))
	# Idle hover bob, fading out with speed so travel stays clean.
	_bob_time += delta
	var bob_scale: float = 1.0 - 0.7 * clampf(frac.length(), 0.0, 1.0)
	_visual.position.y = Tuning.hover_bob_amplitude * bob_scale \
			* sin(TAU * Tuning.hover_bob_hz * _bob_time)
