extends CharacterBody3D
## Rival brawler (step 1.8 — GAME_SPEC §14): hunts the shared human pool AND
## fights, built on the 1.7 dummy-saucer physical skeleton (hover + Health +
## shove/slam-window) with a brain on top. Three states re-picked at a slow
## think tick: HUNT (fly over the nearest human — the shared TractorBeam does
## the dwell-and-grab), FIGHT (orbit the player, burst-fire with aim error,
## occasional full-speed ram charge), FLEE (low health — run for humans to eat;
## no auto-heal since 3.4). Moderate skill, beatable, imperfect on purpose (no target
## leading, slow think tick, aim scatter). Wrecking it spills carried humans —
## the beam's own drop-on-wreck (§7 symmetry). If this is fun, the game works.

enum State { HUNT, FIGHT, FLEE }

## TEST scaffolding (swipe_test): park at spawn — the brain never runs, so no
## hunting, no gun, no rams. Hover, the shared beam, and the swipe dive stay
## live: a stationary abduction dummy to practice the steal on.
@export var hold_position := false

const RAY_UP := 60.0
const RAY_DOWN := 120.0
const ARRIVE_RADIUS := 1.0    # inside this the goal counts as reached (dwell hover)
const SLOW_RADIUS := 8.0      # arrival ease-in starts here — the creep-over-a-human
const FLEE_SNACK_CLEARANCE := 25.0  # fleeing food runs skip humans this close to the threat

var _state := State.HUNT
var _think_cd := 0.0
var _goal := Vector3.ZERO           # xz goal the steering flies toward
var _face_target: Node3D = null     # face this while set (FIGHT); else face travel
var _orbit_sign := 1.0              # strafe direction around the player
var _orbit_dist := 0.0              # current weave radius (rerolled around rival_orbit_dist)
var _orbit_flip_cd := 0.0           # counts down to the next weave/reversal
var _fight_t := 0.0                 # s spent in the current fight bout
var _reengage_cd := 0.0             # after breaking off, proximity alone won't re-engage
var _ram_cd := 0.0                  # counts down to the next ram charge
var _ram_left := 0.0                # > 0 = mid-lunge at full speed
var _flat := Vector3.ZERO           # intent velocity (knockback rides separately)
var _knockback := Vector3.ZERO
var _ram_window := 0.0              # s in which a wall contact = slammed (1.7 rule)
var _ram_hit_cd := 0.0              # s between rams WE deal (mirror of player's)
var _swipe_dive_t := 0.0            # counts down; > 0 = auto dive-under mid-swipe-pass (3.2)
var _swipe_dive_len := 1.0          # this dive's full arc duration (fitted to the pass)

@onready var _visual: Node3D = $Visual
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _health: Node = $Health
@onready var _gun: Node = $RivalGun
@onready var _beam: Node3D = $TractorBeam


func _ready() -> void:
	_health.died.connect(_on_died)
	_health.regenerated.connect(_on_regenerated)
	_goal = global_position
	_ram_cd = Tuning.rival_ram_interval * randf_range(0.5, 1.0)  # desync multiple rivals


## Body-level contracts (§5b pattern) — weapons, rams, and the beam talk to
## the body; it forwards to components. `attacker` (3.4) feeds kill credit.
func take_hit(damage: float, attacker: Node = null) -> void:
	# provocation: a hit re-arms the fight (clears the bout timer and the
	# break-off cooldown) — you can't snipe a disengaged rival for free
	_fight_t = 0.0
	_reengage_cd = 0.0
	_health.take_hit(damage, attacker)


func is_wrecked() -> bool:
	return _health.wrecked


## Health yield (3.3): the shared beam heals rivals off humans exactly like
## the player — symmetric economy.
func heal(amount: float) -> void:
	_health.heal(amount)


func apply_shove(impulse: Vector3) -> void:
	_knockback += impulse
	_ram_window = Tuning.ram_kill_window  # any shove opens the slam window (1.7)


