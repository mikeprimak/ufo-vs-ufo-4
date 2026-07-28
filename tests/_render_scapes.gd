extends Node
## Throwaway: round 4 — "step back… do a new brainstorm of what a UFO might
## sound like in this game and bring me your best options."
##
## The stereotype ("ufo sound from movies and games") decomposes into four
## stackable elements, and each demo here is a different weighting of them:
##
##   bed     the warm constant hum (DEEPSUB from the bench) — now CONSTANT,
##           car-style: "sometimes more audible sometimes less", never gone.
##           The sparse/silence idea is dead (user, this round).
##   warble  PITCH movement. The movie-saucer trope is FM, and the approved
##           tone had none — only volume moved. At 6-9 Hz vibrato fuses into
##           texture, so it cannot re-trigger pass 1's "re-announces itself"
##           fault (that was 0.6 Hz — trackable as events). Pass 3's verdict
##           supports it: "the WARBLE is the sound type I want".
##   2nd register  one register reads TONE, two read MACHINE. The warble
##           carrier sits at a harmonic of 84 Hz so it stays consonant.
##   events  the inhabited-ship layer: vents exhausting, a bay-door beep, a
##           comms ping — the user's own examples, verbatim.
##
## Files:
##   ufo_events_sampler.wav  ten numbered parts, each twice. 1-6 are the
##                           droid bips REDONE 25-50 ms ("too long… shorter,
##                           sharper"); 7-10 are ship mechanicals.
##   scape_1_classic.wav     bed + prominent 6 Hz warble at 336 Hz. The
##                           1950s saucer, no events — isolates the warble.
##   scape_2_cruiser.wav     bed + faint vent-air hiss, two vents + one ping
##                           in 40 s. The understated daily-driver.
##   scape_3_retro.wav       bed + faster shallower warble + a soft radar
##                           ping every 6.5 s. The B-movie instrument panel.
##   scape_4_alive.wav       bed + glass drift + the full event vocabulary
##                           at irregular times. The TNG "inhabited bridge".
##
## Mid-round the user named THE reference: the SNES F-Zero pit-strip recharge
## sound — health beaming down. That sound is a bright tone under a FAST
## periodic flutter (pulse/trill around 8-14 Hz, sometimes a rising
## micro-sweep). Fast periodicity fuses into shimmer — the reference itself is
## blatantly periodic and beloved — so three beam-flutter variants ride the
## same constant bed as candidates 5-7:
##   scape_5_beam_pulse.wav  672 Hz pair pulsing at 14 Hz — the tingle
##   scape_6_beam_trill.wav  rapid 3-note trill on harmonics 6/8/10 of 84 —
##                           the "dililili", closest to the SNES grammar
##   scape_7_beam_rise.wav   504 Hz micro-glisses rising and resetting 8×/s —
##                           energy streaming upward
##
## ── ROUND 5 — the verdicts that shaped what _ready renders NOW ───────────────
## (the round-4 scape configs above are retired; their recipes are tabled in
## HANDOFF.md and in git-less history only)
##   · CLASSIC "goodish but with much less of the high pitched part" —
##     re-rendered with the warble cut ~60%.
##   · RETRO is the winner ("really like… a really nice wobble, in addition to
##     the hum up and down") MINUS the pings.
##   · Pulse/trill/rise ARE the wanted "blips and bloops" — but as OCCASIONAL
##     GENTLY-FADED BURSTS over the base ("a very quiet trill every 30 sec…
##     1 sec of rise every 20-45 s, gently faded… not like an alarm"), not as
##     constant layers. Hence the `flutters` list with period/dur/t0 gating.
##   · ALL round-4 events rejected: "too singular. they need to be patterns of
##     sounds, like blip-blop-blop-blip. also these sounds are very 1990 video
##     game sounds." And pings "sound like airline attendant buttons. i want
##     star trek droid talk. robotic. blips. whrrrrs." → the PHRASES bank:
##     multi-syllable robotic utterances with legato portamento, whirr
##     syllables (fast deep vibrato) and 2nd/3rd-harmonic body. Slides and
##     whirrs are what separate droid speech from menu beeps.
##   · The ALIVE whirr (the glass/shimmer drift) is RESERVED for special
##     states — shield up / cloak / boost. Noted in HANDOFF, not rendered here.
##
## Round-5 files:
##   scape_1b_classic_soft.wav  classic, warble at 40% of before
##   travel_mix_v1.wav          100 s master candidate: bed + retro warble +
##                              gated pulse/trill/rise bursts + two phrases
##   droid_phrases_sampler.wav  eight numbered phrases, each twice
##
## ── ROUND 6 — v1 timestamp-by-timestamp notes applied ────────────────────────
## Every note mapped onto one of the three generators:
##   · bed slightly down (bed_mult 0.85), warble slightly up (0.040 -> 0.052)
##   · RISE (0:06/0:28/0:49/1:12): "come in slower, last longer, stay lower"
##     -> dur 1.2 -> 2.8, level 0.045 -> 0.028, atk/rel ~1.3 s
##   · TRILL (0:29/1:00/1:33): "slower, lower, longer fade out"
##     -> dur 2.0 -> 3.6, level 0.038 -> 0.029, rel 1.9 s
##   · PULSE (0:14 "perfect"; 1:08/1:35 "longer/softer fades")
##     -> level KEPT at 0.045, dur 2.5 -> 3.2, atk 1.2 / rel 1.7
##   · both phrases REMOVED from the mix (0:44, 1:22)
##   · phrase verdicts: keep 2 quizzical · 3 grumble (— reads as TAKING
##     DAMAGE, banked as a hurt-sound candidate) · 6 purr-blip (sparse) ·
##     7 whirr-up-down · 8 double-take. Cut 1, 4, 5.
##   · classic_soft: "low end thrum less overwhelming" -> scape_1c, bed_mult 0.78
## Flutter bursts now take optional atk/rel for asymmetric envelopes.
##
## Demos are faded, not looped — the game synthesises live, so loopability
## proves nothing here. The bed/glass come from sound_lab instances so the
## bench and these files cannot disagree; events are synthesised locally.

