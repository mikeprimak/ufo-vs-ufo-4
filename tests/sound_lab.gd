extends Control
## THE SOUND LAB — a bench for picking the saucer's engine sound BY EAR.
##
## ── WHERE THIS LANDED ────────────────────────────────────────────────────────
## Four passes, each killed by a specific user verdict:
##
##   pass 1  low sine hum, pitch swinging with the visual bob
##           -> "annoying… something I have to endure, not enjoy"
##   pass 2  filtered-noise ambient beds, pitch deliberately frozen
##           -> "that's a hum. I want UFO sounds. Spaceship sounds."
##   pass 3  speed-driven glides with an acceleration kick
##           -> "the WARBLE is the sound type I want… but not the rev ups"
##   pass 4  that warble made constant, built on a sawtooth
##           -> "2 DEEP is closest. However they all have a buzz… I want a pure
##              timbre and a warm tone… cleaner, warmer and more full. Think
##              warm, friendly UFO."
##
## This pass keeps DEEP's pitch (112 Hz) and its slow wobble, and goes after the
## buzz, which had two separate causes:
##
## 1. THE WAVEFORM. Passes 3-4 were built on a SAWTOOTH — every harmonic present
##    at 1/k. That is the textbook buzzy wave; it was chosen to buy back the
##    >1 kHz presence the early hums lacked, and it brought the buzz with it.
##    Gone. Nothing here goes above the 4th partial.
##
## 2. THE FAST WARBLE WAS ~10x TOO STRONG. Measured from pasted_files/, the
##    references carry their fast warble WEAK and their slow wobble STRONG:
##
##                          slow AM        fast AM
##      take-off refs       --             27.6 Hz at x4
##      cartoon saucer      2.0 Hz at x39  --
##      pass 4 DEEP         1.4 Hz at x56  26 Hz at x56   <-- both strong
##
##    And on a 112 Hz carrier a 26 Hz modulation puts sidebands at 86 and
##    138 Hz — both inside ONE critical band, which is the textbook recipe for
##    acoustic ROUGHNESS. That is the sensation being called buzz. The fast
##    warble is now about a tenth of what it was: present, not grinding.
##
## WARMTH AND FULLNESS come from two places, neither of which is brightness:
## UNISON DETUNING (two to four copies of the voice a few cents apart, whose slow
## beating reads as width) and STRONG LOW HARMONICS (2nd, 3rd, 4th). See the
## note on SPEC below — that split is what lets "purer" and "fuller" both be
## true at once instead of fighting each other.
##
## ── PASS 6 (this sitting): PURE won. This set is VARIATIONS ON PURE ──────────
## The user picked pass 5's PURE as the base timbre. This set keeps it as
## candidate 1, untouched, and varies exactly one idea per slot:
##
##   1 PURE     the chosen base, byte-identical — the anchor of the A/B
##   2 DEEP     the same recipe a fourth down (84 Hz). 2nd partial nudged up so
##              it still has body on a laptop speaker (pass 1's fridge trap).
##   3 DEEPER   112 -> 70 Hz, with STRONG 2nd/3rd partials doing the audible
##              work at 140/210 Hz — the fundamental supplies weight, the low
##              harmonics supply presence. Deep without disappearing.
##   4 SUB      PURE + a quiet 56 Hz sub-octave: depth WITHOUT moving the pitch
##              the user already approved.
##   5 GLASS    PURE + an independent high shimmer layer (560 Hz pair, its own
##              slow breath). First demo of LAYERING — a second track mixed on
##              top, not a change to the base.
##   6 BLOOP    PURE + a soft sonar droplet every 5 s, alternating two pitches.
##              Second layering demo — an EVENT layer over the bed.
##
## Layers are mixed AFTER the low-pass on purpose: they are separate tracks in
## the TNG-transporter sense, not part of the base voice. In the game each
## layer would be its own generator with its own envelope.
##
## ── STILL TO COME (user, this pass): the sound should NOT be constant ────────
## "It should come in and out. It should be related to acceleration and
## deceleration and also should just kind of fade out and in on its own
## sometimes, and be very minimal." That envelope is the NEXT step — the base
## timbre has to be right first, so everything here is deliberately held steady
## so you can judge the tone alone. Nothing below reacts to anything yet.
##
## ── HOUSEKEEPING ─────────────────────────────────────────────────────────────
## Nothing in this file is gameplay. The numbers are LAB numbers, deliberately
## local — finding them is the entire point. The winner's values get promoted
## into Tuning.gd and NUMBERS.md. It reads raw keys for the same reason: it is a
## bench, not the game.
##
## ── PASS 7: DEEP won round 2. Verbatim user verdicts steering this set ───────
##   · "i like 2 [DEEP] as a base tone. can i hear it with a sub loop"
##   · GLASS liked, "but i want it a different track, so it can be controlled
##     independently" — so it is now a voicing of its OWN, the stem alone.
##   · BLOOP idea liked, THAT bloop rejected: "too cartoony. i am imagining a
##     variety of bips and boops, think a droid in star wars" — the droplet
##     machinery stays below, unused; the droid palette lives in
##     tests/_render_sparse.gd.
##   · The base must NOT be constant: "i want it to come in and out. maybe
##     randomly, maybe very sparsely, like in BOTW music… maybe to do with
##     speed… i dont want to overstimulate the player." That is the envelope
##     the eighteenth sitting specced; _render_sparse.gd renders an audible
##     demo of it.
##
## Run: tests/sound_lab.tscn
##   1  DEEP      84 Hz — the chosen base, the anchor
##   2  DEEPSUB   DEEP + quiet 42 Hz sub-octave (needs speakers with bass)
##   3  GLASSTEM  the shimmer ALONE, retuned to 504 Hz (6th harmonic of 84)
##   4  PURE      112 Hz — the previous base, kept for reference
##   UP/DOWN      master volume
##   LEFT/RIGHT   wobble depth. 0 removes the warble entirely.
##   SPACE        mute

