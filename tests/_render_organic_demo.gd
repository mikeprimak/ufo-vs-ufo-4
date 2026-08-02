extends Node
## THE BEN BURTT QUESTION (2026-08-01, user: "it all still sounds very computer
## gamey. how do movies like star wars get their effects?") — a DEMO, not a
## bank change. Star Wars weapons are RECORDINGS of struck tensioned wire: the
## "pyow" is dispersion (high frequencies travel faster down a wire, so one
## hammer hit smears into a falling chirp) plus the wire's inharmonic ring.
## This renders that physics synthetically so Mike can judge whether the
## struck-wire language beats the current zap language BY EAR before anything
## is rebuilt. Nothing here is wired into the game.
##
## Run: godot --headless --path . tests/_render_organic_demo.tscn -- "out/dir"
## Files: organic_blaster.wav (gun candidate, 4 takes) ·
##        organic_ricochet.wav (deflect candidate, 3 takes) ·
##        organic_sniper.wav (2 takes, with the valley slaps) ·
##        organic_debris_boom.wav (2 takes — debris that RINGS like metal
##        instead of ticking like noise)

const RATE := 44100


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	_save(dir.path_join("organic_blaster.wav"), _takes(_blaster_take, 4, 0.45))
	_save(dir.path_join("organic_ricochet.wav"), _takes(_ricochet_take, 3, 0.55))
	_save(dir.path_join("organic_sniper.wav"), _takes(_sniper_take, 2, 1.0))
	_save(dir.path_join("organic_debris_boom.wav"), _takes(_boom_take, 2, 1.2))
	get_tree().quit()