## Swipe dive-under (3.2, mirror of the player's): automatic glide-under for
## the pass, duration fitted to it. Steering/AI goals stay live throughout.
func swipe_dive(duration: float = -1.0) -> void:
	if _swipe_dive_t > 0.0:
		return
	_swipe_dive_len = duration if duration > 0.0 else Tuning.swipe_dive_min_s
	_swipe_dive_t = _swipe_dive_len


func is_swipe_diving() -> bool:
	return _swipe_dive_t > 0.0


func _physics_process(delta: float) -> void:
	if _health.wrecked:
		velocity = Vector3.ZERO
		_gun.set_target(null)
		return

	if not hold_position:
		_think_cd -= delta
		if _think_cd <= 0.0:
			_think_cd = Tuning.rival_think_interval
			_think()

	_ram_cd = maxf(_ram_cd - delta, 0.0)
	_ram_left = maxf(_ram_left - delta, 0.0)
	_ram_window = maxf(_ram_window - delta, 0.0)
	_ram_hit_cd = maxf(_ram_hit_cd - delta, 0.0)
	_knockback *= exp(-Tuning.knockback_decay * delta)

	# steer toward the goal with arrival ease (the creep that lets dwell build)
	var max_speed := Tuning.max_move_speed * Tuning.rival_speed_scale
	if _ram_left > 0.0:
		max_speed = Tuning.max_move_speed  # the lunge is the one full-speed moment
	var to_goal := _goal - global_position
	to_goal.y = 0.0
	var dist := to_goal.length()
	var desired := Vector3.ZERO
	if dist > ARRIVE_RADIUS:
		desired = to_goal / dist * max_speed * clampf(dist / SLOW_RADIUS, 0.2, 1.0)
	_flat = _flat.move_toward(desired, Tuning.rival_accel * delta)

	# hover: hold height above terrain, same probe as the player
	_swipe_dive_t = maxf(_swipe_dive_t - delta, 0.0)
	var ground_y := _probe_ground_y()
	var lift := 0.0
	if not is_nan(ground_y):
		var target_y := ground_y + Tuning.hover_height
		var follow := Tuning.terrain_follow_lerp
		if _swipe_dive_t > 0.0:
			# swipe dive-under (§4.3) — same fitted sin-arc glide as the player's
			var arc := sin(PI * (1.0 - _swipe_dive_t / _swipe_dive_len))
			target_y -= Tuning.swipe_dive_depth * arc
			follow = Tuning.swipe_dive_lerp
		lift = (target_y - global_position.y) * follow

	velocity = Vector3(_flat.x, lift, _flat.z) + _knockback
	var pre_slide_speed := Vector3(velocity.x, 0.0, velocity.z).length()
	move_and_slide()
	_handle_contacts(pre_slide_speed)
	if _health.wrecked:
		return  # slammed to death this frame

	_apply_facing(delta)


