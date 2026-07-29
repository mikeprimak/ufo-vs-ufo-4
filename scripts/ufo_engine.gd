extends Node
## THE UFO TRAVEL SOUND — converged BY EAR over eight rounds (2026-07-27/28).
##
## What it is: a constant, car-like engine presence — never silent, never an
## event — made of three stacked layers, synthesised live (no audio files):
##
##   BED     the deep pulsing hum: 84 Hz, two voices detuned ±4 cents,
##           partials 1/0.32/0.09, a quiet 42 Hz sub-octave, slow throb at
##           1.3 Hz (deep — "hum-HUM-hum", the user asked for a PULSE, not a
##           steady hummmm), faint 21 Hz texture, low-passed at 640 Hz.
##           This is sound_lab.gd's DEEPSUB voicing VERBATIM, trim included —
##           the bench and the game must never disagree.
##   WARBLE  the UFO-ness: a 252 Hz pair under a 9 Hz vibrato — pitch
##           movement fast enough to fuse into texture (slow cyclic pitch was
##           pass 1's fatal fault; fast vibrato is the movie-saucer trope).
##   ACCENTS sparse "the ship is alive" moments, ~once a minute each, gently
##           faded in and out, never an alarm: PULSE (F-Zero-style tingle),
##           TRILL (dililili), RISE (energy streaming upward). Randomised
##           timers so it never reads as a tape loop.
##
## Every layer's level breathes on slow incommensurate LFOs ("sometimes more
## audible sometimes less") and the whole mix passes through a tanh soft
## ceiling, so nothing can ever crackle.
##
## ⚑ THE ACCENT BUS (user design contract, 2026-07-28): every accent fires
## `accent_started(kind, duration)` and exposes a live 0..1 envelope via
## `accent_env(kind)` — the SAME number that scales its audio. Future antenna
## lights, light-strips and hull micro-wobbles subscribe to that one number so
## sound and visuals can never drift. (Wobbles ride the Visual node only —
## NEVER body yaw; facing is aim.)
##
## The recipe's reference render is Desktop travel_mix_v4 (approved verbatim);
## the DSP here was verified against it by offline render + measurement
## (tests/_render_engine.tscn re-runs that check). Retune by EAR via
## tests/sound_lab.tscn and the Tuning engine_* block — never by prose.
##
## ⚑ THE BOB SWELL (2026-07-28 user ruling, and he performed it rather than
## described it: "I held my hand on the speaker volume knob at 20%. As the ufo
## bobbed DOWN I raised it to 40%; as it ascended I lowered it back — as though
## the ufo sinking makes the engines thrum up a bit to lift it again."). So the
## converged recipe above is scaled, as a whole, by a level that rides
## `player_ufo.bob_norm()`: quiet at the top of the arc, loud at the bottom.
##
## This is NOT the rejected pass-1 bob hum coming back. That one moved PITCH
## cyclically, which is what made it an event you had to endure; this moves
## LEVEL only, which is the same thing a knob does and is exactly what was
## asked for. Pitch still tracks nothing — revs were rejected twice, and that
## stands. The recipe's own internal breathing is untouched underneath.
## Dials: Tuning.engine_bob_quiet / engine_bob_loud.
##
## COST: an AudioStreamGenerator at 22 kHz, ~370 samples a frame, ~15 sines
## each — no files, no import, nothing on the GPU. Player saucer only; rivals
## wait for 6.4 positional audio.

signal accent_started(kind: String, duration: float)

const MIX_RATE := 22050.0
const BUFFER_S := 0.12

# ── bed voicing = sound_lab.gd SPEC "DEEPSUB", verbatim ─────────────────────
const BED_F := 84.0
const BED_PARTIALS := [1.0, 0.32, 0.09]
const BED_DETUNE := [0.99769, 1.00231]      # ±4 cents
const BED_SUB_AMP := 0.22                   # 42 Hz sub-octave
const BED_SLOW_HZ := 1.3                    # the throb; depth = Tuning.engine_bed_pulse
const BED_FAST_HZ := 21.0
const BED_FAST_D := 0.05
const BED_CUTOFF := 640.0
const BED_TRIM := 0.1859                    # tests/_calibrate_hums, slow_d 0.55

# ── warble ──────────────────────────────────────────────────────────────────
const WARBLE_F := 252.0
const WARBLE_DETUNE := [0.9983, 1.0017]
const WARBLE_VIB_HZ := 9.0
const WARBLE_VIB_D := 0.025

# ── accents (levels/shapes from travel_mix_v4; periods live in Tuning) ──────
const ACCENTS := {
	"pulse": {"f": 672.0, "rate": 14.0, "level": 0.0225,
		"dur": 3.2, "atk": 1.2, "rel": 1.7},
	"trill": {"steps": [504.0, 672.0, 840.0], "rate": 13.0, "level": 0.0145,
		"dur": 3.6, "atk": 1.5, "rel": 1.9},
	"rise": {"f": 504.0, "rate": 8.0, "level": 0.014,
		"dur": 2.8, "atk": 1.3, "rel": 1.4},
}

