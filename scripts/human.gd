extends Node3D
## Grabbable human — the abduction target. Deliberately has NO collision:
## never blocks bullets or the saucer, and never joins "targets", so
## grab-targets and shoot-targets stay unmistakable (§4a layering). Idles with
## a tiny sway; on capture (instant, any speed — ECONOMY_V2 §1) it rises on a
## fixed ~1s draw-up, spinning, shrinking to nothing at the mouth. That shrink
## is the visual voomp; the sound lands with real audio in the presentation
## phase. Opts into the beam via the "abductable" group — the explicit flag
## that separates loot from scenery (ECONOMY_V2 §3).

## THE CROWD (2026-08-10, Mike: "make them walk around so they're constantly
## walking… scream and throw their hands in the air and run away"). Two systems
## added on top of everything above, both cheap by construction because this
## script runs 80-108 times per arena (PERFORMANCE.md):
##
## WANDER — stroll to a spot near home, stand a while, go again. The pack's
## people are POSED STATIC MESHES, not rigged animation, and that turns out to
## be enough: pose + translation + a step BOB reads as walking at every distance
## this game shows a person at. The bob is the whole trick; without it a sliding
## statue is instantly wrong, and with it nobody asks whether the legs move.
##
## PANIC — a beam taking anyone alerts everyone inside panic_radius: FREEZE with
## your hands up, scream, THEN run. The freeze is load-bearing. A crowd that
## simply scatters reads as physics; a crowd that stops dead and looks up first
## reads as a crowd that understood what it just saw, and it also gives the
## player a beat to notice they caused it.
##
## Two costs are actively managed rather than hoped about:
##   · walkers past walker_active_range from the CAMERA stop thinking entirely.
##     They are background props. Nothing accumulates while frozen, so they are
##     not "paused mid-stride" — they simply resume, and nobody was watching.
##   · the terrain raycast is STAGGERED over walker_snap_cycle frames per
##     instance, so ~1/6th of the crowd rays on any frame instead of all of it.
##     At walker_speed that is ~2cm of drift between snaps.

signal abducted

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const ModelLib := preload("res://scripts/model_lib.gd")
const Lines := preload("res://scripts/abductee_lines.gd")
const CrowdVoice := preload("res://scripts/crowd_voice.gd")
const SUCK_POINT_DROP := 0.8   # pull target sits this far under the hull
const DROP_TIME := 0.7         # s of tumble from the wreck to the ground (cosmetic)
## A WALKER DOES NOT FIGHT ANOTHER SYSTEM FOR ITS OWN POSITION. The contract is
## `hold_still()`: any system that writes an abductable's position each frame
## calls it, and the walker stands down — no wander, no panic, and crucially no
## ground snap. Today's only caller is the gravity well, which hoists props into
## its ball and had the staggered snap yanking them straight back down (caught by
## _probe_items — the well managed 0.2u of lift where it wanted 2u+).
##
## It is an explicit call rather than a "have I drifted upward" heuristic
## because the heuristic loses: the well raises a prop by SCALING its offset
## toward a floating centre, a few millimetres per tick at first and none at all
## once the prop settles into its orbit shell — smaller than the y change of
## walking up a hill, at every point where telling them apart would matter.
const AIRBORNE_Y := 0.6        # BACKSTOP only, for a lifter that never calls
							   # hold_still: never snap something plainly airborne
const AIRBORNE_HOLD := 0.25    # s a hold_still() call buys — re-armed per frame
							   # by the holder, so releasing it just stops calling

var idle_sway := true          # gentle idle rock; vehicles park dead still (3.3)
var wanders := true            # strolls around its spot; vehicles park (ECONOMY §3.3)
var panics := true             # flees a nearby abduction. The shotgunner does NOT —
							   # it is the one abductable that shoots back, and a
							   # gunman who runs is a different character (1.9)

var _beaming := false          # in transit when true; idle otherwise
var _dropping := false         # spilling out of a wreck — falling, not yet grabbable
var _life := 0.0               # H5: >0 = a spilled drop with cargo_drop_lifetime left;
							   # 0 = a normal (immortal) abductable
