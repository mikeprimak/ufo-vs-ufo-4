extends Control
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

## ⚑ THE CARD LIVES IN THE LOWER-CENTRE BAND, AND THAT IS NOT AN AESTHETIC CALL —
## it is the only part of the screen the HUD does not already own (§2: clarity
## wins). The first version centred it in the upper third and a render convicted
## it instantly: the header sat across the health bar, the subline collided with
## the match clock, and the word covered both. Above is the full-width top strip
## (panels + health + clock, to ~y 0.24); left is the leaderboard's tab column
## and the big kill counter (bottom-left); dead centre is the crosshair, whose
## height MOVES with the shot's landing point. What is left is the middle-bottom,
## which is also where the player's own hull sits — text over your own saucer for
## a few seconds is fine, and the outline carries it. The "much larger" size-up
## spent its budget going BIG inside that band rather than escaping it.
const HEAD_Y := 0.605       # of viewport height
const COUNT_Y := 0.875      # the steps' baseline
const HEAD_PX := 46
const COUNT_PX := 132.0
const GO_PX := 150.0

var _t := -1.0              # <0 = idle, nothing drawn
var _first := false         # see _process: the arena-build frame's delta is not real time
var _bold: FontVariation
var _tint := Color(0.30, 0.78, 1.0)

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


func _process(delta: float) -> void:
	if _t < 0.0:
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


## Overshoot ease (§4.4): runs past 1.0 and settles back. This is the difference
## between a UI element arriving and a UI element being placed.
func _overshoot(u: float) -> float:
	if u >= 1.0:
		return 1.0
	var k := 1.0 - u
	return 1.0 + 1.9 * k * k * k - 2.55 * k * k


func _draw() -> void:
	if _t < 0.0:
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
	var mins: int = int(maxf(1.0, round(Tuning.match_time / 60.0)))
	_centred("MOST KILLS WINS  ·  %d MIN" % mins, Vector2(cx - travel, y),
			HEAD_PX, Color(0.94, 0.97, 1.0, a), true)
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
