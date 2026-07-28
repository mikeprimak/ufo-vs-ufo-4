extends Node
## Throwaway: renders round 3's BEHAVIOUR audio — the things a constant loop
## cannot demonstrate. Two files:
##
##   droid_bips_sampler.wav   ten Star-Wars-droid-style bips, numbered, each
##                            played twice — a PALETTE to pick from, not a mix.
##                            The user rejected the sonar droplet ("too
##                            cartoony. i am imagining a variety of bips and
##                            boops, think a droid in star wars").
##   sparse_travel_demo.wav   64 s of the DEEPSUB bed coming in and out with
##                            real silence between — the "BOTW music" envelope
##                            the user asked for — plus a few droid bips and
##                            one glass drift. This is a demo of the intended
##                            in-game behaviour (the autonomous half; motion
##                            would add swells on top), not a loop.
##
## The bed and the glass stem are sound_lab.gd instances (designs DEEPSUB and
## GLASSTEM) so these files can never disagree with the bench. The bips are
## synthesised here: pure-sine whistles with exponential pitch glides — the
## droid vocabulary is expressive PITCH GESTURES, not timbre, so sines keep it
## in the family of the pure hum.

const RATE := 22050
const GAIN := 1.35
const BIP_AMP := 0.32
const FADE := 0.25

## Each bip is a list of segments: a tone {d, f0, f1, [vh, vd]} (duration,
## exponential glide f0->f1, optional vibrato rate/depth) or a rest {gap}.
## Phase is continuous across adjacent tones, so a two-segment gesture like
## boo-weep bends without a click.
const BIPS := [
	[{"d": 0.12, "f0": 350.0, "f1": 950.0}],                                      # 1 weep-up
	[{"d": 0.14, "f0": 900.0, "f1": 320.0}],                                      # 2 weep-down
	[{"d": 0.07, "f0": 400.0, "f1": 260.0}, {"d": 0.11, "f0": 260.0, "f1": 850.0}],  # 3 boo-WEEP
	[{"d": 0.22, "f0": 620.0, "f1": 620.0, "vh": 26.0, "vd": 0.12}],              # 4 trill
	[{"d": 0.045, "f0": 520.0, "f1": 520.0}, {"gap": 0.045},
	 {"d": 0.045, "f0": 780.0, "f1": 780.0}],                                     # 5 double-blip
	[{"d": 0.09, "f0": 210.0, "f1": 190.0}],                                      # 6 boop
	[{"d": 0.08, "f0": 300.0, "f1": 760.0},
	 {"d": 0.13, "f0": 760.0, "f1": 760.0, "vh": 6.0, "vd": 0.03}],               # 7 wheep-hold
	[{"d": 0.04, "f0": 880.0, "f1": 880.0}, {"gap": 0.03},
	 {"d": 0.04, "f0": 660.0, "f1": 660.0}, {"gap": 0.03},
	 {"d": 0.04, "f0": 495.0, "f1": 495.0}],                                      # 8 three-step-down
	[{"d": 0.09, "f0": 540.0, "f1": 720.0}, {"d": 0.12, "f0": 720.0, "f1": 470.0}],  # 9 quizzical
	[{"d": 0.30, "f0": 250.0, "f1": 250.0, "vh": 15.0, "vd": 0.08}],              # 10 purr
]

## The sparse envelope, handcrafted: [start_s, dur_s, peak] raised-cosine
## swells with genuine silence between — roughly 45% air time. Irregular on
## purpose; in the game these come from slow incommensurate LFOs + motion.
const SWELLS := [[3.0, 8.0, 1.0], [19.0, 5.0, 0.6], [33.0, 9.0, 1.0], [50.0, 7.0, 0.85]]
const GLASS_DRIFT := [34.0, 12.0, 0.6]
## [time_s, bip index, gain] — placed mostly in the AIR between swells.
const DEMO_BIPS := [[9.0, 0, 0.5], [24.5, 5, 0.5], [36.5, 2, 0.5], [44.0, 4, 0.45], [55.5, 1, 0.5]]
const DEMO_S := 64.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var bips: Array = []
	for spec in BIPS:
		bips.append(_render_bip(spec))
	_write_sampler(dir + "/droid_bips_sampler.wav", bips)
	_write_sparse(dir + "/sparse_travel_demo.wav", bips)
	print("done")
	get_tree().quit()


