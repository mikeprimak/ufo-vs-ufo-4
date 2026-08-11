extends Control
## THE MATCH'S TWO COUNT CARDS — the count-in at the start and, since
## 2026-08-01, the count-DOWN at the end (see THE OTHER END OF THE ROUND below).
## One node draws both because they are the same card in the same place with the
## same grammar; it is idle and drawing nothing for the ~110 seconds between.
##
## THE MATCH-START BEAT (2026-08-01 — JUICE_SPEC §5's last row, "Match start /
## end | S + UI anticipation/overshoot animation", which was the one row on that
## table with nothing built against it at all). Before this the match simply…
## began: the clock was already counting when the arena finished loading and
## nothing marked the moment.
##
## ⚑ IT COUNTS YOU IN (2026-08-01 user spec: *"make the start card say 'Most
## Kills Wins - 2 Min - 3,2,1 - Go!' make this font much larger. remove word
## 'deathmatch'"*). The first version was a single FIGHT beat under a two-line
## header; this is a real **3 · 2 · 1 · GO!**, the mode word is gone, and the
## type is roughly three times the size. The header is now the two facts a new
## player needs — the win condition and the length — and nothing else.
##
## ⚑ WHAT THE COUNTDOWN ACTUALLY HOLDS: **the round's clock, not the players.**
## `Tuning.match_clock_hold_s` keeps `match_time_left` at full until GO, so the
## countdown is not counting you in to a round that has already been running for
## three seconds. Movement and fire are deliberately NOT gated — that would mean
## a start-lock on the player AND every rival brain, a new gameplay system built
## to announce an existing one (CLAUDE.md: propose the simpler version), and in
## practice it buys nothing: every saucer spawns with EMPTY item slots, districts
## apart, so there is nothing to shoot anybody with during the count. **If the
## count should freeze the saucers too, that is a design call — say so.**
##
## ⚑ IT DOES NOT NAME THE ARENA, on purpose. You chose it on the select screen ten
## seconds ago, and plumbing the name down here would mean either a second copy
## of the arena table or a new field on GameState that every directly-launched
## test scene would get wrong.
##
## §4.4 anticipation/follow-through is the whole grammar: the header flies in and
## OVERSHOOTS, and every countdown step punches in oversized, cools from
## white-hot to your identity colour, and grows as it fades. Nothing snaps
## linearly, and nothing leaves by shrinking (leaving small reads as being taken
## back; leaving big reads as follow-through).
##
## Immediate-mode 2D like every other HUD here — no textures, no nodes, no
## per-frame allocation, and it frees its own draw entirely once it is done.
## Lives at AimSystem/UI/MatchIntro.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

## Beat times as fractions of `Tuning.match_intro_s`. GO lands at GO_AT, which is
## ALSO where the match_start SFX's riser resolves and where
## `Tuning.match_clock_hold_s` releases the round's clock. Three numbers, one
## moment — move one and you must move all three.
const FLY_IN := 0.14                      # header has arrived and settled
const COUNT_AT := [0.215, 0.405, 0.595]   # "3", "2", "1"
const GO_AT := 0.845
const STEP_LIFE := 0.20     # how long one step is on screen, as a fraction of the span

## ⚑ THE CARD SITS IN THE MIDDLE OF THE SCREEN (2026-08-01 user ruling: "on the
## start screen, move the messages up a bit — 3,2,1 is near the bottom of the
## screen, it should be centered"). It used to live in the LOWER-centre band, and
## that placement had a real argument behind it: the top strip is the health bar
## + clock, the bottom-left is the kill counter, dead centre is the crosshair
## (whose height MOVES with the shot), so the low band was the one region the HUD
## did not already own. What that argument missed is that the crosshair conflict
## is not real DURING the count — nobody is aiming at 3·2·1, and the card is gone
## by the time they are. Being unmissable beats being tidy for four seconds.
## So the numerals are centred and the header rides above them, both still clear
## of the top strip (which reaches ~y 0.24) and of the bottom item panels.
const HEAD_Y := 0.40        # of viewport height
const COUNT_Y := 0.60       # the steps' BASELINE — a 132px numeral drawn here has
                            # its optical centre almost exactly on the half-line
const HEAD_PX := 46
const COUNT_PX := 132.0
const GO_PX := 150.0

