extends Control
## THE ARENA SELECT SCREEN (2026-07-31 user ask: "once I tap start game, a
## select arena screen comes up and I can choose any of the arenas").
##
## Sits between the menu and the match: START GAME lands here, one press picks
## an arena, ESC / BACK returns to the menu. Built in code with primitives like
## every other UI in the project — same night-sky backdrop as the main menu so
## the shell reads as one product.
##
## The LOADING beat lives HERE now (moved from main_menu, 2026-07-29 reasoning
## unchanged): building an arena blocks the main thread for a beat, and the last
## thing on screen must say "loading", not "ignored you". The label gets two
## rendered frames before the load starts; `_chosen` means one departure per
## screen no matter how many buttons get mashed; every press is deferred out of
## input dispatch (menu rule — a scene change mid-event tears MenuNav out of the
## tree while the engine is walking it).

const MenuNav := preload("res://scripts/menu_nav.gd")

## The roster. Adding an arena = one line here (plus its match scene).
const ARENAS := [
	{
		name = "SECTOR 51",
		scene = "res://tests/arena_test.tscn",
		desc = "night desert · mesa maze · toon moonlight",
	},
	{
		name = "KANSAS",
		scene = "res://tests/kansas_test.tscn",
		desc = "blue-world farmland · center-and-ring",
	},
	{
		name = "GREEN RIVER",
		scene = "res://tests/farmland_test.tscn",
		desc = "daytime farm valley · river, hills, mountains",
	},
	{
		name = "GROOM LAKE",
		scene = "res://tests/nevada_test.tscn",
		desc = "Nevada night · secret base · canyon",
	},
]

const STARS := 90
const SKY_TOP := Color(0.035, 0.030, 0.075)
const SKY_LOW := Color(0.10, 0.065, 0.14)
const INK := Color(0.86, 0.92, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0)

var _stars: Array[Vector3] = []
var _box: VBoxContainer
var _loading: Label
var _chosen := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51_1947        # same fixed sky as the menu — one shell, one sky
	for i in STARS:
		_stars.append(Vector3(rng.randf(), rng.randf() * 0.7, rng.randf_range(0.7, 1.9)))
	_build()


func _build() -> void:
	var title := Label.new()
	title.text = "CHOOSE  ARENA"
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 70.0
	title.offset_bottom = 150.0
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.offset_left = -280.0
	_box.offset_right = 280.0
	_box.offset_top = -140.0
	_box.offset_bottom = 190.0
	_box.add_theme_constant_override("separation", 14)
	add_child(_box)

	var buttons: Array[Button] = []
	for i in ARENAS.size():
		var b := _button(ARENAS[i].name, ARENAS[i].desc, _best_text(ARENAS[i].scene))
		b.pressed.connect(_choose.bind(i))
		_box.add_child(b)
		buttons.append(b)
	var back := _button("BACK", "", "")
	back.pressed.connect(_back)
	_box.add_child(back)
	buttons.append(back)
	buttons[0].grab_focus()

	_loading = Label.new()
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
	nav.setup(buttons, _back)


## YOUR RECORD IN THIS ARENA (7.4). Blank until you have finished a match here,
## rather than "BEST 0" — a zero you have not earned yet reads as a score you
## managed, and an empty right edge is what "never flown" should look like.
func _best_text(scene_path: String) -> String:
	var best := SaveData.best_for(scene_path)
	# old deathmatch saves have "kills", not "banked" — treat them as never
	# flown: the two records measure different things (H3)
	if best.is_empty() or not best.has("banked"):
		return ""
	# the rank rides along because "8 banked and still came 4th" is a different
	# memory from "8 banked and won", and it costs one more word to say it
	return "BEST  %d  ·  %s" % [int(best.get("banked", 0)),
			_ordinal(int(best.get("rank", 0)))]


func _ordinal(n: int) -> String:
	if n <= 0:
		return "—"
	var suffix := "TH"
	if n % 100 < 11 or n % 100 > 13:
		match n % 10:
			1: suffix = "ST"
			2: suffix = "ND"
			3: suffix = "RD"
	return "%d%s" % [n, suffix]


## Two-line plate: arena name big, its one-line pitch small under it, and your
## record right-aligned. A Button can't carry two font sizes, so the pitch and
## the record both ride as child labels the button ignores for input.
func _button(text: String, desc: String, best := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(560, 52 if desc.is_empty() else 62)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_focus_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", ACCENT)
	b.add_theme_stylebox_override("normal", _plate(Color(0.06, 0.05, 0.11, 0.55), 0.20))
	b.add_theme_stylebox_override("hover", _plate(Color(0.10, 0.13, 0.22, 0.85), 0.85))
	b.add_theme_stylebox_override("focus", _plate(Color(0, 0, 0, 0.0), 1.0))
	b.add_theme_stylebox_override("pressed", _plate(Color(0.04, 0.05, 0.09, 0.95), 1.0))
	if not desc.is_empty():
		var d := Label.new()
		d.text = desc
		d.add_theme_font_size_override("font_size", 13)
		d.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.55))
		d.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		d.offset_left = 18.0
		d.offset_top = -24.0
		d.offset_bottom = -6.0
		d.offset_right = 540.0
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(d)
	if not best.is_empty():
		var r := Label.new()
		r.text = best
		r.add_theme_font_size_override("font_size", 17)
		r.add_theme_color_override("font_color", Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.85))
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		r.offset_left = -260.0
		r.offset_right = -20.0
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(r)
	return b


func _plate(bg: Color, edge_a: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(2)
	s.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, edge_a)
	s.set_corner_radius_all(3)
	s.content_margin_top = 8.0
	s.content_margin_bottom = 20.0
	s.content_margin_left = 18.0
	return s


func _choose(index: int) -> void:
	if _chosen:
		return
	_chosen = true
	_box.visible = false
	_loading.text = "ENTERING  %s…" % ARENAS[index].name
	_loading.visible = true
	# two rendered frames so the label reaches the screen BEFORE the arena build
	# blocks the thread (2026-07-29 — a frozen menu reads as a broken one)
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.selected_arena = ARENAS[index].scene
	GameState.start_game()


func _back() -> void:
	if _chosen:
		return
	_chosen = true
	GameState.go_to_menu.call_deferred()


func _draw() -> void:
	var vp := get_viewport_rect().size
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
