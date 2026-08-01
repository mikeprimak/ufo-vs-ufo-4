extends Node
## 6.4 EVENT SFX — every game sound except the travel hum, synthesised ONCE at
## boot into short PCM buffers (AudioStreamWAV) and played through two small
## player pools. NO audio files: licence-clean and potato-cheap — playback is
## the mixer's job, synthesis is a one-time cost before the menu shows.
##
## By-ear discipline (the travel-sound lesson): every recipe below is
## reproducible offline via tests/_render_sfx.tscn, which renders the numbered
## sampler through the SAME static funcs — the sampler Mike judges and the game
## can never disagree. Retune from his verdicts by editing the recipe, never by
## prose. Levels: per-sound balance in LEVELS here, per-family dials in Tuning
## (sfx_*_gain), one master (sfx_master, 0 = silence everything).
##
## ROUND 2 (2026-07-31, user: "crunchier. juicier. right now theyre fairly
## one dimensional"): every one-shot is now LAYERED — a click/crack transient
## on the front, a sub layer for chest, the voiced body, then tanh drive
## (_sat — the crunch) and light sample-hold decimation (_decim — the grit)
## before normalising. The two knobs of juice, applied per-recipe.
##
## THE ABDUCTION SOUND IS SUSTAINED (same round, user: "the abducting sound is
## a likke brrrp. it should be a sustained sound that runs while u are
## abducting"): the per-grab one-shot is GONE. While anything is in transit the
## beam's owner runs the BEAM_LOOP hum (tractor_beam.gd manages fade in/out);
## each capture COMPLETING plays the voomp — and the musical pentatonic run
## (ECONOMY_V2 §11) now rides those completion voomps, per owner, resetting
## when sfx_run_window lapses.
##
## Two banked sounds are spent here, exactly where the user reserved them:
##   · the droid GRUMBLE phrase (2026-07-28 round 6, Mike on phrase 3: "this
##     sounds like taking damage") is the player's hurt voice;
##   · the GLASS WHIRR ("reserved for SPECIAL STATES — shield up, cloak, or
##     boost") is the activation sound for exactly those three items.
##
## Hit feedback rule (CLAUDE.md): the impact tick and the grumble hang off the
## ONE `GameState.damage_dealt` signal — never wired weapon-by-weapon.

## The start card owns the countdown's clock; the cue below reads its beat times
## straight off it so the two can never drift (see _match_start). Constants only
## — no instance, no cycle: match_intro.gd reaches sound through the `Sfx`
## autoload, never through this preload.
const MatchIntro := preload("res://scripts/match_intro.gd")

const MIX_RATE := 22050
const POOL_3D := 12                     # simultaneous positional sounds (oldest stolen)
const POOL_FLAT := 4                    # non-positional (your own ship's voice)
const RUN_STEPS := [0, 3, 5, 7, 10, 12, 15, 17]  # semitones — minor pentatonic climb
const HIT_GAP_S := 0.08                 # impact ticks rate-limited (10 rounds/s ≠ 10 ticks/s)
const GRUMBLE_GAP_S := 1.4              # the hurt voice complains, it doesn't babble

## Per-sound base level (relative balance, set by ear against each other).
## Families map to the Tuning dials so a verdict like "weapons too loud"
## is one number.
const LEVELS := {
	"beam_loop": 0.4, "voomp": 0.8, "swipe": 0.9,
	"gun": 0.3, "sniper": 0.8, "torpedo": 0.55, "mine_drop": 0.5, "deflect": 0.5,
	"scatter": 0.8,
	"blast": 0.9, "boom": 1.0, "hit": 0.35,
	"grumble": 0.6, "special": 0.5, "whoosh": 0.25, "kill": 0.7,
	# the shell's own voice (2026-08-01): the two match beats sit up with the
	# kill sting because they ARE the headline moments; the cursor tick is the
	# quietest thing in the bank on purpose — it must never be the loudest thing
	# a player hears while reading a menu
	"match_start": 0.85, "match_end": 0.75, "ui_move": 0.22, "ui_select": 0.4,
}
const FAMILY := {
	"beam_loop": "beam", "voomp": "beam", "swipe": "beam",
	"gun": "weapon", "sniper": "weapon", "torpedo": "weapon",
	"mine_drop": "weapon", "deflect": "weapon", "whoosh": "weapon",
	"scatter": "weapon",
	"blast": "boom", "boom": "boom", "hit": "boom",
	"grumble": "voice", "special": "voice", "kill": "voice",
	"match_start": "ui", "match_end": "ui", "ui_move": "ui", "ui_select": "ui",
}

var _bank := {}                         # name -> AudioStreamWAV
var _pool: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _pi := 0
var _fi := 0
var _runs := {}                         # beam owner -> Vector2(step, last_time_s)
var _hit_at := -10.0
var _grumble_at := -10.0


func _ready() -> void:
	for n in synth_names():
		_bank[n] = _to_wav(synth(n), n == "whoosh" or n == "beam_loop")
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = Tuning.sfx_unit_size
		p.max_distance = Tuning.sfx_max_distance
		add_child(p)
		_pool.append(p)
	for i in POOL_FLAT:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_flat.append(p)
	GameState.damage_dealt.connect(_on_damage)
	GameState.kill_scored.connect(_on_kill)