## ⚑ THE OTHER END OF THE ROUND (2026-08-01 user ask: "game end should have a
## warning 'ten seconds left!' or a timer starts getting bigger or something —
## what do u recommend"). RECOMMENDATION, BUILT: do both, because they are one
## beat at two intensities and neither works alone. A one-shot banner at 0:10 has
## faded by 0:04, when the information actually matters; a clock that merely
## swells is easy to miss when your eyes are on a saucer. So:
##   · the HUD clock heats and GROWS continuously through the last ten seconds
##     (combat_hud.gd — it is the clock's own job to say what the clock says);
##   · a banner fires ONCE at the top of them, here;
##   · and the last five seconds get the start card's own numerals back, in the
##     same place, at the same size, with the same punch.
## That last part is the reason this lives in the intro card rather than in a new
## node: the round should CLOSE the way it OPENED. Reusing the card is also why
## it costs nothing — the node, the font, the outline and the punch curve are all
## already here, and it goes right back to drawing nothing when the window ends.
## Red, not your identity colour: the start card is about you, this one is about
## the clock.
const WARN_TEXT := "SECONDS LEFT!"
const WARN_BANNER_S := 2.0   # how long the one-shot banner stays up
const WARN_PX := 62
const WARN_TINT := Color(1.0, 0.34, 0.30)

var _t := -1.0              # <0 = idle, nothing drawn
var _first := false         # see _process: the arena-build frame's delta is not real time
var _bold: FontVariation
var _tint := Color(0.30, 0.78, 1.0)
var _warn := -1.0           # <0 = not in the final window; else s since it opened
var _warn_sec := -1         # last whole second we beeped on, so each numeral chimes once

## THE EVENT BANNER (H7): a one-shot announcement line any system can post —
## the scientist director's "SCIENTIST SPOTTED" is the first customer. Lives
## here because this node already owns the game's headline-type grammar (font,
## outline, punch curve) and is idle for the whole middle of the match; a new
## node would be a second copy of all of it. Drawn ABOVE the header line so a
## mid-match note and the final-countdown banner can coexist.
const NOTE_S := 3.5          # how long a posted note stays up
const NOTE_PX := 40
const NOTE_Y := 0.28         # of viewport height — clear of the top strip and HEAD_Y
var _note := -1.0            # <0 = no note; else s since it was posted
var _note_text := ""
var _note_tint := Color(1.0, 0.9, 0.6)

@onready var _font: Font = ThemeDB.fallback_font
@onready var _player: Node3D = get_node("../../..")


func _ready() -> void:
	visible = false
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.7
	GameState.match_started.connect(_on_match_started)


func _on_match_started() -> void:
	# the identity colour is resolved HERE, not at _ready: the combatant registry
	# is built during arena setup, and ArtPipeline.body_color would hand back the
	# default to anything that asked too early (CLAUDE.md's lazy-resolve rule)
	_tint = ArtPipeline.body_color(_player)
	_t = 0.0
	_first = true
	visible = true
	Sfx.play_flat("match_start")
	queue_redraw()


## Post a one-shot banner (H7). Safe from any node; ignored while the intro
## count itself is running (the count outranks everything for those seconds).
func announce(text: String, tint: Color) -> void:
	_note = 0.0
	_note_text = text
	_note_tint = tint
	visible = true
	queue_redraw()


## Is the banner line free to take a post? (7.6 — the coach queues on this so a
## lesson can never stomp SCIENTIST SPOTTED, or be stomped by it.) The count-in
## counts as busy: a note posted under the 3·2·1 is drawn by nobody and its own
## clock is frozen, so it would surface late and out of context.
func note_free() -> bool:
	return _note < 0.0 and _t < 0.0


func _tick_note(delta: float) -> void:
	if _note < 0.0:
		return
	_note += delta
	if _note >= NOTE_S:
		_note = -1.0
		if _warn < 0.0:
			visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if _t < 0.0:
		_tick_warning(delta)
		_tick_note(delta)
		return
	# THE FIRST FRAME'S DELTA IS A LIE. The card starts one idle frame after the
	# arena populator's _ready, and building an arena takes the better part of a
	# second — that whole stall arrives as one enormous delta and would eat a
	# third of the card before it had drawn once. Godot does not clamp _process
	# delta, so this does: the clock starts on the first frame that RENDERS.
	if _first:
		_first = false
	else:
		_t += delta
	if _t >= Tuning.match_intro_s:
		_t = -1.0
		visible = false          # stops costing a draw for the rest of the match
		return
	queue_redraw()