const MIX_RATE := 22050.0
const BUFFER_S := 0.08
## Every frequency is snapped to a multiple of 1/LOOP_S so that a LOOP_S-second
## render completes a whole number of cycles of every component and loops with
## no seam. The snap is at most 0.0125 Hz — inaudible, and it costs nothing.
const LOOP_S := 40.0
const NAMES := ["DEEP", "DEEPSUB", "GLASSTEM", "PURE"]
const BLURB := [
	"84 Hz · the chosen base tone — the anchor",
	"84 Hz + quiet 42 Hz sub-octave · slow AM deepened to 0.55 — the PULSING bed",
	"the shimmer alone · 504 Hz pair (6th harmonic of 84) · its own track",
	"112 Hz · the previous base, kept for reference",
]
## Per-voicing trim from tests/_calibrate_hums, so every candidate sits at the
## same level. In an A/B the louder option wins on loudness alone whatever its
## character, so unmatched candidates make the test worthless.
const TRIM := [0.2001, 0.1859, 2.2501, 0.2010]
const OUT_LEVEL := 3.0
const INK := Color(0.88, 0.93, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0)
const HULL := Color(0.102, 0.102, 0.141)

var _playback: AudioStreamGeneratorPlayback = null
var _speaker: AudioStreamPlayer = null

var _design := 0
var _gain := 0.45
var _depth := 1.0               # wobble depth, 0..1.5
var _muted := false
var _trim_enabled := true       # off only while the calibrator measures raw levels
var _t := 0.0

## The voice table, rebuilt only when the design changes. Detune ratios and the
## loop-grid snap are pure functions of the spec, so computing them per sample
## (as the first build did) is wasted work — and it was: with pow() and round()
## inside the per-sample loop, an offline render did not finish inside two
## minutes. Phase increments are precomputed too, so the inner loop is one
## add, one fmod, one sin and one multiply-add per oscillator.
var _built := -1
var _inc := PackedFloat64Array()    # radians per sample, per oscillator
var _amp := PackedFloat64Array()
var _phase := PackedFloat64Array()
var _norm := 1.0
var _sub_inc := 0.0
var _sub_amp := 0.0
var _sub_phase := 0.0
var _slow_inc := 0.0
var _slow_d := 0.0
var _slow_phase := 0.0
var _fast_inc := 0.0
var _fast_d := 0.0
var _fast_phase := 0.0
var _cutoff := 900.0
var _svf_low := 0.0
var _svf_band := 0.0
var _lay_inc := PackedFloat64Array()
var _lay_phase := PackedFloat64Array()
var _lay_amp := 0.0
var _lay_am_inc := 0.0
var _lay_am_d := 0.0
var _lay_am_phase := 0.0
var _drop_amp := 0.0
var _drop_period := 5.0
var _drop_f_a := 520.0
var _drop_f_b := 392.0

var _readout: Label
var _legend: Label
var _vu := 0.0


