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
var look_rate := 0.0                     # abs smoothed yaw rate, deg/s — camera reads it

var _move_input := Vector2.ZERO          # buffered in _process, consumed in physics
var _look_stick := Vector2.ZERO
var _look_vel := Vector2.ZERO            # smoothed stick look rate (deg/s) — eases in/out
var _mouse_delta := Vector2.ZERO         # buffered raw mouse motion
var _bob_time := 0.0
var _wobble_timer := 0.0                 # counts down to the next wobble
var _wobble_t := 0.0                     # time inside the current wobble
var _wobble_axis := 0.0                  # random horizontal tilt axis, radians
var _speed_ramp := 1.0                   # rolling re-start after regen/relocate — never a dead stop

@onready var _visual: Node3D = $Visual
@onready var _lights: Node3D = $Visual/Lights
@onready var _shadow: MeshInstance3D = $Shadow
@onready var _aim: Node = $AimSystem
@onready var _health: Node = $Health
@onready var _col: CollisionShape3D = $CollisionShape3D
@onready var _hp_label: Label = $AimSystem/UI/HealthLabel


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_health.died.connect(_on_died)
	_health.regenerated.connect(_on_regenerated)
	_health.health_changed.connect(_on_health_changed)
	_on_health_changed(Tuning.max_health)


## Body-level damage entry (§5b pattern: weapons talk to the body, the body
## forwards to its components — they never probe for a Health node).
func take_hit(damage: float) -> void:
	_health.take_hit(damage)


func is_wrecked() -> bool:
	return _health.wrecked


