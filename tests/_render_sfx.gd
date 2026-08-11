extends Node
## Renders the 6.4 event-SFX bank to WAVs for by-ear judging (the travel-sound
## workflow: WAVs on the Desktop, verdicts by number, retune, re-render).
## Usage: godot --headless --path . tests/_render_sfx.tscn -- "out/dir"
##
## THE BENCH RULE: every buffer comes from scripts/sfx.gd's STATIC synth funcs —
## the same code the game bakes at boot, fixed seeds included — so the file Mike
## judges and the sound the game plays are byte-equal.
##
## Files:
##   sfx_sampler.wav      every sound, numbered order below, each played TWICE,
##                        peak-matched so character (not level) is on trial
##   sfx_mix_balance.wav  the same order ONCE at in-game relative levels
##                        (sfx.gd LEVELS) — is the BALANCE right?
##   sfx_variants.wav     the punch-up's seeded takes: each multi-take sound
##                        plays ALL its variants back to back — do repeats
##                        read as the same weapon, different shot?
##   combat_demo.wav      a composed mock battle at in-game levels — gun
##                        stream with spin-up and wind-down, hits, a torpedo
##                        into a distant boom, deflects, a sniper crack with
##                        the arena answering, a wreck sputtering down into
##                        the bang. THE "one world" listen.
##   voomp_run_demo.wav   the round-2 abduction grammar: the sustained beam
##                        hum underneath, six completion voomps climbing the
##                        pentatonic ladder on top, then the reset
##
## Order: 1 beam_loop (2.2 s of the sustained abduction hum) · 2 voomp ·
##        3 swipe · 4 gun · 5 sniper · 6 torpedo · 7 mine_drop · 8 deflect ·
##        9 blast · 10 boom · 11 hit · 12 grumble · 13 special ·
##        14 whoosh (missile flight loop, 2.2 s of it) ·
##        15 scatter (2026-07-31 round 4 — the scatter beam's own voice) ·
##        16 kill (2026-08-01 — the kill sting, plays flat when YOU score) ·
##        17 match_start · 18 match_end · 19 ui_move · 20 ui_select
##        (the SHELL's voice — 17's riser resolves where the intro card's GO
##        lands, so judge it against the card rather than on its own) ·
##        — punch-up round (2026-08-01), new slots only, 1-20 numbering kept —
##        21 gun_start (the stream opening) · 22 gun_tail (the stream closing) ·
##        23 wreck_fall (the dying saucer, hands over to the boom) ·
##        24 boom_far · 25 blast_far (what play() swaps in past
##        Tuning.sfx_far_distance — distance eats transients, so these rumble) ·
##        — the crowd (2026-08-10), new slots only —
##        26 scream_yelp · 27 scream_wail · 28 scream_cheer ·
##        29 scream_deadpan · 30 scream_moo
##
## ⚑ JUDGE 26-30 AS PLACEHOLDERS, NOT AS THE SHIPPING SOUND. Mike ruled the
## abductees' lines are RECORDED (DECISIONS.md 2026-08-10); these carry the
## panic until the WAVs land, and per-line they stop being used the moment
## `audio/voice/<id>.wav` exists. The verdict they need is "does the field read
## as a frightened crowd", not "is that a person" — it is a synth, and the whole
## reason for the recording session is that it cannot be.

const SfxLib := preload("res://scripts/sfx.gd")
const RATE := SfxLib.MIX_RATE
const ORDER := ["beam_loop", "voomp", "swipe", "gun", "sniper", "torpedo",
		"mine_drop", "deflect", "blast", "boom", "hit", "grumble",
		"special", "whoosh", "scatter", "kill",
		"match_start", "match_end", "ui_move", "ui_select",
		"gun_start", "gun_tail", "wreck_fall", "boom_far", "blast_far",
		"scream_yelp", "scream_wail", "scream_cheer", "scream_deadpan",
		"scream_moo"]