## Positional one-shot. Round-robin steal: with 12 voices the victim of a steal
## is always the oldest sound, which is the one you've already heard.
func play(sound: String, at: Vector3, pitch := 1.0, gain := 1.0) -> void:
	var db := _db(sound, gain)
	if db <= -79.0:
		return
	var p := _pool[_pi]
	_pi = (_pi + 1) % POOL_3D
	p.stream = _bank[sound]
	p.global_position = at
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


## Non-positional — your own ship's voice sits under everything, like the hum.
func play_flat(sound: String, pitch := 1.0, gain := 1.0) -> void:
	var db := _db(sound, gain)
	if db <= -79.0:
		return
	var p := _flat[_fi]
	_fi = (_fi + 1) % POOL_FLAT
	p.stream = _bank[sound]
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


## The completion voomp, with the pitch run (header). `owner` is the beam's
## saucer. Fired from tractor_beam._on_abducted — the moment the loot lands.
func voomp(owner: Node, at: Vector3) -> void:
	var now := _now()
	var e: Vector2 = _runs.get(owner, Vector2(-1.0, -1000.0))
	var step := int(e.x) + 1 if now - e.y <= Tuning.sfx_run_window else 0
	_runs[owner] = Vector2(float(step), now)
	if _runs.size() > 24:                # prune freed saucers, rarely
		for k in _runs.keys():
			if not is_instance_valid(k):
				_runs.erase(k)
	var semis: int = RUN_STEPS[mini(step, RUN_STEPS.size() - 1)]
	play("voomp", at, pow(2.0, float(semis) / 12.0))


