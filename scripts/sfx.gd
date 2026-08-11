extends Node
## 6.4 EVENT SFX — every game sound except the travel hum, synthesised ONCE at
## boot into short PCM buffers (AudioStreamWAV) and played through two small
## player pools. NO audio files: licence-clean and potato-cheap — playback is
## the mixer's job, synthesis is a one-time cost (menu sounds bake before the
## menu shows; the rest bakes on a worker thread behind it).
##
## By-ear discipline (the travel-sound lesson): every recipe below is
## reproducible offline via tests/_render_sfx.tscn, which renders the numbered
## sampler through the SAME static funcs — the sampler Mike judges and the game
## can never disagree. Retune from his verdicts by editing the recipe, never by
## prose. Levels: per-sound balance in LEVELS here, per-family dials in Tuning
## (sfx_*_gain), one master (sfx_master, 0 = silence everything).
##
## ROUND 2 (2026-07-31, user: "crunchier. juicier. right now theyre fairly
## one dimensional"): every one-shot is LAYERED — a click/crack transient on
## the front, a sub layer for chest, the voiced body, then tanh drive (_sat —
## the crunch) and sample-hold decimation (_decim — the grit).
##
## ROUND 5, THE PUNCH-UP (2026-08-01, user: "add depth. multiple sounds per
## effect. beginnings, ends, variations… less MIDI 1980 beep boop, more deep,
## real sounding… make it all sound cohesive, like it all comes from the same
## world"). Four moves, all bake-time — playback cost is unchanged:
##   · 44.1 kHz bank. The old 22 kHz rate capped everything at 11 kHz and the
##     grit halved that again — real "crack" lives at 5–15 kHz. The approved
##     grit VOICE is preserved exactly (GRIT = hold 4 at 44.1 kHz is the same
##     11 kHz sample-hold as hold 2 was at 22 kHz) but it now applies to the
##     BODY only: every recipe finishes as _finish(body, air, drive, hold) —
##     crunch below, clean full-band life above. That split is the whole
##     "less beep boop" trick.
##   · VARIANTS. Repetition is the loudest synthetic tell there is: combat
##     sounds now bake 2–4 seeded variants (VARIANTS below) and play() draws
##     round-robin-ish, never the same one twice running, plus ±1 dB of level
##     life. Identity sounds (swipe, kill, the shell) stay single on purpose —
##     a signature must not vary.
##   · BAKED SPACE. Outdoor bangs carry the arena's reply baked into their
##     tails (_slap): two or three delayed, low-passed, quieter copies of the
##     sound's FRONT — a rifle crack answered by the far wall. Distant fights
##     rumble instead: boom/blast beyond Tuning.sfx_far_distance swap to
##     *_far variants with no transient and rolling-thunder tails, which is
##     what distance actually does to a bang. Zero runtime DSP either way.
##   · BEGINNINGS AND ENDS. The gun stream opens on a mechanical spin-up
##     (gun_start) and closes on a wind-down + the last burst echoing back
##     (gun_tail — wired in machine_gun/rival_gun, fires on release, dry OR
##     stun: any way the stream dies). A dying saucer sputters through its
##     tumble (wreck_fall, wired in health._die) so the crash reads
##     engine-failure → fall → BANG instead of silence → BANG.
##
## THE WORLD DNA (what "same world" means here, kept in one place): every
## body passes the same _sat→_decim(11 kHz) chain; 42 Hz machinery vibrato is
## the saucer-tech signature (grumble, special, gun_tail's servo, wreck_fall's
## dying bed — which falls from the travel sound's own 84 Hz); one sub
## language, 22–60 Hz; one echo room (_slap) on everything that bangs
## outdoors; and the kill sting stays the mix's ONLY clean upward interval.
##
## THE ABDUCTION SOUND IS SUSTAINED (round 2, user: "the abducting sound is
## a likke brrrp. it should be a sustained sound that runs while u are
## abducting"): the per-grab one-shot is GONE. While anything is in transit the
## beam's owner runs the BEAM_LOOP hum (tractor_beam.gd manages fade in/out);
## each capture COMPLETING plays the voomp — and the musical pentatonic run
## (ECONOMY_V2 §11) rides those completion voomps, per owner, resetting when
## sfx_run_window lapses. That grammar is user-directed — untouched here.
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

const MIX_RATE := 44100
## Sample-hold length that reproduces the APPROVED grit voice: hold 4 at
## 44.1 kHz steps at 11025 Hz — byte-for-byte the same staircase hold 2 made at
## 22 kHz. Change MIX_RATE and this must move with it.
const GRIT := 4
const POOL_3D := 12                     # simultaneous positional sounds (oldest stolen)
const POOL_FLAT := 4                    # non-positional (your own ship's voice)
const RUN_STEPS := [0, 3, 5, 7, 10, 12, 15, 17]  # semitones — minor pentatonic climb
const HIT_GAP_S := 0.08                 # impact ticks rate-limited (10 rounds/s ≠ 10 ticks/s)
const GRUMBLE_GAP_S := 1.4              # the hurt voice complains, it doesn't babble

## How many seeded takes each sound bakes. Anything not listed bakes one.
## Combat repeats constantly → variants; signatures never vary (see header).
const VARIANTS := {
	"gun": 4, "hit": 4, "deflect": 3, "voomp": 3, "boom": 3, "scatter": 3,
	"torpedo": 2, "sniper": 2, "mine_drop": 2, "blast": 2,
	# the crowd screams constantly once a harvest is running — this is the
	# highest-repetition family in the game, so it gets the most takes
	"scream_yelp": 4, "scream_wail": 4, "scream_cheer": 3, "scream_deadpan": 3,
	"scream_moo": 3,
}

## Menu sounds bake synchronously in _ready (the menu is the first thing that
## can make a sound); everything else bakes on the worker thread behind it.
const MENU_SOUNDS := ["ui_move", "ui_select", "match_start", "match_end"]

