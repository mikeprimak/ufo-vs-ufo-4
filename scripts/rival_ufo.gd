extends CharacterBody3D
## Rival brawler (1.8, full brawl AI at 3.6 — GAME_SPEC §14): lives under the
## SAME economy as the player — spawns unarmed, arms itself only by abducting
## vehicles (ItemSlots + the shared beam's yield routing), and steals from
## beams on purpose. States re-picked at a slow think tick. Whisker avoidance
## steers around walls instead of grinding (the 3.6 nav fix). Moderate skill,
## beatable, imperfect on purpose (no target leading, slow think tick, aim
## scatter).
##
## ⚑ H8 — THE RIVALS PLAY THE HARVEST (HARVEST_SPEC §12, the largest single
## cost in the pivot and the one that decides whether the mode works). Two new
## states join the 3.6 trio:
##   · HARVEST — the default life: fill the hold (steal > arm when dry >
##     specimens). Fights still interrupt it, which is correct — killing a
##     loaded rival IS harvesting (§6.1).
##   · BANK — run for the mothership column and hold the beam. Entered when
##     the hold is FULL, when HURT with anything aboard (banking is the only
##     heal — a wounded rival that never banks simply dies), or when the
##     CLOCK is short and there is cargo to convert. Chased on a bank run, it
##     pops whatever its defensive slot holds — the five defensive items are
##     five answers to "how do I get my cargo home" (§11.5).
## Plus one sense: _nearest_enemy weights LOADED targets closer (cargo lust),
## so a fat hold is hunted by rivals exactly as the hull tell promises — and
## the scientist's carrier doubly so.

enum State { HUNT, FIGHT, FLEE, HARVEST, BANK }

## TEST scaffolding (swipe_test): park at spawn — the brain never runs, so no
## hunting, no gun, no rams. Hover, the shared beam, and the swipe dive stay
## live: a stationary abduction dummy to practice the steal on.
@export var hold_position := false

## Saucer roster (Phase 5 — stats only): "" = classic baseline, so every
## legacy test scene keeps today's rival unchanged; arena_test assigns one
## profile per rival.
@export var saucer_id := ""

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const SaucerHulls := preload("res://scripts/saucer_hulls.gd")
const RamImpact := preload("res://scripts/ram_impact.gd")
const RecoveryBeam := preload("res://scripts/recovery_beam.gd")
const RAY_UP := 60.0
const RAY_DOWN := 120.0
const ARRIVE_RADIUS := 1.0    # inside this the goal counts as reached (dwell hover)
const SLOW_RADIUS := 8.0      # arrival ease-in starts here — the creep-over-a-human
const FLEE_SNACK_CLEARANCE := 25.0  # fleeing food runs skip humans this close to the threat
const AVOID_ANGLES := [0.7, 1.4]    # whisker fallback angles, radians (tried ± each)

var _state := State.HUNT
var _think_cd := 0.0
var _goal := Vector3.ZERO           # xz goal the steering flies toward
var _face_target: Node3D = null     # face this while set (FIGHT); else face travel
var _enemy: Node3D = null           # current duel opponent (player or rival)
var _orbit_sign := 1.0              # strafe direction around the opponent
var _orbit_dist := 0.0              # current weave radius (rerolled around rival_orbit_dist)
var _orbit_flip_cd := 0.0           # counts down to the next weave/reversal
var _fight_t := 0.0                 # s spent in the current fight bout
var _reengage_cd := 0.0             # after breaking off, proximity alone won't re-engage
var _ram_cd := 0.0                  # counts down to the next ram charge
var _ram_left := 0.0                # > 0 = mid-lunge at full speed
var _missile_cd := 0.0              # counts down to the next AI missile shot
var _flat := Vector3.ZERO           # intent velocity (knockback rides separately)
var _knockback := Vector3.ZERO
var _ram_window := 0.0              # s in which a wall contact = slammed (1.7 rule)
var _ram_hit_cd := 0.0              # s between rams WE deal (mirror of player's)
var _ram_fx: Node3D = null          # RamImpact, built on the first ram this saucer lands
var _swipe_dive_t := 0.0            # counts down; > 0 = auto dive-under mid-swipe-pass (3.2)
var _swipe_dive_len := 1.0          # this dive's full arc duration (fitted to the pass)
var _avoid_sign := 1.0              # preferred dodge side — sticky so whiskers don't jitter
var _stat_speed := 1.0              # resolved roster profile (Phase 5 — apply_profile)
var _stat_accel := 1.0
var _stat_turn := 1.0
var _stat_beam_radius := 1.0
var _stat_beam_strength := 1.0
var _base_shape: Shape3D = null     # unscaled collision disc — size re-applies from it
var _identity := ArtPipeline.IDENTITY_COLORS[0]  # hull, beam AND every weapon (2026-07-27)
# Crash tumble + death wipeout — mirror of the player's; see player_ufo.gd for
# the reasoning (visual only and never around Y while alive; free on death).
var _tumble_rot := Vector3.ZERO
var _tumble_vel := Vector3.ZERO
var _wreck_t := 0.0
var _wreck_vel := Vector3.ZERO
# The recovery beam (2026-08-10) — mirror of the player's; a rival that falters
# is beamed back in the same way, so a respawn always LOOKS like one, whoever's
# it is (and you can read whose from the column's identity colour).
var _arrive_t := 0.0
var _arrive_at := Vector3.INF
var _stun_t := 0.0                  # > 0 = EMP'd (2026-07-31): brain, stick and guns all dark
# The power cut made visible — mirror of the player's; see player_ufo._update_emp.
var _emp_lean := 0.0
var _emp_axis := 0.0
var _emp_dark := false

