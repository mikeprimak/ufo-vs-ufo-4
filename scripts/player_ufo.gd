extends CharacterBody3D
## Player saucer — TWIN-STICK controls on a hovering disc (AIMING_SPEC §3):
## left stick/WASD = move fwd/back + strafe left/right relative to facing
## (full-speed circle-strafe); right stick/mouse X = rotate the saucer. The
## facing IS the aim — weapons fire along the nose, horizontal only (no
## vertical aim axis, no lock-on). Mouse Y is ignored. Fixed hover height
## above terrain, no manual altitude. Hover, analog creep, terrain-follow,
## and cosmetic tilt kept.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const SaucerHulls := preload("res://scripts/saucer_hulls.gd")
const RamImpact := preload("res://scripts/ram_impact.gd")
const RecoveryBeam := preload("res://scripts/recovery_beam.gd")
const RAY_UP := 60.0                     # terrain probe span above/below the saucer
const RAY_DOWN := 120.0
const CONTACT_LINGER := 0.12             # s of no contact before an impact counts as fresh (debounce)

## Saucer roster (Phase 5 — stats only): "" = fly Tuning.player_saucer.
@export var saucer_id := ""

var look_rate := 0.0                     # abs smoothed yaw rate, deg/s — camera reads it
var _stat_speed := 1.0                   # resolved profile multipliers (apply_profile)
var _stat_accel := 1.0
var _stat_turn := 1.0
var _stat_beam_radius := 1.0
var _stat_beam_strength := 1.0
var _base_shape: Shape3D = null          # unscaled collision disc — size re-applies from it

var _move_input := Vector2.ZERO          # buffered in _process, consumed in physics
var _steer_input := 0.0                  # right stick X — rotation only (no vertical axis)
var _knockback := Vector3.ZERO           # shove velocity (rams, missile stagger, wall rebound);
										 # decays on its own, NEVER locks control (LIFTED §3d)
var _scrape_cooldown := 0.0              # s between repeated contact taxes while grinding
var _hard_contact := false               # in a thud-tier contact — one hit per impact, not per tick
var _contact_gap := 0.0                  # s since we last touched geometry
var _ram_cooldown := 0.0                 # s between saucer-bump events
var _ram_fx: Node3D = null               # RamImpact, built on the first ram this saucer lands
var _mouse_delta := Vector2.ZERO         # buffered raw mouse motion (X steers; Y ignored)
var _bob_time := 0.0
var _bob_norm := 0.0                     # the bob as ±1 (top/bottom), published for the ENGINE HUM —
										 # the sound is generated from this exact number, so what you
										 # hear revving is what you're watching sink (2026-07-27)
var _wobble_timer := 0.0                 # counts down to the next wobble
var _wobble_t := 0.0                     # time inside the current wobble
var _wobble_axis := 0.0                  # random horizontal tilt axis, radians
var _speed_ramp := 1.0                   # rolling re-start after regen/relocate — never a dead stop
var _turn_vel := 0.0                     # smoothed steering rate (deg/s) — eases in/out
var _swipe_dive_t := 0.0                 # counts down; > 0 = auto dive-under mid-swipe-pass (3.2)
var _swipe_dive_len := 1.0               # this dive's full arc duration (fitted to the pass)
var _identity := ArtPipeline.IDENTITY_COLORS[0]  # this saucer's colour — hull, beam AND every weapon
# Crash tumble (2026-07-27). VISUAL ONLY while alive and never around Y: the
# facing IS the aim (AIMING_SPEC §3), so a knock may pitch and roll the hull but
# must never swing where the guns point. On death the spring is switched off and
# all three axes run free — that's the wipeout.
var _tumble_rot := Vector3.ZERO          # current visual tilt, radians
var _tumble_vel := Vector3.ZERO          # its angular rate
var _wreck_t := 0.0                      # > 0 = mid-wipeout, counting down to the explosion
var _wreck_vel := Vector3.ZERO           # the dead hull's ballistic velocity
# The recovery beam (2026-08-10) — the tail of the downtime, spent visibly
# riding a mothership beam down onto the recovery point instead of blinking in.
var _arrive_t := 0.0                     # > 0 = on the beam, counting down to control
var _arrive_at := Vector3.INF            # where the beam is setting us down
var _stun_t := 0.0                       # > 0 = EMP'd (2026-07-31): floating, dead stick, no weapons
# What an EMP LOOKS like (2026-07-31 user spec) — see _update_emp.
var _emp_lean := 0.0                     # 0..1 eased droop: 1 = fully keeled over and sunk
var _emp_axis := 0.0                     # which way it keels, radians — rolled once per pulse
var _emp_dark := false                   # lights/dome currently blacked out

