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

const SUCK_POINT_DROP := 0.8   # pull target sits this far under the hull
const DROP_TIME := 0.7         # s of tumble from the wreck to the ground (cosmetic)

var idle_sway := true          # gentle idle rock; vehicles park dead still (3.3)

var _beaming := false          # in transit when true; idle otherwise
var _dropping := false         # spilling out of a wreck — falling, not yet grabbable
var _drop_from := Vector3.ZERO
var _drop_to := Vector3.ZERO
var _drop_t := 0.0
var _puller: Node3D = null
var _grab_from := Vector3.ZERO # where the beam caught it — the transit path start
var _transit_t := 0.0          # 0..1 over Tuning.beam_transit_time
var _t := 0.0

@onready var _body: Node3D = $Body
@onready var _sway_phase := randf() * TAU


func _ready() -> void:
	add_to_group("abductable")  # the beam's opt-in flag — scenery never joins
	add_to_group("humans")      # human-specific subset (rival hunt AI, drop bookkeeping)
	add_to_group("human")       # materialized (present in the world) — for the pool spawner's field count


## Yield metadata (3.3, ECONOMY_V2 §5): what the voomp gives the abductor.
## Humans (all sub-types — §5 forbids differentiating them) are health.
## Vehicles/livestock override in abductable_vehicle.gd.
func yield_kind() -> String:
	return "health"


func yield_amount() -> float:
	return Tuning.yield_health_human


## Humans are the 2.3 pool/score resource (books retire at 3.4);
## vehicles/livestock live outside those books.
func pool_tracked() -> bool:
	return true


func begin_abduct(puller: Node3D) -> void:
	remove_from_group("abductable")  # claimed — no beam can double-grab it
	if is_in_group("humans"):        # vehicles (3.3) were never huntable
		remove_from_group("humans")
	_beaming = true
	_puller = puller
	_grab_from = global_position
	_transit_t = 0.0


## Abduction swipe hand-off (WEAPONS_SPEC §4, 3.2): mid-transit theft. The
## transit RESTARTS under the thief — the body re-inflates from its shrink and
## gets re-sucked, which is the visible "item changed hands" tell, and every
## steal re-opens the full ~1s window so third-party re-swipes stay possible
## (no immunity, §4.2).
func swipe_to(thief: Node3D) -> void:
	_puller = thief
	_grab_from = global_position
	_transit_t = 0.0


## Drop-on-wreck spill (§7): tumble visibly out of the wreck point and fall to
## a landing spot — the spill has to READ (playtest call; it's a signature
## moment). Not grabbable until landed.
func begin_drop(land_pos: Vector3) -> void:
	remove_from_group("abductable")
	if is_in_group("humans"):
		remove_from_group("humans")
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
	_transit_t = minf(_transit_t + delta / Tuning.beam_transit_time, 1.0)
	var rise := _transit_t * _transit_t  # accelerating suction — slow lift-off, fast finish
	var target := _puller.global_position + Vector3.DOWN * SUCK_POINT_DROP
	global_position = _grab_from.lerp(target, rise)
	_body.rotation.y += deg_to_rad(lerpf(180.0, 900.0, rise)) * delta
	# shrink to nothing over the last stretch — the voomp
	_body.scale = Vector3.ONE * lerpf(1.0, 0.1, rise * rise)
	if _transit_t >= 1.0:
		abducted.emit()
		queue_free()
