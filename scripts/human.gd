extends Node3D
## Grabbable human — the abduction target. Deliberately has NO collision:
## never blocks bullets or the saucer, and never joins "targets", so
## grab-targets and shoot-targets stay unmistakable (§4a layering). Idles with
## a tiny sway; on capture (instant, any speed — ECONOMY_V2 §1) it rises on a
## fixed ~1s draw-up, spinning, shrinking to nothing at the mouth. That shrink
## is the visual voomp; the sound lands with real audio in the presentation
## phase. Opts into the beam via the "abductable" group — the explicit flag
## that separates loot from scenery (ECONOMY_V2 §3).

signal abducted

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const ModelLib := preload("res://scripts/model_lib.gd")
const SUCK_POINT_DROP := 0.8   # pull target sits this far under the hull
const DROP_TIME := 0.7         # s of tumble from the wreck to the ground (cosmetic)

var idle_sway := true          # gentle idle rock; vehicles park dead still (3.3)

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
	_walk_speed = speed
	_walking = true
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
		if _walking:
			_walk_step(delta)
		if idle_sway:
			_body.rotation.z = 0.04 * sin(_t * 1.7 + _sway_phase)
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


## Straight-line ground travel — no pathing (walkers are ambient props; route
## sources are chosen down open lanes). Ray-snapped so hills are climbed.
func _walk_step(delta: float) -> void:
	var to := _walk_to - global_position
	to.y = 0.0
	var step := _walk_speed * delta
	if to.length() <= step:
		global_position = Vector3(_walk_to.x, global_position.y, _walk_to.z)
		_walking = false
	else:
		global_position += to.normalized() * step
	var query := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 12.0,
			global_position + Vector3.DOWN * 60.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		global_position.y = hit.position.y + 0.05