var _drop_from := Vector3.ZERO
var _drop_to := Vector3.ZERO
var _drop_t := 0.0
var _puller: Node3D = null
var _grab_from := Vector3.ZERO # where the beam caught it — the transit path start
var _transit_t := 0.0          # 0..1 over the puller's transit time
var _transit_time := 1.0       # this draw-up's duration — the PULLER's beam strength
							   # sets it (Phase 5 roster), captured per grab/steal
var _t := 0.0
var _walking := false          # diegetic entry (3.5) — en route from source to spot
var _walk_to := Vector3.ZERO
var _walk_speed := 2.0
# ---- the crowd (2026-08-10) ----
var _home := Vector3.ZERO      # the slot's spot; wander stays in a ring around it
var _homed := false            # ⚑ home is claimed on the first ground step, NOT in
							   # _ready: district_regen._spawn add_child()s FIRST and
							   # positions AFTER, so _ready always sees the origin.
							   # Read it there and every walker in the arena sets off
							   # for the middle of the map. (Caught by _probe_crowd.)
var _stroll := false           # currently ambling to _stroll_to
var _stroll_to := Vector3.ZERO
var _pause := 0.0              # s left standing still before the next stroll
var _panic := 0.0              # s left of the panic (freeze then run); 0 = calm
var _flee := Vector3.ZERO      # unit heading away from whatever scared us
var _step := 0.0               # step-bob phase — advances only while actually moving,
							   # so a paused walker's feet stop with the rest of it
var _idle_pose := "idle"       # the pose this figure returns to (dress_pickup rolled it)
var _posed := false            # has a pose set at all (livestock/vehicles do not)
var _snap_slot := 0            # which frame of walker_snap_cycle this one rays on
var _airborne_cd := 0.0        # s left of "something else owns my position" (see AIRBORNE_Y)

## Camera position, looked up ONCE PER FRAME for the whole crowd rather than
## once per specimen — at 100+ walkers the viewport/camera lookup is itself the
## cost the range check exists to avoid.
static var _cam_pos := Vector3.ZERO
static var _cam_frame := -1

@onready var _body: Node3D = $Body
@onready var _sway_phase := randf() * TAU


func _ready() -> void:
	add_to_group("abductable")  # the beam's opt-in flag — scenery never joins
	add_to_group("humans")      # human-specific subset (rival hunt AI, drop bookkeeping)
	add_to_group("human")       # materialized (present in the world) — for the pool spawner's field count
	# 6.2 (2026-07-31): the primitive body is swapped for a posed Quaternius
	# character BEFORE painting, so the palette paints the real silhouette.
	# The Ember accent survives the swap (night visibility).
	ModelLib.dress_pickup(self)
	# 6.1: banded lighting + the inverted-hull outline — abductables are one of
	# the two things that outline (§3.2: outlined = interactable). Routed through
	# the palette (2026-07-28) so a blue-world arena gets the uniform warm-white
	# glow instead, without this script knowing which world it is standing in.
	ArtPipeline.paint_pickup(self)
	_crowd_ready()


## Yield metadata (3.3, ECONOMY_V2 §5): what the voomp gives the abductor.
## Humans (all sub-types — §5 forbids differentiating them) are health.
## Vehicles/livestock override in abductable_vehicle.gd.
func yield_kind() -> String:
	return "health"


func yield_amount() -> float:
	return Tuning.yield_health_human


## H7 (HARVEST_SPEC §8): what one of these is worth when BANKED. Everything is
## 1 (§2: all cargo is worth 1, user-ruled); the scientist overrides — the one
## ruled exception.
func cargo_worth() -> int:
	return 1


## Humans are the 2.3 pool/score resource (books retire at 3.4);
## vehicles/livestock live outside those books.
func pool_tracked() -> bool:
	return true


