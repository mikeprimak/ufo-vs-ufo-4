extends Node
## Heat-managed boost (LIFTED per LIFT_MAP §2, GAME_SPEC §10): hold boost for
## extra speed while heat climbs on a 0-100 gauge; hit the top -> overheat
## stall (reduced speed, boost locked out) for a beat. The skill is riding the
## edge. Steering is NEVER touched — this only scales speed; the camera sells
## it (cam_sell hooks pre-wired at 1.1). Donor's boost-pad surge stripped
## (racer-only, LIFT_MAP §6). Shares the gauge with the shield via add_heat()
## (§5c). Silent for now — the donor's rising-whine warning returns at 4.2;
## until then the heat gauge color IS the warning.
## Input buffered in _process (intent); _physics_process consumes it.

var heat := 0.0            # 0..overheat_threshold
var overheat_left := 0.0   # s of stall remaining; > 0 = overheated
var boosting := false      # boost actually active this frame (held + allowed)

var _boost_intent := false
var _mult := 1.0           # smoothed multiplier — boost carries momentum, no snap
var _ext_heat_hold := 0.0  # s left of cooling suppression (external drain, e.g. shield)

@onready var player: CharacterBody3D = get_parent()


func _process(_delta: float) -> void:
	_boost_intent = Input.is_action_pressed("boost")


func _physics_process(delta: float) -> void:
	if overheat_left > 0.0:
		overheat_left -= delta
		boosting = false
	else:
		# wrecked saucers don't boost; heat just cools through the downtime
		boosting = _boost_intent and not player.is_wrecked()

	_ext_heat_hold = maxf(_ext_heat_hold - delta, 0.0)
	if Tuning.dev_unlimited_energy:  # DEV: never heat up — boost/shield/gun are free
		heat = 0.0
	elif boosting:
		heat += Tuning.heat_gain_per_s * delta
		if heat >= Tuning.overheat_threshold:
			_overheat()
	elif _ext_heat_hold == 0.0:  # an external drain (shield) pauses cooling
		heat = maxf(heat - Tuning.heat_cool_per_s * delta, 0.0)

	# momentum: the actual multiplier eases toward the target — a quick kick
	# on engage, a slow coast back down on release (never a snap to normal)
	var target := _target_multiplier()
	var rate: float = Tuning.boost_ramp_up if target > _mult else Tuning.boost_ramp_down
	_mult = lerpf(_mult, target, 1.0 - exp(-rate * delta))


## The multiplier the player's desired-move speed folds in — the smoothed
## value, so releasing boost coasts down instead of snapping.
func speed_multiplier() -> float:
	return _mult


## Where the multiplier is headed. The overheat stall wins outright.
func _target_multiplier() -> float:
	if overheat_left > 0.0:
		return Tuning.overheat_speed_scale
	return Tuning.boost_multiplier if boosting else 1.0


## 0..1 "how boosted do we look" for the camera pullback + FOV widen. During
## the stall this reads 0 — the camera sagging back in IS the penalty read.
func cam_sell() -> float:
	return clampf((speed_multiplier() - 1.0) / (Tuning.boost_multiplier - 1.0), 0.0, 1.0)


## Shared reserve (§5c): the shield drains the same gauge and gets the same
## overheat when it maxes out. Cooling pauses briefly so the stated drain
## rate is what the player actually pays.
func add_heat(amount: float) -> void:
	if Tuning.dev_unlimited_energy:  # DEV: shield/gun cost nothing
		return
	_ext_heat_hold = 0.1
	heat += amount
	if heat >= Tuning.overheat_threshold:
		_overheat()


func _overheat() -> void:
	heat = Tuning.overheat_threshold
	overheat_left = Tuning.overheat_stall_time
	boosting = false