## Each voicing, declared once. `partials` are relative amplitudes of harmonic
## 1, 2, 3…; `unison` copies are spread symmetrically across +/- `cents`.
##
## The partial amplitudes are the whole answer to "purer AND fuller", which
## sound contradictory until you split the spectrum in two:
##
##   · BUZZ comes from HIGH harmonics — 6th and above — and from roughness.
##     Neither appears anywhere below. The highest partial here is the 4th.
##   · WARMTH and FULLNESS come from STRONG LOW harmonics — 2nd, 3rd, 4th.
##
## A first build of this pass cut both, and measured a 111-140 Hz centroid,
## below the 143-476 Hz the references occupy — which is exactly how the very
## first hum ended up sounding like a fridge. Strong low partials put the body
## back without putting the buzz back.
## Optional per-voicing extras (the layering demos):
##   layer — a second, INDEPENDENT track mixed after the low-pass: a detuned
##           sine pair at `f` ± `cents`, breathing on its own slow AM. In the
##           game this would be its own generator with its own envelope.
##   drop  — an event layer: a soft droplet every `period` s, alternating
##           between `f_a` and `f_b`, each falling one octave per 120 ms under
##           an exponential decay. `period` divides LOOP_S so the loop holds.
##
## The two deep voicings keep their FAST warble slower than PURE's 26 Hz: on a
## lower carrier the same AM rate pushes sidebands into one critical band —
## the pass-4 roughness trap. ~1/4 of the fundamental stays safely texture.
const SPEC := [
	{"f": 84.0, "partials": [1.0, 0.32, 0.09], "unison": 2, "cents": 4.0,
	 "sub": 0.0, "slow": 1.3, "slow_d": 0.38, "fast": 21.0, "fast_d": 0.05, "cutoff": 640.0},
	## slow_d 0.38 -> 0.55 (round 7): the user wants the bed to PULSE — "up
	## down up down", not a steady hummmm. The references carry their slow AM
	## STRONG (×32-39), so this moves TOWARD the measured target, and the
	## roughness trap was only ever the FAST warble's depth, which is untouched.
	{"f": 84.0, "partials": [1.0, 0.32, 0.09], "unison": 2, "cents": 4.0,
	 "sub": 0.22, "slow": 1.3, "slow_d": 0.55, "fast": 21.0, "fast_d": 0.05, "cutoff": 640.0},
	{"f": 84.0, "partials": [], "unison": 1, "cents": 0.0,
	 "sub": 0.0, "slow": 1.3, "slow_d": 0.0, "fast": 21.0, "fast_d": 0.0, "cutoff": 640.0,
	 "layer": {"f": 504.0, "cents": 4.0, "amp": 0.10, "am": 0.7, "am_d": 0.6}},
	{"f": 112.0, "partials": [1.0, 0.25, 0.07], "unison": 2, "cents": 4.0,
	 "sub": 0.0, "slow": 1.4, "slow_d": 0.38, "fast": 26.0, "fast_d": 0.06, "cutoff": 750.0},
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = BUFFER_S
	var speaker := AudioStreamPlayer.new()
	speaker.stream = gen
	speaker.name = "Bench"
	add_child(speaker)
	speaker.play()
	_speaker = speaker
	# null under the dummy audio driver (headless smoke) — the bench then simply
	# draws, which is the correct behaviour there
	_playback = speaker.get_stream_playback() as AudioStreamGeneratorPlayback
	_build_ui()


func _exit_tree() -> void:
	_release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release()


func _release() -> void:
	if _speaker != null:
		if _speaker.playing:
			_speaker.stop()
		_speaker.stream = null
		_speaker = null
	_playback = null


func _build_ui() -> void:
	_readout = Label.new()
	_readout.add_theme_font_size_override("font_size", 20)
	_readout.add_theme_color_override("font_color", INK)
	_readout.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_readout.offset_left = 28.0
	_readout.offset_top = 22.0
	_readout.offset_bottom = 150.0
	_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_readout)

	_legend = Label.new()
	_legend.text = ("1 DEEP    2 DEEPSUB    3 GLASSTEM    4 PURE\n"
			+ "UP/DOWN volume      LEFT/RIGHT wobble depth      SPACE mute")
	_legend.add_theme_font_size_override("font_size", 16)
	_legend.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.55))
	_legend.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_legend.offset_left = 28.0
	_legend.offset_top = -74.0
	_legend.offset_bottom = -20.0
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_legend)


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_1: _design = 0
		KEY_2: _design = 1
		KEY_3: _design = 2
		KEY_4: _design = 3
		KEY_SPACE: _muted = not _muted
		KEY_ESCAPE: get_tree().quit()


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_UP):
		_gain = clampf(_gain + delta * 0.35, 0.0, 1.0)
	if Input.is_key_pressed(KEY_DOWN):
		_gain = clampf(_gain - delta * 0.35, 0.0, 1.0)
	if Input.is_key_pressed(KEY_RIGHT):
		_depth = clampf(_depth + delta * 0.6, 0.0, 1.5)
	if Input.is_key_pressed(KEY_LEFT):
		_depth = clampf(_depth - delta * 0.6, 0.0, 1.5)

	if _playback != null:
		var frames := _playback.get_frames_available()
		if frames > 0:
			_fill(frames)
	else:
		_t += delta

	_readout.text = ("%s\n%s\n\nvolume %3d%%    wobble depth %3d%%    running %d:%02d%s"
			% [NAMES[_design], BLURB[_design], int(_gain * 100.0), int(_depth * 100.0),
			int(_t) / 60, int(_t) % 60, "    [MUTED]" if _muted else ""])
	queue_redraw()