## Brain tick — cheap and infrequent (5 Hz). Imperfection is the design:
## decisions lag, aim scatters, and there is no target leading.
func _think() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var player_alive: bool = is_instance_valid(player) \
			and player.has_method("is_wrecked") and not player.is_wrecked()
	var player_dist := global_position.distance_to(player.global_position) \
			if player_alive else INF

	_reengage_cd = maxf(_reengage_cd - Tuning.rival_think_interval, 0.0)

	# state pick, with hysteresis on both the fight range and the flee health
	if _health.health <= Tuning.rival_flee_health:
		_state = State.FLEE
	elif _state == State.FLEE:
		if _health.health >= Tuning.rival_recover_health:
			_state = State.HUNT
	elif _state == State.FIGHT:
		_fight_t += Tuning.rival_think_interval
		if not player_alive or player_dist > Tuning.rival_disengage_range:
			_state = State.HUNT
		elif _fight_t >= Tuning.rival_fight_commit_s and _nearest_human() != null:
			# the bout is over — this is an abduction race, not a deathmatch:
			# break off and go steal humans (fights resolve instead of orbiting
			# forever; getting hit re-provokes via take_hit)
			_state = State.HUNT
			_reengage_cd = Tuning.rival_reengage_cd
	elif player_alive and player_dist < Tuning.rival_engage_range \
			and _reengage_cd == 0.0:
		_state = State.FIGHT
		_fight_t = 0.0
		_orbit_sign = 1.0 if randf() < 0.5 else -1.0
		_orbit_dist = Tuning.rival_orbit_dist
		_orbit_flip_cd = 0.0

	match _state:
		State.HUNT:
			_face_target = null
			_gun.set_target(null)
			var human := _nearest_human()
			if human:
				_goal = human.global_position
			elif global_position.distance_to(_goal) < SLOW_RADIUS:
				# pool empty near us — loiter somewhere new
				var a := randf() * TAU
				_goal = Vector3(cos(a), 0.0, sin(a)) * Tuning.rival_wander_radius
		State.FIGHT:
			_face_target = player
			# weave: reroll the ring radius + sometimes reverse direction, so
			# the duel breathes instead of settling into a fixed circle
			_orbit_flip_cd -= Tuning.rival_think_interval
			if _orbit_flip_cd <= 0.0:
				_orbit_flip_cd = Tuning.rival_orbit_flip_s * randf_range(0.5, 1.5)
				_orbit_dist = Tuning.rival_orbit_dist * randf_range(
						1.0 - Tuning.rival_orbit_jitter, 1.0 + Tuning.rival_orbit_jitter)
				if randf() < 0.5:
					_orbit_sign = -_orbit_sign
			# duel ring: hold orbit distance, drifting sideways around the player
			var away := global_position - player.global_position
			away.y = 0.0
			if away.length() < 0.01:
				away = Vector3.FORWARD
			away = away.normalized()
			var tangent := away.cross(Vector3.UP) * _orbit_sign
			var orbit_step := deg_to_rad(Tuning.rival_orbit_deg) \
					* Tuning.rival_think_interval * _orbit_dist
			_goal = player.global_position + away * _orbit_dist \
					+ tangent * orbit_step
			if _ram_left > 0.0:
				_goal = player.global_position  # mid-lunge: straight at them
			elif _ram_cd == 0.0:
				_ram_cd = Tuning.rival_ram_interval
				_ram_left = Tuning.rival_ram_charge_s
			# shoot only when roughly facing the player, in range, with clear air
			_gun.set_target(player if _can_shoot(player, player_dist) else null)
		State.FLEE:
			_face_target = null
			_gun.set_target(null)
			_ram_left = 0.0
			# no auto-heal (3.4): the only way back up is EATING — run for the
			# nearest human that isn't at the player's feet, and the shared
			# beam heals on the way through (recover threshold ends the flee)
			var snack := _flee_snack(player if player_alive else null)
			if snack != null:
				_goal = snack.global_position
			elif player_alive:
				var flee_dir := global_position - player.global_position
				flee_dir.y = 0.0
				if flee_dir.length() < 0.01:
					flee_dir = Vector3.FORWARD
				_goal = global_position + flee_dir.normalized() * 30.0