## THE FINAL COUNTDOWN's clock. Driven straight off `GameState.match_time_left`
## rather than off a timer of its own — nothing to start, nothing to reset, and
## it cannot drift out of step with the number on the HUD. It only ever runs
## while the intro is finished (the two cards share one canvas, and the intro is
## the only one of the pair that can be interrupted).
##
## `match_clock_hold` is checked because at t=0 the round's clock is HELD at full
## while the 3·2·1 plays: a short test match could otherwise satisfy "≤ 10s left"
## during its own count-in and open both cards at once.
func _tick_warning(delta: float) -> void:
	var live: bool = GameState.match_running and not GameState.match_over \
			and GameState.match_clock_hold <= 0.0 \
			and GameState.match_time_left <= Tuning.match_warn_s
	if not live:
		if _warn >= 0.0:
			_warn = -1.0
			_warn_sec = -1
			if _note < 0.0:   # a posted note keeps the canvas alive (H7)
				visible = false
		return
	if _warn < 0.0:
		_warn = 0.0
		visible = true
		Sfx.play_flat("ui_select", 0.8)   # the "look up" — one hit, not an alarm
	else:
		_warn += delta
	# one chime per numeral, on the second it lands (the same beat it punches in)
	var sec := int(ceil(GameState.match_time_left))
	if sec != _warn_sec:
		_warn_sec = sec
		if sec <= int(Tuning.match_warn_count_s) and sec > 0:
			Sfx.play_flat("ui_move", 1.0 + 0.06 * float(6 - sec))  # rising: it is closing
	queue_redraw()


## Overshoot ease (§4.4): runs past 1.0 and settles back. This is the difference
## between a UI element arriving and a UI element being placed.
func _overshoot(u: float) -> float:
	if u >= 1.0:
		return 1.0
	var k := 1.0 - u
	return 1.0 + 1.9 * k * k * k - 2.55 * k * k


func _draw() -> void:
	if _t < 0.0:
		if _warn >= 0.0:
			_draw_warning()
		if _note >= 0.0:
			_draw_note()
		return
	var u: float = _t / Tuning.match_intro_s
	var vp := get_viewport_rect().size
	var cx := vp.x * 0.5
	_draw_header(cx, vp, u)
	for i in COUNT_AT.size():
		_draw_step(cx, vp, u, COUNT_AT[i], str(3 - i), COUNT_PX, false)
	_draw_step(cx, vp, u, GO_AT, "GO!", GO_PX, true)


## The header flies in from the left and OVERSHOOTS, then holds for the whole
## countdown — it is the rules of the match, so it stays up while the rules are
## still worth reading, and leaves with GO.
func _draw_header(cx: float, vp: Vector2, u: float) -> void:
	var slide := _overshoot(clampf(u / FLY_IN, 0.0, 1.0))
	var a: float = 1.0
	if u > GO_AT:
		a = clampf(1.0 - (u - GO_AT) / (1.0 - GO_AT) * 2.2, 0.0, 1.0)
	if a <= 0.0:
		return
	var y := vp.y * HEAD_Y
	var travel := vp.x * 0.5 * (1.0 - slide)
	# minutes only, and the user's own wording: the round is a whole number of
	# them, and a "2:00" would read as a clock — there is already a clock.
	# H3: the header announces THE HARVEST — the quota is the win condition,
	# and it is the one number a new player needs before the first run home.
	#
	# ⚑ IT SAYS *SEND*, NOT *BANK* (Mike, 2026-08-10: "the phrase 'bank it' is
	# not to be used — we're going to use the phrasing SEND IT TO THE
	# MOTHERSHIP"). This card is the FIRST words of the match and the coach's
	# lines are the next ones; teaching two different verbs for one action, four
	# seconds apart, is exactly the confusion 7.6 exists to remove.
	var mins: int = int(maxf(1.0, round(Tuning.match_time / 60.0)))
	var head := "THE HARVEST  ·  SEND %d TO THE MOTHERSHIP  ·  %d MIN" \
			% [Tuning.harvest_quota, mins]
	# the longer wording can outrun a narrow window, so the face steps down to
	# fit rather than running off both edges (combat_hud's _fit_px precedent)
	var px := HEAD_PX
	while px > 20 and _bold.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1,
			px).x > vp.x * 0.92:
		px -= 2
	_centred(head, Vector2(cx - travel, y), px, Color(0.94, 0.97, 1.0, a), true)
	var w: float = 250.0 * slide
	draw_rect(Rect2(cx - w, y + 20.0, w * 2.0, 3.0),
			Color(_tint.r, _tint.g, _tint.b, a * 0.55))