## One bip -> raw samples. Exponential glides (perceptually straight pitch
## lines); 5 ms edge fades wherever a tone borders silence.
func _render_bip(spec: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var ph := 0.0
	for s in spec.size():
		var seg: Dictionary = spec[s]
		if seg.has("gap"):
			var rest := PackedFloat64Array()
			rest.resize(int(seg["gap"] * RATE))
			out.append_array(rest)
			continue
		var n := int(seg["d"] * RATE)
		var f0: float = seg["f0"]
		var ratio: float = seg["f1"] / f0
		var vh: float = seg.get("vh", 0.0)
		var vd: float = seg.get("vd", 0.0)
		var fade_in: bool = s == 0 or (spec[s - 1] as Dictionary).has("gap")
		var fade_out: bool = s == spec.size() - 1 or (spec[s + 1] as Dictionary).has("gap")
		var edge := int(0.005 * RATE)
		for i in n:
			var u := float(i) / float(n)
			var f := f0 * pow(ratio, u)
			if vd > 0.0:
				f *= 1.0 + vd * sin(TAU * vh * float(i) / RATE)
			ph += TAU * f / RATE
			var a := 1.0
			if fade_in and i < edge:
				a = float(i) / float(edge)
			if fade_out and n - 1 - i < edge:
				a = minf(a, float(n - 1 - i) / float(edge))
			out.append(sin(ph) * a)
	return out


## The palette file: bip 1..10 in order, each twice (0.55 s apart) because a
## sound this short is judged on the SECOND hearing, 2.4 s per slot.
func _write_sampler(path: String, bips: Array) -> void:
	var total := int((1.0 + 2.4 * bips.size()) * RATE)
	var buf := PackedFloat64Array()
	buf.resize(total)
	for b in bips.size():
		for rep in 2:
			var at := int((0.5 + 2.4 * float(b) + 0.55 * float(rep)) * RATE)
			var bip: PackedFloat64Array = bips[b]
			for i in bip.size():
				buf[at + i] += bip[i] * BIP_AMP
	_write_wav(path, buf)


func _write_sparse(path: String, bips: Array) -> void:
	var lab_script: GDScript = load("res://tests/sound_lab.gd")
	var names: Array = lab_script.get_script_constant_map()["NAMES"]
	var bed: Object = _lab(lab_script, names.find("DEEPSUB"))
	var glass: Object = _lab(lab_script, names.find("GLASSTEM"))
	var total := int(DEMO_S * RATE)
	# the bip track first, so the per-sample loop below stays flat
	var bip_buf := PackedFloat64Array()
	bip_buf.resize(total)
	for e in DEMO_BIPS:
		var at := int(e[0] * RATE)
		var bip: PackedFloat64Array = bips[e[1]]
		for i in bip.size():
			bip_buf[at + i] += bip[i] * BIP_AMP * e[2]
	var buf := PackedFloat64Array()
	buf.resize(total)
	for i in total:
		var t := float(i) / float(RATE)
		var x: float = bed.call("_sample") * _env(t, SWELLS)
		x += glass.call("_sample") * _env(t, [GLASS_DRIFT])
		x += bip_buf[i]
		x *= minf(minf(t / FADE, (DEMO_S - t) / FADE), 1.0)
		buf[i] = x
	bed.free()
	glass.free()
	_write_wav(path, buf)


## A settled lab instance: 2 s of discarded samples lets the filter reach
## steady state, same as _render_hums' warmup.
func _lab(lab_script: GDScript, design: int) -> Object:
	var lab: Object = lab_script.new()
	lab.set("_design", design)
	lab.set("_depth", 1.0)
	for i in int(2.0 * RATE):
		lab.call("_sample")
	return lab


## Sum of raised-cosine bumps — smooth in, smooth out, zero (real silence)
## everywhere else.
func _env(t: float, swells: Array) -> float:
	var g := 0.0
	for s in swells:
		var u := (t - float(s[0])) / float(s[1])
		if u > 0.0 and u < 1.0:
			g += float(s[2]) * 0.5 * (1.0 - cos(TAU * u))
	return g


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