@onready var _visual: Node3D = $Visual
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _health: Node = $Health
@onready var _gun: Node = $RivalGun
@onready var _beam: Node3D = $TractorBeam
@onready var _slots: Node = $ItemSlots
@onready var _missiles: Node = $MissileLauncher
@onready var _shield: Node = get_node_or_null("ShieldItem")
@onready var _radial: Node = get_node_or_null("RadialBlast")
@onready var _drones: Node = get_node_or_null("DroneSwarm")
@onready var _sniper: Node = get_node_or_null("SniperLaser")
@onready var _boost: Node = get_node_or_null("SpeedBoostItem")
@onready var _cloak: Node = get_node_or_null("CloakItem")
@onready var _damage: Node = get_node_or_null("DamageStates")
@onready var _scatter: Node = get_node_or_null("ScatterBeam")
@onready var _strike: Node = get_node_or_null("MothershipStrike")
@onready var _cargo: Node = get_node_or_null("CargoHold")


## DEV: an enemy-free sandbox (2026-07-31 user ask). Freed in _enter_tree so
## the removal happens before this frame renders; children's _ready still runs
## before the deferred free lands, so registration is guarded at the beam.
func _enter_tree() -> void:
	if Tuning.dev_no_rivals:
		queue_free()


func _ready() -> void:
	if is_queued_for_deletion():
		return  # dev_no_rivals: don't wire signals on a corpse
	_health.died.connect(_on_died)
	_health.recovering.connect(_on_recovering)
	_health.regenerated.connect(_on_regenerated)
	_health.defer_burst = true   # explode at the END of the wipeout (2026-07-27)
	_goal = global_position
	_ram_cd = Tuning.rival_ram_interval * randf_range(0.5, 1.0)  # desync multiple rivals
	apply_profile(saucer_id if saucer_id != "" else "classic")
	# 6.1: hero-object treatment (banded + outline) + identity strips — the
	# combatant index keys the color, so five rivals get five different noses.
	# Palette-routed (2026-07-28): in a blue world the whole hull goes vivid.
	ArtPipeline.paint_saucer(self, _visual, _identity)


## This rival's one colour — hull, beam and every weapon it fires (2026-07-27).
func identity_color() -> Color:
	return _identity


## Re-apply the palette's paint (mirror of the player's — see player_ufo.gd).
## Clearing material_override is NOT a restore under the blue palette.
func repaint_hull() -> void:
	ArtPipeline.paint_saucer(self, _visual, _identity)
	if _emp_dark:
		SaucerHulls.blackout(_visual, true)   # a repaint mid-EMP keeps the lights off


## Saucer roster (Phase 5, mirror of the player's): stats only — the AI's
## rival_* handicaps (speed scale, aim error, think tick) stack ON TOP of the
## profile, so a Scout rival is a fast moderate pilot, not a fast crack shot.
func apply_profile(id: String) -> void:
	var p: Dictionary = Tuning.saucer_profile(id)
	_stat_speed = p.speed
	_stat_accel = p.accel
	_stat_turn = p.turn
	_stat_beam_radius = p.beam_radius
	_stat_beam_strength = p.beam_strength
	_health.set_max_health(Tuning.max_health * p.durability)
	if _base_shape == null:
		_base_shape = _shape.shape
	var s: float = p.size
	_visual.scale = Vector3.ONE * s
	var shape: CylinderShape3D = _base_shape.duplicate()
	shape.radius *= s
	shape.height *= s
	_shape.shape = shape
	# Looks (mirror of the player's): the profile's own hull, then the 6.1
	# treatment re-applied over the fresh meshes. Geometry only, no stats.
	SaucerHulls.build(_visual, id)
	_identity = ArtPipeline.color_for_combatant(self)
	ArtPipeline.paint_saucer(_visual, _visual, _identity)


## Beam stats (Phase 5): shared beam + drawn-up objects read the owner's
## profile — see the player's twin for the swipe-window reasoning.
func beam_radius() -> float:
	return Tuning.beam_capture_radius * _stat_beam_radius


func beam_transit_time() -> float:
	return Tuning.beam_transit_time / _stat_beam_strength