func _fill(frames: int) -> void:
	var dt := 1.0 / MIX_RATE
	var master := 0.0 if _muted else _gain * OUT_LEVEL
	var peak := 0.0
	for i in frames:
		var v := _sample() * master
		v = tanh(v)   # gentle ceiling so sweeping the volume can never crackle
		_playback.push_frame(Vector2(v, v))
		peak = maxf(peak, absf(v))
		_t += dt
	_vu = maxf(peak, _vu * 0.86)


func _sample() -> float:
	if _built != _design:
		_build_table(_design)
	var s := 0.0
	for i in _inc.size():
		_phase[i] = fmod(_phase[i] + _inc[i], TAU)
		s += sin(_phase[i]) * _amp[i]
	s *= _norm
	if _sub_amp > 0.0:
		_sub_phase = fmod(_sub_phase + _sub_inc, TAU)
		s += sin(_sub_phase) * _sub_amp
	# the two-rate warble: a deep slow wobble carrying the character and a
	# shallow fast one adding texture — the balance the references actually use
	_slow_phase = fmod(_slow_phase + _slow_inc, TAU)
	_fast_phase = fmod(_fast_phase + _fast_inc, TAU)
	s *= (1.0 + _slow_d * _depth * sin(_slow_phase))
	s *= (1.0 + _fast_d * _depth * sin(_fast_phase))
	# a gentle roll-off only — with pure partials there is almost nothing up
	# there to remove, so this is shaping rather than rescue
	var v := _lp(s, _cutoff, 0.5) * 1.1
	# The layering demos mix in HERE, after the filter — they are separate
	# tracks over the bed, not part of the base voice.
	if _lay_amp > 0.0:
		_lay_am_phase = fmod(_lay_am_phase + _lay_am_inc, TAU)
		var breath := 1.0 + _lay_am_d * sin(_lay_am_phase)
		var lay := 0.0
		for i in _lay_inc.size():
			_lay_phase[i] = fmod(_lay_phase[i] + _lay_inc[i], TAU)
			lay += sin(_lay_phase[i])
		v += lay * _lay_amp * breath / float(_lay_inc.size())
	if _drop_amp > 0.0:
		v += _droplet()
	return v * (TRIM[_design] if _trim_enabled else 1.0)


## The event layer: a soft droplet at the top of every _drop_period, falling
## one octave per 120 ms under an exponential decay, alternating two start
## pitches so the pattern breathes on a 2×period cycle. The phase is the
## closed-form integral of the exponential glide, so it starts at zero every
## event; by the period's end the envelope is ~e^-30, which is why the 40 s
## render still wraps seamlessly. exp() only runs inside the first 0.6 s of
## each event — the per-sample loop stays cheap the rest of the time.
func _droplet() -> float:
	var u := fposmod(_t, _drop_period)
	if u >= 0.6:
		return 0.0
	var first_of_pair := fposmod(_t, _drop_period * 2.0) < _drop_period
	var f0 := _drop_f_a if first_of_pair else _drop_f_b
	var lam := 5.776   # ln(2) / 0.12 s
	var ph := TAU * f0 / lam * (1.0 - exp(-lam * u))
	var env := minf(u / 0.008, 1.0) * exp(-u / 0.16)
	return sin(ph) * _drop_amp * env