@onready var _visual: Node3D = $Visual
@onready var _lights: Node3D = $Visual/Lights
@onready var _shadow: MeshInstance3D = $Shadow
@onready var _aim: Node = $AimSystem
@onready var _health: Node = $Health
@onready var _col: CollisionShape3D = $CollisionShape3D
@onready var _shield: Node = get_node_or_null("ShieldItem")
@onready var _sniper: Node = get_node_or_null("SniperLaser")
@onready var _boost: Node = get_node_or_null("SpeedBoostItem")
@onready var _cloak: Node = get_node_or_null("CloakItem")
@onready var _damage: Node = get_node_or_null("DamageStates")


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_health.died.connect(_on_died)
	_health.recovering.connect(_on_recovering)
	_health.regenerated.connect(_on_regenerated)
	# the wreck explodes at the END of its wipeout tumble, not the instant it
	# dies (2026-07-27) — _process_wreck calls Health.explode()
	_health.defer_burst = true
	apply_profile(saucer_id if saucer_id != "" else Tuning.player_saucer)
	# 6.1 toon pipeline: saucers are hero objects — banded light + outline
	# (§3.2) + the per-player identity strips (§4.6; the beam registered us
	# with GameState already, so the combatant index picks the color). In a
	# blue-world arena the same call paints the WHOLE hull our colour instead.
	ArtPipeline.paint_saucer(self, _visual, _identity)


## The one colour this saucer emits (2026-07-27 ruling): hull lights, tractor
## beam, and every weapon it fires all read it from here, so "who is shooting at
## me" is answerable from the projectile alone. Cached at _ready — the weapons
## ask lazily on their first shot, long after registration order is settled.
func identity_color() -> Color:
	return _identity


## Re-apply the palette's paint to this hull. Anything that borrows the Visual's
## materials has to hand them back through here rather than by clearing them —
## under the blue palette the identity colour IS a material_override, so "clear
## the override" and "restore the saucer" are opposites (cloak_item.gd).
func repaint_hull() -> void:
	ArtPipeline.paint_saucer(self, _visual, _identity)
	if _emp_dark:
		# a repaint mid-EMP (ending a cloak does one) must not switch the lights
		# back on — the blackout is state, and the paint underneath it just changed
		SaucerHulls.blackout(_visual, true)


## Saucer roster (Phase 5, PROJECT_BRIEF §4 — stats only): resolve a profile
## into the multipliers the movement/aim math reads, scale the pool, and scale
## the body (visual + collision + shadow) — a bigger saucer is genuinely
## easier to hit and to fly through for the steal. Re-appliable at runtime
## (roster_test cycles profiles live), so size always rebuilds from the
## original unscaled shape instead of compounding.
func apply_profile(id: String) -> void:
	var p: Dictionary = Tuning.saucer_profile(id)
	_stat_speed = p.speed
	_stat_accel = p.accel
	_stat_turn = p.turn
	_stat_beam_radius = p.beam_radius
	_stat_beam_strength = p.beam_strength
	_health.set_max_health(Tuning.max_health * p.durability)
	if _base_shape == null:
		_base_shape = _col.shape
	var s: float = p.size
	_visual.scale = Vector3.ONE * s
	_shadow.scale = Vector3(s, 1.0, s)
	var shape: CylinderShape3D = _base_shape.duplicate()
	shape.radius *= s
	shape.height *= s
	_col.shape = shape
	# Looks: each profile wears its own hull (ART_DIRECTION open #3). Geometry
	# only — the collision disc above is still the shared one, scaled by size.
	# Rebuilt meshes are raw StandardMaterial3D, so the 6.1 treatment has to be
	# re-applied here (this also covers roster_test swapping profiles live).
	SaucerHulls.build(_visual, id)
	_identity = ArtPipeline.color_for_combatant(self)
	ArtPipeline.paint_saucer(_visual, _visual, _identity)


## Beam stats (Phase 5): the beam and the object it draws up read the OWNER's
## profile. A strong beam finishes the voomp sooner — beam_transit_time is the
## swipe steal window, so beam strength is literally swipe safety.
func beam_radius() -> float:
	return Tuning.beam_capture_radius * _stat_beam_radius


func beam_transit_time() -> float:
	return Tuning.beam_transit_time / _stat_beam_strength


## Body-level damage entry (§5b pattern: weapons talk to the body, the body
## forwards to its components — they never probe for a Health node).
## `attacker` (3.4) is whoever dealt it — Health remembers it for kill credit.
func take_hit(damage: float, attacker: Node = null, weapon := "") -> void:
	_kick_tumble(damage * Tuning.tumble_hit_kick)  # damage ROCKS the hull (2026-07-27)
	_health.take_hit(damage, attacker, weapon)


## Banking heals (H3) — the mothership pays this per uploaded specimen, the
## only health source in the game (HARVEST_SPEC §4).
func heal(amount: float) -> void:
	_health.heal(amount)