## Body-level contracts (§5b pattern) — weapons, rams, and the beam talk to
## the body; it forwards to components. `attacker` (3.4) feeds kill credit.
func take_hit(damage: float, attacker: Node = null, weapon := "") -> void:
	# provocation: a hit re-arms the fight (clears the bout timer and the
	# break-off cooldown) — you can't snipe a disengaged rival for free
	_fight_t = 0.0
	_reengage_cd = 0.0
	_kick_tumble(damage * Tuning.tumble_hit_kick)  # damage ROCKS the hull (2026-07-27)
	_health.take_hit(damage, attacker, weapon)
	# banked defensive judgement (3.6, widened at 4.4): getting hurt while it
	# matters = pop whatever's in the slot — shield/cloak/decoy all make
	# sense as a flinch response (boost and mine wait for the FLEE read)
	if not _health.wrecked and _health.health <= Tuning.rival_shield_health \
			and _slots.defensive_id != "" \
			and not _slots.defensive_id in ["boost", "mine", "plasma_trail", "gravity_well"]:
		if _slots.defensive_id == "shield" and _shield and _shield.active:
			return  # one bubble at a time — keep the spare banked
		_deploy_defensive()


func is_wrecked() -> bool:
	return _health.wrecked


## Banking heals rivals exactly like the player (H3) — symmetric economy.
func heal(amount: float) -> void:
	_health.heal(amount)


## Shield contracts (§5b, mirrored from the player at 3.6): projectiles ask
## the body before connecting. Null-guarded — shieldless setups just connect.
func bullet_deflect(hit_pos: Vector3, shooter_pos: Vector3) -> Vector3:
	return _shield.deflect_dir(hit_pos, shooter_pos) if _shield else Vector3.ZERO


func missile_blocked() -> bool:
	return _shield.absorb_missile() if _shield else false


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
		_gun.set_target(null)
		_process_wreck(delta)
		return

	# EMP stun (2026-07-31, mirror of the player's): the brain doesn't tick, the
	# stick is dead, the gun holds — the saucer floats and drifts until it reboots.
	_stun_t = maxf(_stun_t - delta, 0.0)
	_update_emp(delta)
	if not hold_position and _stun_t <= 0.0:
		_think_cd -= delta
		if _think_cd <= 0.0:
			_think_cd = Tuning.rival_think_interval
			_think()

	_ram_cd = maxf(_ram_cd - delta, 0.0)
	_ram_left = maxf(_ram_left - delta, 0.0)
	_ram_window = maxf(_ram_window - delta, 0.0)
	_ram_hit_cd = maxf(_ram_hit_cd - delta, 0.0)
	_missile_cd = maxf(_missile_cd - delta, 0.0)
	_knockback *= exp(-Tuning.knockback_decay * delta)

	# steer toward the goal with arrival ease (the creep that lets dwell build)
	var max_speed := Tuning.max_move_speed * _stat_speed * Tuning.rival_speed_scale
	if _ram_left > 0.0:
		max_speed = Tuning.max_move_speed * _stat_speed  # the lunge is the one full-speed moment
	if _sniper and _sniper.is_charging():
		max_speed *= Tuning.sniper_charge_speed_scale  # committed to the 3-2-1, same cost as the player
	if _boost and _boost.is_boosting():
		max_speed *= Tuning.boost_speed_mult  # star mode (4.4, reworked 2026-07-27)
	var to_goal := _goal - global_position
	to_goal.y = 0.0
	var dist := to_goal.length()
	var desired := Vector3.ZERO
	if dist > ARRIVE_RADIUS:
		desired = to_goal / dist * max_speed * clampf(dist / SLOW_RADIUS, 0.2, 1.0)
	desired = _avoid(desired)  # nav fix (3.6): whiskers bend intent around walls
	if _stun_t > 0.0:  # EMP: dead stick — coast to a helpless drift
		desired = Vector3.ZERO
		_gun.set_target(null)
		_ram_left = 0.0
	# star mode lifts the rival's handling too — the item behaves the same in
	# anyone's hands, which is what makes it worth stealing a van for
	var boost_accel: float = _boost.accel_mult() if _boost else 1.0
	_flat = _flat.move_toward(desired,
			Tuning.rival_accel * _stat_accel * boost_accel * delta)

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
		target_y -= Tuning.emp_sink * _emp_lean  # dead electronics can't hold altitude
		lift = (target_y - global_position.y) * follow

	velocity = Vector3(_flat.x, lift, _flat.z) + _knockback
	var pre_slide_speed := Vector3(velocity.x, 0.0, velocity.z).length()
	move_and_slide()
	_handle_contacts(pre_slide_speed)
	if _health.wrecked:
		return  # slammed to death this frame

	if _stun_t <= 0.0:
		_apply_facing(delta)  # a stunned saucer can't even turn to face you
	_settle_tumble(delta)  # rock from the last knock, easing back to level