func _takes(fn: Callable, count: int, gap: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for v in count:
		var buf: PackedFloat32Array = fn.call(v)
		out.append_array(buf)
		var pad := PackedFloat32Array()
		pad.resize(int(gap * RATE))
		out.append_array(pad)
	return out


## THE STRUCK WIRE: a bank of inharmonic partials (stiff-string ratios) that
## each START sharp and GLIDE down to their ring pitch — higher partials start
## higher and settle faster, which is dispersion, which is the "pyow". The
## excitation is the hammer: a full-band crack that rings the wire.
func _wire_hit(dur: float, base: float, seed: int, bright: float,
		glide_s: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var stiff := 0.0016                       # wire stiffness -> inharmonicity
	var parts := 11
	var ph := PackedFloat64Array()
	ph.resize(parts)
	for i in n:
		var t := float(i) / float(RATE)
		var u := float(i) / float(n)
		var v := 0.0
		for k in parts:
			var m := float(k + 1)
			var target: float = base * m * sqrt(1.0 + stiff * m * m)
			# dispersion: partial k opens (2.2 + 0.5k)x sharp and settles on a
			# per-partial clock — high partials arrive first and fall furthest
			var open := 1.0 + (1.2 + 0.5 * m) * exp(-t / (glide_s / (1.0 + 0.35 * m)))
			ph[k] = fmod(ph[k] + TAU * target * open / RATE, TAU)
			var amp: float = pow(m, -0.8) * (1.0 if k < 6 else bright)
			v += sin(ph[k]) * amp * exp(-(2.5 + 1.6 * m) * u)
		# the hammer: crack + a breath of coloured noise around the strike
		if i < int(0.0025 * RATE):
			v += rng.randf_range(-1.0, 1.0) * 1.6 * (1.0 - float(i) / (0.0025 * RATE))
		elif u < 0.06:
			v += rng.randf_range(-1.0, 1.0) * 0.5 * (1.0 - u / 0.06)
		out[i] = v
	return out


func _blaster_take(v: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 211 + v * 101
	var base := rng.randf_range(155.0, 195.0)
	var out := _wire_hit(0.22, base, 211 + v * 101, 0.55, 0.045)
	# a short sub knock so it still lands in the chest at game mix levels
	var ps := 0.0
	for i in out.size():
		var u := float(i) / float(out.size())
		if u < 0.3:
			ps = fmod(ps + TAU * 95.0 * pow(0.55, u / 0.3) / RATE, TAU)
			out[i] += sin(ps) * 0.55 * pow(1.0 - u / 0.3, 1.8)
	return _norm(_sat(out, 1.6))


## The western-movie ricochet IS a wire twang — same physics, higher, longer,
## with a slower glide so the whistle is audible.
func _ricochet_take(v: int) -> PackedFloat32Array:
	var base: float = [240.0, 275.0, 210.0][v % 3]
	var out := _wire_hit(0.5, base, 307 + v * 101, 0.8, 0.11)
	return _norm(_sat(out, 1.4))


## The sniper as a BIG wire: low fundamental, long ring, slow dispersion —
## a power-line hit — with the arena slaps baked behind it.
func _sniper_take(v: int) -> PackedFloat32Array:
	var out := _wire_hit(0.9, 82.0 + 8.0 * float(v), 401 + v * 101, 0.4, 0.09)
	var ps := 0.0
	for i in out.size():
		var u := float(i) / float(out.size())
		if u < 0.2:
			ps = fmod(ps + TAU * 85.0 * pow(0.5, u / 0.2) / RATE, TAU)
			out[i] += sin(ps) * 0.9 * pow(1.0 - u / 0.2, 1.5)
	out = _sat(out, 1.7)
	# the valley answering — same idea sfx.gd _slap bakes, inlined for the demo
	var head := out.slice(0, int(0.09 * RATE))
	for tap in [[0.16, 0.26, 1200.0], [0.31, 0.13, 700.0], [0.5, 0.07, 450.0]]:
		var echo := _lp(head.duplicate(), tap[2])
		var at := int(tap[0] * RATE)
		var need := at + echo.size()
		if out.size() < need:
			out.resize(need)
		for i in echo.size():
			var w: float = tap[1] * minf(float(i) / (0.004 * RATE), 1.0)
			var rem := float(echo.size() - i) / float(echo.size())
			if rem < 0.3:
				w *= rem / 0.3
			out[at + i] += echo[i] * w
	return _norm(out)


## An explosion whose debris RINGS: every fragment is a tiny struck resonance
## (random pitch, fast decay) instead of a noise tick — sheet metal and hull
## parts, not static. Under it the usual sub dive and noise wash.
func _boom_take(v: int) -> PackedFloat32Array:
	var n := int(1.4 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 503 + v * 101
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := 62.0 * pow(23.0 / 62.0, u)
		ph = fmod(ph + TAU * f / RATE, TAU)
		var k := 1.0 - exp(-TAU * (2400.0 * pow(180.0 / 2400.0, u)) / RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		var w := sin(ph) * pow(1.0 - u, 1.4) * 1.5 + lp * exp(-3.2 * u)
		if i < int(0.008 * RATE):
			w += rng.randf_range(-1.0, 1.0) * 1.6 * (1.0 - float(i) / (0.008 * RATE))
		out[i] = w * minf(float(i) / (0.003 * RATE), 1.0)
	for c in 22:                               # the ringing debris field
		var at := int(rng.randf_range(0.03, 0.95) * RATE)
		var fr := rng.randf_range(700.0, 4200.0)
		var amp := rng.randf_range(0.15, 0.45) * (1.0 - float(at) / float(n))
		var m := int(rng.randf_range(0.03, 0.09) * RATE)
		var p := 0.0
		var p2 := 0.0
		for j in m:
			if at + j >= n:
				break
			var uj := float(j) / float(m)
			p = fmod(p + TAU * fr / RATE, TAU)
			p2 = fmod(p2 + TAU * fr * 2.41 / RATE, TAU)   # inharmonic clang pair
			out[at + j] += (sin(p) + 0.5 * sin(p2)) * amp * exp(-6.0 * uj)
	return _norm(_sat(out, 2.2))


func _lp(buf: PackedFloat32Array, fc: float) -> PackedFloat32Array:
	var k := 1.0 - exp(-TAU * fc / RATE)
	var s := 0.0
	for i in buf.size():
		s += k * (buf[i] - s)
		buf[i] = s
	return buf


func _sat(buf: PackedFloat32Array, drive: float) -> PackedFloat32Array:
	for i in buf.size():
		buf[i] = tanh(buf[i] * drive)
	return buf


func _norm(buf: PackedFloat32Array) -> PackedFloat32Array:
	var peak := 0.0
	for s in buf:
		peak = maxf(peak, absf(s))
	if peak > 0.0:
		for i in buf.size():
			buf[i] *= 0.95 / peak
	return buf


func _save(path: String, samples: PackedFloat32Array) -> void:
	var pcm := StreamPeerBuffer.new()
	for s in samples:
		pcm.put_16(int(clampf(s, -1.0, 1.0) * 32000.0))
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
	print("wrote %s" % path)
