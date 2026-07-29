extends Control
## THE START MENU (2026-07-27 user ask: "open to a start menu with an option
## start game; hitting that loads the game"). This is the project's main scene
## now — the arena is something you choose to enter.
##
## Built in code and drawn with primitives, exactly like every other UI in this
## project: no textures, no theme resource, nothing to import (PERFORMANCE.md,
## and the primitive-stage rule until 6.2 lands real art). The look borrows the
## 6.1 night palette so the menu and the arena read as one game — dark violet
## sky, a low horizon glow, a still starfield, and one saucer silhouette.
##
## Keyboard, mouse and gamepad all work: the buttons are a VBox, so Godot wires
## up/down focus for free, and START has focus from the first frame. The pad is
## backstopped by scripts/menu_nav.gd — left stick as well as D-pad, ANY non-D-pad
## button selects (2026-07-29), and any nav press re-grabs focus if a stray mouse
## click dropped it.
##
## STARTING IS NOT INSTANT AND MUST NOT LOOK BROKEN (2026-07-29): see _start_game.

const MenuNav := preload("res://scripts/menu_nav.gd")

const STARS := 90
const SKY_TOP := Color(0.035, 0.030, 0.075)
const SKY_LOW := Color(0.10, 0.065, 0.14)
const GLOW := Color(0.30, 0.20, 0.38)
const INK := Color(0.86, 0.92, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0)      # the player's azure identity colour
const HULL := Color(0.102, 0.102, 0.141)    # §4.6 saucer value

var _stars: Array[Vector3] = []   # x, y as 0-1 of the viewport, z = radius
var _box: VBoxContainer           # the two buttons — swapped for LOADING on start
var _loading: Label
var _starting := false            # one start per menu, whatever pressed it


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.reset()          # a match may have just been left behind
	get_tree().paused = false  # ...possibly from a frozen results screen
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51_1947        # fixed: the sky should look the same every visit
	for i in STARS:
		_stars.append(Vector3(rng.randf(), rng.randf() * 0.7, rng.randf_range(0.7, 1.9)))
	_build()


func _build() -> void:
	var title := Label.new()
	title.text = "UFO  vs  UFO"
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 96.0
	title.offset_bottom = 200.0
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	var tag := Label.new()
	tag.text = "ARENA  BRAWL"
	tag.add_theme_font_size_override("font_size", 22)
	tag.add_theme_color_override("font_color", ACCENT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tag.offset_top = 196.0
	tag.offset_bottom = 230.0
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)

	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.offset_left = -150.0
	_box.offset_right = 150.0
	_box.offset_top = -30.0
	_box.offset_bottom = 110.0
	_box.add_theme_constant_override("separation", 16)
	add_child(_box)

	var start := _button("START GAME")
	start.pressed.connect(_start_game)
	_box.add_child(start)
	var quit := _button("QUIT")
	quit.pressed.connect(_quit)
	_box.add_child(quit)
	start.grab_focus()

	_loading = Label.new()
	_loading.text = "ENTERING  THE  ARENA…"
	_loading.add_theme_font_size_override("font_size", 26)
	_loading.add_theme_color_override("font_color", ACCENT)
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.set_anchors_preset(Control.PRESET_CENTER)
	_loading.offset_left = -300.0
	_loading.offset_right = 300.0
	_loading.offset_top = -10.0
	_loading.offset_bottom = 30.0
	_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading.visible = false
	add_child(_loading)

	var nav := MenuNav.new()
	nav.name = "MenuNav"
	add_child(nav)
	nav.setup([start, quit])

	var hint := Label.new()
	hint.text = "WASD / STICK move  ·  MOUSE / STICK aim  ·  LMB / RB offensive  ·  E / LB defensive"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.5))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -54.0
	hint.offset_bottom = -24.0
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 52)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_focus_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", ACCENT)
	# a lit plate on the SELECTED entry, not just a colour swap on the word: on a
	# pad the selection is the only cursor there is, so it has to be unmissable
	b.add_theme_stylebox_override("normal", _plate(Color(0.06, 0.05, 0.11, 0.55), 0.20))
	b.add_theme_stylebox_override("hover", _plate(Color(0.10, 0.13, 0.22, 0.85), 0.85))
	# focus draws OVER normal/hover rather than instead of them, so it is border
	# only — a second filled plate would just stack into mud
	b.add_theme_stylebox_override("focus", _plate(Color(0, 0, 0, 0.0), 1.0))
	b.add_theme_stylebox_override("pressed", _plate(Color(0.04, 0.05, 0.09, 0.95), 1.0))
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