## Brain tick — cheap and infrequent (5 Hz). Imperfection is the design:
## decisions lag, aim scatters, and there is no target leading.
func _think() -> void:
	_enemy = _nearest_enemy()
	var enemy_alive := _enemy != null
	var enemy_dist := global_position.distance_to(_enemy.global_position) \
			if enemy_alive else INF

	_reengage_cd = maxf(_reengage_cd - Tuning.rival_think_interval, 0.0)

	# THE BANK CALL (H8) — outranks everything but a critical FLEE, because the
	# hold converts to score and health ONLY at the column. Three triggers, per
	# the spec: full hold · hurt with cargo aboard (banking is the only heal) ·
	# short clock with cargo to convert.
	var hold_n: int = _cargo.count if _cargo != null else 0
	var want_bank: bool = hold_n > 0 and _bank_node() != null and ( \
			not _cargo.has_room() \
			or _health.health <= _health.segment_top() * Tuning.rival_bank_hurt_frac \
			or (GameState.match_running \
				and GameState.match_time_left < Tuning.rival_bank_clock_s))

	# state pick, with hysteresis on both the fight range and the flee health.
	# Since 3.6 a rival only PICKS fights it can shoot in — unarmed, it works
	# the economy instead (rams still answer anyone who corners it).
	if _health.health <= Tuning.rival_flee_health and not want_bank:
		_state = State.FLEE
	elif want_bank:
		_state = State.BANK
	elif _state == State.FLEE:
		if _health.health >= Tuning.rival_recover_health:
			_state = State.HARVEST
	elif _state == State.FIGHT:
		_fight_t += Tuning.rival_think_interval
		if not enemy_alive or enemy_dist > Tuning.rival_disengage_range \
				or not _armed():
			_state = State.HUNT  # ran dry mid-duel → go find another weapon
		elif _fight_t >= Tuning.rival_fight_commit_s:
			# the bout is over — break off and work the economy (fights resolve
			# instead of orbiting forever; getting hit re-provokes via take_hit)
			_state = State.HARVEST
			_reengage_cd = Tuning.rival_reengage_cd
	elif enemy_alive and enemy_dist < Tuning.rival_engage_range \
			and _reengage_cd == 0.0 and _armed():
		_state = State.FIGHT
		_fight_t = 0.0
		_orbit_sign = 1.0 if randf() < 0.5 else -1.0
		_orbit_dist = Tuning.rival_orbit_dist
		_orbit_flip_cd = 0.0
	else:
		# the default life (H8): fill the hold while there is room for more;
		# HUNT survives as the full-hold-can't-bank-yet edge and the dry spell
		_state = State.HARVEST if _cargo != null and _cargo.has_room() else State.HUNT

	match _state:
		State.HUNT:
			_face_target = null
			_gun.set_target(null)
			_goal = _hunt_goal()
		State.HARVEST:
			_face_target = null
			_gun.set_target(null)
			_goal = _harvest_goal()
		State.BANK:
			_face_target = null
			_gun.set_target(null)
			_ram_left = 0.0
			var bank := _bank_node()
			if bank != null:
				_goal = Vector3(bank.global_position.x, global_position.y,
						bank.global_position.z)
			# DEFEND THE RUN (H8/§11.5): chased while carrying → whatever the
			# defensive slot holds is the answer — survive it (shield), outrun
			# it (boost), avoid it (cloak), deny (mine), disable (EMP)
			if enemy_alive and enemy_dist < Tuning.rival_bank_defend_range \
					and _slots.defensive_id != "":
				_deploy_defensive()
			# the panic button still fires on a pursuer inside the wave
			if _radial and _slots.offensive_is("radial") and enemy_alive \
					and enemy_dist <= Tuning.radial_radius * 0.7:
				_radial.try_fire()
		State.FIGHT:
			_face_target = _enemy
			# weave: reroll the ring radius + sometimes reverse direction, so
			# the duel breathes instead of settling into a fixed circle
			_orbit_flip_cd -= Tuning.rival_think_interval
			if _orbit_flip_cd <= 0.0:
				_orbit_flip_cd = Tuning.rival_orbit_flip_s * randf_range(0.5, 1.5)
				_orbit_dist = Tuning.rival_orbit_dist * randf_range(
						1.0 - Tuning.rival_orbit_jitter, 1.0 + Tuning.rival_orbit_jitter)
				if randf() < 0.5:
					_orbit_sign = -_orbit_sign
			# duel ring: hold orbit distance, drifting sideways around the enemy
			var away := global_position - _enemy.global_position
			away.y = 0.0
			if away.length() < 0.01:
				away = Vector3.FORWARD
			away = away.normalized()
			var tangent := away.cross(Vector3.UP) * _orbit_sign
			var orbit_step := deg_to_rad(Tuning.rival_orbit_deg) \
					* Tuning.rival_think_interval * _orbit_dist
			_goal = _enemy.global_position + away * _orbit_dist \
					+ tangent * orbit_step
			var sniping: bool = _sniper != null and _sniper.is_charging()
			if _ram_left > 0.0:
				_goal = _enemy.global_position  # mid-lunge: straight at them
			elif _ram_cd == 0.0 and not sniping:  # no lunges under the 3-2-1
				_ram_cd = Tuning.rival_ram_interval
				_ram_left = Tuning.rival_ram_charge_s
			# shoot only when roughly facing the enemy, in range, with clear air —
			# through whichever engine the slot is loaded with (3.6)
			var can_shoot := _can_shoot(_enemy, enemy_dist)
			_gun.set_target(_enemy if can_shoot
					and _slots.offensive_is("machine_gun") else null)
			if can_shoot and _slots.offensive_is("missile") and _missile_cd == 0.0:
				_missile_cd = Tuning.rival_missile_interval
				_missiles.try_fire(_enemy)
			# 4.2 items: the swarm releases the moment a fight starts (damage
			# follows the rival from here); the blast waits until the enemy is
			# well inside the ring — timing IS the weapon (§2.4)
			if _drones and _slots.offensive_is("drone_swarm"):
				_slots.consume_offensive()
				_drones.deploy()
			if _radial and _slots.offensive_is("radial") \
					and enemy_dist <= Tuning.radial_radius * 0.8:
				_radial.try_fire()
			# the sniper commitment (4.3): start the 3-2-1 on a clear shot —
			# the telegraph paints the victim, who has three seconds to break
			# LOS or close in and punish the slowed rival
			if _sniper and _slots.offensive_is("sniper") and not sniping and can_shoot:
				_sniper.try_fire(_enemy)
			# 2026-07-31 additions: the scatter beam is a knife-fight weapon —
			# spent only with the enemy well inside its reach; the mothership
			# strike goes down on any clear shot (its wind-up ring is the
			# victim's warning, the same fairness as the sniper's telegraph)
			if _scatter and _slots.offensive_is("scatter") and can_shoot \
					and enemy_dist <= Tuning.scatter_range * 0.7:
				_scatter.try_fire(_enemy)
			if _strike and _slots.offensive_is("mothership") and can_shoot:
				_strike.try_fire(_enemy)
		State.FLEE:
			_face_target = null
			_gun.set_target(null)
			_ram_left = 0.0
			# the §2.4 panic button, used as specced: pursued at close range
			# with a blast banked → shove the pursuer off and run
			if _radial and _slots.offensive_is("radial") and enemy_alive \
					and enemy_dist <= Tuning.radial_radius * 0.7:
				_radial.try_fire()
			# the escape items (4.4): a banked boost speeds the run, a banked
			# mine/plasma trail seeds the pursuit lane behind it, a gravity
			# well drags the pursuers off it (2026-07-31 additions)
			if _slots.defensive_id in ["boost", "mine", "plasma_trail", "gravity_well"]:
				_deploy_defensive()
			# no auto-heal — and since the Harvest, no healing FOOD either: a
			# grabbed specimen fills the HOLD, and the BANK trigger above takes
			# over the moment anything is aboard. So the flee run is "grab the
			# nearest safe specimen, then run it to the column" — which is
			# exactly the wounded player's own best line (§4)
			var snack := _flee_snack(_enemy if enemy_alive else null)
			if snack != null:
				_goal = snack.global_position
			elif enemy_alive:
				var flee_dir := global_position - _enemy.global_position
				flee_dir.y = 0.0
				if flee_dir.length() < 0.01:
					flee_dir = Vector3.FORWARD
				_goal = global_position + flee_dir.normalized() * 30.0