func is_wrecked() -> bool:
	return _health.wrecked


## The hover bob as ±1 — +1 at the top of the arc, -1 at the bottom, already
## scaled by the speed flattening so it goes quiet when the bob does. Read by
## ufo_engine.gd, which revs the hum UP as this goes DOWN (2026-07-27 user spec).
func bob_norm() -> float:
	return _bob_norm


## Shield contracts (§5b): weapons ask the BODY before connecting; the body
## forwards to its shield component. Null-guarded so shieldless entities on
## the same code path behave normally.
func bullet_deflect(hit_pos: Vector3, shooter_pos: Vector3) -> Vector3:
	return _shield.deflect_dir(hit_pos, shooter_pos) if _shield else Vector3.ZERO


func missile_blocked() -> bool:
	return _shield.absorb_missile() if _shield else false


## Cloak contract (4.4, §3.4): AI targeting / aim assist / missile scans skip
## a cloaked body — render-invisibility is the cloak item's own job.
func is_cloaked() -> bool:
	return _cloak != null and _cloak.is_cloaked()


## EMP contract (2026-07-31): a pulse shuts this saucer down — no movement, no
## aim, no weapons, no beam — for the duration. It keeps floating (hover is the
## one thing that stays on: the saucer doesn't fall, it drifts helplessly).
func apply_emp(duration: float) -> void:
	if _health.wrecked:
		return
	if _stun_t <= 0.0:
		_emp_axis = randf() * TAU   # which way it keels — rolled per pulse, not per frame
	_stun_t = maxf(_stun_t, duration)
	_kick_tumble(1.4)  # the hit-the-breakers lurch — visible from across the arena


func is_stunned() -> bool:
	return _stun_t > 0.0


## THE POWER CUT, made visible (2026-07-31 user spec: "their lights and dome
## light should turn off, so they look grey, and the ufo should tilt to one side
## and sink a few units of vertical height, until the EMP wears off, then it
## should light back up, up to level and flat").
##
## One eased 0..1 number drives all three: the lean added to the visual tilt, the
## hover target it drops, and nothing else — so recovery is the same curve run
## backwards and "up to level and flat" needs no separate code path. The lights
## are the one part that is a switch rather than a ramp, because a light coming
## back on gradually reads as a dimmer, not as a reboot.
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