const RATE := 22050
const GAIN := 1.35
const TARGET_RMS := 0.13   # every scape normalised here — the A/B stays fair
const DEMO_S := 40.0
const FADE := 0.2
const EVENT_PEAK := 0.45

const ORDER := ["bip_up", "bip_down", "tick", "double_tick", "chirp", "boop",
		"ping", "bay", "vent", "thunk"]
const PHRASE_ORDER := ["blip_blop", "quizzical", "grumble", "chatter",
		"call_fall", "purr_blip", "whirr_updown", "double_take"]

var _rng := RandomNumberGenerator.new()
var _lab_script: GDScript


func _ready() -> void:
	_rng.seed = 51
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	_lab_script = load("res://tests/sound_lab.gd")
	var phrases := _build_phrases()
	## v3 (round 7): bed quieter (0.85 -> 0.75) and PULSING (DEEPSUB slow_d
	## 0.38 -> 0.55 in the lab). v4 (round 8): bed untouched — "the base hum is
	## good" — accents at HALF volume and HALF occurrence (periods doubled).
	_render_scape(dir + "/travel_mix_v4.wav", {"len": 100.0, "bed_mult": 0.75,
		"warble": {"f": 252.0, "vr": 9.0, "vd": 0.025, "level": 0.052},
		"flutters": [
			{"mode": "pulse", "f": 672.0, "rate": 14.0, "level": 0.0225,
			 "period": 54.0, "dur": 3.2, "t0": 14.0, "atk": 1.2, "rel": 1.7},
			{"mode": "trill", "steps": [504.0, 672.0, 840.0], "rate": 13.0,
			 "level": 0.0145, "period": 62.0, "dur": 3.6, "t0": 29.0, "atk": 1.5, "rel": 1.9},
			{"mode": "rise", "f": 504.0, "rate": 8.0, "level": 0.014,
			 "period": 44.0, "dur": 2.8, "t0": 6.0, "atk": 1.3, "rel": 1.4},
		]}, phrases)
	print("done")
	get_tree().quit()