## Universal fallback teleport (LIFTED shape, §3e): control stays live, speed
## ramps back up rather than dead-stopping. Donor's yaw arg dropped — facing
## is aim here, so we keep whatever way the player was looking.
func relocate_to(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_speed_ramp = Tuning.relocate_start_speed_scale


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
	if _health.wrecked:  # exploding — the world keeps running, we sit out the downtime
		velocity = Vector3.ZERO
		look_rate = 0.0
		return
	if _speed_ramp < 1.0:  # rolling re-start over relocate_time_cost (donor shape)
		_speed_ramp = move_toward(_speed_ramp, 1.0,
				delta * (1.0 - Tuning.relocate_start_speed_scale)
				/ maxf(Tuning.relocate_time_cost, 0.001))

	var locked: Node3D = _aim.locked_target
	var desired := Vector3.ZERO
	if is_instance_valid(locked):
		# Z-target mode (GAME_SPEC §6a): auto-face the target; left stick is
		# TARGET-relative — fwd/back = close/retreat, left/right = orbit
		_apply_locked_look(locked, delta)
		var to_t := locked.global_position - global_position
		to_t.y = 0.0
		var dist := to_t.length()
		if dist > 0.01:
			var fwd := to_t / dist
			var tangent := fwd.cross(Vector3.UP)  # facing the target, this is "my right"
			# orbit is an angular rate around the target; cap the linear speed
			# so far targets don't turn the orbit into a slingshot
			var tangential := minf(deg_to_rad(Tuning.lock_orbit_speed_deg) * dist,
					Tuning.strafe_speed)
			desired = fwd * -_move_input.y * Tuning.max_move_speed \
					+ tangent * _move_input.x * tangential
	else:
		_apply_look(delta)
		# --- Horizontal: input is facing-relative (x = strafe, y = fwd/back).
		var flat_basis := Basis(Vector3.UP, rotation.y)
		desired = flat_basis * Vector3(_move_input.x * Tuning.strafe_speed,
				0.0, _move_input.y * Tuning.max_move_speed)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if _move_input.length_squared() < 0.001:
		# linear ease to rest — constant decel, no asymptotic crawl-then-snap
		flat = flat.move_toward(Vector3.ZERO, Tuning.stop_decel * delta)
	else:
		flat = flat.move_toward(desired * _speed_ramp, Tuning.move_accel * delta)

	# --- Vertical: hold hover_height above whatever terrain is below (contour-follow).
	var ground_y := _probe_ground_y()
	var lift := 0.0
	if not is_nan(ground_y):
		var target_y := ground_y + Tuning.hover_height
		lift = (target_y - global_position.y) * Tuning.terrain_follow_lerp

	velocity = Vector3(flat.x, lift, flat.z)
	move_and_slide()

	# blob shadow: pinned to the ground under the saucer — grounds the hover
	if is_nan(ground_y):
		_shadow.visible = false
	else:
		_shadow.visible = true
		_shadow.global_position = Vector3(
				global_position.x, ground_y + 0.03, global_position.z)

	_update_visual(delta, flat)


## Right stick / mouse: yaw turns the whole body (camera follows behind);
## pitch is stored for the camera rig + aim — the saucer itself stays level.
func _apply_look(delta: float) -> void:
	var curved := Vector2.ZERO
	if _look_stick.length() > 0.0:
		curved = _look_stick.normalized() \
				* pow(_look_stick.length(), Tuning.look_response_exponent)
	# aim-assist magnetism (1.4): the look slows while a target is under your
	# sights, so the crosshair "sticks" as it sweeps across — generous free-fire
	var assist := 1.0
	if is_instance_valid(_aim.highlighted_target):
		assist = 1.0 - Tuning.aim_assist_magnetism
	# settle-lerp on the turn RATE (donor trick, applied to look): the turn
	# eases up to speed and eases to rest — smooth, controllable, no snap
	var desired := Vector2(curved.x * Tuning.look_yaw_speed_deg,
			curved.y * Tuning.look_pitch_speed_deg) * Tuning.aim_sensitivity * assist
	_look_vel = _look_vel.lerp(desired, 1.0 - exp(-Tuning.look_settle_lerp * delta))
	look_rate = absf(_look_vel.x)
	var yaw_delta := -deg_to_rad(_look_vel.x) * delta
	var pitch_delta := -deg_to_rad(_look_vel.y) * delta
	# mouse: applied raw — mouse users supply their own smoothing
	yaw_delta += -_mouse_delta.x * deg_to_rad(Tuning.mouse_look_deg_per_px) \
			* Tuning.aim_sensitivity * assist
	pitch_delta += -_mouse_delta.y * deg_to_rad(Tuning.mouse_look_deg_per_px) \
			* Tuning.aim_sensitivity * assist
	_mouse_delta = Vector2.ZERO

	rotation.y = wrapf(rotation.y + yaw_delta, -PI, PI)
	look_pitch = clampf(look_pitch + pitch_delta,
			deg_to_rad(Tuning.look_pitch_min_deg), deg_to_rad(Tuning.look_pitch_max_deg))


## Locked: the saucer turns itself to face the target (yaw + aim pitch) at a
## snappy-but-not-instant rate. The right stick is the target switcher while
## locked (AimSystem reads it), so free-look input is paused here.
func _apply_locked_look(locked: Node3D, delta: float) -> void:
	var to_t := locked.global_position - global_position
	var target_yaw := atan2(-to_t.x, -to_t.z)  # facing is -Z
	var max_step := deg_to_rad(Tuning.lock_auto_face_deg) * delta
	var prev_yaw := rotation.y
	rotation.y = rotate_toward(rotation.y, target_yaw, max_step)
	# camera lag keys off look_rate — feed it the real auto-face turn rate so
	# the swing-behind still breathes during hard orbits
	look_rate = rad_to_deg(absf(angle_difference(prev_yaw, rotation.y))) / maxf(delta, 0.001)

	var flat_d := Vector2(to_t.x, to_t.z).length()
	var target_pitch := clampf(atan2(to_t.y, maxf(flat_d, 0.01)),
			deg_to_rad(Tuning.look_pitch_min_deg), deg_to_rad(Tuning.look_pitch_max_deg))
	look_pitch = move_toward(look_pitch, target_pitch, max_step)

	_mouse_delta = Vector2.ZERO  # free-look paused while locked
	_look_vel = Vector2.ZERO


## Wreck: the saucer vanishes into the burst (Health plays it) — collision off
## so nothing bumps an invisible ghost during the downtime. No fade-to-black.
func _on_died() -> void:
	_visual.visible = false
	_shadow.visible = false
	_col.set_deferred("disabled", true)


func _on_regenerated() -> void:
	_visual.visible = true
	_shadow.visible = true
	_col.set_deferred("disabled", false)
	_speed_ramp = Tuning.relocate_start_speed_scale  # rolling re-start, never a dead stop


func _on_health_changed(health: float) -> void:
	_hp_label.text = "HP %d" % maxi(int(ceilf(health)), 0)


func _probe_ground_y() -> float:
	# NAN = nothing below (off an edge); caller holds current height.
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


func _update_visual(delta: float, flat_vel: Vector3) -> void:
	# The saucer stays FLAT in travel — no lean, no bank (user call). Feel
	# lives in the hover bob + an occasional gentle wobble (also user calls).
	_bob_time += delta
	var speed_frac: float = clampf(flat_vel.length() / Tuning.max_move_speed, 0.0, 1.0)
	var bob_scale: float = 1.0 - 0.7 * speed_frac
	_visual.position.y = Tuning.hover_bob_amplitude * bob_scale \
			* sin(TAU * Tuning.hover_bob_hz * _bob_time)

	# rim lights spin lazily — idle personality
	_lights.rotate_y(deg_to_rad(Tuning.rim_spin_deg) * delta)

	# occasional wobble: a damped tilt around a random horizontal axis —
	# a little idle personality, settling flat on its own
	_wobble_timer -= delta
	if _wobble_timer <= 0.0:
		_wobble_timer = randf_range(Tuning.wobble_interval_min, Tuning.wobble_interval_max)
		_wobble_t = 0.0
		_wobble_axis = randf() * TAU
	_wobble_t += delta
	var wob := deg_to_rad(Tuning.wobble_amp_deg) \
			* sin(TAU * Tuning.wobble_hz * _wobble_t) * exp(-Tuning.wobble_decay * _wobble_t)
	_visual.rotation = Vector3(wob * cos(_wobble_axis), 0.0, wob * sin(_wobble_axis))