## Universal fallback teleport (LIFTED shape, §3e): control stays live, speed
## ramps back up rather than dead-stopping. Donor's yaw arg dropped — facing
## is aim here, so we keep whatever way the player was looking.
func relocate_to(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_knockback = Vector3.ZERO
	_hard_contact = false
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
	# Left stick = movement (x strafe, y fwd/back); right stick = rotation.
	_move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_steer_input = Input.get_axis("aim_left", "aim_right")


func _physics_process(delta: float) -> void:
	if _health.wrecked:  # wiping out — the world keeps running, we sit out the downtime
		_process_wreck(delta)
		return
	if _speed_ramp < 1.0:  # rolling re-start over relocate_time_cost (donor shape)
		_speed_ramp = move_toward(_speed_ramp, 1.0,
				delta * (1.0 - Tuning.relocate_start_speed_scale)
				/ maxf(Tuning.relocate_time_cost, 0.001))

	# EMP stun (2026-07-31): everything electronic is off — stick, aim, weapons.
	# The saucer keeps hovering (it floats, it doesn't fall) and knockback still
	# lands; you are cargo until the electronics reboot.
	_stun_t = maxf(_stun_t - delta, 0.0)
	_update_emp(delta)   # the droop/blackout, read by the hover below and by _update_visual

	# --- Rotate first (facing = aim), then move relative to the new facing:
	# x = strafe, y = fwd/back — full-speed circle-strafe (AIMING_SPEC §3).
	if _stun_t > 0.0:
		_mouse_delta = Vector2.ZERO  # buffered aim input dies with the electronics
		_turn_vel = lerpf(_turn_vel, 0.0, 1.0 - exp(-Tuning.turn_settle_lerp * delta))
		look_rate = absf(_turn_vel)
	else:
		_apply_steering(delta)
	var desired: Vector3 = Basis(Vector3.UP, rotation.y) \
			* Vector3(_move_input.x * Tuning.strafe_speed * _stat_speed,
					0.0, _move_input.y * Tuning.max_move_speed * _stat_speed)
	if _sniper and _sniper.is_charging():
		# sniper charge (4.3, §2.5): slowed, not frozen — full speed is too
		# safe, a dead stop is a death sentence in a five-way fight
		desired *= Tuning.sniper_charge_speed_scale
	if _boost and _boost.is_boosting():
		desired *= Tuning.boost_speed_mult  # star mode (4.4, §3.2 — reworked 2026-07-27)
	# knockback rides in a separate channel: subtract last frame's shove before
	# reading intent back, so a shove decays on its own clock instead of being
	# fought by move_accel (would clip the donor's floaty push-around short)
	var flat := Vector3(velocity.x, 0.0, velocity.z) \
			- Vector3(_knockback.x, 0.0, _knockback.z)
	if _move_input.length_squared() < 0.001 or _stun_t > 0.0:  # no movement input (rotation doesn't drive) — or EMP'd: dead stick
		# linear ease to rest — constant decel, no asymptotic crawl-then-snap
		flat = flat.move_toward(Vector3.ZERO, Tuning.stop_decel * delta)
	else:
		# star mode lifts HANDLING as well as top speed — accel here, turn rate
		# in _apply_steering. That's the half that makes it feel like a mode you
		# get to play in rather than a straight-line escape (2026-07-27).
		flat = flat.move_toward(desired * _speed_ramp,
				Tuning.move_accel * _stat_accel * _boost_accel() * delta)
	_knockback *= exp(-Tuning.knockback_decay * delta)
	_scrape_cooldown = maxf(_scrape_cooldown - delta, 0.0)
	_ram_cooldown = maxf(_ram_cooldown - delta, 0.0)

	# --- Vertical: hold hover_height above whatever terrain is below (contour-follow).
	_swipe_dive_t = maxf(_swipe_dive_t - delta, 0.0)
	var ground_y := _probe_ground_y()
	var lift := 0.0
	if not is_nan(ground_y):
		var target_y := ground_y + Tuning.hover_height
		var follow := Tuning.terrain_follow_lerp
		if _swipe_dive_t > 0.0:
			# swipe dive-under (WEAPONS_SPEC §4.3): automatic glide beneath the
			# victim and back up — a sin arc on the hover target, its duration
			# fitted to the pass so the trough lands at the underpass
			var arc := sin(PI * (1.0 - _swipe_dive_t / _swipe_dive_len))
			target_y -= Tuning.swipe_dive_depth * arc
			follow = Tuning.swipe_dive_lerp
		target_y -= Tuning.emp_sink * _emp_lean  # dead electronics can't hold altitude
		lift = (target_y - global_position.y) * follow

	velocity = Vector3(flat.x, lift, flat.z) + _knockback
	# impact angle must come from the PRE-slide direction — after move_and_slide
	# the direction has already been bent along the wall (LIFT_MAP §3a warning)
	var pre_slide_dir := velocity.normalized()
	var pre_slide_speed := Vector3(velocity.x, 0.0, velocity.z).length()
	move_and_slide()
	_handle_contacts(pre_slide_dir, pre_slide_speed, delta)
	if _health.wrecked:
		return  # a wall crash wrecked us this frame — skip cosmetics

	# blob shadow: pinned to the ground under the saucer — grounds the hover
	if is_nan(ground_y):
		_shadow.visible = false
	else:
		_shadow.visible = true
		_shadow.global_position = Vector3(
				global_position.x, ground_y + 0.03, global_position.z)

	_update_visual(delta, flat)


## Right stick X / mouse X: rotation. The saucer yaws toward the stick —
## facing is the aim, so the rotation rate IS the aiming rate. Mouse Y is
## ignored: there is no vertical aim axis (AIMING_SPEC §3).
func _apply_steering(delta: float) -> void:
	# stick curve: small tilt = fine aim adjustment, full tilt = hard turn
	var steer := signf(_steer_input) \
			* pow(absf(_steer_input), Tuning.turn_response_exponent)
	# aim friction (assist §4a): steering slows while the nose sweeps the
	# assist mark, so the bearing "sticks" as it crosses a target
	var assist := 1.0
	# untyped on purpose: a mark freed between the aim tick and this physics step
	# (a drone shot down, a decoy expiring) errors on the TYPED assignment itself,
	# before is_instance_valid ever gets a chance to reject it
	var mark = _aim.highlighted_target
	if is_instance_valid(mark):
		var to_t: Vector3 = mark.global_position - global_position
		to_t.y = 0.0
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		if to_t.length() > 0.01 and fwd.normalized().angle_to(to_t.normalized()) \
				< deg_to_rad(Tuning.aim_friction_angle_deg):
			assist = 1.0 - Tuning.aim_friction
	# zoomed sniper charge (4.3): the narrow FOV multiplies apparent turn
	# speed, so the raw rate comes down with it — fine aim under the 3-2-1
	var scoped: bool = _sniper != null and _sniper.is_charging()
	if scoped:
		assist *= Tuning.sniper_zoom_turn_scale
	# settle-lerp on the turn RATE (donor trick): the turn eases up to speed
	# and eases to rest — smooth, controllable, no snap. SCOPED, the settle is
	# much faster (2026-07-31 user report: "seems to start slow when i move
	# left/right") — the wind-up that feels floaty in open flight reads as lag
	# under a 30-FOV reticle, so the scope trades the ease for answer.
	# star mode out-aims as well as out-runs (typed: _boost is an untyped Node)
	var boost_turn: float = _boost.turn_mult() if _boost else 1.0
	var desired: float = steer * Tuning.turn_rate_deg * _stat_turn * boost_turn \
			* Tuning.aim_sensitivity * assist
	var settle: float = Tuning.sniper_turn_settle if scoped else Tuning.turn_settle_lerp
	_turn_vel = lerpf(_turn_vel, desired, 1.0 - exp(-settle * delta))
	look_rate = absf(_turn_vel)
	var yaw_delta := -deg_to_rad(_turn_vel) * delta
	# mouse steers raw — mouse users supply their own smoothing
	yaw_delta += -_mouse_delta.x * deg_to_rad(Tuning.mouse_turn_deg_per_px) \
			* _stat_turn * boost_turn * Tuning.aim_sensitivity * assist
	_mouse_delta = Vector2.ZERO
	rotation.y = wrapf(rotation.y + yaw_delta, -PI, PI)


## Shove impulse (rams, missile stagger, wall rebound). Decays on its own —
## pushes us around without ever taking the stick away (LIFTED §3d, verbatim).
func apply_shove(impulse: Vector3) -> void:
	_knockback += impulse


## Swipe dive-under (3.2): automatic maneuver for the pass — the saucer
## glides beneath the victim and rises on the far side. Not player-controlled
## (§4.3); horizontal movement stays live throughout. Idempotent mid-arc so
## two beaming victims can't restart an in-progress dive.
func swipe_dive(duration: float = -1.0) -> void:
	if _swipe_dive_t > 0.0:
		return
	_swipe_dive_len = duration if duration > 0.0 else Tuning.swipe_dive_min_s
	_swipe_dive_t = _swipe_dive_len


func is_swipe_diving() -> bool:
	return _swipe_dive_t > 0.0


## Three-feel collision (LIFTED §3a — play-tested feel, tiers preserved
## exactly): tier by impact angle from the PRE-slide travel dir vs the surface
## normal. Shallow = graze (small tax, move_and_slide already glides us along);
## steep = thud (speed crush + rebound + damage); near-perpendicular = the big
## damage number. Damage lands per distinct impact, not per grind tick
## (CONTACT_LINGER debounce). Never an instant destroy — you only explode at
## zero health. Saucer contacts are rams, never wall geometry. Silent for now
## (donor's pitched bump.wav waits for 4.2 like all audio).
func _handle_contacts(travel_dir: Vector3, speed: float, delta: float) -> void:
	var geometry: KinematicCollision3D = null
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider()
		if other and other.has_method("apply_shove"):
			_try_ram(other, col.get_normal(), speed, col.get_position())
		elif geometry == null:
			geometry = col
	if geometry == null or travel_dir == Vector3.ZERO:
		_contact_gap += delta  # linger so frame-flicker doesn't count as a fresh impact
		if _contact_gap > CONTACT_LINGER:
			_hard_contact = false
		return
	_contact_gap = 0.0
	var normal := geometry.get_normal()
	var incidence_deg := rad_to_deg(asin(clampf(travel_dir.dot(-normal), 0.0, 1.0)))
	if incidence_deg >= Tuning.hard_hit_angle_deg:
		if not _hard_contact:
			# damage per distinct impact — grinding costs speed, damage lands once
			var dmg := Tuning.crash_impact_damage \
					if incidence_deg >= Tuning.crash_impact_angle_deg \
					else Tuning.hard_hit_damage
			take_hit(dmg)
			# walls throw you hardest (2026-07-27) — this is the tumble on top of
			# the damage kick take_hit already applied
			_kick_tumble(dmg * Tuning.tumble_wall_kick)
			if _health.wrecked:
				_hard_contact = false
				return
		_hard_contact = true
		if _scrape_cooldown == 0.0:
			_scrape_cooldown = Tuning.scrape_tax_cooldown
			_deflect(normal)
	else:
		_hard_contact = false
		if _scrape_cooldown == 0.0:
			_scrape_cooldown = Tuning.scrape_tax_cooldown
			# graze tax rides the same ramp as everything else — a brief max-speed
			# trim, not the donor's forward-speed penalty (1.7 semantics call)
			_speed_ramp = minf(_speed_ramp, 1.0 - Tuning.wall_scrape_speed_loss)


## Wall thud (LIFTED §3a with the §3b seam cut): speed crushed to a ramp floor
## + a modest rebound off the wall; move_and_slide already deflects travel
## along the wall. The donor also knocked the NOSE toward the along-wall
## direction — an orientation write that would fight facing=aim here, so it is
## deliberately dropped, not ported. Control stays live throughout
## (kart-style survivable bounce — donor play-tested, don't "improve").
func _deflect(normal: Vector3) -> void:
	_speed_ramp = minf(_speed_ramp, Tuning.wall_hit_speed_floor)
	apply_shove(normal * Tuning.hard_hit_bounce)


## Ram-as-weapon (GAME_SPEC §8): meaningful-speed contact shoves the other
## saucer away (speed-scaled) plus chip damage — the KILL comes from slamming
## them into a wall inside their shove window. Below ram_min_speed_frac it's a
## nudge: creeping into a rival is not an attack. Mass equal in v1
## (saucer_mass); the rammer eats a reaction share, Newton-style, so a ram
## reads weighty on both ends.
func _try_ram(other: Node, normal: Vector3, speed: float, at: Vector3) -> void:
	if _ram_cooldown > 0.0:
		return
	# a swipe pass is NOT a collision (§4.2/§4.3): while either saucer is in
	# the dive-under, an incidental clip must not shove/damage — it would
	# garble the signature moment
	if _swipe_dive_t > 0.0 \
			or (other.has_method("is_swipe_diving") and other.is_swipe_diving()):
		return
	var frac := clampf(speed / (Tuning.max_move_speed * _stat_speed), 0.0, 1.0)
	if frac < Tuning.ram_min_speed_frac:
		return
	_ram_cooldown = Tuning.ram_cooldown
	var dir := Vector3(-normal.x, 0.0, -normal.z)  # normal points back at us; push them away, flat
	if dir.length() < 0.01 and other is Node3D:
		dir = other.global_position - global_position
		dir.y = 0.0
	if dir.length() < 0.01:
		return
	dir = dir.normalized()
	_kick_tumble(frac * Tuning.tumble_ram_kick)  # both hulls rock on a ram —
												 # theirs comes via their take_hit
	other.apply_shove(dir * Tuning.ram_knockback * frac)
	if other.has_method("take_hit"):
		# boosted contact is a WEAPON (4.4, §3.2) — the mushroom's second use, and
		# SPEED-SCALED since 2026-08-01 ("add ram damage"): the flat number made a
		# full-speed broadside land exactly like a qualifying scrape, so nobody ever
		# rammed on purpose. The curve lives in Tuning so the rival shares it.
		var dmg: float = Tuning.ram_damage_for(frac,
				_boost != null and _boost.is_boosting())
		# "ram" has no table colour (H6) — the splatch falls back to the rammer's
		# identity, which is right: a ram IS the saucer itself arriving
		other.take_hit(dmg, self, "ram")  # attribution: a slam kill inside the window credits us
	apply_shove(-dir * Tuning.ram_knockback * frac * Tuning.ram_reaction_frac)
	_ram_fx_at(at, normal, frac)


## The ram's own feedback, at the point of contact (2026-08-01 "add ram damage
## and animations"). Three things the collision had none of: sparks + a shock
## ring in OUR identity colour (so a hit landing on you names who put it there,
## exactly like every other thing a saucer emits), a real bang, and a camera kick
## for the RAMMER — the victim's shake already comes free off `damage_dealt`, and
## a hit you DEAL that your own camera ignores reads as a hit you didn't land.
## Everything scales off `frac` on the same curve as the damage, so a qualifying
## nudge and a full-speed slam are visibly different events.
## The FX node is built on the first ram of this saucer's life and reused after.
func _ram_fx_at(at: Vector3, normal: Vector3, frac: float) -> void:
	var power: float = clampf((frac - Tuning.ram_min_speed_frac)
			/ maxf(1.0 - Tuning.ram_min_speed_frac, 0.001), 0.0, 1.0)
	if _ram_fx == null:
		_ram_fx = RamImpact.new()
		_ram_fx.name = "RamImpact"
		add_child(_ram_fx)
	_ram_fx.flash(at, normal, _identity, power)
	# a body blow, not an explosion: the wreck bang, pitched well down
	Sfx.play("boom", at, 0.72, 0.35 + 0.35 * power)
	if is_in_group("player"):
		Juice.add_trauma(Tuning.shake_ram_trauma * (0.35 + 0.65 * power))


## Death (real since 3.4) — THE WIPEOUT since 2026-07-27 (user call: "part of
## the fun of Twisted Metal was seeing your vehicle flip on its head and blow
## up"). The saucer no longer blinks out into a burst. It gets kicked into the
## air, spins on all three axes, falls ballistically, bounces off the ground,
## sheds sparks the whole way — and THEN explodes, at the end of the tumble.
## Collision is off throughout, so the corpse can't bump anyone; the respawn
## delay (3.0s) comfortably covers wreck_tumble_s (1.2s) plus the burst.
func _on_died() -> void:
	_knockback = Vector3.ZERO  # a wreck clears any shove (donor _die call)
	_arrive_t = 0.0
	_arrive_at = Vector3.INF
	_hard_contact = false
	_swipe_dive_t = 0.0
	# a corpse is not EMP'd. The stun clock doesn't tick while wrecked (the wreck
	# path returns before it), so leaving it set would respawn a grey saucer.
	_stun_t = 0.0
	_emp_lean = 0.0
	_set_emp_dark(false)
	_shadow.visible = false
	_col.set_deferred("disabled", true)
	_wreck_t = Tuning.wreck_tumble_s
	# it keeps the momentum that killed it, plus a pop — the flip needs air
	_wreck_vel = Vector3(velocity.x, 0.0, velocity.z) * 0.7 \
			+ Vector3.UP * Tuning.wreck_launch_up
	_tumble_vel = Vector3(_death_spin(), _death_spin(), _death_spin())
	_visual.visible = true


## Free 3-axis spin for the wipeout — direction and rate rolled per axis, so no
## two crashes look alike. (Yaw is fair game here: a dead saucer has no aim.)
func _death_spin() -> float:
	var rate := deg_to_rad(randf_range(
			Tuning.wreck_spin_min_deg, Tuning.wreck_spin_max_deg))
	return rate if randf() < 0.5 else -rate


## The wipeout, run in place of the normal physics step while wrecked.
func _process_wreck(delta: float) -> void:
	velocity = Vector3.ZERO
	look_rate = 0.0
	if _arrive_t > 0.0:
		_ride_beam(delta)
		return
	if _wreck_t <= 0.0:
		return  # tumble finished; just serving out the respawn delay
	_wreck_t = maxf(_wreck_t - delta, 0.0)
	_wreck_vel.y -= Tuning.wreck_gravity * delta
	var drag := exp(-Tuning.wreck_drag * delta)
	_wreck_vel.x *= drag
	_wreck_vel.z *= drag
	global_position += _wreck_vel * delta
	# skip along the ground instead of sinking through it — the bounce is where
	# most of the entertainment is, so it also re-kicks the spin
	var ground_y := _probe_ground_y()
	if not is_nan(ground_y) and global_position.y < ground_y + 0.6:
		global_position.y = ground_y + 0.6
		if _wreck_vel.y < 0.0:
			_wreck_vel.y = -_wreck_vel.y * Tuning.wreck_bounce
			_wreck_vel.x *= 0.6
			_wreck_vel.z *= 0.6
			_tumble_vel *= 1.2
	_tumble_rot += _tumble_vel * delta  # no spring, no cap: it just goes
	_visual.rotation = _tumble_rot
	_health.move_wreck_fx(global_position)
	if _wreck_t <= 0.0:
		_health.explode()
		_visual.visible = false
		_reset_tumble()


func _reset_tumble() -> void:
	_tumble_rot = Vector3.ZERO
	_tumble_vel = Vector3.ZERO
	_wreck_vel = Vector3.ZERO
	_visual.rotation = Vector3.ZERO


## Knock the hull askew (2026-07-27). Pitch and roll ONLY while alive — the
## nose must keep pointing where you aimed it (AIMING_SPEC §3).
func _kick_tumble(strength: float) -> void:
	if strength <= 0.0:
		return
	var a := randf() * TAU
	_tumble_vel.x += cos(a) * strength
	_tumble_vel.z += sin(a) * strength


## THE RECOVERY BEAM (2026-08-10 user ruling: "it should not respawn in a cut
## scene… the ufo should be regenerated by a mothership or something and
## transported in a beam to the new respawn — it should seem like some organic
## event is happening"). Fires `recovery_beam_s` before the respawn proper, out
## of the SAME downtime: the hull forms at the top of a mothership beam standing
## on the recovery point and rides it down. Nothing about the respawn's cost
## changed — this is the last stretch of it made visible.
##
## Still wrecked throughout, deliberately: out of "targets", no beam, no guns.
## The ride down is safe because it isn't a fight yet, and control lands exactly
## where it always did — at the bottom, on `regenerated`.
func _on_recovering() -> void:
	if _wreck_t > 0.0:
		_health.explode()   # out of time mid-tumble: bang now rather than never
		_wreck_t = 0.0
	_reset_tumble()
	var point := GameState.respawn_point_for(self)
	if point == Vector3.INF:
		# legacy scenes with no markers recovered IN PLACE, which was fine while
		# it was a blink; a beam has to stand on something, so pick the ground
		# under the crash site and set down there
		var g := _probe_ground_y()
		point = global_position if is_nan(g) \
				else Vector3(global_position.x, g + Tuning.hover_height, global_position.z)
	_arrive_at = point
	_arrive_t = Tuning.recovery_beam_s
	global_position = point + Vector3.UP * Tuning.recovery_beam_height
	velocity = Vector3.ZERO
	_knockback = Vector3.ZERO
	_hard_contact = false
	_visual.visible = true
	_shadow.visible = false   # no shadow until we're down — it would drag across the arena
	var beam: Node3D = RecoveryBeam.new()
	get_parent().add_child(beam)
	beam.start(point - Vector3.UP * Tuning.hover_height,
			Tuning.recovery_beam_height, Tuning.recovery_beam_s, _identity)


## Ride the light down: fast off the top, easing into the hover, so the beam
## reads as SETTING the saucer down rather than dropping it.
func _ride_beam(delta: float) -> void:
	_arrive_t = maxf(_arrive_t - delta, 0.0)
	var p: float = 1.0 - _arrive_t / maxf(Tuning.recovery_beam_s, 0.001)
	global_position = _arrive_at + Vector3.UP * Tuning.recovery_beam_height \
			* pow(1.0 - p, Tuning.recovery_settle_pow)


## Respawn (3.4): arenas provide "respawn_point" markers — come back at the
## one farthest from living enemies, full health, slots KEPT (death already
## cost the kill + the spill + the trip back). Since 2026-08-10 the point was
## already chosen at `recovering` and we are already standing on it — this just
## hands control back. `_arrive_at` unset means no beam ran (a scene with no
## Tuning window, a test harness firing `regenerated` directly), so the old
## teleport is still the fallback.
func _on_regenerated() -> void:
	var point := _arrive_at if _arrive_at != Vector3.INF \
			else GameState.respawn_point_for(self)
	if point != Vector3.INF:
		relocate_to(point)
	_arrive_at = Vector3.INF
	_arrive_t = 0.0
	_wreck_t = 0.0
	_reset_tumble()
	_visual.visible = true
	_shadow.visible = true
	_col.set_deferred("disabled", false)
	_speed_ramp = Tuning.relocate_start_speed_scale  # rolling re-start, never a dead stop


func _boost_accel() -> float:
	return _boost.accel_mult() if _boost else 1.0


func _probe_ground_y() -> float:
	# NAN = nothing below (off an edge); caller holds current height.
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = _probe_excludes()
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


## Saucers never count as ground: the probe ray starts above us, and during a
## swipe pass the victim's hull sits directly overhead — read as terrain it
## would yank the diving thief up into the saucer it's stealing from.
func _probe_excludes() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	for s in GameState.combatants():
		# validity FIRST: the roster keeps entries for saucers that a scene
		# teardown or a test harness has freed, and the typed cast below throws
		# on a freed object before any guard after it can run
		if not is_instance_valid(s):
			continue
		var b := s as CollisionObject3D
		if b != null and b != self:
			out.append(b.get_rid())
	return out


func _update_visual(delta: float, flat_vel: Vector3) -> void:
	# The saucer stays FLAT in travel — no lean, no bank (user call). Feel
	# lives in the hover bob + an occasional gentle wobble (also user calls).
	_bob_time += delta
	var speed_frac: float = clampf(
			flat_vel.length() / (Tuning.max_move_speed * _stat_speed), 0.0, 1.0)
	var bob_scale: float = 1.0 - 0.7 * speed_frac
	# ONE number drives the hull's height and the engine hum's rev (2026-07-27) —
	# they cannot drift apart because there is nothing to drift
	_bob_norm = bob_scale * sin(TAU * Tuning.hover_bob_hz * _bob_time)
	_visual.position.y = Tuning.hover_bob_amplitude * _bob_norm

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

	# crash tumble (2026-07-27), integrated as a damped spring back to level:
	# a ram or a wall slam visibly ROCKS the saucer and it rights itself over
	# about a second. Clamped so combat stays readable — the entertaining
	# version of this lives in the death wipeout, not in normal flight.
	_tumble_vel -= _tumble_rot * Tuning.tumble_spring * delta
	_tumble_vel *= exp(-Tuning.tumble_damp * delta)
	_tumble_rot += _tumble_vel * delta
	var cap := deg_to_rad(Tuning.tumble_max_deg)
	_tumble_rot.x = clampf(_tumble_rot.x, -cap, cap)
	_tumble_rot.z = clampf(_tumble_rot.z, -cap, cap)
	# the EMP keel rides ON TOP of both, on its own eased clock — a dead saucer
	# still rocks from whatever hits it, it just hangs over to one side while it does
	var keel := deg_to_rad(Tuning.emp_tilt_deg) * _emp_lean
	# ...and so does the critical-health list (HUD_SPEC §2: "listing/wobbling
	# flight" at the last state) — pitch/roll only, same rule as everything here
	var dl: Vector3 = _damage.list_rot() if _damage != null else Vector3.ZERO
	_visual.rotation = Vector3(
			wob * cos(_wobble_axis) + _tumble_rot.x + keel * cos(_emp_axis) + dl.x,
			0.0,
			wob * sin(_wobble_axis) + _tumble_rot.z + keel * sin(_emp_axis) + dl.z)