## Build the oscillator table for a voicing. Warmth and fullness come from
## UNISON DETUNING — several copies of the voice a few cents apart, whose slow
## beating reads as width — rather than from extra harmonics, which is what made
## the previous pass buzz. Every frequency is snapped to the loop grid here,
## once, so a LOOP_S render wraps seamlessly and the per-sample loop stays bare.
func _build_table(design: int) -> void:
	var spec: Dictionary = SPEC[design]
	var partials: Array = spec["partials"]
	var unison: int = spec["unison"]
	var cents: float = spec["cents"]
	var base: float = spec["f"]
	_inc = PackedFloat64Array()
	_amp = PackedFloat64Array()
	for v in unison:
		var off := 0.0 if unison < 2 else (float(v) / float(unison - 1) - 0.5) * 2.0 * cents
		var vf := base * pow(2.0, off / 1200.0)
		for k in partials.size():
			var a: float = partials[k]
			if a <= 0.0:
				continue
			_inc.append(TAU * _snap(vf * float(k + 1)) / MIX_RATE)
			_amp.append(a)
	_phase = PackedFloat64Array()
	_phase.resize(_inc.size())
	_norm = 1.0 / float(unison)
	_sub_amp = spec["sub"]
	_sub_inc = TAU * _snap(base * 0.5) / MIX_RATE
	_sub_phase = 0.0
	_slow_inc = TAU * _snap(spec["slow"]) / MIX_RATE
	_slow_d = spec["slow_d"]
	_slow_phase = 0.0
	_fast_inc = TAU * _snap(spec["fast"]) / MIX_RATE
	_fast_d = spec["fast_d"]
	_fast_phase = 0.0
	_cutoff = spec["cutoff"]
	_svf_low = 0.0
	_svf_band = 0.0
	var lay: Dictionary = spec.get("layer", {})
	_lay_inc = PackedFloat64Array()
	_lay_amp = 0.0
	if not lay.is_empty():
		_lay_amp = lay["amp"]
		for c in [-lay["cents"], lay["cents"]]:
			_lay_inc.append(TAU * _snap(lay["f"] * pow(2.0, c / 1200.0)) / MIX_RATE)
		_lay_am_inc = TAU * _snap(lay["am"]) / MIX_RATE
		_lay_am_d = lay["am_d"]
	_lay_phase = PackedFloat64Array()
	_lay_phase.resize(_lay_inc.size())
	_lay_am_phase = 0.0
	var drop: Dictionary = spec.get("drop", {})
	_drop_amp = 0.0
	if not drop.is_empty():
		_drop_amp = drop["amp"]
		_drop_period = drop["period"]
		_drop_f_a = drop["f_a"]
		_drop_f_b = drop["f_b"]
	_built = design


## Nearest frequency that completes a whole number of cycles in LOOP_S seconds,
## so a render of that length loops with no seam. At most 0.0125 Hz of shift.
func _snap(freq: float) -> float:
	return round(freq * LOOP_S) / LOOP_S


## Chamberlin state-variable low-pass. Four multiply-adds a sample.
func _lp(inp: float, cutoff: float, q: float) -> float:
	var f: float = clampf(2.0 * sin(PI * cutoff / MIX_RATE), 0.0, 0.7)
	_svf_low += f * _svf_band
	var high := inp - _svf_low - q * _svf_band
	_svf_band += f * high
	return _svf_low


func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.035, 0.030, 0.075))

	var bob := sin(TAU * Tuning.hover_bob_hz * _t)
	var at := Vector2(vp.x * 0.5, vp.y * 0.52 - bob * 60.0)
	var w := 190.0
	var h := 38.0
	_ellipse(at + Vector2(0.0, h * 1.6), w * 0.42, h * 0.30,
			Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.07))
	_ellipse(at + Vector2(0.0, -h * 0.30), w * 0.24, h * 0.78, HULL.lerp(INK, 0.16))
	_ellipse(at, w * 0.5, h * 0.5, HULL)
	_ellipse(at + Vector2(0.0, h * 0.10), w * 0.5, h * 0.42, HULL.lerp(Color.BLACK, 0.35))
	for sx in [-0.82, -0.30, 0.30, 0.82]:
		draw_circle(at + Vector2(sx * w * 0.46, h * 0.10), 4.0, ACCENT)

	var bar := Vector2(vp.x * 0.5 - 150.0, vp.y * 0.80)
	draw_rect(Rect2(bar, Vector2(300.0, 12.0)), Color(1, 1, 1, 0.08))
	draw_rect(Rect2(bar, Vector2(clampf(_vu, 0.0, 1.0) * 300.0, 12.0)),
			Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.75))


func _ellipse(at: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * float(i) / 32.0
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