var _playback: AudioStreamGeneratorPlayback = null
var _speaker: AudioStreamPlayer = null
var _rng := RandomNumberGenerator.new()

var _t := 0.0                               # audio-sample clock, seconds
var _bed_phases := PackedFloat64Array()     # 6 oscillators (2 voices × 3 partials)
var _bed_incs := PackedFloat64Array()
var _bed_amps := PackedFloat64Array()
var _sub_phase := 0.0
var _slow_phase := 0.0
var _fast_phase := 0.0
var _svf_low := 0.0
var _svf_band := 0.0
var _warble_phases := [0.0, 0.0]
var _accent_phase := {}                     # kind -> carrier phase
var _accent_start := {}                     # kind -> start time (or -INF)
var _accent_next := {}                      # kind -> next start time
var _wreck_gain := 1.0
var _prev_wreck_gain := 1.0
var _bob_gain := 1.0                        # the knob: engine_bob_quiet..engine_bob_loud
var _prev_bob_gain := 1.0

@onready var body: Node = get_parent()


func _ready() -> void:
	_rng.randomize()
	# open at the quiet end rather than at unity — otherwise frame one ramps down
	# from full level and the match starts on a thump
	_bob_gain = Tuning.engine_bob_quiet
	_prev_bob_gain = _bob_gain
	_build_tables()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = BUFFER_S
	var speaker := AudioStreamPlayer.new()   # NOT 3D: your own ship sits under
	speaker.stream = gen                     # everything, always
	speaker.name = "Travel"
	add_child(speaker)
	speaker.play()
	_speaker = speaker
	# null under the dummy audio driver (headless smoke) — the node then does
	# nothing, which is the correct behaviour there
	_playback = speaker.get_stream_playback() as AudioStreamGeneratorPlayback


func _build_tables() -> void:
	_bed_incs = PackedFloat64Array()
	_bed_amps = PackedFloat64Array()
	for d in BED_DETUNE:
		for k in BED_PARTIALS.size():
			_bed_incs.append(TAU * BED_F * d * float(k + 1) / MIX_RATE)
			_bed_amps.append(BED_PARTIALS[k])
	_bed_phases = PackedFloat64Array()
	_bed_phases.resize(_bed_incs.size())
	for kind in ACCENTS:
		_accent_phase[kind] = 0.0
		_accent_start[kind] = -INF
		# first appearance somewhere inside the first period, so a fresh match
		# doesn't open with three accents in a row
		_accent_next[kind] = _rng.randf_range(4.0, _period(kind))


func _period(kind: String) -> float:
	match kind:
		"pulse": return Tuning.engine_pulse_period
		"trill": return Tuning.engine_trill_period
		_: return Tuning.engine_rise_period


## Live 0..1 envelope of an accent — THE number for lights/wobbles to read.
## Exactly the gate that scales the accent's audio, queryable any frame.
func accent_env(kind: String) -> float:
	var start: float = _accent_start.get(kind, -INF)
	var spec: Dictionary = ACCENTS[kind]
	var lt: float = _t - start
	if lt < 0.0 or lt >= spec["dur"]:
		return 0.0
	return _gate(lt, spec)


func _gate(lt: float, spec: Dictionary) -> float:
	var dur: float = spec["dur"]
	if lt < spec["atk"]:
		return 0.5 - 0.5 * cos(PI * lt / spec["atk"])
	if lt > dur - spec["rel"]:
		return 0.5 - 0.5 * cos(PI * (dur - lt) / spec["rel"])
	return 1.0


func _exit_tree() -> void:
	_release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release()


## KNOWN, ACCEPTED: this cannot fully silence Godot's "1 ObjectDB instance was
## leaked at exit" WARNING — the AudioServer holds its own reference to the
## generator playback and releases it on a mix that never comes at shutdown.
## Measured harmless (exit 0, zero ERROR lines); documented so nobody chases it.
func _release() -> void:
	if _speaker != null:
		if _speaker.playing:
			_speaker.stop()
		_speaker.stream = null
		_speaker = null
	_playback = null


func _process(delta: float) -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	# a wreck has no engines — eased, so death is a fade rather than a cut
	var want := 1.0
	if body != null and body.has_method("is_wrecked") and body.is_wrecked():
		want = 0.0
	_prev_wreck_gain = _wreck_gain
	_wreck_gain = lerpf(_wreck_gain, want, 1.0 - exp(-5.0 * delta))
	# the knob (see header): bob_norm is +1 at the TOP of the arc and -1 at the
	# BOTTOM, so the loud end belongs to -1. Interpolated across the buffer with
	# everything else — a level that steps once per frame is a zipper, not a swell.
	_prev_bob_gain = _bob_gain
	_bob_gain = lerpf(Tuning.engine_bob_quiet, Tuning.engine_bob_loud,
			clampf(0.5 - 0.5 * _bob(), 0.0, 1.0))
	var step := 1.0 / float(frames)
	var ramp := 0.0
	for i in frames:
		var g := lerpf(_prev_wreck_gain, _wreck_gain, ramp) \
				* lerpf(_prev_bob_gain, _bob_gain, ramp)
		ramp += step
		var v := tanh(_sample() * Tuning.engine_master * g)
		_playback.push_frame(Vector2(v, v))