## Armed = able to hurt someone: ammo in the slot OR a live swarm flying
## (4.2 — a rival whose drones are out stays in the fight they're winning).
func _armed() -> bool:
	return _slots.has_offensive() or (_drones != null and _drones.has_live())


## Cloak contract (4.4) — the player's aim assist and enemy scans skip us.
func is_cloaked() -> bool:
	return _cloak != null and _cloak.is_cloaked()


## EMP contract (2026-07-31, mirror of the player's): shut down for the duration.
func apply_emp(duration: float) -> void:
	if _health.wrecked:
		return
	if _stun_t <= 0.0:
		_emp_axis = randf() * TAU
	_stun_t = maxf(_stun_t, duration)
	_kick_tumble(1.4)


func is_stunned() -> bool:
	return _stun_t > 0.0


## The power cut, made visible — the player's `_update_emp` verbatim, and it has
## to be, because "an EMP'd saucer" must look the same whoever is flying it.
func _update_emp(delta: float) -> void:
	var want := 1.0 if _stun_t > 0.0 else 0.0
	_emp_lean = lerpf(_emp_lean, want, 1.0 - exp(-Tuning.emp_droop_lerp * delta))
	_set_emp_dark(_stun_t > 0.0)


func _set_emp_dark(on: bool) -> void:
	if on == _emp_dark:
		return
	_emp_dark = on
	SaucerHulls.blackout(_visual, on)
	if not on:
		repaint_hull()   # BLUE/REAL paint THROUGH material_override — see blackout()


## Deploy whatever the defensive slot holds (4.4) — the rival mirror of
## item_slots._deploy_defensive, one activate() contract for all of them.
func _deploy_defensive() -> void:
	if _stun_t > 0.0:
		return  # EMP'd electronics can't pop an item either
	var id: String = _slots.take_defensive()
	var node: Node = null
	match id:
		"shield": node = _shield
		"boost": node = _boost
		"mine": node = get_node_or_null("MineItem")
		"cloak": node = _cloak
		"decoy": node = get_node_or_null("DecoyItem")
		"gravity_well": node = get_node_or_null("GravityWellItem")
		"plasma_trail": node = get_node_or_null("PlasmaTrailItem")
		"emp": node = get_node_or_null("EMPItem")
	if node:
		node.activate()