## Per-sound base level (relative balance, set by ear against each other).
## Families map to the Tuning dials so a verdict like "weapons too loud"
## is one number.
const LEVELS := {
	"beam_loop": 0.4, "voomp": 0.8, "swipe": 0.9,
	"gun": 0.3, "gun_start": 0.3, "gun_tail": 0.28,
	"sniper": 0.8, "torpedo": 0.55, "mine_drop": 0.5, "deflect": 0.5,
	"scatter": 0.8,
	"blast": 0.9, "blast_far": 0.6, "boom": 1.0, "boom_far": 0.75, "hit": 0.35,
	"wreck_fall": 0.6,
	"grumble": 0.6, "special": 0.5, "whoosh": 0.25, "kill": 0.7,
	# THE CROWD (2026-08-10). Sits UNDER the weapons on purpose: a panicking
	# field is texture, not information — the moment it competes with the gun
	# you are mixing a crowd sim. `voice_line` is the level a RECORDED take
	# plays at (see voice()); it is louder than the synth fallback because a
	# real voice is the joke and the fallback is a placeholder.
	"scream_yelp": 0.34, "scream_wail": 0.3, "scream_cheer": 0.32,
	"scream_deadpan": 0.26, "scream_moo": 0.32, "voice_line": 0.55,
	# the shell's own voice (2026-08-01): the two match beats sit up with the
	# kill sting because they ARE the headline moments; the cursor tick is the
	# quietest thing in the bank on purpose — it must never be the loudest thing
	# a player hears while reading a menu
	"match_start": 0.85, "match_end": 0.75, "ui_move": 0.22, "ui_select": 0.4,
}
const FAMILY := {
	"beam_loop": "beam", "voomp": "beam", "swipe": "beam",
	"gun": "weapon", "gun_start": "weapon", "gun_tail": "weapon",
	"sniper": "weapon", "torpedo": "weapon",
	"mine_drop": "weapon", "deflect": "weapon", "whoosh": "weapon",
	"scatter": "weapon",
	"blast": "boom", "blast_far": "boom", "boom": "boom", "boom_far": "boom",
	"hit": "boom", "wreck_fall": "boom",
	"grumble": "voice", "special": "voice", "kill": "voice",
	"scream_yelp": "voice", "scream_wail": "voice", "scream_cheer": "voice",
	"scream_deadpan": "voice", "scream_moo": "voice", "voice_line": "voice",
	"match_start": "ui", "match_end": "ui", "ui_move": "ui", "ui_select": "ui",
}

var _bank := {}                         # name -> Array[AudioStreamWAV] (variants)
var _pool: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _pi := 0
var _fi := 0
var _runs := {}                         # beam owner -> Vector2(step, last_time_s)
var _last_v := {}                       # sound -> variant played last (never twice running)
var _hit_at := -10.0
var _grumble_at := -10.0
var _bake_thread: Thread = null


func _ready() -> void:
	# the menu can speak the moment it exists…
	for n in MENU_SOUNDS:
		_bank[n] = _bake(n)
	# …and the arena's whole voice bakes behind it (44.1 kHz × variants is real
	# work now — ~1 s of main-thread stall on the target laptop if done here).
	# _bank is only ever written on the main thread: the worker builds a local
	# dict and hands it over via call_deferred.
	_bake_thread = Thread.new()
	_bake_thread.start(_bake_rest)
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


func _bake(sound: String) -> Array:
	var arr := []
	for v in int(VARIANTS.get(sound, 1)):
		arr.append(_to_wav(synth_v(sound, v), sound == "whoosh" or sound == "beam_loop"))
	return arr


func _bake_rest() -> void:
	var built := {}
	for n in synth_names():
		if not MENU_SOUNDS.has(n):
			built[n] = _bake(n)
	call_deferred("_adopt_bank", built)


func _adopt_bank(built: Dictionary) -> void:
	for k in built:
		_bank[k] = built[k]
	if _bake_thread != null:
		_bake_thread.wait_to_finish()   # instant: the worker's last act was this call
		_bake_thread = null


func _exit_tree() -> void:
	if _bake_thread != null:
		_bake_thread.wait_to_finish()
		_bake_thread = null


## Positional one-shot. Round-robin steal: with 12 voices the victim of a steal
## is always the oldest sound, which is the one you've already heard.
## A boom/blast farther than sfx_far_distance from the camera plays its baked
## DISTANT variant instead — a rumble with no transient, which is what distance
## does to a bang; the 3D attenuation then only has to do level.
func play(sound: String, at: Vector3, pitch := 1.0, gain := 1.0) -> void:
	if (sound == "boom" or sound == "blast") and _is_far(at):
		sound += "_far"
	if not _bank.has(sound):
		return                          # boot-thread window only — sub-second
	var db := _db(sound, gain * randf_range(0.89, 1.12))   # ±1 dB of life
	if db <= -79.0:
		return
	var p := _pool[_pi]
	_pi = (_pi + 1) % POOL_3D
	p.stream = _pick(sound)
	p.global_position = at
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


## Non-positional — your own ship's voice sits under everything, like the hum.
func play_flat(sound: String, pitch := 1.0, gain := 1.0) -> void:
	if not _bank.has(sound):
		return
	var db := _db(sound, gain)
	if db <= -79.0:
		return
	var p := _flat[_fi]
	_fi = (_fi + 1) % POOL_FLAT
	p.stream = _pick(sound)
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


func _pick(sound: String) -> AudioStreamWAV:
	var arr: Array = _bank[sound]
	if arr.size() == 1:
		return arr[0]
	var vi := randi() % arr.size()
	if vi == int(_last_v.get(sound, -1)):
		vi = (vi + 1) % arr.size()
	_last_v[sound] = vi
	return arr[vi]


