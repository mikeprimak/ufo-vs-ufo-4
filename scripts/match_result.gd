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

const MenuNav := preload("res://scripts/menu_nav.gd")

const INK := Color(0.90, 0.95, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0)
const WIN := Color(0.45, 1.0, 0.62)
const LOSE := Color(1.0, 0.42, 0.38)

var _verdict: Label
var _headline: Label
var _board: Label
var _again: Button
var _tint := Color(INK)
var _chosen := false      # one PLAY AGAIN / RETURN TO MENU per results screen


func _ready() -> void:
	visible = false
	# render + tick while the arena is frozen, so the screen survives the pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	GameState.match_ended.connect(_on_match_ended)


func _build() -> void:
	_headline = _label("MATCH OVER", 30, Control.PRESET_TOP_WIDE, 118.0, 60.0)
	_headline.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.65))
	_verdict = _label("", 62, Control.PRESET_TOP_WIDE, 168.0, 96.0)
	_board = _label("", 22, Control.PRESET_TOP_WIDE, 282.0, 44.0)
	_board.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.8))

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -160.0
	box.offset_right = 160.0
	box.offset_top = 60.0
	box.offset_bottom = 200.0
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	_again = _button("PLAY AGAIN")
	_again.pressed.connect(_choose.bind(GameState.play_again))
	box.add_child(_again)
	var menu := _button("RETURN TO MENU")
	menu.pressed.connect(_choose.bind(GameState.go_to_menu))
	box.add_child(menu)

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
	queue_redraw()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # you have buttons to press now
	get_tree().paused = true                     # freeze the arena on the result
	_again.grab_focus()   # gamepad users get focus for free; mouse users ignore it


## The fight HUD has no job on a results screen, and it was visibly colliding
## with the verdict (the clock and the health bar sat right under "TIME UP" —
## caught in a render). Everything it was telling you is either over or
## reprinted below. Siblings only, and only by name, so an absent one is fine.
func _hide_combat_hud() -> void:
	var ui := get_parent()
	for n in ["AimHUD", "CombatHUD", "TargetHUD", "Leaderboard", "SniperScope", "KillFeed"]:
		var c := ui.get_node_or_null(NodePath(n)) as CanvasItem
		if c != null:
			c.visible = false


func _draw() -> void:
	if not visible:
		return
	var vp := get_viewport_rect().size
	# dim the frozen arena so the text reads, but leave it visible underneath —
	# the last frame of the fight is part of the result
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.02, 0.05, 0.86))
	draw_rect(Rect2(0.0, 160.0, vp.x, 3.0), Color(_tint.r, _tint.g, _tint.b, 0.55))
	draw_rect(Rect2(0.0, 270.0, vp.x, 1.0), Color(1, 1, 1, 0.12))
