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
## The bob-sync requirement from the first engine is DROPPED (user: "I'd
## rather optimize for good sound than require sync"), and pitch NEVER tracks
## speed or bob — revs were rejected twice.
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

@onready var body: Node = get_parent()


func _ready() -> void:
	_rng.randomize()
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
	var step := 1.0 / float(frames)
	var ramp := 0.0
	for i in frames:
		var g := lerpf(_prev_wreck_gain, _wreck_gain, ramp)
		ramp += step
		var v := tanh(_sample() * Tuning.engine_master * g)
		_playback.push_frame(Vector2(v, v))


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
