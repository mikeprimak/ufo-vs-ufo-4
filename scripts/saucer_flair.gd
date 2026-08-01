extends Node3D
## Drives the saucer's living lights (2026-07-31, reworked 2026-08-01 when the
## greeble cull deleted the mast and dish — see saucer_hulls._classic). Attached
## to the `Flair` node saucer_hulls.gd builds under every hull's `Visual`, so it
## comes for free on the player, the rivals, and any duplicated copy.
##
## Three jobs, all made of `visible` flags and one scale — none of this may cost
## a material, a light, or a particle (potato doctrine):
##
##  1. THE BEACON blinks — a short flash on a slow period, like an aircraft
##     anti-collision light — and holds lit + swells during the travel sound's
##     accents: `ufo_engine.gd`'s accent bus publishes `accent_env(kind)` for
##     exactly this, and the beacon is its one visual subscriber (which is why
##     it survived the greeble cull: functional, not decorative). It DIES at the
##     heavy damage state — dead comms read as hurt from any angle.
##  2. THE BOOST BLINK alternates the silhouette lamp belt — every other lamp on
##     while its neighbours are off, flipping fast (star mode's tell). Two
##     `visible` flags, because the belt is two interleaved merged meshes.
##  3. THE DAMAGE LAMPS (2026-08-01, HUD_SPEC §2): this file owns the belt, so
##     the damage states' light behaviour lives here too, read off the sibling
##     saucer_damage.gd. Heavy: the B half of the belt is dead and the surviving
##     half drops out in irregular blinks. Critical: the survivors strobe
##     unstably. Boost wins the argument while it's held — star mode is a mode.
##
## Everything is guarded for a body missing any of the components (a bare
## harness dummy, a drone's copied hull): those get a steady beacon, full belt.

var _t := 0.0
var _engine: Node = null            # UfoEngine — accent bus, may be absent
var _boost: Node = null             # SpeedBoostItem — may be absent
var _damage: Node = null            # saucer_damage.gd — may be absent
var _body: Node = null              # the saucer body, for the cloak guard
var _beacon: MeshInstance3D = null
var _lamps_a: MeshInstance3D = null
var _lamps_b: MeshInstance3D = null
var _swollen := false
var _drop_on := true                # heavy-state dropout: is the belt currently lit
var _drop_t := 0.0                  # s until the dropout flips


func _ready() -> void:
	_beacon = get_node_or_null("Beacon") as MeshInstance3D
	var visual := get_parent()
	if visual != null:
		_lamps_a = visual.get_node_or_null("RimLampsA") as MeshInstance3D
		_lamps_b = visual.get_node_or_null("RimLampsB") as MeshInstance3D
		_body = visual.get_parent()
		if _body != null:
			_engine = _body.get_node_or_null("Engine")
			_boost = _body.get_node_or_null("SpeedBoostItem")
			_damage = _body.get_node_or_null("DamageStates")
	# desync — six saucers beaconing in lockstep would read as one machine
	_t = randf() * Tuning.flair_beacon_period


func _process(delta: float) -> void:
	_t += delta
	# a cloak owns hull visibility outright (it hides parts and restores exactly
	# what IT hid) — poking lamp flags underneath it would hang lit lamps on the
	# player's ghost, so while cloaked this file keeps its hands off
	if _body != null and _body.has_method("is_cloaked") and _body.is_cloaked():
		return
	var s: int = _damage.state() if _damage != null else 0
	_do_beacon(s)
	_do_lamps(s, delta)


func _do_beacon(s: int) -> void:
	if _beacon == null:
		return
	var on: bool = fmod(_t, Tuning.flair_beacon_period) < Tuning.flair_beacon_on_s
	var env := _accent_env()
	if s >= 2:
		on = false   # heavy damage kills the beacon — no blink, no accent echo
	elif env > 0.05:
		# an engine flare holds the beacon lit and swells it — the sound's flair
		# and the hull's flair are the same event
		on = true
		var k := 1.0 + Tuning.flair_beacon_swell * env
		_beacon.scale = Vector3(k, k, k)
		_swollen = true
	if _swollen and (s >= 2 or env <= 0.05):
		_beacon.scale = Vector3.ONE
		_swollen = false
	if _beacon.visible != on:
		_beacon.visible = on


## Loudest accent envelope currently running, 0..1 — the same number that scales
## the accent's audio, so the light cannot drift out of step with the sound.
func _accent_env() -> float:
	if _engine == null or not _engine.has_method("accent_env"):
		return 0.0
	return maxf(maxf(_engine.accent_env("pulse"), _engine.accent_env("trill")),
			_engine.accent_env("rise"))


func _do_lamps(s: int, delta: float) -> void:
	if _lamps_a == null or _lamps_b == null:
		return
	var a := true
	var b: bool = s < 2              # heavy: half the belt is just DEAD
	if _boost != null and _boost.is_boosting():
		# star mode's chase outranks the damage blink — it is a mode you chose
		var phase := int(_t * Tuning.boost_lamp_blink_hz) % 2
		a = phase != 1
		b = b and phase != 0
	elif s >= 3:
		# unstable strobe: two incommensurate square waves beat against each
		# other, so the pattern never settles into a readable rhythm
		var hz: float = Tuning.damage_flicker_hz
		a = fmod(_t * hz, 1.0) < Tuning.damage_flicker_duty \
				and fmod(_t * hz * 0.37, 1.0) < 0.8
	elif s == 2:
		# the survivors drop out now and then — lit most of the time, with short
		# irregular dark blips (a machine losing power, not a turn signal)
		_drop_t -= delta
		if _drop_t <= 0.0:
			_drop_on = not _drop_on
			_drop_t = Tuning.damage_blink_period_s * randf_range(0.6, 1.6) \
					if _drop_on else Tuning.damage_blink_off_s * randf_range(0.7, 1.5)
		a = _drop_on
	if _lamps_a.visible != a:
		_lamps_a.visible = a
	if _lamps_b.visible != b:
		_lamps_b.visible = b