func _is_far(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null \
			and cam.global_position.distance_to(at) > Tuning.sfx_far_distance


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


## ═══════════════════ THE CROWD'S VOICE (2026-08-10) ═════════════════════════
## Mike's ruling: the abductees' funny lines are RECORDED, the one sanctioned
## exception to this file's no-audio-files architecture (DECISIONS.md). The
## deployment step is dropping `audio/voice/<id>.wav` in and letting Godot
## import it — no code change, no registration, no list to keep in sync.
##
## Until a given line's file exists it still SPEAKS, in the synthesised scream
## of its tone (see _scream), and the text still shows over the specimen's head.
## Callers never branch on which one they got, so the recording session can be
## partial, out of order, or never finished, and the game is playable throughout.
const VOICE_DIR := "res://audio/voice/"

var _voice_cache := {}                  # id -> AudioStream, or null (negative cache)


## Speak one abductee_lines.gd entry at a world point.
func voice(line: Dictionary, at: Vector3, gain := 1.0) -> void:
	if line.is_empty():
		return
	var rec := _voice_stream(String(line.get("id", "")))
	if rec != null:
		# a real take barely varies — pitching a recorded human wide reads as a
		# chipmunk. The synth fallback varies hard because it has to.
		_play_stream(rec, at, randf_range(0.97, 1.04), _db("voice_line", gain))
		return
	play("scream_%s" % String(line.get("tone", "yelp")), at,
			randf_range(0.88, 1.14), gain)


## Is this line recorded yet? (The voice-coverage probe reads this; nothing in
## the game needs to know.)
func voice_recorded(id: String) -> bool:
	return _voice_stream(id) != null


## NEGATIVE-CACHED: an unrecorded line costs ONE ResourceLoader.exists() for the
## whole match, not one per scream — and most lines are unrecorded most of the
## time, which is exactly the case that must not touch the disk in a hot loop.
func _voice_stream(id: String) -> AudioStream:
	if id == "":
		return null
	if _voice_cache.has(id):
		return _voice_cache[id]
	var path := VOICE_DIR + id + ".wav"
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	_voice_cache[id] = s
	return s


## Play an arbitrary stream through the positional pool — the recorded-voice
## path. Same pool, same steal order, so a crowd can never out-voice the guns.
func _play_stream(stream: AudioStream, at: Vector3, pitch: float, db: float) -> void:
	if stream == null or db <= -79.0:
		return
	var p := _pool[_pi]
	_pi = (_pi + 1) % POOL_3D
	p.stream = stream
	p.global_position = at
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()


## A ready-configured looping 3D player (missile whoosh, beam hum). Doppler
## rides the physics step — the camera opts in on its side (chase_camera).
## Loops are load-bearing for their owners, so a not-yet-baked loop bakes on
## the spot (main thread; worst case a few ms, boot window only).
func attach_loop(parent: Node, sound: String) -> AudioStreamPlayer3D:
	if not _bank.has(sound):
		_bank[sound] = _bake(sound)
	var p := AudioStreamPlayer3D.new()
	p.stream = (_bank[sound] as Array)[0]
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
func _on_damage(_attacker: Node, victim: Node, damage: float, _lethal: bool,
		_weapon := "") -> void:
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
# Noise uses a FIXED seed per sound (+101 per variant): the sampler and the
# game are byte-equal, and variant v of a sound is the same take forever.
# The finishing grammar: BODY through _sat (tanh drive = crunch) and _decim
# (11 kHz sample-hold = grit), then the AIR layer — clean full-band clicks,
# resonant snaps, sparkle — mixed on top UNprocessed. Crunch below, life above.

static func synth_names() -> Array:
	return ["beam_loop", "voomp", "swipe", "gun", "sniper", "torpedo",
			"mine_drop", "deflect", "blast", "boom", "hit", "grumble",
			"special", "whoosh", "scatter", "kill",
			"match_start", "match_end", "ui_move", "ui_select",
			"gun_start", "gun_tail", "wreck_fall", "boom_far", "blast_far",
			"scream_yelp", "scream_wail", "scream_cheer", "scream_deadpan",
			"scream_moo"]


## Variant 0 of everything — the canonical take the numbered sampler renders.
static func synth(sound: String) -> PackedFloat32Array:
	return synth_v(sound, 0)


static func synth_v(sound: String, v: int) -> PackedFloat32Array:
	match sound:
		"beam_loop": return _beam_loop()
		"voomp": return _voomp(v)
		"swipe": return _swipe()
		"gun": return _gun(v)
		"gun_start": return _gun_start()
		"gun_tail": return _gun_tail()
		"sniper": return _sniper(v)
		"torpedo": return _torpedo(v)
		"mine_drop": return _mine_drop(v)
		"deflect": return _deflect(v)
		"scatter": return _scatter(v)
		"blast": return _blast(v)
		"blast_far": return _blast_far()
		"boom": return _boom(v)
		"boom_far": return _boom_far()
		"hit": return _hit(v)
		"grumble": return _grumble()
		"special": return _special()
		"kill": return _kill_sting()
		"scream_yelp": return _scream(v, "yelp")
		"scream_wail": return _scream(v, "wail")
		"scream_cheer": return _scream(v, "cheer")
		"scream_deadpan": return _scream(v, "deadpan")
		"scream_moo": return _scream(v, "moo")
		"wreck_fall": return _wreck_fall()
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


## Sample-hold decimation — THE grit (see GRIT). Deliberately audible: this is
## a game about a flying saucer. Applied to bodies only, never to air.
static func _decim(buf: PackedFloat32Array, hold: int) -> PackedFloat32Array:
	if hold <= 1:
		return buf
	var v := 0.0
	for i in buf.size():
		if i % hold == 0:
			v = buf[i]
		buf[i] = v
	return buf


## Mix `add` into `buf` starting at sample `at`, growing buf as needed.
static func _mix_into(buf: PackedFloat32Array, add: PackedFloat32Array,
		at := 0) -> PackedFloat32Array:
	var need := at + add.size()
	if buf.size() < need:
		var old := buf.size()
		buf.resize(need)
		for i in range(old, need):
			buf[i] = 0.0
	for i in add.size():
		buf[at + i] += add[i]
	return buf


## The finishing grammar in one call: crunch+grit the body, lay the clean air
## on top, normalise. Every one-shot ends its recipe here.
static func _finish(body: PackedFloat32Array, air: PackedFloat32Array,
		drive: float, hold: int) -> PackedFloat32Array:
	return _norm(_mix_into(_decim(_sat(body, drive), hold), air))


## One-pole low-pass over a whole buffer (echo muffling, distance).
static func _lowpass(buf: PackedFloat32Array, fc: float) -> PackedFloat32Array:
	var k := 1.0 - exp(-TAU * fc / MIX_RATE)
	var lp := 0.0
	for i in buf.size():
		lp += k * (buf[i] - lp)
		buf[i] = lp
	return buf


## Two-pole resonant band-pass (Chamberlin SVF, band output) over a buffer —
## the "mechanical snap" maker: white noise through this at q 4–6 is a real
## impact where a raw click is a beep.
static func _bandpass(buf: PackedFloat32Array, fc: float,
		q: float) -> PackedFloat32Array:
	var f := clampf(2.0 * sin(PI * fc / MIX_RATE), 0.0, 0.9)
	var q1 := 1.0 / maxf(q, 0.5)
	var low := 0.0
	var band := 0.0
	for i in buf.size():
		low += f * band
		var high := buf[i] - low - q1 * band
		band += f * high
		buf[i] = band
	return buf


## THE ARENA'S REPLY, baked: each tap is a delayed, low-passed, quieter copy of
## the sound's FRONT (real slapback echoes the transient, not the tail) mixed
## into an extended tail. taps = [[delay_s, gain, lp_fc], …]. Bake-time only —
## this is the whole "outdoor world" for the cost of a longer buffer.
static func _slap(buf: PackedFloat32Array, head_s: float,
		taps: Array) -> PackedFloat32Array:
	var head := buf.slice(0, mini(int(head_s * MIX_RATE), buf.size()))
	for t in taps:
		var echo := _lowpass(head.duplicate(), t[2])
		var m := echo.size()
		for i in m:
			var w := minf(float(i) / (0.004 * MIX_RATE), 1.0)
			var rem := float(m - i) / float(m)
			if rem < 0.3:
				w *= rem / 0.3           # no click where the echo copy ends
			echo[i] *= t[1] * w
		buf = _mix_into(buf, echo, int(t[0] * MIX_RATE))
	return _norm(buf)


## THE SUSTAINED ABDUCTION HUM — loops while anything is in transit (0.5 s,
## exactly periodic: every sine is a multiple of 2 Hz, both AMs divide evenly,
## and the noise air is crossfaded). A working machine: low beating pair +
## fifth above it throbbing at 8 Hz + a beating shimmer + air.
## (Recipe user-approved in round 2 — untouched by the punch-up beyond the
## rate; 0.5 s stays sample-exact at 44.1 kHz.)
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
## Variants jitter only the throat flutter and the pop — the dive itself is the
## run's ladder and must stay put.
static func _voomp(v: int) -> PackedFloat32Array:
	var n := int(0.42 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67 + v * 101
	var flut := rng.randf_range(23.0, 31.0)
	var p1 := 0.0; var p2 := 0.0; var ps := 0.0; var pb := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 340.0 * pow(85.0 / 340.0, minf(u / 0.9, 1.0))
		if u > 0.9:                          # the end flick — up a fifth and out
			f *= 1.0 + 0.5 * (u - 0.9) / 0.1
		f *= 1.0 + 0.10 * sin(TAU * flut * t)
		p1 = fmod(p1 + TAU * f * 1.011 / MIX_RATE, TAU)
		p2 = fmod(p2 + TAU * f * 0.989 / MIX_RATE, TAU)
		ps = fmod(ps + TAU * 70.0 * pow(0.6, u) / MIX_RATE, TAU)
		var a := minf(float(i) / (0.006 * MIX_RATE), 1.0) * pow(1.0 - u, 1.1)
		var w := ((sin(p1) + sin(p2)) * 0.5 + 0.45 * sin(2.0 * p1)) * a
		w += sin(ps) * 0.7 * pow(1.0 - u, 2.2)          # the sub thump
		if u < 0.03:                                     # the wet pop on the front
			pb = fmod(pb + TAU * 900.0 / MIX_RATE, TAU)
			w += (sin(pb) * 0.7 + rng.randf_range(-1.0, 1.0) * 0.5) * (1.0 - u / 0.03)
		out[i] = w
	return _norm(_sat(out, 1.9))


## THE SWIPE (WEAPONS_SPEC §4.4 — "distinct sound cue", the signature move):
## a gritty rising whoosh-and-sweep with a bright two-note "got it" on top.
## Nothing else in the mix rises like this, which is the point. Single take —
## a signature must not vary. The "got it" notes ride in the AIR layer now so
## they ring clean above the grit.
static func _swipe() -> PackedFloat32Array:
	var n := int(0.55 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var ph := 0.0; var psub := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 240.0 * pow(960.0 / 240.0, u) * (1.0 + 0.06 * sin(TAU * 24.0 * t))
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		psub = fmod(psub + TAU * f * 0.5 / MIX_RATE, TAU)
		var fc := 400.0 * pow(3600.0 / 400.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		out[i] = (sin(ph) + 0.4 * sin(2.0 * ph)) * 0.6 * sin(PI * minf(u * 1.2, 1.0)) \
				+ sin(psub) * 0.35 * sin(PI * minf(u * 1.2, 1.0)) \
				+ lp * 0.6 * u
	var air := PackedFloat32Array()
	air.resize(n)
	var b1 := 0.0; var b2 := 0.0
	for i in n:
		var u := float(i) / float(n)
		b1 = fmod(b1 + TAU * 1400.0 / MIX_RATE, TAU)
		b2 = fmod(b2 + TAU * 1870.0 / MIX_RATE, TAU)
		if u >= 0.58 and u < 0.67:
			air[i] += (sin(b1) + 0.3 * sin(2.0 * b1)) * sin(PI * (u - 0.58) / 0.09) * 0.75
		if u >= 0.72 and u < 0.83:
			air[i] += (sin(b2) + 0.3 * sin(2.0 * b2)) * sin(PI * (u - 0.72) / 0.11) * 0.75
	return _finish(out, air, 1.7, GRIT)


## One machine-gun round: click transient, noise crack, a fast falling zap and
## a body thump under it — driven hard and decimated, with a clean resonant
## SNAP in the air layer (the part the old 11 kHz voice physically couldn't
## say). Short: it fires at 10/s. Four takes, round-robin.
static func _gun(v: int) -> PackedFloat32Array:
	var n := int(0.085 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + v * 101
	var fz := rng.randf_range(1150.0, 1400.0)
	var ft := rng.randf_range(175.0, 205.0)
	var ph := 0.0; var pt := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := fz * pow(600.0 / fz, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		pt = fmod(pt + TAU * ft * pow(120.0 / ft, u) / MIX_RATE, TAU)
		var w := (sin(ph) + 0.4 * sin(2.0 * ph)) * exp(-6.0 * u)
		w += sin(pt) * 0.6 * exp(-4.0 * u)               # the thump under the zap
		if u < 0.25:
			w += rng.randf_range(-1.0, 1.0) * 0.6 * (1.0 - u / 0.25)
		body[i] = w
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.002 * MIX_RATE):                      # the click, now full-band
		air[i] += rng.randf_range(-1.0, 1.0) * 0.9 * (1.0 - float(i) / (0.002 * MIX_RATE))
	var snap := PackedFloat32Array()
	snap.resize(int(0.014 * MIX_RATE))
	for i in snap.size():
		snap[i] = rng.randf_range(-1.0, 1.0)
	snap = _bandpass(snap, rng.randf_range(2300.0, 3200.0), 5.0)
	for i in snap.size():
		snap[i] *= 0.5 * exp(-8.0 * float(i) / float(snap.size()))
	air = _mix_into(air, snap, 0)
	return _finish(body, air, 2.2, GRIT)


## THE STREAM OPENING (punch-up round — beginnings): a low mechanical knock,
## a double latch click and a rising servo whirr (42 Hz machinery vibrato —
## house signature) layered under the first round. ~0.1 s: felt, not heard.
static func _gun_start() -> PackedFloat32Array:
	var n := int(0.1 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	var ph := 0.0; var psv := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 130.0 * pow(70.0 / 130.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var w := sin(ph) * pow(1.0 - u, 1.8) * 1.1       # the knock
		if u > 0.15:                                     # the servo spinning up
			var us := (u - 0.15) / 0.85
			var fs := 300.0 * pow(560.0 / 300.0, us) * (1.0 + 0.08 * sin(TAU * 42.0 * t))
			psv = fmod(psv + TAU * fs / MIX_RATE, TAU)
			w += sin(psv) * 0.25 * sin(PI * us)
		body[i] = w
	var air := PackedFloat32Array()
	air.resize(n)
	for c in 2:                                          # the double latch
		var at := int(float(c) * 0.018 * MIX_RATE)
		for j in int(0.002 * MIX_RATE):
			air[at + j] += rng.randf_range(-1.0, 1.0) * (0.8 - 0.3 * float(c)) \
					* (1.0 - float(j) / (0.002 * MIX_RATE))
	return _finish(body, air, 1.8, GRIT)


## THE STREAM CLOSING (punch-up round — ends): release thunk, the turret servo
## spinning DOWN (42 Hz vibrato again), a gas hiss falling away — and the last
## burst coming back off the arena as two faint mid-band echoes. Fires from
## machine_gun/rival_gun whenever the stream dies: release, dry, stun, wreck.
static func _gun_tail() -> PackedFloat32Array:
	var n := int(0.5 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 89
	var ph := 0.0; var psv := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var w := 0.0
		if u < 0.2:                                      # the release thunk
			var ut := u / 0.2
			ph = fmod(ph + TAU * (150.0 * pow(80.0 / 150.0, ut)) / MIX_RATE, TAU)
			w += sin(ph) * pow(1.0 - ut, 1.6)
		var fs := 520.0 * pow(170.0 / 520.0, u) * (1.0 + 0.10 * sin(TAU * 42.0 * t))
		psv = fmod(psv + TAU * fs / MIX_RATE, TAU)
		w += (sin(psv) + 0.2 * sin(2.0 * psv)) * 0.35 * pow(1.0 - u, 1.2)
		var fc := 1800.0 * pow(400.0 / 1800.0, u)        # the gas hiss settling
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		w += lp * 0.3 * pow(1.0 - u, 1.6)
		body[i] = w
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.002 * MIX_RATE):
		air[i] += rng.randf_range(-1.0, 1.0) * 0.7 * (1.0 - float(i) / (0.002 * MIX_RATE))
	# the last rounds answered by the far wall — the same room _slap bakes
	for e in [[0.16, 0.22], [0.31, 0.12]]:
		var blip := PackedFloat32Array()
		blip.resize(int(0.018 * MIX_RATE))
		for i in blip.size():
			blip[i] = rng.randf_range(-1.0, 1.0)
		blip = _bandpass(blip, 1400.0, 3.0)
		for i in blip.size():
			blip[i] *= e[1] * exp(-6.0 * float(i) / float(blip.size()))
		air = _mix_into(air, blip, int(e[0] * MIX_RATE))
	return _finish(body, air, 1.8, GRIT)


## The sniper shot: crack, sub punch in the chest, a bright bolt falling four
## octaves, a thin shimmer hanging where the beam was — and now the arena
## answering: three low-passed slaps walking away, the rifle-in-a-valley tell.
static func _sniper(v: int) -> PackedFloat32Array:
	var n := int(0.5 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13 + v * 101
	var fsh := rng.randf_range(2100.0, 2350.0)
	var ph := 0.0; var psub := 0.0; var s1 := 0.0; var s2 := 0.0
	for i in n:
		var u := float(i) / float(n)
		var w := 0.0
		if u < 0.022:
			w += rng.randf_range(-1.0, 1.0) * (1.0 - u / 0.022) * 0.8
		if u < 0.24:                                     # the chest punch
			psub = fmod(psub + TAU * 90.0 * pow(46.0 / 90.0, u / 0.24) / MIX_RATE, TAU)
			w += sin(psub) * pow(1.0 - u / 0.24, 1.5) * 1.0
		var us := minf(u / 0.7, 1.0)
		var f := 1700.0 * pow(175.0 / 1700.0, us)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		w += (sin(ph) + 0.45 * sin(2.0 * ph) + 0.18 * sin(3.0 * ph)) \
				* pow(1.0 - u, 1.2) * 0.8
		body[i] = w
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.003 * MIX_RATE):                      # the crack, full-band now
		air[i] += rng.randf_range(-1.0, 1.0) * 1.1 * (1.0 - float(i) / (0.003 * MIX_RATE))
	var ping := PackedFloat32Array()
	ping.resize(int(0.012 * MIX_RATE))
	for i in ping.size():
		ping[i] = rng.randf_range(-1.0, 1.0)
	ping = _bandpass(ping, 3600.0, 6.0)
	for i in ping.size():
		ping[i] *= 0.5 * exp(-7.0 * float(i) / float(ping.size()))
	air = _mix_into(air, ping, 0)
	for i in n:                                          # the hanging shimmer, clean
		var u := float(i) / float(n)
		s1 = fmod(s1 + TAU * fsh * 1.003 / MIX_RATE, TAU)
		s2 = fmod(s2 + TAU * fsh * 0.997 / MIX_RATE, TAU)
		if u > 0.25:
			air[i] += (sin(s1) + sin(s2)) * 0.5 * 0.14 * sin(PI * (u - 0.25) / 0.75)
	var out := _finish(body, air, 1.9, GRIT)
	return _slap(out, 0.08, [[0.14, 0.28, 1400.0], [0.27, 0.15, 900.0],
			[0.43, 0.08, 550.0]])


## Torpedo launch: a driven chest thump, gritty exhaust noise swelling as it
## leaves, an intake chuff and clean crackle sparks in the air, a low rumble
## under all of it — and one soft slap off the nearest structure.
static func _torpedo(v: int) -> PackedFloat32Array:
	var n := int(0.55 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23 + v * 101
	var ph := 0.0; var pr := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var w := 0.0
		if u < 0.3:
			var ut := u / 0.3
			var f := 85.0 * pow(38.0 / 85.0, ut)
			ph = fmod(ph + TAU * f / MIX_RATE, TAU)
			w += sin(ph) * pow(1.0 - ut, 1.8) * 1.3
		var fc := 500.0 * pow(2600.0 / 500.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		w += lp * pow(sin(PI * minf(u * 1.2, 1.0)), 1.5) * 0.9
		pr = fmod(pr + TAU * 168.0 / MIX_RATE, TAU)
		w += sin(pr) * 0.18 * (1.0 - u)
		body[i] = w
	var air := PackedFloat32Array()
	air.resize(n)
	var chuff := PackedFloat32Array()
	chuff.resize(int(0.08 * MIX_RATE))
	for i in chuff.size():
		chuff[i] = rng.randf_range(-1.0, 1.0)
	chuff = _bandpass(chuff, 900.0, 2.0)
	for i in chuff.size():
		chuff[i] *= 0.4 * sin(PI * float(i) / float(chuff.size()))
	air = _mix_into(air, chuff, 0)
	for c in 6:                                          # sparks clear the tube, clean
		var at := int(rng.randf_range(0.08, 0.4) * MIX_RATE)
		var amp := rng.randf_range(0.2, 0.4)
		for j in int(0.012 * MIX_RATE):
			if at + j < n:
				air[at + j] += rng.randf_range(-1.0, 1.0) * amp \
						* exp(-10.0 * float(j) / (0.012 * MIX_RATE))
	var out := _finish(body, air, 2.0, GRIT)
	return _slap(out, 0.12, [[0.18, 0.18, 700.0], [0.33, 0.09, 450.0]])


## Mine hitting the dirt: click, low mechanical thunk, a short metallic ring —
## and then a clean two-blip arming chirp, so it sounds ARMED, not dropped.
static func _mine_drop(v: int) -> PackedFloat32Array:
	var n := int(0.24 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29 + v * 101
	var f0 := rng.randf_range(160.0, 190.0)
	var ph := 0.0; var pm := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := f0 * pow(85.0 / f0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		pm = fmod(pm + TAU * 620.0 / MIX_RATE, TAU)
		var w := sin(ph) * pow(1.0 - u, 2.0) * 1.1
		w += sin(pm) * 0.35 * exp(-6.0 * u)              # the metallic ring
		if u < 0.04:
			w += rng.randf_range(-1.0, 1.0) * 0.7 * (1.0 - u / 0.04)
		body[i] = w
	var air := PackedFloat32Array()
	air.resize(n)
	for c in 2:                                          # armed: blip-blip, electronics-clean
		var at := int((0.11 + 0.045 * float(c)) * MIX_RATE)
		var m := int(0.03 * MIX_RATE)
		var p := 0.0
		for j in m:
			if at + j >= n:
				break
			var uj := float(j) / float(m)
			p = fmod(p + TAU * (980.0 + 340.0 * uj + 180.0 * float(c)) / MIX_RATE, TAU)
			air[at + j] += sin(p) * (0.3 - 0.05 * float(c)) * sin(PI * uj)
	return _finish(body, air, 1.8, 1)


## A shot glancing off a shield — rebuilt as MODAL METAL (punch-up round): the
## old clean detuned pairs read as an organ chord; real struck metal rings
## INHARMONIC partials with the high ones dying first. Hard ping transient in
## the air, three takes at different strike points. Unmistakably "bounced".
static func _deflect(v: int) -> PackedFloat32Array:
	var n := int(0.22 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + v * 101
	var base: float = [1520.0, 1680.0, 1840.0][v % 3]
	var ratios := [1.0, 2.32, 3.01, 4.25]
	var amps := [1.0, 0.55, 0.4, 0.22]
	var p := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in n:
		var u := float(i) / float(n)
		var w := 0.0
		for j in 4:
			var fj: float = base * ratios[j]
			p[j * 2] = fmod(p[j * 2] + TAU * fj * 1.0025 / MIX_RATE, TAU)
			p[j * 2 + 1] = fmod(p[j * 2 + 1] + TAU * fj * 0.9975 / MIX_RATE, TAU)
			w += (sin(p[j * 2]) + sin(p[j * 2 + 1])) * 0.5 * amps[j] \
					* exp(-(4.0 + 4.0 * float(j)) * u)
		body[i] = w * 0.4
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.002 * MIX_RATE):                      # the ping, full-band
		air[i] += rng.randf_range(-1.0, 1.0) * 1.0 * (1.0 - float(i) / (0.002 * MIX_RATE))
	var spark := PackedFloat32Array()
	spark.resize(int(0.01 * MIX_RATE))
	for i in spark.size():
		spark[i] = rng.randf_range(-1.0, 1.0)
	spark = _bandpass(spark, base * 4.1, 5.0)
	for i in spark.size():
		spark[i] *= 0.4 * exp(-8.0 * float(i) / float(spark.size()))
	air = _mix_into(air, spark, 0)
	return _finish(body, air, 1.4, 1)


## THE SCATTER BEAM — its OWN voice since 2026-07-31 round 4 (user: "I dont
## like the sound. Try again with the sound effect"). The recipe is the
## weapon's own construction: twenty micro-ZAPS, each with its own pitch,
## length and level, scattered over the first 70 ms so they fuse into ONE
## ragged rip rather than a clean bang — the same trick the cone plays with
## geometry. Sub kick for the shoulder, barrel crack and spray hiss in the
## air, and the arena slaps back. Three takes: every volley is a new scatter,
## which is exactly what the weapon does.
static func _scatter(v: int) -> PackedFloat32Array:
	var n := int(0.4 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71 + v * 101
	var ph := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var w := 0.0
		if u < 0.35:                                    # the shoulder kick
			var uk := u / 0.35
			var f := 130.0 * pow(45.0 / 130.0, uk)
			ph = fmod(ph + TAU * f / MIX_RATE, TAU)
			w += sin(ph) * pow(1.0 - uk, 2.0) * 1.1
		var fc := 5200.0 * pow(420.0 / 5200.0, u)       # the spray dispersing
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		w += lp * exp(-4.5 * u) * 0.85
		body[i] = w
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
			body[at + j] += (sin(p) + 0.35 * sin(2.0 * p)) * amp * pow(1.0 - uj, 1.6)
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.0025 * MIX_RATE):                    # the crack off the barrel
		air[i] += rng.randf_range(-1.0, 1.0) * 1.4 * (1.0 - float(i) / (0.0025 * MIX_RATE))
	var spray := PackedFloat32Array()
	spray.resize(int(0.06 * MIX_RATE))
	for i in spray.size():
		spray[i] = rng.randf_range(-1.0, 1.0)
	spray = _bandpass(spray, 4200.0, 1.5)
	for i in spray.size():
		spray[i] *= 0.4 * exp(-4.0 * float(i) / float(spray.size()))
	air = _mix_into(air, spray, 0)
	var out := _finish(body, air, 2.1, GRIT)
	return _slap(out, 0.1, [[0.16, 0.2, 900.0], [0.29, 0.1, 550.0]])


## The radial blast: a full-band crack, a deep driven boom and an energy-wave
## ring modulation riding the middle — pressure, not shrapnel. The sub now
## dives to 24 Hz (the new rate holds it) and the wave answers off the arena.
static func _blast(v: int) -> PackedFloat32Array:
	var n := int(0.85 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 37 + v * 101
	var ph := 0.0; var pr := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 48.0 * pow(24.0 / 48.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var fc := 3000.0 * pow(280.0 / 3000.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		pr = fmod(pr + TAU * 340.0 / MIX_RATE, TAU)
		var ring := sin(pr) * (0.5 + 0.5 * sin(TAU * 47.0 * t)) * 0.3 \
				* sin(PI * minf(u / 0.6, 1.0))
		var w := sin(ph) * 1.3 + lp * 0.8 + ring
		body[i] = w * minf(float(i) / (0.004 * MIX_RATE), 1.0) * pow(1.0 - u, 1.6)
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.01 * MIX_RATE):                       # the crack
		air[i] += rng.randf_range(-1.0, 1.0) * 1.3 * (1.0 - float(i) / (0.01 * MIX_RATE))
	var out := _finish(body, air, 2.0, GRIT)
	return _slap(out, 0.14, [[0.19, 0.22, 600.0], [0.34, 0.12, 400.0]])


## The radial blast heard from ACROSS the arena: no crack (distance ate it),
## slow bloom, the 340 Hz wave as a memory, rolling away. Swapped in by play()
## beyond sfx_far_distance.
static func _blast_far() -> PackedFloat32Array:
	var n := int(1.1 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var ph := 0.0; var pr := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 40.0 * pow(22.0 / 40.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var fc := 500.0 * pow(160.0 / 500.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		pr = fmod(pr + TAU * 340.0 / MIX_RATE, TAU)
		var w := sin(ph) * 1.1 * pow(1.0 - u, 1.2) + lp * exp(-2.5 * u) \
				+ sin(pr) * 0.12 * exp(-4.0 * u) * (0.5 + 0.5 * sin(TAU * 11.0 * t))
		out[i] = w * minf(u / 0.035, 1.0)                # distance rounds the attack off
	return _norm(_sat(out, 1.8))


## THE explosion — wrecks, torpedo impacts, mines (pitched/scaled per use):
## crack, a hard-driven sub diving to 24 Hz, a falling noise wash, an AM growl
## in the tail, clean debris crackle in the air — and the arena's triple reply
## walking away behind it. Three takes.
static func _boom(v: int) -> PackedFloat32Array:
	var n := int(1.3 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 43 + v * 101
	var f0 := rng.randf_range(60.0, 70.0)
	var ph := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := f0 * pow(24.0 / f0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var fc := 2600.0 * pow(200.0 / 2600.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		var growl := 1.0 + 0.25 * sin(TAU * 13.0 * t) * u   # the tail rolls
		var w := sin(ph) * pow(1.0 - u, 1.4) * 1.5 + lp * exp(-3.6 * u) * growl
		body[i] = w * minf(float(i) / (0.003 * MIX_RATE), 1.0)
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.008 * MIX_RATE):                      # the crack
		air[i] += rng.randf_range(-1.0, 1.0) * 1.4 * (1.0 - float(i) / (0.008 * MIX_RATE))
	for c in 18:                                         # debris, clean and bright now
		var at := int(rng.randf_range(0.03, 0.8) * MIX_RATE)
		var amp := rng.randf_range(0.25, 0.5) * (1.0 - float(at) / float(n))
		for j in int(0.03 * MIX_RATE):
			if at + j < n:
				air[at + j] += rng.randf_range(-1.0, 1.0) * amp \
						* exp(-7.0 * float(j) / (0.03 * MIX_RATE))
	var out := _finish(body, air, 2.5, GRIT)
	return _slap(out, 0.15, [[0.22, 0.25, 500.0], [0.41, 0.14, 350.0],
			[0.63, 0.08, 250.0]])


## A wreck going up on the FAR side of the arena: pure rolling thunder — no
## crack, no debris, a 30 Hz floor and a long airy roll. Swapped in by play()
## beyond sfx_far_distance; distant battles should be weather, not clicks.
static func _boom_far() -> PackedFloat32Array:
	var n := int(1.7 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var ph := 0.0; var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f := 34.0 * pow(22.0 / 34.0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var fc := 420.0 * pow(150.0 / 420.0, u)
		var k := 1.0 - exp(-TAU * fc / MIX_RATE)
		lp += k * (rng.randf_range(-1.0, 1.0) - lp)
		var roll := 1.0 + 0.3 * u * sin(TAU * 9.0 * t)
		var w := sin(ph) * 1.2 * pow(1.0 - u, 1.3) + lp * exp(-2.2 * u) * roll
		out[i] = w * minf(u / 0.04, 1.0)                 # the attack arrives rounded
	var shaped := _norm(_sat(out, 1.8))
	return _slap(shaped, 0.3, [[0.35, 0.3, 300.0], [0.7, 0.18, 220.0],
			[1.05, 0.1, 180.0]])


## The impact tick — one per damage event (rate-limited), small but with a
## knuckle: click + falling knock, driven. Four takes so a stream of hits
## reads as hammering, not a metronome.
static func _hit(v: int) -> PackedFloat32Array:
	var n := int(0.07 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47 + v * 101
	var f0 := rng.randf_range(235.0, 295.0)
	var ph := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := f0 * pow(110.0 / f0, u)
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		var w := (sin(ph) + 0.35 * sin(2.0 * ph)) * exp(-6.0 * u)
		w += rng.randf_range(-1.0, 1.0) * 0.2 * exp(-9.0 * u)
		body[i] = w
	var air := PackedFloat32Array()
	air.resize(n)
	for i in int(0.002 * MIX_RATE):
		air[i] += rng.randf_range(-1.0, 1.0) * 0.9 * (1.0 - float(i) / (0.002 * MIX_RATE))
	return _finish(body, air, 2.0, 1)


## The hurt voice — the banked droid GRUMBLE, from tests/_render_scapes.gd
## phrase 3 (340→215 Hz, 42 Hz whirr, harmonic body, 6ms/10ms fades) — now
## with a sub-octave under it and a little drive so it lands in the chest.
## (User-picked voice — untouched by the punch-up beyond the rate.)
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


## THE DYING SAUCER (punch-up round — the wreck's beginning): the travel bed's
## own 84 Hz falling to nothing with a decelerating, deepening stutter — the
## engine cutting out — a thin falling whistle over it and sparks spitting in
## the air. Plays at death and hands over to the boom when the tumble lands:
## engine failure → fall → BANG, three sounds where there was one.
static func _wreck_fall() -> PackedFloat32Array:
	var n := int(1.1 * MIX_RATE)
	var body := PackedFloat32Array()
	body.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 103
	var p1 := 0.0; var p2 := 0.0; var ps := 0.0; var pw := 0.0
	var am_ph := 0.0
	for i in n:
		var u := float(i) / float(n)
		var f := 84.0 * pow(38.0 / 84.0, pow(u, 1.2))
		p1 = fmod(p1 + TAU * f * 1.004 / MIX_RATE, TAU)
		p2 = fmod(p2 + TAU * f * 0.996 / MIX_RATE, TAU)
		ps = fmod(ps + TAU * f * 0.5 / MIX_RATE, TAU)
		# the stutter: 13 Hz easing to 6 Hz and biting deeper — accumulated
		# phase so the deceleration is continuous, not stepped
		am_ph = fmod(am_ph + TAU * (13.0 - 7.0 * u) / MIX_RATE, TAU)
		var depth := 0.35 + 0.55 * u
		var gate := 1.0 - depth * (0.5 + 0.5 * sin(am_ph))
		var w := ((sin(p1) + sin(p2)) * 0.5 + 0.3 * sin(ps)) * gate
		var fw := 950.0 * pow(280.0 / 950.0, u)          # the fall itself
		pw = fmod(pw + TAU * fw / MIX_RATE, TAU)
		w += sin(pw) * 0.16 * sin(PI * minf(u * 1.15, 1.0))
		var env := minf(float(i) / (0.02 * MIX_RATE), 1.0) * minf((1.0 - u) / 0.08, 1.0)
		body[i] = w * clampf(env, 0.0, 1.0)
	var air := PackedFloat32Array()
	air.resize(n)
	for c in 8:                                          # electrics spitting
		var at := int(rng.randf_range(0.1, 0.9) * float(n))
		var amp := rng.randf_range(0.2, 0.45)
		for j in int(0.008 * MIX_RATE):
			if at + j < n:
				air[at + j] += rng.randf_range(-1.0, 1.0) * amp \
						* exp(-9.0 * float(j) / (0.008 * MIX_RATE))
	return _finish(body, air, 1.9, GRIT)


## THE KILL STING — a clean upward confirm, and deliberately the ONLY clean
## upward interval in the mix (the swipe rises but gritty and long; nothing
## else resolves UP). Sub thump for the chest, then two detuned-pair notes a
## fourth apart — short "ta", longer "DA" with an octave sparkle on top —
## lightly driven, house decimation. ~0.5s: a stamp, not a jingle.
## ⏳ Recipe unplayed (sampler slot 16) — untouched beyond the rate.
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
	return _norm(_decim(_sat(out, 1.7), GRIT))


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
## verdict gets a mood. ⏳ Unplayed (slot 17) — untouched beyond the rate.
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
	return _norm(_decim(_sat(out, 1.6), GRIT))


## THE MATCH-END STING. The deliberate inverse of the kill sting: that one is the
## mix's ONE clean upward interval, so this one falls — a fifth DOWN (A4 → D4),
## under a soft sub, with a long air tail that settles rather than stops. It has
## to work over a win and over a loss (the screen's colour carries which), so it
## is a full stop rather than a fanfare or a fail buzz.
## ⏳ Unplayed (slot 18) — untouched beyond the rate.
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
## ⏳ Unplayed (slot 19) — untouched beyond the rate.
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
## ⏳ Unplayed (slot 20) — untouched beyond the rate.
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
	return _norm(_decim(_sat(out, 1.6), GRIT))


## Special-state activation (shield / cloak / boost — the states the glass
## whirr was reserved for): the GLASSTEM shimmer — 504 Hz + fifth + octave,
## detuned pairs, motor vibrato — swelling in and out over ~a second.
## (User-reserved voice — untouched by the punch-up beyond the rate.)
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
	var hp := 0.0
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


## ═══════════════════ THE HUMAN VOICE ════════════════════════════════════════
## SOURCE-FILTER, which is how a vowel is actually made: the cords make a buzz
## (a sawtooth, jittered — a clean oscillator reads as a theremin, and that is
## the single tell that kills synthetic speech), the mouth shapes it with three
## resonances. One buzz, three numbers, and it says AH or OH or EE.
##
## ⚑ PLACEHOLDER BY DESIGN (2026-08-10). Mike's recorded lines replace these
## per-line as the WAVs land — a screaming person is the one thing in this game
## a synth cannot do convincingly, and pretending otherwise is how you ship a
## mix full of theremins. What this MUST do until then is carry the panic: right
## length, right register, right contour, so the field already reads as a
## frightened crowd and the recording session is a swap rather than a rebuild.
##
## Deliberately OUTSIDE the house grit (hold 1, gentle drive): every other body
## in the bank runs the 11 kHz sample-hold and a voice through that stops being
## a voice. Cohesion comes from the ROOM instead — the same _slap the outdoor
## bangs use, so a scream echoes off the same valley wall the rifle does.
const VOWELS := {
	"ah": [730.0, 1090.0, 2440.0],   # "father" — the open scream
	"aa": [660.0, 1720.0, 2410.0],   # "cat" — brighter, more panic in it
	"oh": [570.0, 840.0, 2410.0],    # "go" — the dark one; the cow's vowel
	"ee": [270.0, 2290.0, 3010.0],   # "see" — thin and delighted
	"uh": [520.0, 1190.0, 2390.0],   # neutral — the deadpan's non-committal noise
}


static func _scream(v: int, tone: String) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 151 + v * 101 + absi(tone.hash()) % 997
	# defaults are the YELP: short, up, and over before you can react
	var dur := 0.55
	var f_start := 190.0
	var f_peak := 430.0
	var f_end := 260.0
	var peak_at := 0.15        # where in the line the pitch tops out
	var vib_hz := 6.0
	var vib := 0.035
	var vowel := "aa"
	var tract := 1.0           # <1 lengthens the throat: the animal
	var breath := 0.22         # a scream is half air
	var room := true
	match tone:
		"wail":                # long, falling, doppler-ish — the one going UP
			dur = 1.15; f_start = 360.0; f_peak = 330.0; f_end = 170.0
			peak_at = 0.1; vib_hz = 5.2; vib = 0.055; vowel = "ah"; breath = 0.18
		"cheer":               # rises and STAYS up — this one wanted to be taken
			dur = 0.9; f_start = 250.0; f_peak = 470.0; f_end = 420.0
			peak_at = 0.35; vib_hz = 6.5; vib = 0.045; vowel = "ee"; breath = 0.14
		"deadpan":             # low, flat, unbothered; no room, because the joke
			dur = 0.7; f_start = 135.0; f_peak = 128.0; f_end = 118.0
			peak_at = 0.3; vib_hz = 4.0; vib = 0.012; vowel = "uh"
			breath = 0.1; room = false
		"moo":
			dur = 1.0; f_start = 170.0; f_peak = 155.0; f_end = 95.0
			peak_at = 0.12; vib_hz = 4.4; vib = 0.03; vowel = "oh"
			tract = 0.58; breath = 0.12
	# every specimen is a different person: the take's whole voice moves, not
	# just its noise seed, or four variants still read as four
	f_start *= rng.randf_range(0.88, 1.14)
	f_peak *= rng.randf_range(0.88, 1.14)
	f_end *= rng.randf_range(0.9, 1.1)
	dur *= rng.randf_range(0.9, 1.12)
	tract *= rng.randf_range(0.94, 1.07)

	var n := int(dur * MIX_RATE)
	var src := PackedFloat32Array()      # THE CORDS
	src.resize(n)
	var ph := 0.0
	var drift := 0.0
	for i in n:
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var f: float
		if u < peak_at:
			f = lerpf(f_start, f_peak, u / maxf(peak_at, 0.001))
		else:
			f = lerpf(f_peak, f_end, pow((u - peak_at) / maxf(1.0 - peak_at, 0.001), 0.8))
		f *= 1.0 + vib * sin(TAU * vib_hz * t)
		drift += (rng.randf_range(-1.0, 1.0) - drift) * 0.002   # slow human wobble
		f *= 1.0 + 0.02 * drift
		ph = fmod(ph + TAU * f / MIX_RATE, TAU)
		src[i] = ph / PI - 1.0
	var fmt: Array = VOWELS[vowel]       # THE MOUTH
	var amps := [1.0, 0.62, 0.3]
	var body := PackedFloat32Array()
	body.resize(n)
	for j in 3:
		var band := _bandpass(src.duplicate(), float(fmt[j]) * tract, 7.0)
		for i in n:
			body[i] += band[i] * amps[j]
	var air := PackedFloat32Array()      # breath, through the same mouth
	air.resize(n)
	for i in n:
		air[i] = rng.randf_range(-1.0, 1.0)
	air = _bandpass(air, float(fmt[1]) * tract * 1.4, 1.8)
	for i in n:
		var u := float(i) / float(n)
		# a scream STARTS — hard attack, long tail. Calm does not snap on.
		var atk := 0.12 if tone == "deadpan" else 0.035
		var fall := 1.1 if tone == "deadpan" else 1.5
		body[i] = (body[i] + air[i] * breath) * minf(u / atk, 1.0) * pow(1.0 - u, fall)
	var out := _finish(body, PackedFloat32Array(), 1.5, 1)
	if not room:
		return out
	return _slap(out, 0.09, [[0.15, 0.16, 1200.0], [0.28, 0.08, 700.0]])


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