## ── the event vocabulary, every buffer peak-normalised to 1.0 ────────────────
func _build_bank() -> Dictionary:
	var b := {}
	b["bip_up"] = _norm(_tone(0.040, 500.0, 1100.0))
	b["bip_down"] = _norm(_tone(0.045, 1000.0, 450.0))
	b["tick"] = _norm(_tone(0.025, 800.0, 800.0))
	b["double_tick"] = _norm(_seq([_tone(0.022, 700.0, 700.0), 0.06,
			_tone(0.022, 950.0, 950.0)]))
	b["chirp"] = _norm(_tone(0.030, 400.0, 1400.0))
	b["boop"] = _norm(_tone(0.050, 220.0, 200.0))
	b["ping"] = _norm(_ping(1250.0))
	b["bay"] = _norm(_seq([_tone(0.07, 660.0, 660.0), 0.03, _tone(0.07, 880.0, 880.0)]))
	b["vent"] = _norm(_vent())
	b["thunk"] = _norm(_thunk())
	return b


## ── the droid phrase vocabulary (round 5) ────────────────────────────────────
## Multi-syllable robotic utterances. What makes them droid-speak instead of
## menu beeps: LEGATO (phase runs continuously through pitch jumps — connected
## speech, no per-note attack), PORTAMENTO (every syllable glides), WHIRR
## syllables (deep 42 Hz vibrato reads as a motor voice), and harmonic body
## (2nd + 3rd) instead of a clinical sine.
func _build_phrases() -> Dictionary:
	var b := {}
	b["blip_blop"] = _norm(_phrase([{"d": 0.07, "f0": 720.0, "f1": 700.0},
			{"d": 0.08, "f0": 520.0, "f1": 500.0}, {"d": 0.08, "f0": 560.0, "f1": 540.0},
			{"d": 0.07, "f0": 760.0, "f1": 780.0}]))
	b["quizzical"] = _norm(_phrase([{"d": 0.15, "f0": 420.0, "f1": 820.0}, {"gap": 0.04},
			{"d": 0.22, "f0": 640.0, "f1": 600.0, "wh": 0.18}]))
	b["grumble"] = _norm(_phrase([{"d": 0.35, "f0": 340.0, "f1": 215.0, "wh": 0.15}]))
	b["chatter"] = _norm(_phrase([{"d": 0.05, "f0": 640.0, "f1": 660.0},
			{"d": 0.05, "f0": 780.0, "f1": 760.0}, {"d": 0.05, "f0": 540.0, "f1": 560.0},
			{"d": 0.05, "f0": 700.0, "f1": 690.0}, {"d": 0.05, "f0": 860.0, "f1": 840.0},
			{"d": 0.06, "f0": 620.0, "f1": 580.0}]))
	b["call_fall"] = _norm(_phrase([{"d": 0.14, "f0": 520.0, "f1": 940.0}, {"gap": 0.07},
			{"d": 0.06, "f0": 830.0, "f1": 810.0}, {"d": 0.05, "f0": 700.0, "f1": 680.0},
			{"d": 0.06, "f0": 590.0, "f1": 560.0}]))
	b["purr_blip"] = _norm(_phrase([{"d": 0.25, "f0": 190.0, "f1": 185.0, "wh": 0.22},
			{"gap": 0.03}, {"d": 0.05, "f0": 720.0, "f1": 740.0}]))
	b["whirr_updown"] = _norm(_phrase([{"d": 0.18, "f0": 300.0, "f1": 560.0, "wh": 0.12},
			{"d": 0.16, "f0": 560.0, "f1": 330.0, "wh": 0.12}]))
	b["double_take"] = _norm(_phrase([{"d": 0.06, "f0": 600.0, "f1": 620.0}, {"gap": 0.04},
			{"d": 0.06, "f0": 600.0, "f1": 620.0}, {"gap": 0.08},
			{"d": 0.12, "f0": 760.0, "f1": 980.0}]))
	return b


