extends Node3D
## Grabbable human — the abduction target (GAME_SPEC §6-beam). Deliberately has
## NO collision: never blocks bullets or the saucer, and never joins "targets",
## so grab-targets and shoot-targets stay unmistakable (§4a layering). Idles
## with a tiny sway, shivers while a beam charges overhead, then rises on an
## accelerating pull — spinning, shrinking to nothing at the mouth. That shrink
## is the visual voomp; the sound lands with real audio in 4.2.

signal abducted

const RISE_SAFETY_S := 3.0     # hard cap — the grab always completes, even if the saucer flees
const SUCK_POINT_DROP := 0.8   # pull target sits this far under the hull
const SHIVER_DECAY := 3.0      # /s — shiver dies fast once the beam moves on
const DROP_TIME := 0.7         # s of tumble from the wreck to the ground (cosmetic)

var _beaming := false          # rising when true; idle otherwise
var _dropping := false         # spilling out of a wreck — falling, not yet grabbable
var _drop_from := Vector3.ZERO
var _drop_to := Vector3.ZERO
var _drop_t := 0.0
var _beam_charge := 0.0        # 0..1, re-fed by the beam each frame while charging
var _puller: Node3D = null
var _rise_t := 0.0
var _t := 0.0

@onready var _body: Node3D = $Body
@onready var _sway_phase := randf() * TAU


func _ready() -> void:
	add_to_group("humans")   # grabbable subset — dropped while abducting/falling
	add_to_group("human")    # materialized (present in the world) — for the pool spawner's field count


## The beam feeds the dwell fraction while this human is under it; the shiver
## self-decays, so no "stop" call is needed when the beam drifts off.
func feed_beam_charge(frac: float) -> void:
	_beam_charge = frac


func begin_abduct(puller: Node3D) -> void:
	remove_from_group("humans")  # claimed — the beam's dwell moves on to the next one
	_beaming = true
	_puller = puller


## Drop-on-wreck spill (§7): tumble visibly out of the wreck point and fall to
## a landing spot — the spill has to READ (playtest call; it's a signature
## moment). Not grabbable until landed.
func begin_drop(land_pos: Vector3) -> void:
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
			add_to_group("humans")
		return
	if not _beaming:
		var sway := 0.04 * sin(_t * 1.7 + _sway_phase)
		var shiver := _beam_charge * 0.18 * sin(_t * 45.0)
		_body.rotation.z = sway + shiver
		_beam_charge = maxf(_beam_charge - SHIVER_DECAY * delta, 0.0)
		return

	if not is_instance_valid(_puller):
		abducted.emit()  # puller vanished mid-pull; finish the grab and go
		queue_free()
		return

	_rise_t += delta
	var ramp := clampf(_rise_t / Tuning.beam_rise_time, 0.0, 1.0)
	var target := _puller.global_position + Vector3.DOWN * SUCK_POINT_DROP
	# the vacuum accelerates: slow lift-off, fast finish — reads as suction
	var speed := lerpf(4.0, 30.0, ramp * ramp)
	global_position = global_position.move_toward(target, speed * delta)
	_body.rotation.y += deg_to_rad(lerpf(180.0, 900.0, ramp)) * delta
	# shrink to nothing over the last stretch — the voomp
	var closeness := clampf(1.0 - global_position.distance_to(target) / 3.0, 0.0, 1.0)
	_body.scale = Vector3.ONE * lerpf(1.0, 0.1, closeness * closeness)
	if global_position.distance_to(target) < 0.5 or _rise_t > RISE_SAFETY_S:
		abducted.emit()
		queue_free()