## Diegetic entry (3.5, ECONOMY_V2 §10): appear at `from` (a doorway, a road
## mouth, the map edge) and travel to `to` on the ground — never pop into
## place. Abductable the whole way (catching a vehicle on the road in is
## legitimate greed); abduction simply interrupts the trip.
func walk_in(from: Vector3, to: Vector3, speed: float) -> void:
	global_position = from
	_walk_to = to
	_home = to                 # the spot the slot chose IS this one's home patch
	_walk_speed = speed
	_walking = true
	_set_pose("walk")
	var dir := to - from
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)  # face where you're headed (fwd is -Z)


func begin_abduct(puller: Node3D) -> void:
	remove_from_group("abductable")  # claimed — no beam can double-grab it
	if is_in_group("humans"):        # vehicles (3.3) were never huntable
		remove_from_group("humans")
	_life = 0.0                      # rescued before expiry — a normal specimen again (H5)
	_body.visible = true             # never ride the beam mid-blink
	_walking = false                 # the trip ends here
	_stroll = false
	_panic = 0.0
	_body.position.y = 0.0           # drop the step bob before the ride starts
	# HANDS UP AND SCREAMING (2026-08-10). The pose is the covering-eyes figure —
	# the one that reads as "arms up, not looking" from every angle, which is
	# what you want from something spinning on its way to a saucer. The line
	# fires ONCE here, not per frame, and the neighbours find out at the same
	# moment the player does.
	_set_pose("cover")
	if Tuning.abductee_speaks:
		CrowdVoice.speak(self, voice_lines())
	_alert_neighbours()
	_beaming = true
	_puller = puller
	_grab_from = global_position
	_transit_t = 0.0
	_transit_time = _puller_transit_time(puller)


## Abduction swipe hand-off (WEAPONS_SPEC §4, 3.2): mid-transit theft. The
## transit RESTARTS under the thief — the body re-inflates from its shrink and
## gets re-sucked, which is the visible "item changed hands" tell, and every
## steal re-opens the full ~1s window so third-party re-swipes stay possible
## (no immunity, §4.2).
func swipe_to(thief: Node3D) -> void:
	_puller = thief
	_grab_from = global_position
	_transit_t = 0.0
	_transit_time = _puller_transit_time(thief)


## Saucer roster (Phase 5): beam strength scales the draw-up — a strong beam
## lands the voomp sooner, so its steal window is genuinely shorter. Guarded
## for pullers without a profile (baseline ~1s stands for them).
func _puller_transit_time(puller: Node3D) -> float:
	return puller.beam_transit_time() if puller.has_method("beam_transit_time") \
			else Tuning.beam_transit_time