## Need-driven hunting (3.6 — "work the economy"): a steal beats everything
## (someone else did the finding), then food when hurt, a weapon when dry, a
## defensive when empty-handed, then grazing; loiter when the map is bare.
func _hunt_goal() -> Vector3:
	var victim := _swipe_target()
	if victim != null:
		return victim.global_position  # fly through them — the beam does the rest
	if _health.health < Tuning.rival_food_health:
		var food := _nearest_yield("health")
		if food != null:
			return food.global_position
	if not _slots.has_offensive():
		var weapon := _nearest_yield("offensive")
		if weapon != null:
			return weapon.global_position
	if _slots.defensive_id == "":
		var item := _nearest_yield("defensive")
		if item != null:
			return item.global_position
	var graze := _nearest_yield("health")
	if graze != null:
		return graze.global_position
	if global_position.distance_to(_goal) < SLOW_RADIUS:
		var a := randf() * TAU
		return Vector3(cos(a), 0.0, sin(a)) * Tuning.rival_wander_radius
	return _goal


## The harvest life (H8): fill the hold. A steal still beats everything
## (someone else did the finding), a DRY rival arms itself first (fights fund
## harvesting — an unarmed carrier is everyone's lunch), then specimens.
## Falls back to the 3.6 need list when the map offers nothing.
func _harvest_goal() -> Vector3:
	var victim := _swipe_target()
	if victim != null:
		return victim.global_position
	if not _slots.has_offensive():
		var weapon := _nearest_yield("offensive")
		if weapon != null:
			return weapon.global_position
	var specimen := _nearest_yield("health")
	if specimen != null:
		return specimen.global_position
	return _hunt_goal()


## The mothership column (H8) — one per arena since H2, group "bank".
func _bank_node() -> Node3D:
	return get_tree().get_first_node_in_group("bank") as Node3D


## Deliberate swipe-seeking (3.6, WEAPONS_SPEC §4): an enemy beam mid-transit
## nearby is the best loot on the map. §4.2 gate: not while we're abducting.
func _swipe_target() -> Node3D:
	if _beam.is_engaged():
		return null
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == self or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		if global_position.distance_to(e.global_position) > Tuning.rival_swipe_seek_range:
			continue
		var b := e.get_node_or_null("TractorBeam")
		if b != null and b.is_engaged():
			return e
	return null


## Nearest living enemy saucer — player or rival. CARGO-WEIGHTED since H8
## (HARVEST_SPEC §12): a loaded hold reads CLOSER than it is, so fat saucers
## get hunted exactly as the hull tell promises — a knockdown spills the whole
## hold (§6.2), which makes a carrier the best loot in the sky. The scientist's
## carrier is weighted as the several specimens the prize is worth.
func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == self or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		if e.has_method("is_cloaked") and e.is_cloaked():
			continue  # the cloak (4.4): invisible to AI senses too
		var d := global_position.distance_squared_to(e.global_position)
		var hold: Node = e.get_node_or_null("CargoHold")
		if hold != null and hold.count > 0:
			var lust: float = float(hold.count)
			if hold.has_prize():
				lust += float(Tuning.rival_prize_lust)
			d /= 1.0 + Tuning.rival_cargo_lust * lust
		if d < best_d:
			best = e
			best_d = d
	return best