## One phrase -> samples. Phase is NEVER reset — adjacent syllables connect
## legato with no click (a phase-continuous frequency jump has no waveform
## discontinuity). Fades only exist against silence: phrase edges and gaps.
func _phrase(sylls: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var ph := 0.0
	for s in sylls.size():
		var syl: Dictionary = sylls[s]
		if syl.has("gap"):
			var rest := PackedFloat64Array()
			rest.resize(int(float(syl["gap"]) * RATE))
			out.append_array(rest)
			continue
		var n := int(float(syl["d"]) * RATE)
		var f0: float = syl["f0"]
		var ratio: float = syl["f1"] / f0
		var wh: float = syl.get("wh", 0.0)
		var fade_in: bool = s == 0 or (sylls[s - 1] as Dictionary).has("gap")
		var fade_out: bool = s == sylls.size() - 1 or (sylls[s + 1] as Dictionary).has("gap")
		for i in n:
			var u := float(i) / float(n)
			var t := float(i) / float(RATE)
			var f := f0 * pow(ratio, u)
			if wh > 0.0:
				f *= 1.0 + wh * sin(TAU * 42.0 * t)
			ph += TAU * f / RATE
			var a := 1.0
			if fade_in:
				a = minf(float(i) / (0.006 * RATE), a)
			if fade_out:
				a = minf(float(n - i) / (0.010 * RATE), a)
			out.append((sin(ph) + 0.25 * sin(2.0 * ph) + 0.08 * sin(3.0 * ph))
					* clampf(a, 0.0, 1.0))
	return out


## Short sine with an exponential pitch glide; 3 ms in / 8 ms out so the edges
## are CRISP but never click. This is where "shorter, sharper" lives.
func _tone(dur: float, f0: float, f1: float) -> PackedFloat64Array:
	var n := int(dur * RATE)
	var out := PackedFloat64Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := f0 * pow(f1 / f0, u)
		ph += TAU * f / RATE
		var a := minf(float(i) / (0.003 * RATE), 1.0)
		a = minf(a, float(n - i) / (0.008 * RATE))
		out[i] = sin(ph) * clampf(a, 0.0, 1.0)
	return out


## Comms ping: one clean strike with a long exponential tail and two soft
## echoes — sonar grammar, reads "signal" rather than "instrument".
func _ping(f: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(int(0.85 * RATE))
	for echo in [[0.0, 1.0], [0.18, 0.35], [0.36, 0.12]]:
		var at := int(float(echo[0]) * RATE)
		for i in int(0.4 * RATE):
			if at + i >= out.size():
				break
			var t := float(i) / float(RATE)
			out[at + i] += sin(TAU * f * t) * float(echo[1]) * minf(t / 0.003, 1.0) * exp(-t / 0.12)
	return out


## Vent exhaust: noise through a low-pass whose cutoff FALLS 2800 -> 350 Hz as
## the pressure spends — "psshh", not "kshh".
func _vent() -> PackedFloat64Array:
	var n := int(0.55 * RATE)
	var out := PackedFloat64Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / float(RATE)
		var fc := 350.0 + 2450.0 * exp(-t / 0.14)
		var k := 1.0 - exp(-TAU * fc / RATE)
		lp += k * ((_rng.randf() * 2.0 - 1.0) - lp)
		out[i] = lp * minf(t / 0.03, 1.0) * exp(-t / 0.18)
	return out


## Bay-door thunk: an 82 Hz body with a tiny noise click on the latch.
func _thunk() -> PackedFloat64Array:
	var n := int(0.10 * RATE)
	var out := PackedFloat64Array()
	out.resize(n)
	for i in n:
		var t := float(i) / float(RATE)
		var v := sin(TAU * 82.0 * t) * exp(-t / 0.035) * minf(t / 0.002, 1.0)
		v += (_rng.randf() * 2.0 - 1.0) * exp(-t / 0.004) * 0.5
		out[i] = v
	return out


func _seq(parts: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for p in parts:
		if p is float:
			var rest := PackedFloat64Array()
			rest.resize(int(p * RATE))
			out.append_array(rest)
		else:
			out.append_array(p)
	return out


func _norm(x: PackedFloat64Array) -> PackedFloat64Array:
	var peak := 0.0
	for v in x:
		peak = maxf(peak, absf(v))
	if peak > 0.0:
		var s := 1.0 / peak
		for i in x.size():
			x[i] *= s
	return x


## ── the four soundscapes ─────────────────────────────────────────────────────
## cfg keys: warble {f, vr, vd, level} · hiss (gain on LP noise) · glass
## (gain on the GLASSTEM stem) · events [[t, name, gain], …]. The bed is
## always present and always breathing on two incommensurate slow LFOs.
func _render_scape(path: String, cfg: Dictionary, bank: Dictionary) -> void:
	var names: Array = _lab_script.get_script_constant_map()["NAMES"]
	var bed := _lab(names.find("DEEPSUB"))
	var glass: Object = null
	if cfg.get("glass", 0.0) > 0.0:
		glass = _lab(names.find("GLASSTEM"))
	var demo_s: float = cfg.get("len", DEMO_S)
	var n := int(demo_s * RATE)
	var buf := PackedFloat64Array()
	buf.resize(n)
	for e in cfg.get("events", []):
		var ev: PackedFloat64Array = bank[e[1]]
		var at := int(float(e[0]) * RATE)
		for i in ev.size():
			if at + i < n:
				buf[at + i] += ev[i] * float(e[2])
	var w: Dictionary = cfg.get("warble", {})
	var fls: Array = cfg.get("flutters", [])
	if cfg.has("flutter"):
		fls = fls.duplicate()
		fls.append(cfg["flutter"])
	var fl_phases := PackedFloat64Array()
	fl_phases.resize(fls.size())
	var wph_a := 0.0
	var wph_b := 0.0
	var hiss_lp := 0.0
	var hiss_k := 1.0 - exp(-TAU * 500.0 / RATE)
	for i in n:
		var t := float(i) / float(RATE)
		var x: float = bed.call("_sample") * _wander(t, 0.72, 0.28, 0.029, 0.047) \
				* cfg.get("bed_mult", 1.0)
		if not w.is_empty():
			# a detuned pair sharing one vibrato — width without phasing tricks
			var vib: float = 1.0 + w["vd"] * sin(TAU * w["vr"] * t)
			wph_a += TAU * w["f"] * 0.9983 * vib / RATE
			wph_b += TAU * w["f"] * 1.0017 * vib / RATE
			x += (sin(wph_a) + sin(wph_b)) * 0.5 * w["level"] * _wander(t, 0.8, 0.2, 0.037, 0.023)
		for fi in fls.size():
			# the F-Zero recharge grammar: a bright carrier under FAST periodic
			# motion. A quiet 2nd harmonic gives the chiptune brightness sines
			# lack. Phase accumulates through pitch steps, so no clicks.
			# With period/dur/t0 the flutter becomes an OCCASIONAL BURST, hann-
			# faded in and out — "gently faded… not like an alarm" (round 5).
			var fl: Dictionary = fls[fi]
			var gate := 1.0
			if fl.has("period"):
				# asymmetric raised-cosine burst: atk in, sustain, rel out.
				# In the game this envelope value is what the antenna lights
				# will read — one number drives both the sound and the glow.
				var dur := float(fl["dur"])
				var lt := fposmod(t - float(fl["t0"]), float(fl["period"]))
				if lt >= dur:
					continue
				var atk: float = fl.get("atk", dur * 0.5)
				var rel: float = fl.get("rel", dur * 0.5)
				if lt < atk:
					gate = 0.5 - 0.5 * cos(PI * lt / atk)
				elif lt > dur - rel:
					gate = 0.5 - 0.5 * cos(PI * (dur - lt) / rel)
			var rate: float = fl["rate"]
			var fr := t * rate
			var frac := fr - floorf(fr)
			var fcar: float
			var env := 1.0
			match fl["mode"]:
				"pulse":
					fcar = fl["f"]
					env = pow(0.5 + 0.5 * sin(TAU * rate * t), 3.0)
				"trill":
					var steps: Array = fl["steps"]
					fcar = steps[int(fr) % steps.size()]
					env = sin(PI * frac)
				"rise":
					fcar = fl["f"] * pow(2.0, frac * 0.5)
					env = sin(PI * frac)
			fl_phases[fi] = fmod(fl_phases[fi] + TAU * fcar / RATE, TAU)
			x += (sin(fl_phases[fi]) + 0.3 * sin(2.0 * fl_phases[fi])) * env * gate \
					* fl["level"] * _wander(t, 0.8, 0.2, 0.031, 0.043)
		if cfg.get("hiss", 0.0) > 0.0:
			hiss_lp += hiss_k * ((_rng.randf() * 2.0 - 1.0) - hiss_lp)
			x += hiss_lp * cfg["hiss"] * _wander(t, 0.8, 0.2, 0.019, 0.041)
		if glass != null:
			x += glass.call("_sample") * cfg["glass"] * _wander(t, 0.7, 0.3, 0.013, 0.033)
		buf[i] += x
	bed.free()
	if glass != null:
		glass.free()
	# match every scape to one loudness, then fade the demo edges
	var acc := 0.0
	for v in buf:
		acc += v * v
	var scale := TARGET_RMS / maxf(sqrt(acc / float(n)), 1e-9)
	for i in n:
		var t := float(i) / float(RATE)
		buf[i] *= scale * minf(minf(t / FADE, (demo_s - t) / FADE), 1.0)
	_write_wav(path, buf)


## Constant-but-breathing: two incommensurate slow sines, so the level wanders
## between base-amp and base+amp and never repeats — and never reaches zero.
## This is the car-noise model that replaced the rejected silence-based demo.
func _wander(t: float, base: float, amp: float, f1: float, f2: float) -> float:
	return base + amp * 0.5 * (sin(TAU * f1 * t) + sin(TAU * f2 * t + 1.7))


func _write_sampler(path: String, bank: Dictionary, order: Array) -> void:
	var total := int((0.5 + 2.6 * order.size()) * RATE)
	var buf := PackedFloat64Array()
	buf.resize(total)
	for s in order.size():
		var ev: PackedFloat64Array = bank[order[s]]
		for rep in 2:
			var at := int((0.5 + 2.6 * float(s) + 1.1 * float(rep)) * RATE)
			for i in ev.size():
				if at + i < total:
					buf[at + i] += ev[i] * EVENT_PEAK
	_write_wav(path, buf)


func _lab(design: int) -> Object:
	var lab: Object = _lab_script.new()
	lab.set("_design", design)
	lab.set("_depth", 1.0)
	for i in int(2.0 * RATE):
		lab.call("_sample")
	return lab


func _write_wav(path: String, samples: PackedFloat64Array) -> void:
	var pcm := StreamPeerBuffer.new()
	for i in samples.size():
		var v := tanh(samples[i] * GAIN)
		pcm.put_16(int(clampf(v, -1.0, 1.0) * 32767.0))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % path)
		return
	var head := StreamPeerBuffer.new()
	head.put_data("RIFF".to_ascii_buffer())
	head.put_32(36 + pcm.data_array.size())
	head.put_data("WAVE".to_ascii_buffer())
	head.put_data("fmt ".to_ascii_buffer())
	head.put_32(16)
	head.put_16(1)
	head.put_16(1)
	head.put_32(RATE)
	head.put_32(RATE * 2)
	head.put_16(2)
	head.put_16(16)
	head.put_data("data".to_ascii_buffer())
	head.put_32(pcm.data_array.size())
	f.store_buffer(head.data_array)
	f.store_buffer(pcm.data_array)
	f.close()
	print("wrote %s (%d samples)" % [path, samples.size()])