const REPEAT_GAP := 0.35
const SOUND_GAP := 0.8


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var bank := {}
	for n in ORDER:
		var buf: PackedFloat32Array = SfxLib.synth(n)
		if n == "whoosh" or n == "beam_loop":   # audition the loops as loops
			var looped := PackedFloat32Array()
			while looped.size() < int(2.2 * RATE):
				looped.append_array(buf)
			buf = looped.slice(0, int(2.2 * RATE))
		bank[n] = buf

	var sampler := PackedFloat32Array()
	for n in ORDER:
		sampler = _append(sampler, bank[n], 1.0)
		sampler = _gap(sampler, REPEAT_GAP)
		sampler = _append(sampler, bank[n], 1.0)
		sampler = _gap(sampler, SOUND_GAP)
	_save(dir.path_join("sfx_sampler.wav"), sampler)

	var balance := PackedFloat32Array()
	for n in ORDER:
		balance = _append(balance, bank[n], SfxLib.LEVELS[n])
		balance = _gap(balance, SOUND_GAP)
	_save(dir.path_join("sfx_mix_balance.wav"), balance)

	# ── the variant takes, back to back ──
	var variants := PackedFloat32Array()
	for n in ORDER:
		var count: int = SfxLib.VARIANTS.get(n, 1)
		if count <= 1:
			continue
		for v in count:
			variants = _append(variants, SfxLib.synth_v(n, v), 1.0)
			variants = _gap(variants, 0.25)
		variants = _gap(variants, SOUND_GAP)
	_save(dir.path_join("sfx_variants.wav"), variants)

	_save(dir.path_join("combat_demo.wav"), _combat_demo())
	_save(dir.path_join("crowd_demo.wav"), _crowd_demo())

	var run := PackedFloat32Array()
	var voomp: PackedFloat32Array = SfxLib.synth("voomp")
	for i in 6:                                 # the strafing hoover: fast, climbing
		var semis: int = SfxLib.RUN_STEPS[mini(i, SfxLib.RUN_STEPS.size() - 1)]
		run = _overlay(run, _repitch(voomp, pow(2.0, float(semis) / 12.0)),
				int(float(i) * 0.32 * RATE))
	var slow_at := run.size() + int(1.2 * RATE)
	run = _overlay(run, voomp, slow_at)         # window lapsed — the run resets
	run = _overlay(run, _repitch(voomp, pow(2.0, 3.0 / 12.0)),
			slow_at + int(0.9 * RATE))
	run = _gap(run, 0.4)
	# the hum runs under the whole hoover, fading out after the last grab —
	# this file is the round-2 abduction grammar in one listen
	var hum_raw: PackedFloat32Array = SfxLib.synth("beam_loop")
	var hum_len := slow_at - int(0.5 * RATE)
	var hum := PackedFloat32Array()
	while hum.size() < hum_len:
		hum.append_array(hum_raw)
	hum = hum.slice(0, hum_len)
	var hum_level: float = SfxLib.LEVELS["beam_loop"] / SfxLib.LEVELS["voomp"]
	for i in hum.size():
		var env := minf(float(i) / (0.15 * RATE), 1.0) \
				* minf(float(hum.size() - i) / (0.35 * RATE), 1.0)
		hum[i] *= hum_level * clampf(env, 0.0, 1.0)
	run = _overlay(run, hum, 0)
	_save(dir.path_join("voomp_run_demo.wav"), run)
	get_tree().quit()


## ONE ABDUCTION, EVERYTHING THAT SPEAKS DURING IT, mixed at LEVELS — the
## question this file exists to answer is NOT "is that a convincing scream" (it
## is a synth; see the header) but "can I still hear the beam, the voomp and the
## guns underneath a panicking field". That is the balance that decides
## Tuning.panic_max_voices and panic_chatter_chance, and it is un-judgeable one
## sound at a time.
func _crowd_demo() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var events := [
		[0.30, "scream_yelp", 0, 1.06],       # the beam catches somebody
		[0.55, "scream_wail", 0, 0.98],       # …and they realise where they're going
		[0.72, "scream_yelp", 1, 1.11],       # the neighbours, rationed to three
		[1.05, "scream_moo", 0, 1.0],
		[1.40, "scream_cheer", 0, 1.03],
		[1.95, "voomp", 0, 1.0],              # the catch lands
		[2.35, "scream_deadpan", 0, 1.0],     # …and one of them is unimpressed
		[3.10, "gun", 0, 1.0], [3.20, "gun", 1, 1.0], [3.30, "gun", 2, 1.0],
		[3.55, "scream_yelp", 2, 0.94],       # can you still hear the gun?
		[4.10, "boom", 0, 1.0],
	]
	for e in events:
		var buf: PackedFloat32Array = SfxLib.synth_v(e[1], e[2])
		if absf(float(e[3]) - 1.0) > 0.001:
			buf = _repitch(buf, float(e[3]))
		var g: float = SfxLib.LEVELS[e[1]]
		for i in buf.size():
			buf[i] *= g
		out = _overlay(out, buf, int(float(e[0]) * RATE))
	# the sustained beam hum under the whole grab, as tractor_beam runs it
	var hum_raw: PackedFloat32Array = SfxLib.synth("beam_loop")
	var hum := PackedFloat32Array()
	while hum.size() < int(2.1 * RATE):
		hum.append_array(hum_raw)
	hum = hum.slice(0, int(2.1 * RATE))
	var hg: float = SfxLib.LEVELS["beam_loop"]
	for i in hum.size():
		var u := float(i) / float(hum.size())
		hum[i] *= hg * minf(u / 0.06, 1.0) * minf((1.0 - u) / 0.12, 1.0)
	out = _overlay(out, hum, int(0.15 * RATE))
	out = _gap(out, 0.8)
	return out