## The falter spill (H5, HARVEST_SPEC §7): tumble visibly out of the wreck
## point and fall to a landing spot — the spill has to READ (playtest call;
## it's a signature moment). Not grabbable until landed. A drop is a TIMED
## pile: it persists cargo_drop_lifetime with a blink tell at the end, then
## despawns — permanent drops would silt the map with free score, instant
## despawn would make kills hollow. Re-abducted in time, it is normal cargo.
func begin_drop(land_pos: Vector3) -> void:
	remove_from_group("abductable")
	if is_in_group("humans"):
		remove_from_group("humans")
	_life = Tuning.cargo_drop_lifetime
	_dropping = true
	_drop_from = global_position
	_drop_to = land_pos
	_drop_t = 0.0
	_stroll = false
	_walking = false
	_body.position.y = 0.0
	# a spilled specimen lands where it lands and lives there — home moves with
	# it, or it would immediately trudge back to a slot spot across the map
	_home = land_pos
	_homed = true
	_panic = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _dropping:
		_drop_t += delta
		var t := clampf(_drop_t / DROP_TIME, 0.0, 1.0)
		# accelerating fall (t² on height) + flat drift outward + a tumble
		global_position = Vector3(
				lerpf(_drop_from.x, _drop_to.x, t),
				lerpf(_drop_from.y, _drop_to.y, t * t),
				lerpf(_drop_from.z, _drop_to.z, t))
		_body.rotation.x += 7.0 * delta
		_body.rotation.z += 5.0 * delta
		if t >= 1.0:
			_dropping = false
			_body.rotation = Vector3.ZERO  # land on your feet — cartoon rules
			# and stay visibly shaken: hands up where you landed, for as long as
			# the pile lasts. It does NOT run (see _ground_step) — the scramble
			# needs something to scramble FOR.
			_set_pose("cover")
			add_to_group("abductable")
			add_to_group("humans")
		return
	if not _beaming:
		# the drop clock (H5): idle spilled specimens expire. The last stretch
		# BLINKS — a loud, cheap "going, going" tell — then the pile is gone.
		if _life > 0.0:
			_life -= delta
			if _life <= 0.0:
				queue_free()
				return
			_body.visible = _life > 1.4 or fmod(_life, 0.22) > 0.08
		_ground_step(delta)
		return

	if not is_instance_valid(_puller):
		abducted.emit()  # puller vanished mid-pull; finish the grab and go
		queue_free()
		return

	# Fixed-DURATION draw-up (ADDENDUM §1 — the ~1s is load-bearing, uniform):
	# progress runs on time, not distance, so a full-speed saucer drags its
	# catch along beneath it and the swipe window (3.2) is the same length for
	# everyone. Lerp from the static grab point to the live puller position
	# lands exactly under the hull at t = 1 no matter how the saucer moves.
	_transit_t = minf(_transit_t + delta / _transit_time, 1.0)
	var rise := _transit_t * _transit_t  # accelerating suction — slow lift-off, fast finish
	var target := _puller.global_position + Vector3.DOWN * SUCK_POINT_DROP
	global_position = _grab_from.lerp(target, rise)
	_body.rotation.y += deg_to_rad(lerpf(180.0, 900.0, rise)) * delta
	# shrink to nothing over the last stretch — the voomp
	_body.scale = Vector3.ONE * lerpf(1.0, 0.1, rise * rise)
	if _transit_t >= 1.0:
		abducted.emit()
		queue_free()


## ═══════════════════ THE CROWD ══════════════════════════════════════════════

## Everything a specimen does while it is standing in the world, in priority
## order: the diegetic ENTRANCE outranks a PANIC outranks a STROLL. Ordered
## rather than blended so two states can never drive position in the same frame,
## which is the bug that makes ambient crowds jitter.
func _ground_step(delta: float) -> void:
	if not _homed:
		_home = global_position     # wherever the spawner actually put us
		_homed = true
	if _airborne_cd > 0.0:
		_airborne_cd -= delta       # held aloft by something else — do nothing at all
		return
	if _walking:
		if _travel(_walk_to, _walk_speed, delta):
			_walking = false
			_settle()
		else:
			_bob(delta, Tuning.walker_bob_hz)
		return
	if _panic > 0.0:
		_panic_step(delta)
		return
	var moving := false
	# A SPILLED PILE STAYS WHERE IT LANDED (H5, HARVEST_SPEC §7). The crash site
	# is a contested prize both saucers race for; a pile that wanders off is a
	# pile nobody can race for, and the scramble IS the payoff for the kill.
	if _life <= 0.0 and wanders and Tuning.crowd_walks and _in_view():
		moving = _wander_step(delta)
	if not moving and idle_sway:
		_body.rotation.z = 0.04 * sin(_t * 1.7 + _sway_phase)


## Stroll → stand → stroll, inside _wander_radius() of home. Targets are rolled
## one at a time, never queued: a wandering prop has no plan, and giving it one
## would cost memory per specimen for something nobody can perceive.
## Returns whether it moved this frame (the caller owns the idle sway).
func _wander_step(delta: float) -> bool:
	if _stroll:
		if _travel(_stroll_to, _speed(), delta):
			_stroll = false
			_pause = randf_range(_pause_min(), _pause_max())
			_settle()
			return false
		_bob(delta, Tuning.walker_bob_hz)
		return true
	_pause -= delta
	if _pause <= 0.0:
		var a := randf() * TAU
		# sqrt() spreads targets evenly over the DISC — without it everyone
		# crowds the centre and the wander looks like a magnet
		var r := sqrt(randf()) * _wander_radius()
		_stroll_to = Vector3(_home.x + cos(a) * r, global_position.y,
				_home.z + sin(a) * r)
		_stroll = true
		_set_pose("walk")
	return false