## ONE COUNTDOWN STEP. Punches in oversized, cools white-hot → your identity
## colour, then grows as it fades. GO! additionally throws a ring, so the moment
## the round actually starts is the one beat that is not merely another number.
func _draw_step(cx: float, vp: Vector2, u: float, at: float, text: String,
		base_px: float, is_go: bool) -> void:
	var age: float = u - at
	if age < 0.0 or age > STEP_LIFE:
		return
	var k: float = age / STEP_LIFE          # 0 → 1 across this step's life
	var punch: float = exp(-k * 9.0)        # 1 at the landing, gone a third in
	var scale: float = 1.0 + 0.55 * punch + 0.5 * k * k
	var col: Color = _tint.lerp(Color(1, 1, 1), punch * 0.9)
	col.a = 1.0 - k * k
	var at_px := Vector2(cx, vp.y * COUNT_Y)
	if is_go:
		var r: float = base_px * (0.55 + 2.2 * k)
		draw_arc(at_px - Vector2(0.0, base_px * 0.34), r, 0.0, TAU, 48,
				Color(_tint.r, _tint.g, _tint.b, col.a * 0.5),
				maxf(6.0 * (1.0 - k), 1.0), true)
	_centred(text, at_px, int(base_px * scale), col, true)


## THE LAST TEN SECONDS. Two pieces on the same canvas as the start card and in
## the same two places, so the round closes the way it opened:
##   · the BANNER — "10 SECONDS LEFT!" on the header line, punching in and
##     fading out over WARN_BANNER_S. The number comes from Tuning.match_warn_s,
##     so retuning the window retunes the words with it.
##   · the NUMERALS — the last match_warn_count_s seconds on the count line,
##     each one punching in oversized, cooling from white-hot and growing as it
##     fades. Identical grammar to 3·2·1, deliberately: it is the same event.
## The numeral's own clock is the FRACTIONAL part of the match clock, so it is
## exact by construction — the numeral changes on the same frame the HUD clock
## does, because both are reading one number.
func _draw_warning() -> void:
	var vp := get_viewport_rect().size
	var cx := vp.x * 0.5
	var left: float = GameState.match_time_left

	if _warn < WARN_BANNER_S:
		var b: float = _warn / WARN_BANNER_S
		var punch: float = exp(-b * 7.0)
		var col: Color = WARN_TINT.lerp(Color(1, 1, 1), punch * 0.85)
		col.a = clampf(1.0 - b * b, 0.0, 1.0)
		var text := "%d %s" % [int(round(Tuning.match_warn_s)), WARN_TEXT]
		_centred(text, Vector2(cx, vp.y * HEAD_Y),
				int(WARN_PX * (1.0 + 0.45 * punch)), col, true)

	if left > Tuning.match_warn_count_s or left <= 0.0:
		return
	var sec := int(ceil(left))
	var k: float = 1.0 - (left - float(sec - 1))   # 0 as the numeral lands → 1 as it expires
	var punch2: float = exp(-k * 9.0)
	var scale: float = 1.0 + 0.55 * punch2 + 0.5 * k * k
	var nc: Color = WARN_TINT.lerp(Color(1, 1, 1), punch2 * 0.9)
	nc.a = 1.0 - k * k
	var at_px := Vector2(cx, vp.y * COUNT_Y)
	# a ring thrown on every step, not just the last one: the round is ENDING,
	# and unlike the start there is no GO to save the flourish for
	draw_arc(at_px - Vector2(0.0, COUNT_PX * 0.34), COUNT_PX * (0.55 + 1.6 * k),
			0.0, TAU, 48, Color(WARN_TINT.r, WARN_TINT.g, WARN_TINT.b, nc.a * 0.45),
			maxf(5.0 * (1.0 - k), 1.0), true)
	_centred(str(sec), at_px, int(COUNT_PX * scale), nc, true)


## The posted note (H7): same punch-in/fade grammar as the warn banner, its own
## line higher up. Whatever tint the poster chose, cooled from white-hot.
func _draw_note() -> void:
	var vp := get_viewport_rect().size
	var b: float = _note / NOTE_S
	var punch: float = exp(-b * 6.0)
	var col: Color = _note_tint.lerp(Color(1, 1, 1), punch * 0.85)
	col.a = clampf(1.0 - b * b, 0.0, 1.0)
	_centred(_note_text, Vector2(vp.x * 0.5, vp.y * NOTE_Y),
			int(NOTE_PX * (1.0 + 0.35 * punch)), col, true)


## Four-direction outline under a bright core — the round-7 reticle rule applied
## to type, same as the KILL callout, so the game's headline words all read the
## same way over any arena.
func _centred(text: String, at: Vector2, px: int, col: Color, bold: bool) -> void:
	if col.a <= 0.0 or px <= 0:
		return
	var f: Font = _bold if bold else _font
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := Vector2(at.x - w * 0.5, at.y)
	for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 2)]:
		draw_string(f, p + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
				Color(0, 0, 0, 0.75 * col.a))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
