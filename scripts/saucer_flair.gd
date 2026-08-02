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
##  2. THE ANTENNA BEACON blinks — the LAMP swaps for a dark ball of the same
##     size in the same place (2026-08-01: hiding the lamp outright left the mast
##     ending in mid-air; see the TipOff note in saucer_hulls._flair) — a short
##     flash on a slow period, the way an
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
var _tip_off: MeshInstance3D = null  # the same ball, unlit — shown whenever Tip is not
var _lamps_a: MeshInstance3D = null
var _lamps_b: MeshInstance3D = null
var _blink_phase := -1              # -1 = not blinking (whole belt lit)
var _swollen := false
var _damage: Node = null            # DamageStates — may be absent (dummies, drones)
var _beacon_dead := false           # beacon currently killed by the damage state
var _blip_at := 0.0                 # HEAVY: when the surviving belt next drops out
var _blip_end := 0.0                # ...and when that dropout ends


func _ready() -> void:
	_tip = get_node_or_null("Tip") as MeshInstance3D
	_tip_off = get_node_or_null("TipOff") as MeshInstance3D
	_dish = get_node_or_null("DishPivot") as Node3D
	var visual := get_parent()
	if visual != null:
		_lamps_a = visual.get_node_or_null("RimLampsA") as MeshInstance3D
		_lamps_b = visual.get_node_or_null("RimLampsB") as MeshInstance3D
		var body := visual.get_parent()
		if body != null:
			_engine = body.get_node_or_null("Engine")
			_boost = body.get_node_or_null("SpeedBoostItem")
			_damage = body.get_node_or_null("DamageStates")
	# exactly one ball on screen from frame one. Both are built visible (and a
	# duplicated hull inherits whatever state its original was in), and _beacon
	# only touches them when the blink actually FLIPS — so without this the two
	# spheres can sit co-located and z-fight until the first flip.
	if _tip != null and _tip_off != null:
		_tip_off.visible = not _tip.visible
	# desync — six saucers beaconing in lockstep would read as one machine
	_t = randf() * Tuning.flair_beacon_period


func _process(delta: float) -> void:
	_t += delta
	# the dish SEIZES at the heavy damage state (HUD_SPEC §2) — a scanner stopped
	# mid-arc is broken equipment; saucer_damage.gd knocks it askew to say so
	if _dish != null and _dmg() < 2:
		_dish.rotate_y(deg_to_rad(Tuning.flair_dish_spin_deg) * delta)
	_beacon()
	_lamp_blink()


## The saucer's damage state, 0..3 — this file owns every LIGHT on the hull, so
## the damage states ask here rather than reaching in and fighting the blink.
func _dmg() -> int:
	if _damage == null or not _damage.has_method("state"):
		return 0
	return _damage.state()


func _beacon() -> void:
	if _tip == null:
		return
	# the beacon dies at heavy, and at critical the ball it sits on has snapped
	# off with the top of the mast — so neither sphere is on screen at all
	var dmg := _dmg()
	if dmg >= 2:
		_beacon_dead = true
		if _tip.visible:
			_tip.visible = false
		if _tip_off != null and _tip_off.visible != (dmg < 3):
			_tip_off.visible = dmg < 3
		return
	if _beacon_dead:
		# healed back out of it: put the pair into a consistent OFF state (dark
		# ball showing) and let the blink below take it from there. Without this
		# the flip-only writes below can leave both spheres hidden.
		_beacon_dead = false
		_tip.visible = false
		if _tip_off != null:
			_tip_off.visible = true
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
		# the lamp goes out, the ball stays: one of the pair is always on screen
		if _tip_off != null:
			_tip_off.visible = not on


## Loudest accent envelope currently running, 0..1 — the same number that scales
## the accent's audio, so the light cannot drift out of step with the sound.
func _accent_env() -> float:
	if _engine == null or not _engine.has_method("accent_env"):
		return 0.0
	return maxf(maxf(_engine.accent_env("pulse"), _engine.accent_env("trill")),
			_engine.accent_env("rise"))


## Star mode's tell on the hull itself (2026-07-31 user ask): alternate lamps
## chase around the rim. Only touched when the phase actually flips.
##
## Since 2026-08-01 the damage states share this one writer (HUD_SPEC §2 —
## "some lights blinking" at heavy, "sparking/flickering" at critical), because
## two systems both setting `visible` on the same two meshes would fight every
## frame. Three phases now, in priority order:
##   BOOST outranks everything — star mode is a state you chose and it lasts
##     seconds; a damage blink stealing frames from it would read as a bug.
##   HEAVY: half the belt (B) is dead outright, and the surviving half drops out
##     in short irregular blips — a machine losing power, not a turn signal, so
##     both the gap and the blip are re-randomised each time.
##   CRITICAL: the whole belt strobes on two incommensurate square waves beating
##     against each other, so it never settles into a rhythm.
func _lamp_blink() -> void:
	if _lamps_a == null or _lamps_b == null:
		return
	var a := true
	var b := true
	var want := -1
	if _boost != null and _boost.is_boosting():
		want = int(_t * Tuning.boost_lamp_blink_hz) % 2
		a = want != 1
		b = want != 0
	else:
		var dmg := _dmg()
		if dmg >= 3:
			var lit: bool = fmod(_t * Tuning.damage_flicker_hz, 1.0) < Tuning.damage_flicker_duty \
					and fmod(_t * Tuning.damage_flicker_hz * 0.37, 1.0) < 0.8
			a = lit
			b = lit
			want = -2 - int(lit)          # its own phase space, so it can't alias with boost's
		elif dmg >= 2:
			b = false                     # half the belt is simply gone
			if _t >= _blip_end:
				if _t >= _blip_at:
					_blip_end = _t + Tuning.damage_blink_off_s * randf_range(0.6, 1.4)
					_blip_at = _blip_end + Tuning.damage_blink_period_s * randf_range(0.6, 1.4)
			a = _t >= _blip_end
			want = -4 - int(a)
		else:
			_blip_at = 0.0
			_blip_end = 0.0
	if want == _blink_phase:
		return
	_blink_phase = want
	_lamps_a.visible = a
	_lamps_b.visible = b