## FREEZE, THEN RUN. panic_freeze_s of hands-up staring comes first and the legs
## only work after it — see the header: the freeze is what makes this read as
## fright rather than physics, and it gives the player a beat to notice they
## caused it.
func _panic_step(delta: float) -> void:
	_panic -= delta
	if _panic <= 0.0:
		_panic = 0.0
		_settle()
		_pause = randf_range(_pause_min(), _pause_max())
		return
	if _panic > Tuning.panic_run_s:
		return                      # the freeze — the pose is already set, nothing moves
	if not _in_view():
		return                      # nobody watching: burn the clock, skip the work
	if _flee == Vector3.ZERO:
		var a := randf() * TAU
		_flee = Vector3(cos(a), 0.0, sin(a))
	# never flee off the playable circle — at the rim, turn and run inward. The
	# alternative is a slow leak of loot over the boundary across a long match.
	if global_position.length() > Tuning.arena_radius - Tuning.relocate_inset:
		_flee = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
	_set_pose("run")
	_travel(global_position + _flee * 4.0, _run_speed(), delta)
	_bob(delta, Tuning.panic_bob_hz)


## THE CONTRACT (see AIRBORNE_HOLD): "I am writing this object's position right
## now, keep your hands off it." Called every frame by the holder while it holds;
## the walker resumes on its own once the calls stop. Safe on anything
## abductable, so a caller never has to ask what it is holding.
func hold_still(seconds := AIRBORNE_HOLD) -> void:
	_airborne_cd = maxf(_airborne_cd, seconds)
	_stroll = false
	_panic = 0.0


## Somebody nearby just went up. Callable on ANY abductable — a parked truck
## ignores it — which is why the broadcast never has to know what it is talking
## to. `may_speak` is rationed by the broadcaster, not decided here.
func panic(from: Vector3, may_speak := false) -> void:
	if not panics or not Tuning.crowd_walks:
		return
	# a spilled pile stays put on purpose (H5): the contest is the payoff, and a
	# pile that scatters is a pile you cannot race anyone for
	if _beaming or _dropping or _life > 0.0:
		return
	var away := global_position - from
	away.y = 0.0
	_flee = away.normalized() if away.length() > 0.01 else Vector3.ZERO
	_panic = Tuning.panic_freeze_s + Tuning.panic_run_s
	_stroll = false
	_walking = false
	# HANDS IN THE AIR: the looking-up figure, held through the freeze, TURNED TO
	# FACE the thing that scared it. You turn to run afterwards.
	_set_pose("look")
	if away.length() > 0.01:
		rotation.y = atan2(away.x, away.z)   # face `from` (forward is -Z)
	if may_speak:
		CrowdVoice.speak(self, bystander_lines())


## THE BROADCAST, fired once from begin_abduct. Walks the "abductable" group —
## the only list that already exists and exactly the right one: scenery was
## never in it, and anything already claimed by a beam has left it. A few
## hundred distance checks a handful of times a second.
func _alert_neighbours() -> void:
	if not Tuning.crowd_walks or not is_inside_tree():
		return
	var here := global_position
	var r2 := Tuning.panic_radius * Tuning.panic_radius
	var near: Array = []
	for n in get_tree().get_nodes_in_group("abductable"):
		var p := n as Node3D
		if p == null or p == self or not ("panics" in p) or not p.panics:
			continue
		var d2 := p.global_position.distance_squared_to(here)
		if d2 <= r2:
			near.append([d2, p])
	near.sort_custom(func(a, b): return a[0] < b[0])
	# NEAREST FIRST for the lines, and only a few of them: twenty people
	# shouting at once is noise, and the abductee's line is the one that has to
	# land. Everyone in radius still panics — it is only the voice that is rationed.
	var spoke := 0
	for e in near:
		var may := spoke < Tuning.panic_max_voices \
				and randf() < Tuning.panic_chatter_chance
		if may:
			spoke += 1
		(e[1] as Node3D).panic(here, may)