## A ready-configured looping 3D player (missile whoosh, beam hum). Doppler
## rides the physics step — the camera opts in on its side (chase_camera).
func attach_loop(parent: Node, sound: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _bank[sound]
	p.unit_size = Tuning.sfx_unit_size
	p.max_distance = Tuning.sfx_max_distance
	p.volume_db = _db(sound, 1.0)
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	parent.add_child(p)
	return p


## Live base level for a sound — loop owners (the beam hum) add their own fade
## on top of this so the family dials keep working mid-fade.
func db_for(sound: String) -> float:
	return _db(sound, 1.0)


## THE hit-feedback chokepoint subscription: a soft tick at the victim (yes,
## even walls — they hit for 1 and the tick is the graze) and the grumble when
## YOUR saucer takes a real bite.
func _on_damage(_attacker: Node, victim: Node, damage: float, _lethal: bool) -> void:
	var v := victim as Node3D
	if v == null:
		return
	var now := _now()
	if now - _hit_at >= HIT_GAP_S:
		_hit_at = now
		play("hit", v.global_position, randf_range(0.92, 1.08))
	if v.is_in_group("player") and damage >= Tuning.sfx_grumble_min_damage \
			and now - _grumble_at >= GRUMBLE_GAP_S:
		_grumble_at = now
		play_flat("grumble", randf_range(0.9, 1.05))


## THE KILL STING (2026-08-01 user: "add in a sound effect sting to signal a
## kill"): plays flat — your own ship's voice — whenever YOU are credited, any
## credit kind, because it hangs off the same kill_scored the board does: the
## ear and the score can never disagree. Rival kills stay silent; their reward
## is not your mix. ⏳ Recipe unplayed — judge it from the sampler (slot 16).
func _on_kill(killer: Node, _victim: Node, _finisher: bool) -> void:
	if killer != null and killer.is_in_group("player"):
		play_flat("kill")


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _db(sound: String, gain: float) -> float:
	var fam: String = FAMILY[sound]
	var fg: float
	match fam:
		"beam": fg = Tuning.sfx_beam_gain
		"weapon": fg = Tuning.sfx_weapon_gain
		"boom": fg = Tuning.sfx_boom_gain
		"ui": fg = Tuning.sfx_ui_gain
		_: fg = Tuning.sfx_voice_gain
	var g: float = LEVELS[sound] * fg * Tuning.sfx_master * gain
	return linear_to_db(g) if g > 0.0001 else -80.0


# ═══════════════════ SYNTHESIS (static — shared with the render bench) ═══════
# Every func returns mono float samples at MIX_RATE, peak-normalised to 0.95.
# Noise uses a FIXED seed per sound: the sampler and the game are byte-equal.
# The round-2 juice grammar: transient CLICK on the front + SUB underneath the
# body + _sat (tanh drive = crunch) + _decim (sample-hold = grit) at the end.

static func synth_names() -> Array:
	return ["beam_loop", "voomp", "swipe", "gun", "sniper", "torpedo",
			"mine_drop", "deflect", "blast", "boom", "hit", "grumble",
			"special", "whoosh", "scatter", "kill",
			"match_start", "match_end", "ui_move", "ui_select"]


static func synth(sound: String) -> PackedFloat32Array:
	match sound:
		"beam_loop": return _beam_loop()
		"voomp": return _voomp()
		"swipe": return _swipe()
		"gun": return _gun()
		"sniper": return _sniper()
		"torpedo": return _torpedo()
		"mine_drop": return _mine_drop()
		"deflect": return _deflect()
		"scatter": return _scatter()
		"blast": return _blast()
		"boom": return _boom()
		"hit": return _hit()
		"grumble": return _grumble()
		"special": return _special()
		"kill": return _kill_sting()
		"match_start": return _match_start()
		"match_end": return _match_end()
		"ui_move": return _ui_move()
		"ui_select": return _ui_select()
		_: return _whoosh()


## Soft-clip drive — THE crunch. Normalisation follows, so drive only shapes.
static func _sat(buf: PackedFloat32Array, drive: float) -> PackedFloat32Array:
	for i in buf.size():
		buf[i] = tanh(buf[i] * drive)
	return buf


## Sample-hold decimation — THE grit (hold 2 ≈ an 11 kHz voice in a 22 kHz
## world; deliberately audible, this is a game about a flying saucer).
static func _decim(buf: PackedFloat32Array, hold: int) -> PackedFloat32Array:
	if hold <= 1:
		return buf
	var v := 0.0
	for i in buf.size():
		if i % hold == 0:
			v = buf[i]
		buf[i] = v
	return buf


## THE SUSTAINED ABDUCTION HUM — loops while anything is in transit (0.5 s,
## exactly periodic: every sine is a multiple of 2 Hz, both AMs divide evenly,
## and the noise air is crossfaded). A working machine: low beating pair +
## fifth above it throbbing at 8 Hz + a beating shimmer + air.
static func _beam_loop() -> PackedFloat32Array:
	var n := int(0.5 * MIX_RATE)
	var xf := int(0.06 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var fs := [106.0, 110.0, 160.0, 164.0, 428.0, 436.0]
	var amps := [1.0, 1.0, 0.55, 0.55, 0.16, 0.16]
	var ph := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var throb := 1.0 - 0.3 * (0.5 + 0.5 * sin(TAU * 8.0 * t))
		var breathe := 1.0 + 0.12 * sin(TAU * 4.0 * t)
		var v := 0.0
		for j in 6:
			ph[j] = fmod(ph[j] + TAU * fs[j] / MIX_RATE, TAU)
			var a: float = amps[j]
			if j >= 4:
				a *= breathe                 # the shimmer floats on its own breath
			else:
				a *= throb                   # the working throb lives in the body
			v += sin(ph[j]) * a
		out[i] = v
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var lp := 0.0
	var k := 1.0 - exp(-TAU * 900.0 / MIX_RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + xf)
	for i in n + xf:
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		raw[i] = lp
	for i in n:                              # crossfaded air over the periodic bed
		var air: float
		if i < n - xf:
			air = raw[i + xf]
		else:
			var u := float(i - (n - xf)) / float(xf)
			air = raw[i + xf] * (1.0 - u) + raw[i + xf - n] * u
		out[i] += air * 0.18
	return _norm(_sat(out, 1.5))


## The capture COMPLETING — a fat swallow: pop transient, detuned body diving
## 340→85 Hz with a little throat flutter, sub thump under it, and an upward
## flick right at the end (the "gulp!"). Plays the pentatonic run.
static func _voomp() -> PackedFloat32Array:
	var n := int(0.42 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67
	var p1 := 0.0; var p2 := 0.0; var ps := 0.0; var pb := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 340.0 * pow(85.0 / 340.0, minf(u / 0.9, 1.0))
		if u > 0.9:                          # the end flick — up a fifth and out
			f *= 1.0 + 0.5 * (u - 0.9) / 0.1
		f *= 1.0 + 0.10 * sin(TAU * 27.0 * t)
		p1 = fmod(p1 + TAU * f * 1.011 / MIX_RATE, TAU)
		p2 = fmod(p2 + TAU * f * 0.989 / MIX_RATE, TAU)
		ps = fmod(ps + TAU * 70.0 * pow(0.6, u) / MIX_RATE, TAU)
		var a := minf(float(i) / (0.006 * MIX_RATE), 1.0) * pow(1.0 - u, 1.1)
		var v := ((sin(p1) + sin(p2)) * 0.5 + 0.45 * sin(2.0 * p1)) * a
		v += sin(ps) * 0.7 * pow(1.0 - u, 2.2)          # the sub thump
		if u < 0.03:                                     # the wet pop on the front
			pb = fmod(pb + TAU * 900.0 / MIX_RATE, TAU)
			v += (sin(pb) * 0.7 + rng.randf_range(-1.0, 1.0) * 0.5) * (1.0 - u / 0.03)
		out[i] = v
	return _norm(_sat(out, 1.9))


## THE SWIPE (WEAPONS_SPEC §4.4 — "distinct sound cue", the signature move):
## a gritty rising whoosh-and-sweep with a bright two-note "got it" on top.
## Nothing else in the mix rises like this, which is the point.
static func _swipe() -> PackedFloat32Array:
	var n := int(0.55 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var ph := 0.0; var psub := 0.0; var lp := 0.0; var b1 := 0.0; var b2 := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 240.0 * pow(960.0 / 240.0, u) * (1.0 + 0.06 * sin(TAU * 24.0 * t))
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		psub = fmod(psub + TAU * f * 0.5 / MIX_RATE, TAU)
		var fc := 400.0 * pow(3600.0 / 400.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		var v := (sin(ph) + 0.4 * sin(2.0 * ph)) * 0.6 * sin(PI * minf(u * 1.2, 1.0)) \
				+ sin(psub) * 0.35 * sin(PI * minf(u * 1.2, 1.0)) \
				+ lp * 0.6 * u
		b1 = fmod(b1 + TAU * 1400.0 / MIX_RATE, TAU)
		b2 = fmod(b2 + TAU * 1870.0 / MIX_RATE, TAU)
		if u >= 0.58 and u < 0.67:
			v += sin(b1) * sin(PI * (u - 0.58) / 0.09) * 0.9
		if u >= 0.72 and u < 0.83:
			v += sin(b2) * sin(PI * (u - 0.72) / 0.11) * 0.9
		out[i] = v
	return _norm(_decim(_sat(out, 1.7), 2))


## One machine-gun round: click transient, noise crack, a fast falling zap and
## a body thump under it — driven hard and decimated. Short: it fires at 10/s.
static func _gun() -> PackedFloat32Array:
	var n := int(0.085 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ph := 0.0; var pt := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := 1250.0 * pow(600.0 / 1250.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		pt = fmod(pt + TAU * 190.0 * pow(120.0 / 190.0, u) / MIX_RATE, TAU)
		var v := (sin(ph) + 0.4 * sin(2.0 * ph)) * exp(-6.0 * u)
		v += sin(pt) * 0.6 * exp(-4.0 * u)               # the thump under the zap
		if i < int(0.003 * MIX_RATE):                    # the click on the very front
			v += rng.randf_range(-1.0, 1.0)
		elif u < 0.25:
			v += rng.randf_range(-1.0, 1.0) * 0.6 * (1.0 - u / 0.25)
		out[i] = v
	return _norm(_decim(_sat(out, 2.2), 2))


## The sniper shot: crack, sub punch in the chest, a bright bolt falling four
## octaves, and a thin shimmer hanging where the beam was.
static func _sniper() -> PackedFloat32Array:
	var n := int(0.5 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var ph := 0.0; var psub := 0.0; var s1 := 0.0; var s2 := 0.0
	for i in n:
		var u := float(i) / float(n)
		var v := 0.0
		if u < 0.022:
			v += rng.randf_range(-1.0, 1.0) * (1.0 - u / 0.022) * 1.2
		if u < 0.24:                                     # the chest punch
			psub = fmod(psub + TAU * 90.0 * pow(50.0 / 90.0, u / 0.24) / MIX_RATE, TAU)
			v += sin(psub) * pow(1.0 - u / 0.24, 1.5) * 0.9
		var us := minf(u / 0.7, 1.0)
		var f := 1700.0 * pow(175.0 / 1700.0, us)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		v += (sin(ph) + 0.45 * sin(2.0 * ph) + 0.18 * sin(3.0 * ph)) \
				* pow(1.0 - u, 1.2) * 0.8
		s1 = fmod(s1 + TAU * 2200.0 * 1.003 / MIX_RATE, TAU)
		s2 = fmod(s2 + TAU * 2200.0 * 0.997 / MIX_RATE, TAU)
		if u > 0.25:
			v += (sin(s1) + sin(s2)) * 0.5 * 0.16 * sin(PI * (u - 0.25) / 0.75)
		out[i] = v
	return _norm(_decim(_sat(out, 1.9), 2))


## Torpedo launch: a driven chest thump, gritty exhaust noise swelling as it
## leaves, crackle sparks, and a low rumble under all of it.
static func _torpedo() -> PackedFloat32Array:
	var n := int(0.55 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var ph := 0.0; var pr := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var v := 0.0
		if u < 0.3:
			var ut := u / 0.3
			var f := 85.0 * pow(40.0 / 85.0, ut)
			ph = fmod(ph + TAU * f / MIX_RATE, TAU)
			v += sin(ph) * pow(1.0 - ut, 1.8) * 1.3
		var fc := 500.0 * pow(2600.0 / 500.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		v += lp * pow(sin(PI * minf(u * 1.2, 1.0)), 1.5) * 0.9
		pr = fmod(pr + TAU * 168.0 / MIX_RATE, TAU)
		v += sin(pr) * 0.18 * (1.0 - u)
		out[i] = v
	# exhaust crackle — a few sparks as it clears the tube
	for c in 6:
		var at := int(rng.randf_range(0.08, 0.4) * MIX_RATE)
		var amp := rng.randf_range(0.2, 0.4)
		for j in int(0.012 * MIX_RATE):
			if at + j < n:
				out[at + j] += rng.randf_range(-1.0, 1.0) * amp \
						* exp(-10.0 * float(j) / (0.012 * MIX_RATE))
	return _norm(_decim(_sat(out, 2.0), 2))


## Mine hitting the dirt: click, low mechanical thunk, and a short metallic
## ring so it sounds ARMED, not dropped.
static func _mine_drop() -> PackedFloat32Array:
	var n := int(0.2 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var ph := 0.0; var pm := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := 175.0 * pow(85.0 / 175.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		pm = fmod(pm + TAU * 620.0 / MIX_RATE, TAU)
		var v := sin(ph) * pow(1.0 - u, 2.0) * 1.1
		v += sin(pm) * 0.35 * exp(-6.0 * u)              # the metallic ring
		if u < 0.04:
			v += rng.randf_range(-1.0, 1.0) * 0.7 * (1.0 - u / 0.04)
		out[i] = v
	return _norm(_sat(out, 1.8))


## A shot glancing off a shield: a hard ping transient into two glassy detuned
## pairs ringing briefly — unmistakably "bounced", not "landed".
static func _deflect() -> PackedFloat32Array:
	var n := int(0.18 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var p := [0.0, 0.0, 0.0, 0.0]
	var fs := [1750.0 * 1.004, 1750.0 * 0.996, 2640.0 * 1.004, 2640.0 * 0.996]
	var amps := [1.0, 1.0, 0.6, 0.6]
	for i in n:
		var u := float(i) / float(n)
		var v := 0.0
		for j in 4:
			p[j] = fmod(p[j] + TAU * fs[j] / MIX_RATE, TAU)
			v += sin(p[j]) * amps[j]
		v *= 0.3 * exp(-5.0 * u)
		if i < int(0.002 * MIX_RATE):
			v += rng.randf_range(-1.0, 1.0) * 1.0
		elif u < 0.05:
			v += rng.randf_range(-1.0, 1.0) * 0.4 * (1.0 - u / 0.05)
		out[i] = v
	return _norm(_sat(out, 1.4))


## THE SCATTER BEAM — its OWN voice since 2026-07-31 round 4 (user: "I dont
## like the sound. Try again with the sound effect"). It had none: the weapon
## borrowed the radial blast pitched up plus one machine-gun round, so the thing
## that throws twenty-five separate beams arrived as a single generic thump.
##
## The recipe is the weapon's own construction. Twenty micro-ZAPS, each a
## falling sweep with its own pitch, length and level, scattered over the first
## 70 ms so they fuse into ONE ragged rip rather than a clean bang — the same
## trick the cone itself plays with geometry. Under them a short sub kick for
## the shoulder, a hard crack on the very front for the barrel, and a filtered
## noise wash falling away behind, which is the spray dispersing. Deliberately
## NOT a boom: nothing else in the mix rips, and this weapon should be
## identifiable from the next district without looking.
static func _scatter() -> PackedFloat32Array:
	var n := int(0.4 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var ph := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var v := 0.0
		if u < 0.35:                                    # the shoulder kick
			var uk := u / 0.35
			var f := 130.0 * pow(45.0 / 130.0, uk)
			ph = fmod(ph + TAU * f / MIX_RATE, TAU)
			v += sin(ph) * pow(1.0 - uk, 2.0) * 1.1
		var fc := 5200.0 * pow(420.0 / 5200.0, u)       # the spray dispersing
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		v += lp * exp(-4.5 * u) * 0.85
		if i < int(0.0025 * MIX_RATE):                  # the crack off the barrel
			v += rng.randf_range(-1.0, 1.0) * 1.5
		out[i] = v
	# THE TWENTY BOLTS — each its own start, pitch, length and level
	for b in 20:
		var at := int(rng.randf_range(0.0, 0.07) * MIX_RATE)
		var m := int(rng.randf_range(0.035, 0.075) * MIX_RATE)
		var f0 := rng.randf_range(1500.0, 2900.0)
		var f1: float = f0 * rng.randf_range(0.22, 0.4)
		var amp := rng.randf_range(0.35, 0.7)
		var p := 0.0
		for j in m:
			if at + j >= n:
				break
			var uj := float(j) / float(m)
			p = fmod(p + TAU * (f0 * pow(f1 / f0, uj)) / MIX_RATE, TAU)
			out[at + j] += (sin(p) + 0.35 * sin(2.0 * p)) * amp * pow(1.0 - uj, 1.6)
	return _norm(_decim(_sat(out, 2.1), 2))


## The radial blast: a full-band crack, a deep driven boom and an energy-wave
## ring modulation riding the middle — pressure, not shrapnel.
static func _blast() -> PackedFloat32Array:
	var n := int(0.85 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 37
	var ph := 0.0; var pr := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 52.0 * pow(28.0 / 52.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var fc := 3000.0 * pow(280.0 / 3000.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		pr = fmod(pr + TAU * 340.0 / MIX_RATE, TAU)
		var ring := sin(pr) * (0.5 + 0.5 * sin(TAU * 47.0 * t)) * 0.3 \
				* sin(PI * minf(u / 0.6, 1.0))
		var v := sin(ph) * 1.3 + lp * 0.8 + ring
		if i < int(0.01 * MIX_RATE):                     # the crack
			v += rng.randf_range(-1.0, 1.0) * 1.5 * (1.0 - float(i) / (0.01 * MIX_RATE))
		out[i] = v * minf(float(i) / (0.004 * MIX_RATE), 1.0) * pow(1.0 - u, 1.6)
	return _norm(_decim(_sat(out, 2.0), 2))


## THE explosion — wrecks, torpedo impacts, mines (pitched/scaled per use):
## crack, a hard-driven sub, a falling noise wash, an AM growl in the tail and
## plenty of crackle.
static func _boom() -> PackedFloat32Array:
	var n := int(1.25 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	var ph := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 70.0 * pow(26.0 / 70.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var fc := 2600.0 * pow(200.0 / 2600.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		var growl := 1.0 + 0.25 * sin(TAU * 13.0 * t) * u   # the tail rolls
		var v := sin(ph) * pow(1.0 - u, 1.4) * 1.5 + lp * exp(-3.6 * u) * growl
		if i < int(0.008 * MIX_RATE):                    # the crack
			v += rng.randf_range(-1.0, 1.0) * 1.6 * (1.0 - float(i) / (0.008 * MIX_RATE))
		out[i] = v * minf(float(i) / (0.003 * MIX_RATE), 1.0)
	# crackle: debris ticks scattered through the first ~0.8s
	for c in 18:
		var at := int(rng.randf_range(0.03, 0.8) * MIX_RATE)
		var amp := rng.randf_range(0.3, 0.6) * (1.0 - float(at) / float(n))
		for j in int(0.03 * MIX_RATE):
			if at + j < n:
				out[at + j] += rng.randf_range(-1.0, 1.0) * amp \
						* exp(-7.0 * float(j) / (0.03 * MIX_RATE))
	return _norm(_decim(_sat(out, 2.5), 2))


## The impact tick — one per damage event (rate-limited), small but with a
## knuckle: click + falling knock, driven.
static func _hit() -> PackedFloat32Array:
	var n := int(0.07 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var ph := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := 260.0 * pow(110.0 / 260.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var v := (sin(ph) + 0.35 * sin(2.0 * ph)) * exp(-6.0 * u)
		if i < int(0.002 * MIX_RATE):
			v += rng.randf_range(-1.0, 1.0) * 1.0
		else:
			v += rng.randf_range(-1.0, 1.0) * 0.2 * exp(-9.0 * u)
		out[i] = v
	return _norm(_sat(out, 2.0))


## The hurt voice — the banked droid GRUMBLE, from tests/_render_scapes.gd
## phrase 3 (340→215 Hz, 42 Hz whirr, harmonic body, 6ms/10ms fades) — now
## with a sub-octave under it and a little drive so it lands in the chest.
static func _grumble() -> PackedFloat32Array:
	var n := int(0.35 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0; var ps := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 340.0 * pow(215.0 / 340.0, u) * (1.0 + 0.15 * sin(TAU * 42.0 * t))
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		ps = fmod(ps + TAU * f * 0.5 / MIX_RATE, TAU)
		var a := minf(float(i) / (0.006 * MIX_RATE), 1.0)
		a = minf(float(n - i) / (0.010 * MIX_RATE), a)
		out[i] = (sin(ph) + 0.25 * sin(2.0 * ph) + 0.08 * sin(3.0 * ph)
				+ 0.3 * sin(ps)) * clampf(a, 0.0, 1.0)
	return _norm(_sat(out, 1.4))


## THE KILL STING — a clean upward confirm, and deliberately the ONLY clean
## upward interval in the mix (the swipe rises but gritty and long; nothing
## else resolves UP). Sub thump for the chest, then two detuned-pair notes a
## fourth apart — short "ta", longer "DA" with an octave sparkle on top —
## lightly driven, house decimation. ~0.5s: a stamp, not a jingle.
static func _kill_sting() -> PackedFloat32Array:
	var n := int(0.5 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 79
	var p1 := 0.0; var p2 := 0.0; var po := 0.0; var ps := 0.0
	for i in n:
		var u := float(i) / float(n)
		var v := 0.0
		if i < int(0.003 * MIX_RATE):                    # the click on the front
			v += rng.randf_range(-1.0, 1.0) * 0.9
		if u < 0.22:                                     # the chest thump
			ps = fmod(ps + TAU * 105.0 * pow(55.0 / 105.0, u / 0.22) / MIX_RATE, TAU)
			v += sin(ps) * pow(1.0 - u / 0.22, 1.6) * 0.9
		# note 1 "ta" (D5), note 2 "DA" (G5, the fourth up) — detuned pairs
		var f := 587.0 if u < 0.26 else 784.0
		p1 = fmod(p1 + TAU * f * 1.004 / MIX_RATE, TAU)
		p2 = fmod(p2 + TAU * f * 0.996 / MIX_RATE, TAU)
		var env: float
		if u < 0.26:
			env = sin(PI * clampf(u / 0.26, 0.0, 1.0)) * 0.75
		else:
			var ur := (u - 0.26) / 0.74
			env = minf(ur / 0.06, 1.0) * pow(1.0 - ur, 1.3)
		v += (sin(p1) + sin(p2)) * 0.5 * env
		if u >= 0.26:                                    # the octave sparkle on "DA"
			po = fmod(po + TAU * 1568.0 / MIX_RATE, TAU)
			v += sin(po) * 0.22 * env
		out[i] = v
	return _norm(_decim(_sat(out, 1.7), 2))


## THE COUNTDOWN CUE (2026-08-01 — JUICE §3's "match start/end" line; rebuilt the
## same day when the card became a real 3·2·1·GO! rather than a single FIGHT).
##
## ⚑ IT IS ONE BUFFER FOR THE WHOLE COUNT, AND IT READS THE CARD'S OWN CONSTANTS.
## `MatchIntro.COUNT_AT` / `GO_AT` are fractions of `Tuning.match_intro_s`, and
## the three pips and the hit are placed at exactly those times — so the sound
## cannot drift out of step with the numbers on screen, because there is only one
## clock and the card owns it. Retiming the card retimes the sound with no second
## edit. (This is the travel-sound lesson: the antenna light subscribes to the
## engine's accent bus rather than running its own timer that agrees.)
##
## Structure: a bed that TIGHTENS under the whole count — the drone rises and its
## tremolo accelerates, so the ear can hear the arrival coming — three short pips
## on the digits, then the hit at GO: transient, sub kick, and an open fifth +
## octave stack that rings out. Open fifths on purpose, no third, so it reads as
## a call to attention rather than as happy or sad; the results screen is where a
## verdict gets a mood.
static func _match_start() -> PackedFloat32Array:
	var span: float = Tuning.match_intro_s
	var go: float = MatchIntro.GO_AT * span
	var n := int((go + 1.25) * MIX_RATE)
	var hit := int(go * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	var p := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	# the pips, in samples — the same three moments the digits land on
	var pips: Array[int] = []
	for f in MatchIntro.COUNT_AT:
		pips.append(int(float(f) * span * MIX_RATE))
	var pip_n := int(0.13 * MIX_RATE)
	for i in n:
		var t := float(i) / float(MIX_RATE)
		var v := 0.0
		if i < hit:
			var u := float(i) / float(hit)
			# the bed: a slow rise whose tremolo speeds from 5 to 15 Hz. Kept low
			# and quiet — it is the floor the pips stand on, not a siren.
			var f: float = 62.0 + 96.0 * pow(u, 2.2)
			p[0] = fmod(p[0] + TAU * f / MIX_RATE, TAU)
			p[1] = fmod(p[1] + TAU * f * 1.503 / MIX_RATE, TAU)
			var trem: float = 0.55 + 0.45 * sin(TAU * (5.0 + 10.0 * u * u) * t)
			v += (sin(p[0]) * 0.6 + sin(p[1]) * 0.22) * trem * (0.16 + 0.34 * u)
			v += rng.randf_range(-1.0, 1.0) * 0.05 * u * u
			# THE PIPS — one per digit, each a click plus a short falling tone.
			# They climb in pitch 3 → 2 → 1 so the count has a direction even
			# with your eyes off the screen.
			for k in pips.size():
				var d := i - pips[k]
				if d < 0 or d >= pip_n:
					continue
				var pu := float(d) / float(pip_n)
				if d < int(0.002 * MIX_RATE):
					v += rng.randf_range(-1.0, 1.0) * 0.5
				p[5] = fmod(p[5] + TAU * (700.0 + 110.0 * k) / MIX_RATE, TAU)
				v += (sin(p[5]) + 0.22 * sin(2.0 * p[5])) * 0.6 * pow(1.0 - pu, 2.0)
		else:
			var u: float = float(i - hit) / float(n - hit)
			if i - hit < int(0.004 * MIX_RATE):          # the transient
				v += rng.randf_range(-1.0, 1.0) * 1.0
			if u < 0.30:                                 # sub kick, pitched down
				p[2] = fmod(p[2] + TAU * (118.0 * pow(46.0 / 118.0, u / 0.30)) / MIX_RATE, TAU)
				v += sin(p[2]) * pow(1.0 - u / 0.30, 1.5) * 1.0
			# open stack: A3 + its fifth + the octave. No third, no mood.
			var env: float = minf(u / 0.012, 1.0) * pow(1.0 - u, 1.5)
			p[3] = fmod(p[3] + TAU * 220.0 / MIX_RATE, TAU)
			p[4] = fmod(p[4] + TAU * 330.0 / MIX_RATE, TAU)
			v += (sin(p[3]) * 0.6 + sin(p[4]) * 0.45
					+ sin(p[3] * 2.0) * 0.25) * env * 0.9
		out[i] = v
	return _norm(_decim(_sat(out, 1.6), 2))


## THE MATCH-END STING. The deliberate inverse of the kill sting: that one is the
## mix's ONE clean upward interval, so this one falls — a fifth DOWN (A4 → D4),
## under a soft sub, with a long air tail that settles rather than stops. It has
## to work over a win and over a loss (the screen's colour carries which), so it
## is a full stop rather than a fanfare or a fail buzz.
static func _match_end() -> PackedFloat32Array:
	var n := int(1.5 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5151
	var p := [0.0, 0.0, 0.0, 0.0]
	for i in n:
		var u := float(i) / float(n)
		var v := 0.0
		if u < 0.20:                                     # the chest full-stop
			p[0] = fmod(p[0] + TAU * (92.0 * pow(52.0 / 92.0, u / 0.20)) / MIX_RATE, TAU)
			v += sin(p[0]) * pow(1.0 - u / 0.20, 1.4) * 1.0
		# two detuned voices stepping DOWN a fifth a third of the way through
		var f := 440.0 if u < 0.34 else 293.7
		p[1] = fmod(p[1] + TAU * f * 1.003 / MIX_RATE, TAU)
		p[2] = fmod(p[2] + TAU * f * 0.997 / MIX_RATE, TAU)
		var env: float
		if u < 0.34:
			env = sin(PI * (u / 0.34)) * 0.62
		else:
			var ur := (u - 0.34) / 0.66
			env = minf(ur / 0.05, 1.0) * pow(1.0 - ur, 1.1)
		v += (sin(p[1]) + sin(p[2])) * 0.5 * env
		# air settling out under the tail — the room going quiet
		v += rng.randf_range(-1.0, 1.0) * 0.10 * pow(1.0 - u, 2.2)
		out[i] = v
	return _norm(_sat(out, 1.3))


## UI CURSOR TICK — the smallest sound in the game (55 ms). §3's "no silent
## actions" reaches the menus too, and three screens were completely silent.
## A short blip that falls, so moving the cursor is felt but never announced.
static func _ui_move() -> PackedFloat32Array:
	var n := int(0.055 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var u := float(i) / float(n)
		ph = fmod(ph + TAU * (900.0 * pow(0.62, u)) / MIX_RATE, TAU)
		out[i] = (sin(ph) + 0.2 * sin(3.0 * ph)) * exp(-9.0 * u)
	return _norm(_sat(out, 1.5))


## UI SELECT — the cursor tick's bigger sibling, and it RISES where the move
## falls: the pair has to be distinguishable with your eyes on the screen rather
## than on the cursor. Two quick notes, a fourth apart, plus a little air.
static func _ui_select() -> PackedFloat32Array:
	var n := int(0.20 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var p := [0.0, 0.0]
	for i in n:
		var u := float(i) / float(n)
		var v := 0.0
		if i < int(0.0025 * MIX_RATE):
			v += rng.randf_range(-1.0, 1.0) * 0.6
		var f := 620.0 if u < 0.34 else 830.0
		p[0] = fmod(p[0] + TAU * f / MIX_RATE, TAU)
		p[1] = fmod(p[1] + TAU * f * 2.0 / MIX_RATE, TAU)
		var env: float = (sin(PI * u / 0.34) * 0.8) if u < 0.34 \
				else (minf((u - 0.34) / 0.04, 1.0) * pow(1.0 - (u - 0.34) / 0.66, 1.4))
		v += (sin(p[0]) + 0.28 * sin(p[1])) * env
		out[i] = v
	return _norm(_decim(_sat(out, 1.6), 2))


## Special-state activation (shield / cloak / boost — the states the glass
## whirr was reserved for): the GLASSTEM shimmer — 504 Hz + fifth + octave,
## detuned pairs, motor vibrato — swelling in and out over ~a second.
static func _special() -> PackedFloat32Array:
	var n := int(0.9 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var p := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var base := [504.0 * 1.003, 504.0 * 0.997, 756.0 * 1.003, 756.0 * 0.997,
			1008.0 * 1.004, 1008.0 * 0.996]
	var amps := [1.0, 1.0, 0.5, 0.5, 0.22, 0.22]
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var vib := 1.0 + 0.10 * sin(TAU * 42.0 * t)
		var v := 0.0
		for j in 6:
			p[j] = fmod(p[j] + TAU * base[j] * vib / MIX_RATE, TAU)
			v += sin(p[j]) * amps[j]
		out[i] = v * 0.3 * pow(sin(PI * u), 1.2)
	return _norm(_sat(out, 1.2))


## Missile flight loop: gritty two-band wind with a fast flutter, crossfaded
## tail-into-head so the loop is seamless. Doppler does the rest.
static func _whoosh() -> PackedFloat32Array:
	var xf := int(0.12 * MIX_RATE)
	var n := int(0.9 * MIX_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	var raw := PackedFloat32Array()
	raw.resize(n + xf)
	var lp := 0.0
	var hp_in := 0.0; var hp := 0.0
	var k := 1.0 - exp(-TAU * 1400.0 / MIX_RATE)
	var kh := 1.0 - exp(-TAU * 2800.0 / MIX_RATE)
	for i in n + xf:
		var t := float(i) / float(MIX_RATE)
		var w := rng.randf_range(-1.0, 1.0)
		lp += k * (w - lp)
		hp += kh * (w - hp)
		var flutter := 1.0 + 0.2 * sin(TAU * 30.0 * t)
		raw[i] = (lp + (w - hp) * 0.25) * flutter
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		if i < n - xf:
			out[i] = raw[i + xf]
		else:
			var u := float(i - (n - xf)) / float(xf)
			out[i] = raw[i + xf] * (1.0 - u) + raw[i + xf - n] * u
	return _norm(_sat(out, 1.4))


static func _norm(buf: PackedFloat32Array) -> PackedFloat32Array:
	var peak := 0.0
	for v in buf:
		peak = maxf(peak, absf(v))
	if peak > 0.0:
		var s := 0.95 / peak
		for i in buf.size():
			buf[i] *= s
	return buf


static func _to_wav(buf: PackedFloat32Array, looped := false) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(buf.size() * 2)
	for i in buf.size():
		pcm.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = pcm
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = buf.size()
	return wav
