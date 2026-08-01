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
##        (2026-08-01 — the SHELL's voice: the two match beats plus the menu
##        cursor/select, which were the last silent actions in §3's minimum list.
##        17's riser is built to resolve where the intro card's FIGHT lands, so
##        judge it against the card rather than on its own; 18 falls a fifth
##        because 16 is deliberately the mix's only clean upward interval.)

const SfxLib := preload("res://scripts/sfx.gd")
const RATE := 22050
const ORDER := ["beam_loop", "voomp", "swipe", "gun", "sniper", "torpedo",
		"mine_drop", "deflect", "blast", "boom", "hit", "grumble",
		"special", "whoosh", "scatter", "kill",
		"match_start", "match_end", "ui_move", "ui_select"]
const REPEAT_GAP := 0.35
const SOUND_GAP := 0.8


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var bank := {}
	for n in ORDER:
		var buf := SfxLib.synth(n)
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
	var hum_raw := SfxLib.synth("beam_loop")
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