## Straight-line ground travel — no pathing (walkers are ambient props; entry
## routes are chosen down open lanes and a wander target is a few units from
## where it already stood). Returns true on arrival. Ray-snapped so hills are
## climbed, but only on this instance's slot of the raycast cycle.
func _travel(to: Vector3, speed: float, delta: float) -> bool:
	var d := to - global_position
	d.y = 0.0
	var step := speed * delta
	var arrived := false
	if d.length() <= maxf(step, 0.05):
		global_position = Vector3(to.x, global_position.y, to.z)
		arrived = true
	else:
		var dir := d.normalized()
		global_position += dir * step
		rotation.y = atan2(-dir.x, -dir.z)   # face where you're headed (fwd is -Z)
	if Engine.get_process_frames() % maxi(Tuning.walker_snap_cycle, 1) == _snap_slot:
		_snap_to_ground()
	return arrived


func _snap_to_ground() -> void:
	var query := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 12.0,
			global_position + Vector3.DOWN * 60.0)
	# the shotgunner's root is a physics body (it has to stop bullets), so
	# without this it rays onto its own collider and climbs itself. Duck-typed:
	# this script's static type is Node3D, which has no get_rid at all.
	if has_method("get_rid"):
		query.exclude = [call("get_rid")]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit:
		return
	var gy: float = hit.position.y + 0.05
	if global_position.y > gy + AIRBORNE_Y:
		hold_still()      # the backstop: plainly airborne, never drag it down
		return
	global_position.y = gy


## THE STEP BOB — the whole reason a posed static mesh reads as a walking
## person. A vertical footfall plus a roll into the step; the phase advances
## ONLY while moving, so stopping stops the feet instead of leaving them jogging
## on the spot. On the Body node only — the root's yaw is the facing.
func _bob(delta: float, hz: float) -> void:
	_step += delta * hz * TAU
	_body.position.y = absf(sin(_step)) * Tuning.walker_bob_amp
	_body.rotation.z = sin(_step * 0.5) * Tuning.walker_lean


## Back to unbothered: this figure's own idle pose (dress_pickup rolled it —
## standing, picking something up, gazing at the sky), feet down, level.
func _settle() -> void:
	_set_pose(_idle_pose)
	_body.position.y = 0.0
	_body.rotation.z = 0.0


func _set_pose(pose: String) -> void:
	if _posed:
		ModelLib.set_pose(self, pose)


## Is anyone close enough for this one's behaviour to matter? Past
## walker_active_range it stops thinking entirely. Nothing accumulates while
## frozen, so it RESUMES rather than catching up — and nobody was watching.
func _in_view() -> bool:
	var f := Engine.get_process_frames()
	if f != _cam_frame:
		_cam_frame = f
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_cam_pos = cam.global_position
	return _cam_pos.distance_squared_to(global_position) \
			<= Tuning.walker_active_range * Tuning.walker_active_range


## The crowd's per-instance bookkeeping. Split out of _ready because
## abductable_vehicle.gd deliberately does NOT call super() — it builds its own
## groups — so both entry points call this and neither can forget half of it.
func _crowd_ready() -> void:
	_home = global_position
	_posed = ModelLib.has_poses(self)
	if _posed:
		_idle_pose = String(get_meta("pose_now"))
	# spread the raycast slots by instance id: even split, no shared counter
	_snap_slot = int(get_instance_id()) % maxi(Tuning.walker_snap_cycle, 1)
	_pause = randf_range(_pause_min(), _pause_max())


# ---- per-species dials, overridden exactly the way yield_kind() is ----------

func _speed() -> float:
	return Tuning.walker_speed


func _run_speed() -> float:
	return Tuning.panic_run_speed


func _wander_radius() -> float:
	return Tuning.walker_wander_radius


func _pause_min() -> float:
	return Tuning.walker_pause_min


func _pause_max() -> float:
	return Tuning.walker_pause_max


## Which line set this one draws from when the beam takes IT…
func voice_lines() -> Array:
	return Lines.ABDUCTED


## …and when it is only watching a neighbour go up.
func bystander_lines() -> Array:
	return Lines.BYSTANDER