func _can_shoot(enemy: Node3D, dist: float) -> bool:
	if dist > Tuning.rival_gun_range:
		return false
	var to_e := enemy.global_position - global_position
	var fwd := -transform.basis.z
	if fwd.angle_to(to_e) > deg_to_rad(Tuning.rival_fire_cone_deg):
		return false
	# clear air: don't hose a wall between us (checked at think rate, not per shot)
	var query := PhysicsRayQueryParameters3D.create(
			global_position, enemy.global_position, 0xFFFFFFFF, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == enemy


## Nearest abductable of a yield category (3.6 economy senses). Walk-in
## entrants count — meeting the cow halfway is smart play.
func _nearest_yield(kind: String) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or not a3.has_method("yield_kind") or a3.yield_kind() != kind:
			continue
		var d := global_position.distance_squared_to(a3.global_position)
		if d < best_d:
			best = a3
			best_d = d
	return best


## Fleeing food run (3.4): recovery means abducting now, so pick the nearest
## food comfortably clear of the threat — a snack at the threat's feet is not
## an escape route.
func _flee_snack(threat: Node3D) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or not a3.has_method("yield_kind") or a3.yield_kind() != "health":
			continue
		if threat != null \
				and a3.global_position.distance_to(threat.global_position) < FLEE_SNACK_CLEARANCE:
			continue
		var d := global_position.distance_squared_to(a3.global_position)
		if d < best_d:
			best = a3
			best_d = d
	return best


## Whisker avoidance (3.6 — the mesa-grind fix): if the intended line is
## blocked inside the lookahead, bend it toward the first clear whisker,
## preferring the last side that worked (sticky, so the steer doesn't jitter).
## Saucers are excluded — dodging THEM would neuter rams and swipe passes.
## Cheap: 1 ray when clear, ≤5 when cornered; no pathfinding, imperfect on
## purpose (a truly boxed-in rival backs out and re-rolls).
func _avoid(desired: Vector3) -> Vector3:
	var speed := desired.length()
	if speed < 0.5:
		return desired
	var dir := desired / speed
	var hit := _cast(dir)
	if hit.is_empty():
		return desired
	# how deep we already are into the obstacle's space (1 = touching): the
	# closer we are, the harder the wall's normal pushes us back to a standoff —
	# without this, a whisker that slides parallel still creeps into the face
	# and the rival ends up thrashing against it (harness-caught)
	var press := 1.0 - global_position.distance_to(hit.position) \
			/ Tuning.rival_avoid_lookahead
	var wall_out: Vector3 = hit.normal
	wall_out.y = 0.0
	wall_out = wall_out.normalized() if wall_out.length() > 0.01 else -dir
	# SIDE-major search: exhaust the committed side's angles before trying the
	# other side. Angle-major pendulummed (harness-caught): as the slide-along
	# progressed, the goal bearing tilted until the small RETURN-side whisker
	# cleared first and yanked the rival back — an oscillating local minimum.
	# Committing to one side until it's truly blocked walks around the corner.
	for side in [_avoid_sign, -_avoid_sign]:
		for ang in AVOID_ANGLES:
			var d := dir.rotated(Vector3.UP, ang * side)
			if _cast(d).is_empty():
				_avoid_sign = side
				return (d + wall_out * press).normalized() * speed
	return wall_out * speed * 0.7  # boxed in — back off the wall and re-roll


func _cast(dir: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(global_position,
			global_position + dir * Tuning.rival_avoid_lookahead)
	query.exclude = _probe_excludes()
	return get_world_3d().direct_space_state.intersect_ray(query)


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
	var boost_turn: float = _boost.turn_mult() if _boost else 1.0
	rotation.y = rotate_toward(rotation.y, target_yaw,
			deg_to_rad(Tuning.rival_turn_deg * _stat_turn * boost_turn) * delta)


## Contacts (1.7 rules, mirrored from the player): saucer hit at speed = ram
## dealt; wall hit while our shove window is live = we got slammed.
func _handle_contacts(speed: float) -> void:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider()
		if other and other.has_method("apply_shove"):
			_try_ram(other, col.get_normal(), speed, col.get_position())
		elif _ram_window > 0.0 and absf(col.get_normal().y) < 0.5:
			_ram_window = 0.0
			# slammed into a wall — the hardest knock in the game (2026-07-27)
			_kick_tumble(Tuning.ram_wall_damage * Tuning.tumble_wall_kick)
			take_hit(Tuning.ram_wall_damage)
			return


func _try_ram(other: Node, normal: Vector3, speed: float, at: Vector3) -> void:
	if _ram_hit_cd > 0.0:
		return
	# a swipe pass is NOT a collision (§4.2/§4.3) — mirror of the player's guard
	if _swipe_dive_t > 0.0 \
			or (other.has_method("is_swipe_diving") and other.is_swipe_diving()):
		return
	var frac := clampf(speed / (Tuning.max_move_speed * _stat_speed), 0.0, 1.0)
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
	_kick_tumble(frac * Tuning.tumble_ram_kick)
	other.apply_shove(dir * Tuning.ram_knockback * frac)
	if other.has_method("take_hit"):
		# boosted contact hits like a weapon (4.4, §3.2) — and since 2026-08-01 so
		# does an unboosted one at speed: same shared curve as the player uses.
		var dmg: float = Tuning.ram_damage_for(frac,
				_boost != null and _boost.is_boosting())
		other.take_hit(dmg, self, "ram")  # attribution: a slam kill inside the window credits us
	apply_shove(-dir * Tuning.ram_knockback * frac * Tuning.ram_reaction_frac)
	_ram_fx_at(at, normal, frac)


## Mirror of player_ufo._ram_fx_at (2026-08-01 "add ram damage and animations"):
## sparks + a shock ring at the contact point in OUR identity colour, and the
## body-blow bang. No camera trauma here — Juice's shake is the PLAYER's camera,
## and a rival bouncing off another rival across the arena is not its business
## (JUICE §2: juice punctuates, it does not fill).
func _ram_fx_at(at: Vector3, normal: Vector3, frac: float) -> void:
	var power: float = clampf((frac - Tuning.ram_min_speed_frac)
			/ maxf(1.0 - Tuning.ram_min_speed_frac, 0.001), 0.0, 1.0)
	if _ram_fx == null:
		_ram_fx = RamImpact.new()
		_ram_fx.name = "RamImpact"
		add_child(_ram_fx)
	_ram_fx.flash(at, normal, _identity, power)
	Sfx.play("boom", at, 0.72, 0.35 + 0.35 * power)


## Death wipeout — the mirror of the player's (2026-07-27): pop, flip, fall,
## bounce, THEN explode. Rivals get the same treatment on purpose; watching one
## you just killed cartwheel into a mesa is most of the payoff.
func _on_died() -> void:
	_knockback = Vector3.ZERO
	_arrive_t = 0.0
	_arrive_at = Vector3.INF
	_ram_window = 0.0
	_ram_left = 0.0
	_swipe_dive_t = 0.0
	_stun_t = 0.0          # a corpse is not EMP'd (see player_ufo._on_died)
	_emp_lean = 0.0
	_set_emp_dark(false)
	_shape.set_deferred("disabled", true)
	_wreck_t = Tuning.wreck_tumble_s
	_wreck_vel = Vector3(_flat.x, 0.0, _flat.z) * 0.7 \
			+ Vector3.UP * Tuning.wreck_launch_up
	_tumble_vel = Vector3(_death_spin(), _death_spin(), _death_spin())
	_visual.visible = true


func _death_spin() -> float:
	var rate := deg_to_rad(randf_range(
			Tuning.wreck_spin_min_deg, Tuning.wreck_spin_max_deg))
	return rate if randf() < 0.5 else -rate


func _process_wreck(delta: float) -> void:
	velocity = Vector3.ZERO
	if _arrive_t > 0.0:
		_ride_beam(delta)
		return
	if _wreck_t <= 0.0:
		return
	_wreck_t = maxf(_wreck_t - delta, 0.0)
	_wreck_vel.y -= Tuning.wreck_gravity * delta
	var drag := exp(-Tuning.wreck_drag * delta)
	_wreck_vel.x *= drag
	_wreck_vel.z *= drag
	global_position += _wreck_vel * delta
	var ground_y := _probe_ground_y()
	if not is_nan(ground_y) and global_position.y < ground_y + 0.6:
		global_position.y = ground_y + 0.6
		if _wreck_vel.y < 0.0:
			_wreck_vel.y = -_wreck_vel.y * Tuning.wreck_bounce
			_wreck_vel.x *= 0.6
			_wreck_vel.z *= 0.6
			_tumble_vel *= 1.2
	_tumble_rot += _tumble_vel * delta
	_visual.rotation = _tumble_rot
	_health.move_wreck_fx(global_position)
	if _wreck_t <= 0.0:
		_health.explode()
		_visual.visible = false
		_reset_tumble()


## Living knock-about: pitch/roll only, damped back to level in _apply_facing.
func _kick_tumble(strength: float) -> void:
	if strength <= 0.0:
		return
	var a := randf() * TAU
	_tumble_vel.x += cos(a) * strength
	_tumble_vel.z += sin(a) * strength


func _settle_tumble(delta: float) -> void:
	_tumble_vel -= _tumble_rot * Tuning.tumble_spring * delta
	_tumble_vel *= exp(-Tuning.tumble_damp * delta)
	_tumble_rot += _tumble_vel * delta
	var cap := deg_to_rad(Tuning.tumble_max_deg)
	_tumble_rot.x = clampf(_tumble_rot.x, -cap, cap)
	_tumble_rot.z = clampf(_tumble_rot.z, -cap, cap)
	# the EMP keel rides on top, on its own eased clock (player_ufo._update_visual)
	var keel := deg_to_rad(Tuning.emp_tilt_deg) * _emp_lean
	# critical-health list (HUD_SPEC §2) — same compose as the player's
	var dl: Vector3 = _damage.list_rot() if _damage != null else Vector3.ZERO
	_visual.rotation = Vector3(
			_tumble_rot.x + keel * cos(_emp_axis) + dl.x,
			0.0,
			_tumble_rot.z + keel * sin(_emp_axis) + dl.z)


func _reset_tumble() -> void:
	_tumble_rot = Vector3.ZERO
	_tumble_vel = Vector3.ZERO
	_wreck_vel = Vector3.ZERO
	_visual.rotation = Vector3.ZERO


## The recovery beam, rival side (2026-08-10) — the player's, minus the camera:
## the hull forms at the top of a column on the recovery point and rides it
## down through the tail of the respawn delay. See player_ufo._on_recovering.
func _on_recovering() -> void:
	if _wreck_t > 0.0:
		_health.explode()
		_wreck_t = 0.0
	_reset_tumble()
	var point := GameState.respawn_point_for(self)
	if point == Vector3.INF:
		var g := _probe_ground_y()
		point = global_position if is_nan(g) \
				else Vector3(global_position.x, g + Tuning.hover_height, global_position.z)
	_arrive_at = point
	_arrive_t = Tuning.recovery_beam_s
	global_position = point + Vector3.UP * Tuning.recovery_beam_height
	_flat = Vector3.ZERO
	_knockback = Vector3.ZERO
	_goal = point
	_visual.visible = true
	var beam: Node3D = RecoveryBeam.new()
	get_parent().add_child(beam)
	beam.start(point - Vector3.UP * Tuning.hover_height,
			Tuning.recovery_beam_height, Tuning.recovery_beam_s, _identity)


func _ride_beam(delta: float) -> void:
	_arrive_t = maxf(_arrive_t - delta, 0.0)
	var p: float = 1.0 - _arrive_t / maxf(Tuning.recovery_beam_s, 0.001)
	global_position = _arrive_at + Vector3.UP * Tuning.recovery_beam_height \
			* pow(1.0 - p, Tuning.recovery_settle_pow)


func _on_regenerated() -> void:
	# respawn (3.4): come back at the arena point farthest from living enemies,
	# fresh goals. Since 2026-08-10 the beam already put us there at
	# `recovering`; the fallback teleport covers scenes where no beam ran.
	var point := _arrive_at if _arrive_at != Vector3.INF \
			else GameState.respawn_point_for(self)
	if point != Vector3.INF:
		global_position = point
		_flat = Vector3.ZERO
		_goal = point
	_arrive_at = Vector3.INF
	_arrive_t = 0.0
	_wreck_t = 0.0
	_reset_tumble()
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
