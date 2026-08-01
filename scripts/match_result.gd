extends Control
## THE RESULTS SCREEN (2026-07-27 user ask: "when the game's over, two options
## come on screen — play again or return to menu"). Hidden through the match; on
## `match_ended` it FREEZES the arena (pauses the tree, so the end reads as an
## end), gives the mouse back, and puts the verdict, the final board, and the
## two choices on screen.
##
## Everything here runs while the tree is paused (process_mode ALWAYS, inherited
## by the children) — that is the whole trick, and why the buttons still click
## on a frozen arena. Both choices route through GameState, which wipes the
## match books before changing scene: the scoreboard is keyed on saucer nodes
## that will not exist a frame later.
##
## Built in code with primitives, like the rest of the UI — no textures.
##
## Gamepad: PLAY AGAIN takes focus the moment the screen appears, and
## scripts/menu_nav.gd (2026-07-28 user ask) backstops the pad — left stick as
## well as D-pad, EVERY face button presses the selection, and any nav press
## re-grabs focus if a stray click dropped it. It runs while the tree is paused
## like everything here. (B used to be a RETURN TO MENU shortcut; it selects like
## the rest now — 2026-07-28, "they should all work to select". ESC still backs
## out, which is the keyboard's version of the same thing.)

## ⚑ IT ANIMATES IN (2026-08-01 — JUICE_SPEC §5's last row, "Match start / end |
## S + UI anticipation/overshoot animation"). It used to appear whole, in one
## frame, which is the flattest possible ending to a three-minute fight. Now the
## wash fades up, the headline drops in, the VERDICT punches in oversized and
## cools from white-hot to its colour, the board fades under it and the buttons
## rise last — staggered, so the eye is led down the screen to the choice.
##
## It never blocks: focus is grabbed on frame one and both buttons are live
## throughout, so a player who already knows what they want can press through the
## animation. Everything below reads ONE clock (`_anim`) counted in REAL time —
## the tree is paused here, and the whole point of the pause is that delta stops
## being trustworthy.
const MenuNav := preload("res://scripts/menu_nav.gd")

const INK := Color(0.90, 0.95, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0)
const WIN := Color(0.45, 1.0, 0.62)
const LOSE := Color(1.0, 0.42, 0.38)

## Beat starts, as fractions of Tuning.match_end_anim_s.
const B_HEADLINE := 0.06
const B_VERDICT := 0.16
const B_BOARD := 0.44
const B_BUTTONS := 0.56

## Resting layout, so the slide-in can be expressed as an OFFSET from it.
## ⚑ Do NOT animate `position` on these — they are anchored Controls, and writing
## `position` overrides the anchor/offset layout outright instead of nudging it.
## The first version did, and both the headline and the button box snapped to the
## top-left corner of the screen the moment their beat completed (caught in a
## render, not by reasoning). Offsets are the layout's own language.
const HEAD_TOP := 118.0
const HEAD_H := 60.0
const BOX_TOP := 60.0
const BOX_BOTTOM := 200.0
const HEAD_DROP := 26.0     # px the headline falls in from
const BOX_RISE := 30.0      # px the buttons rise in from

var _verdict: Label
var _headline: Label
var _board: Label
var _again: Button
var _box: VBoxContainer
var _tint := Color(INK)
var _chosen := false      # one PLAY AGAIN / RETURN TO MENU per results screen
var _anim := -1.0         # <0 = not showing; seconds since the screen appeared
var _shown_ms := 0        # real-time origin — the tree is PAUSED, delta is not to be trusted


func _ready() -> void:
	visible = false
	# render + tick while the arena is frozen, so the screen survives the pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	GameState.match_ended.connect(_on_match_ended)


func _build() -> void:
	_headline = _label("MATCH OVER", 30, Control.PRESET_TOP_WIDE, HEAD_TOP, HEAD_H)
	_headline.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.65))
	_verdict = _label("", 62, Control.PRESET_TOP_WIDE, 168.0, 96.0)
	_board = _label("", 22, Control.PRESET_TOP_WIDE, 282.0, 44.0)
	_board.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.8))

	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.offset_left = -160.0
	_box.offset_right = 160.0
	_box.offset_top = BOX_TOP
	_box.offset_bottom = BOX_BOTTOM
	_box.add_theme_constant_override("separation", 14)
	add_child(_box)

	_again = _button("PLAY AGAIN")
	_again.pressed.connect(_choose.bind(GameState.play_again))
	_box.add_child(_again)
	var menu := _button("RETURN TO MENU")
	menu.pressed.connect(_choose.bind(GameState.go_to_menu))
	_box.add_child(menu)

	var nav := MenuNav.new()
	nav.name = "MenuNav"
	add_child(nav)
	nav.setup([_again, menu], _choose.bind(GameState.go_to_menu))


## Both choices change scene, so both go through here (2026-07-29): ONE choice
## per results screen no matter how many buttons get mashed, and the change
## itself happens on the next idle rather than inside whatever dispatch emitted
## the press — a menu that frees its own tree mid-event was erroring on every pad
## select. menu_nav.gd defers the pad path for the same reason; this covers mouse
## and keyboard too.
func _choose(action: Callable) -> void:
	if _chosen:
		return
	_chosen = true
	action.call_deferred()


func _label(text: String, px: int, preset: int, top: float, height: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(preset)
	l.offset_top = top
	l.offset_bottom = top + height
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 50)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_focus_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", ACCENT)
	# the default flat button vanished into the frozen arena behind it (caught in
	# a render) — give it a real plate so it reads as a thing you press
	b.add_theme_stylebox_override("normal", _plate(Color(0.06, 0.07, 0.11, 0.92), 0.22))
	b.add_theme_stylebox_override("hover", _plate(Color(0.10, 0.14, 0.20, 0.96), 0.75))
	b.add_theme_stylebox_override("pressed", _plate(Color(0.04, 0.05, 0.08, 0.98), 0.9))
	b.add_theme_stylebox_override("focus", _plate(Color(0.10, 0.14, 0.20, 0.0), 0.9))
	return b


