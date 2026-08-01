extends Control
## THE MATCH-START BEAT (2026-08-01 — JUICE_SPEC §5's last row, "Match start /
## end | S + UI anticipation/overshoot animation", which was the one row on that
## table with nothing built against it at all). Before this the match simply…
## began: the clock was already counting when the arena finished loading and
## nothing marked the moment.
##
## ⚑ IT DOES NOT BLOCK. There is no countdown, nothing is frozen, and no input is
## swallowed — the match runs from frame one and this is pure presentation over
## the top of it. That is CLAUDE.md's "instantly playable / reject complexity"
## applied to the obvious alternative: a 3-2-1 that holds the saucers would mean
## a start-lock on the player AND every rival brain, i.e. a new gameplay system
## to announce an existing one. If a real countdown is ever wanted it is a
## deliberate design call, not a polish detail. (Corollary: you can fly, shoot and
## be shot during the card, which is why it lives in the upper third and clears
## the crosshair entirely.)
##
## ⚑ IT DOES NOT NAME THE ARENA, on purpose. You chose it on the select screen ten
## seconds ago, and plumbing the name down here would mean either a second copy
## of the arena table or a new field on GameState that every directly-launched
## test scene would get wrong. What the card says is the thing a new player does
## NOT know: the mode, the clock, and the win condition.
##
## §4.4 anticipation/follow-through is the whole grammar: the header pair fly in
## from opposite sides and OVERSHOOT before settling, then FIGHT punches in
## oversized, cools from white-hot to your identity colour, and finally blows
## outward as it leaves. Nothing snaps linearly.
##
## Immediate-mode 2D like every other HUD here — no textures, no nodes, no
## per-frame allocation, and it frees its own draw entirely once it is done.
## Lives at AimSystem/UI/MatchIntro.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

## Beat times as fractions of Tuning.match_intro_s. FIGHT lands at HIT, which is
## where the match_start SFX's riser resolves — the sound and the word are one
## event, so they are built to the same clock rather than being two timers that
## happen to agree (the travel-sound lesson, applied to a UI beat).
const FLY_IN := 0.29        # header pair have arrived and settled
const HIT := 0.42           # FIGHT lands
const HOLD := 0.75          # FIGHT starts to leave
const HEADER_OUT := 0.58    # header pair begin fading — fully gone before HOLD, so
                            # FIGHT's grow-as-it-leaves never lands on top of them

## ⚑ THE CARD LIVES IN THE LOWER-CENTRE BAND, AND THAT IS NOT AN AESTHETIC CALL —
## it is the only part of the screen the HUD does not already own (§2: clarity
## wins). The first version centred it in the upper third and a render convicted
## it instantly: DEATHMATCH sat across the health bar, the subline collided with
## the match clock, and FIGHT covered both. Above is the full-width top strip
## (panels + health + clock, to ~y 0.24); left is the leaderboard's tab column
## (to ~x 0.10) and the big kill counter (bottom-left); dead centre is the
## crosshair, whose height MOVES with the shot's landing point. What is left is
## the middle-bottom, which is also where the player's own hull sits — text over
## your own saucer for two seconds is fine, and the outline carries it.
const HEAD_Y := 0.615       # of viewport height
const FIGHT_Y := 0.80
const FIGHT_PX := 64.0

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
	var span: float = Tuning.match_intro_s
	var u: float = _t / span
	var vp := get_viewport_rect().size
	var cx := vp.x * 0.5
	_draw_header(cx, vp, u)
	if u >= HIT:
		_draw_fight(cx, vp, u)


## The mode line and the rules line fly in from opposite sides — opposite
## directions on purpose, so the pair reads as a mechanism assembling rather
## than as two labels appearing.
func _draw_header(cx: float, vp: Vector2, u: float) -> void:
	var k: float = clampf(u / FLY_IN, 0.0, 1.0)
	var slide := _overshoot(k)
	# fade the header out UNDER the word, so the screen empties from the top down
	var a: float = 1.0
	if u > HEADER_OUT:
		a = clampf(1.0 - (u - HEADER_OUT) / (1.0 - HEADER_OUT) * 3.0, 0.0, 1.0)
	if a <= 0.0:
		return
	var y := vp.y * HEAD_Y
	var travel := vp.x * 0.55 * (1.0 - slide)
	_centred("DEATHMATCH", Vector2(cx - travel, y), 40, Color(0.94, 0.97, 1.0, a), true)
	var mins := int(Tuning.match_time) / 60
	var secs := int(Tuning.match_time) % 60
	_centred("%d:%02d  ·  MOST KILLS WINS" % [mins, secs],
			Vector2(cx + travel, y + 30.0), 20,
			Color(_tint.r, _tint.g, _tint.b, a * 0.95), false)
	# a rule that grows out of the centre as the pair land — the horizontal
	# counterpart to the two words meeting. ABOVE the block, not under it: below
	# the subline it landed in FIGHT's cap height and read as a stray artifact
	# behind the word (caught in a render).
	var w: float = 170.0 * slide
	draw_rect(Rect2(cx - w, y - 34.0, w * 2.0, 2.0),
			Color(_tint.r, _tint.g, _tint.b, a * 0.55))


## THE WORD. Punch-in oversized, white-hot cooling to your identity colour, then
## it blows OUTWARD as it fades — leaving big is follow-through; leaving by
## shrinking would read as being taken back.
func _draw_fight(cx: float, vp: Vector2, u: float) -> void:
	var age: float = (u - HIT) / (1.0 - HIT)
	var punch: float = exp(-age * 7.0)              # 1 at the landing, gone a third in
	var scale := 1.0 + 0.80 * punch
	var a := 1.0
	if u > HOLD:
		var out: float = (u - HOLD) / (1.0 - HOLD)
		scale += 0.85 * out * out                   # follow-through: it grows as it goes
		a = 1.0 - out
	var col: Color = _tint.lerp(Color(1, 1, 1), punch * 0.9)
	col.a = a
	_centred("FIGHT", Vector2(cx, vp.y * FIGHT_Y), int(FIGHT_PX * scale), col, true)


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