## START GAME, with a frame in between (2026-07-29). Building Sector 51 blocks
## the main thread for a third of a second here and longer on the low-spec
## target, and the menu used to change scene in the same breath as the press —
## so the last thing on screen was a menu that had stopped responding, and the
## reasonable thing to do about that is press the button again. The label goes up
## and gets a rendered frame of its own BEFORE the load starts, so the freeze
## reads as "loading" instead of as "nothing happened".
##
## `_starting` is the other half: whatever you pressed it with — mouse, ENTER,
## any pad button — this menu starts exactly one game.
func _start_game() -> void:
	if _starting:
		return
	_starting = true
	_box.visible = false
	_loading.visible = true
	await get_tree().process_frame   # let the label actually reach the screen
	await get_tree().process_frame
	GameState.start_game()


func _quit() -> void:
	get_tree().quit()


func _draw() -> void:
	var vp := get_viewport_rect().size
	# night sky: a cheap two-band gradient plus a warm horizon glow, matching the
	# 6.1 arena so the menu doesn't look like a different product
	draw_rect(Rect2(Vector2.ZERO, vp), SKY_TOP)
	var band := int(vp.y * 0.55)
	for i in 24:
		var t := float(i) / 23.0
		var y := band + (vp.y - band) * t
		var h := (vp.y - band) / 24.0 + 1.0
		draw_rect(Rect2(0.0, y, vp.x, h), SKY_TOP.lerp(SKY_LOW, t))
	for s in _stars:
		draw_circle(Vector2(s.x * vp.x, s.y * vp.y), s.z,
				Color(1, 1, 1, 0.10 + 0.35 * (s.z - 0.7) / 1.2))
	# oversized moon (ART_DIRECTION §4.1's signature shape), with a soft halo
	# stacked out of a few faint discs — one disc read as a hard grey ring
	var moon := Vector2(vp.x * 0.80, vp.y * 0.21)
	for i in 4:
		draw_circle(moon, 58.0 + 9.0 * (4 - i), Color(0.96, 0.93, 0.82, 0.035))
	draw_circle(moon, 57.0, Color(0.97, 0.95, 0.87, 0.88))
	# horizon glow + ground
	var horizon := vp.y * 0.83
	draw_rect(Rect2(0.0, horizon, vp.x, 5.0), Color(GLOW.r, GLOW.g, GLOW.b, 0.34))
	draw_rect(Rect2(0.0, horizon + 5.0, vp.x, vp.y), Color(0.055, 0.040, 0.085))
	_draw_saucer(Vector2(vp.x * 0.5, horizon - 26.0), 0.82)


## One primitive saucer in silhouette, lit by its own identity strip — the same
## read the arena teaches (dark hull, one bright colour that names the pilot).
## Real ellipses (polygons), not a stack of bars: the bar version rendered as an
## undifferentiated blob, which a render caught.
func _draw_saucer(at: Vector2, scale_f: float) -> void:
	var w := 150.0 * scale_f
	var h := 30.0 * scale_f
	# the glow it casts on the ground below
	_ellipse(at + Vector2(0.0, h * 1.5), w * 0.42, h * 0.32,
			Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.07))
	# dome first so the hull's near edge overlaps it
	_ellipse(at + Vector2(0.0, -h * 0.30), w * 0.24, h * 0.78, HULL.lerp(INK, 0.16))
	_ellipse(at, w * 0.5, h * 0.5, HULL)
	_ellipse(at + Vector2(0.0, h * 0.10), w * 0.5, h * 0.42, HULL.lerp(Color.BLACK, 0.35))
	for sx in [-0.82, -0.30, 0.30, 0.82]:
		draw_circle(at + Vector2(sx * w * 0.46, h * 0.10), 3.4 * scale_f, ACCENT)


func _ellipse(at: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * float(i) / 32.0
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
