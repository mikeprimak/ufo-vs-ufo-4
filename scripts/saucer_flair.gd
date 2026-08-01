extends Node3D
## Drives the saucer's living details (2026-07-31). Attached to the `Flair` node
## that saucer_hulls.gd builds under every hull's `Visual`, so it comes for free
## on the player, the rivals, and any duplicated copy (drones/decoys) without a
## single scene edit — all saucers are the same shape, so they all get the same
## details.
##
## Three jobs, all deliberately made of the cheapest primitives available
## (potato doctrine — none of this may cost a material, a light, or a particle):
##
##  1. THE SCANNER DISH sweeps. One rotate_y a frame.
##  2. THE ANTENNA BEACON blinks — a short flash on a slow period, the way an
##     aircraft anti-collision light does, AND it holds lit + swells during the
##     travel sound's accents. That second half is the whole point of the piece:
##     `ufo_engine.gd`'s accent bus has published `accent_env(kind)` since
##     2026-07-28 with a comment reserving it for exactly this ("future antenna
##     lights... subscribe to that ONE number"), and this is the subscriber. The
##     accents are sparse by design (~once a minute each), so the steady blink is
##     what keeps the beacon alive between them; the swell is what makes the
##     flares audible AND visible on the same beat.
##  3. THE BOOST BLINK alternates the silhouette lamp belt — every other lamp on
##     while its neighbours are off, flipping fast (user ask). It is two `visible`
##     flags because the belt is built as two interleaved merged meshes; nothing
##     here touches a material, so it works identically in every palette and
##     survives a repaint.
##
## Everything is guarded for a body that has no engine and no boost item (a bare
## harness dummy, a drone's copied hull): those just get a spinning dish and a
## steady beacon.

var _t := 0.0
var _engine: Node = null            # UfoEngine — accent bus, may be absent
var _boost: Node = null             # SpeedBoostItem — may be absent
var _dish: Node3D = null
var _tip: MeshInstance3D = null
var _lamps_a: MeshInstance3D = null
var _lamps_b: MeshInstance3D = null
var _blink_phase := -1              # -1 = not blinking (whole belt lit)
var _swollen := false


func _ready() -> void:
	_tip = get_node_or_null("Tip") as MeshInstance3D
	_dish = get_node_or_null("DishPivot") as Node3D
	var visual := get_parent()
	if visual != null:
		_lamps_a = visual.get_node_or_null("RimLampsA") as MeshInstance3D
		_lamps_b = visual.get_node_or_null("RimLampsB") as MeshInstance3D
		var body := visual.get_parent()
		if body != null:
			_engine = body.get_node_or_null("Engine")
			_boost = body.get_node_or_null("SpeedBoostItem")
	# desync — six saucers beaconing in lockstep would read as one machine
	_t = randf() * Tuning.flair_beacon_period


func _process(delta: float) -> void:
	_t += delta
	if _dish != null:
		_dish.rotate_y(deg_to_rad(Tuning.flair_dish_spin_deg) * delta)
	_beacon()
	_lamp_blink()


func _beacon() -> void:
	if _tip == null:
		return
	var env := _accent_env()
	var on: bool = fmod(_t, Tuning.flair_beacon_period) < Tuning.flair_beacon_on_s
	if env > 0.05:
		# an engine flare holds the beacon lit and swells it — the sound's flair
		# and the hull's flair are the same event
		on = true
		var s := 1.0 + Tuning.flair_beacon_swell * env
		_tip.scale = Vector3(s, s, s)
		_swollen = true
	elif _swollen:
		_tip.scale = Vector3.ONE
		_swollen = false
	if _tip.visible != on:
		_tip.visible = on


## Loudest accent envelope currently running, 0..1 — the same number that scales
## the accent's audio, so the light cannot drift out of step with the sound.
func _accent_env() -> float:
	if _engine == null or not _engine.has_method("accent_env"):
		return 0.0
	return maxf(maxf(_engine.accent_env("pulse"), _engine.accent_env("trill")),
			_engine.accent_env("rise"))


## Star mode's tell on the hull itself (2026-07-31 user ask): alternate lamps
## chase around the rim. Only touched when the phase actually flips.
func _lamp_blink() -> void:
	if _lamps_a == null or _lamps_b == null:
		return
	var want := -1
	if _boost != null and _boost.is_boosting():
		want = int(_t * Tuning.boost_lamp_blink_hz) % 2
	if want == _blink_phase:
		return
	_blink_phase = want
	_lamps_a.visible = want != 1
	_lamps_b.visible = want != 0