## THE ONE-WORLD LISTEN: a scripted skirmish mixed at LEVELS, exactly how the
## pool players would stack it. Every event is [t, name, variant, pitch].
func _combat_demo() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var events := [
		[0.0, "gun_start", 0, 1.0],
		[0.85, "gun_tail", 0, 1.0],
		[1.5, "torpedo", 0, 1.0],
		[3.15, "boom_far", 0, 1.0],
		[4.1, "deflect", 0, 1.0],
		[4.28, "deflect", 1, 1.02],
		[4.9, "sniper", 0, 1.0],
		[5.9, "wreck_fall", 0, 1.0],
		[7.0, "boom", 0, 1.0],
	]
	for k in 8:                                 # the stream the tail closes
		events.append([0.02 + 0.1 * float(k), "gun", k % 4,
				1.0 + 0.04 * sin(float(k) * 2.1)])
	for k in 3:                                 # rounds landing (rate-limited feel)
		events.append([0.28 + 0.22 * float(k), "hit", k % 4, 1.0])
	for e in events:
		var buf: PackedFloat32Array = SfxLib.synth_v(e[1], e[2])
		if absf(float(e[3]) - 1.0) > 0.001:
			buf = _repitch(buf, float(e[3]))
		var g: float = SfxLib.LEVELS[e[1]]
		for i in buf.size():
			buf[i] *= g
		out = _overlay(out, buf, int(float(e[0]) * RATE))
	# the missile crossing between launch and far boom
	var wh: PackedFloat32Array = SfxLib.synth("whoosh")
	var seg := PackedFloat32Array()
	while seg.size() < int(1.6 * RATE):
		seg.append_array(wh)
	seg = seg.slice(0, int(1.6 * RATE))
	var gw: float = SfxLib.LEVELS["whoosh"]
	for i in seg.size():
		var u := float(i) / float(seg.size())
		seg[i] *= gw * minf(u / 0.1, 1.0) * minf((1.0 - u) / 0.15, 1.0)
	out = _overlay(out, seg, int(1.55 * RATE))
	out = _gap(out, 0.6)
	return out


func _append(buf: PackedFloat32Array, add: PackedFloat32Array,
		gain: float) -> PackedFloat32Array:
	for v in add:
		buf.append(v * gain)
	return buf


func _gap(buf: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	var pad := PackedFloat32Array()
	pad.resize(int(seconds * RATE))
	buf.append_array(pad)
	return buf


## Mix `add` into buf starting at sample `at` (grows buf as needed) — the run
## demo's voomps overlap exactly like the real pool players would.
func _overlay(buf: PackedFloat32Array, add: PackedFloat32Array,
		at: int) -> PackedFloat32Array:
	var need := at + add.size()
	if buf.size() < need:
		var old := buf.size()
		buf.resize(need)
		for i in range(old, need):
			buf[i] = 0.0
	for i in add.size():
		buf[at + i] += add[i]
	return buf


## What pitch_scale does at playback: resample by linear interpolation.
func _repitch(buf: PackedFloat32Array, pitch: float) -> PackedFloat32Array:
	var n := int(float(buf.size()) / pitch)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var x := float(i) * pitch
		var j := int(x)
		var fr := x - float(j)
		var a := buf[j] if j < buf.size() else 0.0
		var b := buf[j + 1] if j + 1 < buf.size() else 0.0
		out[i] = a * (1.0 - fr) + b * fr
	return out


func _save(path: String, samples: PackedFloat32Array) -> void:
	var pcm := StreamPeerBuffer.new()
	for v in samples:
		pcm.put_16(int(clampf(v, -1.0, 1.0) * 32000.0))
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