## The hull's own bob, ±1. The saucer publishes ONE number for its height and
## this reads it, so the swell can never drift out of phase with what you are
## watching. Anything without a bob (a harness dummy) sits mid-swell and holds.
## NOTE the bob flattens as you pick up speed (player_ufo._bob_norm is scaled by
## it), so the swell flattens with it — travelling flat out is a steady 30%.
func _bob() -> float:
	if body != null and body.has_method("bob_norm"):
		return clampf(body.bob_norm(), -1.0, 1.0)
	return 0.0


## One sample of the whole travel sound. Kept lean: precomputed increments,
## one add + fmod + sin per oscillator (the sound_lab discipline).
func _sample() -> float:
	var dt := 1.0 / MIX_RATE
	# ── bed (DEEPSUB verbatim) ──
	var s := 0.0
	for i in _bed_incs.size():
		_bed_phases[i] = fmod(_bed_phases[i] + _bed_incs[i], TAU)
		s += sin(_bed_phases[i]) * _bed_amps[i]
	s *= 0.5   # 1/unison
	_sub_phase = fmod(_sub_phase + TAU * BED_F * 0.5 / MIX_RATE, TAU)
	s += sin(_sub_phase) * BED_SUB_AMP
	_slow_phase = fmod(_slow_phase + TAU * BED_SLOW_HZ / MIX_RATE, TAU)
	_fast_phase = fmod(_fast_phase + TAU * BED_FAST_HZ / MIX_RATE, TAU)
	s *= (1.0 + Tuning.engine_bed_pulse * sin(_slow_phase))
	s *= (1.0 + BED_FAST_D * sin(_fast_phase))
	var bed := _lp(s) * 1.1 * BED_TRIM
	var x := bed * _wander(0.72, 0.28, 0.029, 0.047) * Tuning.engine_bed_gain
	# ── warble ──
	var vib := 1.0 + WARBLE_VIB_D * sin(TAU * WARBLE_VIB_HZ * _t)
	var wsum := 0.0
	for i in 2:
		_warble_phases[i] = fmod(_warble_phases[i]
				+ TAU * WARBLE_F * WARBLE_DETUNE[i] * vib / MIX_RATE, TAU)
		wsum += sin(_warble_phases[i])
	x += wsum * 0.5 * Tuning.engine_warble_gain * _wander(0.8, 0.2, 0.037, 0.023)
	# ── accents ──
	for kind in ACCENTS:
		var spec: Dictionary = ACCENTS[kind]
		if _t >= _accent_next[kind]:
			_accent_start[kind] = _t
			var j: float = Tuning.engine_accent_jitter
			_accent_next[kind] = _t + _period(kind) * _rng.randf_range(1.0 - j, 1.0 + j)
			accent_started.emit(kind, spec["dur"])
		var lt: float = _t - _accent_start[kind]
		if lt < 0.0 or lt >= spec["dur"]:
			continue
		var gate := _gate(lt, spec)
		var rate: float = spec["rate"]
		var fr := _t * rate
		var frac := fr - floorf(fr)
		var fcar: float
		var env := 1.0
		match kind:
			"pulse":
				fcar = spec["f"]
				env = pow(0.5 + 0.5 * sin(TAU * rate * _t), 3.0)
			"trill":
				var steps: Array = spec["steps"]
				fcar = steps[int(fr) % steps.size()]
				env = sin(PI * frac)
			_:
				fcar = spec["f"] * pow(2.0, frac * 0.5)
				env = sin(PI * frac)
		_accent_phase[kind] = fmod(_accent_phase[kind] + TAU * fcar / MIX_RATE, TAU)
		x += (sin(_accent_phase[kind]) + 0.3 * sin(2.0 * _accent_phase[kind])) \
				* env * gate * spec["level"] * Tuning.engine_accent_gain \
				* _wander(0.8, 0.2, 0.031, 0.043)
	_t += dt
	return x


## Constant-but-breathing level: two incommensurate slow sines — wanders
## between base-amp and base+amp, never repeats, never reaches zero.
func _wander(base: float, amp: float, f1: float, f2: float) -> float:
	return base + amp * 0.5 * (sin(TAU * f1 * _t) + sin(TAU * f2 * _t + 1.7))


## Chamberlin state-variable low-pass at BED_CUTOFF, q 0.5 — same as the lab.
func _lp(inp: float) -> float:
	var f: float = clampf(2.0 * sin(PI * BED_CUTOFF / MIX_RATE), 0.0, 0.7)
	_svf_low += f * _svf_band
	var high := inp - _svf_low - 0.5 * _svf_band
	_svf_band += f * high
	return _svf_low