func _plate(bg: Color, edge_a: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(2)
	s.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, edge_a)
	s.set_corner_radius_all(3)
	s.content_margin_top = 10.0
	s.content_margin_bottom = 10.0
	return s


func _on_match_ended(winner: String, reason: String) -> void:
	var verdict := winner
	_tint = INK
	match winner:
		"DRAW": verdict = "IT'S A DRAW"
		"NOBODY": verdict = "NOBODY SCORED"
		"YOU":
			verdict = "YOU WIN"
			_tint = WIN
		_:
			verdict = "%s WINS" % winner
			_tint = LOSE
	_headline.text = reason
	_verdict.text = verdict
	_verdict.add_theme_color_override("font_color", _tint)
	_board.text = "     ".join(GameState.scoreboard_lines())
	_hide_combat_hud()
	visible = true
	_shown_ms = Time.get_ticks_msec()
	_anim = 0.0
	_animate()            # frame one must already be the START of the animation,
	queue_redraw()        # not one frame of the finished screen
	Sfx.play_flat("match_end")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # you have buttons to press now
	get_tree().paused = true                     # freeze the arena on the result
	_again.grab_focus()   # gamepad users get focus for free; mouse users ignore it


## REAL time, not delta. The tree is paused (delta still flows to a
## PROCESS_MODE_ALWAYS node) but `Engine.time_scale` does not stop for the pause,
## and a hit-stop from a kill scored in the final second can still be in flight
## when the match ends — counting this in delta would play the whole ending in
## slow motion exactly when the ending is most dramatic.
func _process(_delta: float) -> void:
	if _anim < 0.0:
		return
	_anim = float(Time.get_ticks_msec() - _shown_ms) / 1000.0
	_animate()
	queue_redraw()
	if _anim >= Tuning.match_end_anim_s:
		_anim = -1.0      # settled: stop ticking, the screen is now static


## Ease with an overshoot tail — arrives past its mark and settles back (§4.4).
func _pop(u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	var k := 1.0 - u
	return 1.0 + 1.7 * k * k * k - 2.4 * k * k


## Fraction of a beat that has elapsed, given its start point (as a fraction of
## the whole animation) and its length.
func _beat(start: float, length: float) -> float:
	var span: float = maxf(Tuning.match_end_anim_s, 0.001)
	return clampf((_anim - start * span) / (length * span), 0.0, 1.0)


func _animate() -> void:
	# HEADLINE ("TIME UP") drops in from above and fades up
	var h := _beat(B_HEADLINE, 0.22)
	_headline.modulate.a = h
	var hd: float = -HEAD_DROP * (1.0 - _pop(h))
	_headline.offset_top = HEAD_TOP + hd
	_headline.offset_bottom = HEAD_TOP + HEAD_H + hd

	# THE VERDICT is the moment: punch in oversized, white-hot, cooling to its
	# colour as it settles. Same grammar as the KILL callout, at screen scale.
	var v := _beat(B_VERDICT, 0.30)
	_verdict.pivot_offset = Vector2(_verdict.size.x * 0.5, _verdict.size.y * 0.5)
	if v <= 0.0:
		_verdict.modulate.a = 0.0
	else:
		var punch: float = exp(-v * 5.0)
		_verdict.scale = Vector2.ONE * (1.0 + 0.85 * punch)
		_verdict.modulate.a = minf(v * 3.0, 1.0)
		_verdict.add_theme_color_override("font_color",
				_tint.lerp(Color(1, 1, 1), punch * 0.85))

	# the board and the buttons follow, staggered — the eye is walked down the
	# screen and arrives at the choice last, which is the thing it has to make
	_board.modulate.a = _beat(B_BOARD, 0.26)
	var b := _beat(B_BUTTONS, 0.30)
	_box.modulate.a = b
	var bd: float = BOX_RISE * (1.0 - _pop(b))
	_box.offset_top = BOX_TOP + bd
	_box.offset_bottom = BOX_BOTTOM + bd


## The fight HUD has no job on a results screen, and it was visibly colliding
## with the verdict (the clock and the health bar sat right under "TIME UP" —
## caught in a render). Everything it was telling you is either over or
## reprinted below. Siblings only, and only by name, so an absent one is fine.
func _hide_combat_hud() -> void:
	var ui := get_parent()
	for n in ["AimHUD", "CombatHUD", "TargetHUD", "Leaderboard", "SniperScope",
			"KillFeed", "MatchIntro"]:
		var c := ui.get_node_or_null(NodePath(n)) as CanvasItem
		if c != null:
			c.visible = false


func _draw() -> void:
	if not visible:
		return
	var vp := get_viewport_rect().size
	# the wash FADES up rather than slamming on: the last frame of the fight is
	# part of the result, and cutting straight to 86% dim throws it away
	var wash: float = 1.0 if _anim < 0.0 else _beat(0.0, 0.30)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.02, 0.05, 0.86 * wash))
	# the two rules SWEEP OUT from the centre under the verdict — the horizontal
	# motion is what makes the block feel assembled rather than pasted
	var sweep: float = 1.0 if _anim < 0.0 else _pop(_beat(B_VERDICT, 0.34))
	for r in [[160.0, 3.0, Color(_tint.r, _tint.g, _tint.b, 0.55)],
			[270.0, 1.0, Color(1, 1, 1, 0.12)]]:
		var w: float = vp.x * sweep
		draw_rect(Rect2((vp.x - w) * 0.5, r[0], w, r[1]), r[2])