func _can_shoot(player: Node3D, dist: float) -> bool:
	if dist > Tuning.rival_gun_range:
		return false
	var to_p := player.global_position - global_position
	var fwd := -transform.basis.z
	if fwd.angle_to(to_p) > deg_to_rad(Tuning.rival_fire_cone_deg):
		return false
	# clear air: don't hose a wall between us (checked at think rate, not per shot)
	var query := PhysicsRayQueryParameters3D.create(
			global_position, player.global_position, 0xFFFFFFFF, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == player


func _nearest_human() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for h in get_tree().get_nodes_in_group("humans"):
		var h3 := h as Node3D
		if h3 == null:
			continue
		var d := global_position.distance_squared_to(h3.global_position)
		if d < best_d:
			best = h3
			best_d = d
	return best


## Fleeing food run (3.4): recovery means abducting now, so pick the nearest
## human comfortably clear of the threat — a snack at the player's feet is not
## an escape route.
func _flee_snack(threat: Node3D) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for h in get_tree().get_nodes_in_group("humans"):
		var h3 := h as Node3D
		if h3 == null:
			continue
		if threat != null \
				and h3.global_position.distance_to(threat.global_position) < FLEE_SNACK_CLEARANCE:
			continue
		var d := global_position.distance_squared_to(h3.global_position)
		if d < best_d:
			best = h3
			best_d = d
	return best


## Facing: toward the duel target while fighting (the gun needs it), else
## toward travel. Turn rate capped — slower than the player's look on purpose.
func _apply_facing(delta: float) -> void:
	var face_dir := Vector3.ZERO
	if is_instance_valid(_face_target):
		face_dir = _face_target.global_position - global_position
	elif _flat.length() > 1.0:
		face_dir = _flat
	if face_dir.length() < 0.01:
		return
	var target_yaw := atan2(-face_dir.x, -face_dir.z)  # facing is -Z
	rotation.y = rotate_toward(rotation.y, target_yaw,
			deg_to_rad(Tuning.rival_turn_deg) * delta)


## Contacts (1.7 rules, mirrored from the player): saucer hit at speed = ram
## dealt; wall hit while our shove window is live = we got slammed.
func _handle_contacts(speed: float) -> void:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider()
		if other and other.has_method("apply_shove"):
			_try_ram(other, col.get_normal(), speed)
		elif _ram_window > 0.0 and absf(col.get_normal().y) < 0.5:
			_ram_window = 0.0
			take_hit(Tuning.ram_wall_damage)
			return


func _try_ram(other: Node, normal: Vector3, speed: float) -> void:
	if _ram_hit_cd > 0.0:
		return
	# a swipe pass is NOT a collision (§4.2/§4.3) — mirror of the player's guard
	if _swipe_dive_t > 0.0 \
			or (other.has_method("is_swipe_diving") and other.is_swipe_diving()):
		return
	var frac := clampf(speed / Tuning.max_move_speed, 0.0, 1.0)
	if frac < Tuning.ram_min_speed_frac:
		return
	_ram_hit_cd = Tuning.ram_cooldown
	var dir := Vector3(-normal.x, 0.0, -normal.z)
	if dir.length() < 0.01 and other is Node3D:
		dir = other.global_position - global_position
		dir.y = 0.0
	if dir.length() < 0.01:
		return
	dir = dir.normalized()
	other.apply_shove(dir * Tuning.ram_knockback * frac)
	if other.has_method("take_hit"):
		other.take_hit(Tuning.ram_damage, self)  # attribution: a slam kill inside the window credits us
	apply_shove(-dir * Tuning.ram_knockback * frac * Tuning.ram_reaction_frac)


func _on_died() -> void:
	_knockback = Vector3.ZERO
	_ram_window = 0.0
	_ram_left = 0.0
	_swipe_dive_t = 0.0
	_visual.visible = false
	_shape.set_deferred("disabled", true)


func _on_regenerated() -> void:
	# respawn (3.4): come back at the arena point farthest from living enemies,
	# fresh goals. Legacy scenes (no markers) regen in place, as before.
	var point := GameState.respawn_point_for(self)
	if point != Vector3.INF:
		global_position = point
		_flat = Vector3.ZERO
		_goal = point
	_visual.visible = true
	_shape.set_deferred("disabled", false)
	_state = State.HUNT  # fresh saucer, fresh priorities


func _probe_ground_y() -> float:
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = _probe_excludes()
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


## Mirror of the player's: saucer hulls never read as ground, or the hover
## would yank a diving thief up into the victim it's passing under.
func _probe_excludes() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	for s in GameState.combatants():
		var b := s as CollisionObject3D
		if b != null and b != self and is_instance_valid(b):
			out.append(b.get_rid())
	return out
