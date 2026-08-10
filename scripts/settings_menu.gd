extends Control
## THE SETTINGS SCREEN (ROADMAP 7.3). Reached from the main menu; ESC / BACK
## returns there. Built in code with primitives and the same night sky as the
## menu and the arena select, so the shell stays one product (PERFORMANCE.md —
## no textures, no theme resource, nothing to import).
##
## ⚑ EVERY OPTION IS A LIST, NOT A SLIDER, AND THAT IS THE WHOLE INPUT DESIGN.
## A slider needs an analog cursor; this game is played on a pad as often as a
## mouse, and "simplicity is the product". So every row holds an array of legal
## values and an index into it: LEFT/RIGHT steps, and PRESS (A, any non-D-pad pad
## button, Enter, click) cycles forward and wraps. One model covers a volume, a
## multiplier, a resolution ladder and an on/off — there is no second code path
## for the booleans, and nothing can ever land on a value that isn't offered.
##
## The five settings are the ones the project already had dials for, which is
## deliberate — this screen exposes existing knobs, it does not invent tuning:
##   · VOLUME → the master BUS (never the by-ear mix values — see Tuning)
##   · AIM SENSITIVITY → Tuning.aim_sensitivity, whose own comment has said
##     "player-facing multiplier (settings)" since Phase 1
##   · SCREEN SHAKE → Tuning.shake_enabled, JUICE §7.5's accessibility off switch
##     ("also the 'makes me queasy' setting")
##   · RENDER SCALE → Tuning.render_scale, the potato dial, same ladder F5 cycles
##   · FULLSCREEN → the window mode
## Changes apply LIVE and save immediately (SaveData.set_setting) — there is no
## APPLY button to forget to press and no way to lose a change by quitting.

const MenuNav := preload("res://scripts/menu_nav.gd")

## id → the values offered, in the order LEFT/RIGHT walks them. Defaults are NOT
## here: they live in Tuning and arrive via SaveData, so this array only decides
## what is CHOOSABLE. Every list must contain the shipping default or the screen
## would silently move a player off it on first open (see _index_of).
const ROWS := [
	{
		id = "master_volume",
		label = "VOLUME",
		values = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0],
	},
	{
		id = "aim_sensitivity",
		label = "AIM SENSITIVITY",
		values = [0.4, 0.6, 0.8, 1.0, 1.2, 1.4, 1.6, 1.8, 2.0],
	},
	{
		# ⚑ every boolean row is ordered OFF then ON, without exception. Direction
		# keys CLAMP (see _step), so the order IS the meaning: LEFT always moves
		# toward less, RIGHT toward more, on a volume and a toggle alike. Listing
		# this one ON-first made LEFT a dead key on the row's default state.
		id = "screen_shake",
		label = "SCREEN SHAKE",
		values = [false, true],
	},
	{
		# the F5 ladder exactly (debug_overlay.SCALES) — the shipping value has to
		# be IN the list, and A/B-ing with F5 then means the same five stops
		id = "render_scale",
		label = "RENDER SCALE",
		values = [1.0, 0.85, 0.7, 0.6, 0.5],
	},
	{
		id = "fullscreen",
		label = "FULLSCREEN",
		values = [false, true],
	},
]

const STARS := 90
const SKY_TOP := Color(0.035, 0.030, 0.075)
const SKY_LOW := Color(0.10, 0.065, 0.14)
const INK := Color(0.86, 0.92, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0)

## Stick X, read as a two-state axis — same shape as MenuNav's stick Y, and for
## the same reason: the default UI bindings lean on the D-pad and a pad player
## reaches for the stick first.
const STICK_ON := 0.6
const STICK_OFF := 0.35

var _stars: Array[Vector3] = []
var _rows: Array[Button] = []      # value rows only, index-aligned with ROWS
var _values: Array[Label] = []     # the "‹ 80% ›" readout on each row
var _armed := true
var _leaving := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51_1947        # the shell's one fixed sky
	for i in STARS:
		_stars.append(Vector3(rng.randf(), rng.randf() * 0.7, rng.randf_range(0.7, 1.9)))
	_build()


func _build() -> void:
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 70.0
	title.offset_bottom = 150.0
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -300.0
	box.offset_right = 300.0
	box.offset_top = -180.0
	box.offset_bottom = 210.0
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	var buttons: Array[Button] = []
	for i in ROWS.size():
		var b := _row_button(ROWS[i].label)
		b.pressed.connect(_step.bind(i, 1, true))
		box.add_child(b)
		buttons.append(b)
		_rows.append(b)
	# a spacer so the two ACTIONS don't read as a sixth and seventh setting
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)

	var reset := _row_button("RESET TO DEFAULTS")
	reset.pressed.connect(_reset)
	box.add_child(reset)
	buttons.append(reset)

	var back := _row_button("BACK")
	back.pressed.connect(_back)
	box.add_child(back)
	buttons.append(back)

	buttons[0].grab_focus()
	_refresh()

	var hint := Label.new()
	hint.text = "◄ ► CHANGE  ·  ENTER / A CYCLES  ·  ESC / B BACK"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.5))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -54.0
	hint.offset_bottom = -24.0
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

	var nav := MenuNav.new()
	nav.name = "MenuNav"
	add_child(nav)
	nav.setup(buttons, _back)


## Name on the left, value on the right. A Button can't hold two alignments, so
## the readout rides as a child Label the button ignores for input — the same
## trick arena_select uses for its one-line arena pitches.
func _row_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(600, 48)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_focus_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", ACCENT)
	b.add_theme_stylebox_override("normal", _plate(Color(0.06, 0.05, 0.11, 0.55), 0.20))
	b.add_theme_stylebox_override("hover", _plate(Color(0.10, 0.13, 0.22, 0.85), 0.85))
	b.add_theme_stylebox_override("focus", _plate(Color(0, 0, 0, 0.0), 1.0))
	b.add_theme_stylebox_override("pressed", _plate(Color(0.04, 0.05, 0.09, 0.95), 1.0))
	var v := Label.new()
	v.add_theme_font_size_override("font_size", 22)
	v.add_theme_color_override("font_color", ACCENT)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	v.offset_left = -320.0
	v.offset_right = -18.0
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	_values.append(v)
	return b


func _plate(bg: Color, edge_a: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(2)
	s.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, edge_a)
	s.set_corner_radius_all(3)
	s.content_margin_top = 10.0
	s.content_margin_bottom = 10.0
	s.content_margin_left = 18.0
	return s


# ------------------------------------------------------------------ input ---
## LEFT/RIGHT is read in _input — BEFORE the focused Button and before the
## viewport's own focus navigation get a shot at it. Godot would otherwise try to
## move focus sideways out of a single-column list and swallow the press doing
## nothing, which reads as a dead key. Same argument MenuNav gives for reading
## pad buttons here: menus must work before anything is configured.
func _input(event: InputEvent) -> void:
	if _leaving:
		return
	var stick := event as InputEventJoypadMotion
	if stick != null:
		if stick.axis != JOY_AXIS_LEFT_X:
			return                       # MenuNav owns Y; leave it alone
		var v := stick.axis_value
		if absf(v) < STICK_OFF:
			_armed = true
		elif _armed and absf(v) >= STICK_ON:
			_armed = false
			_step_focused(1 if v > 0.0 else -1)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right"):
		_step_focused(1)
	elif event.is_action_pressed("ui_left"):
		_step_focused(-1)
	else:
		return
	get_viewport().set_input_as_handled()


func _step_focused(dir: int) -> void:
	var focused := get_viewport().gui_get_focus_owner() as Button
	var i := _rows.find(focused)
	if i >= 0:
		_step(i, dir)


# ----------------------------------------------------------------- values ---

## ⚑ DIRECTION KEYS CLAMP; PRESSING CYCLES. They are two different gestures and
## conflating them was a bug the render harness caught: LEFT at zero volume wrapped
## round to 100%, which on a volume row is a faceful of noise for a keypress that
## meant "quieter". A player holding LEFT is asking for less of something and must
## be allowed to arrive at the end of the list and STOP. Pressing the row is the
## opposite gesture — one button, N states, so it has to wrap or the last state
## would be a dead end.
func _step(row: int, dir: int, wrap := false) -> void:
	if _leaving:
		return
	var values: Array = ROWS[row].values
	var i := _index_of(row) + dir
	if wrap:
		i = (i + values.size()) % values.size()
	else:
		i = clampi(i, 0, values.size() - 1)
	SaveData.set_setting(ROWS[row].id, values[i])
	_refresh()
	# hearing the new level immediately is the only feedback a volume row has;
	# the other rows get it for free from MenuNav's own select tick
	if ROWS[row].id == "master_volume":
		Sfx.play_flat("ui_move")


## Where the CURRENT value sits in the row's list. A value that isn't in the list
## (a hand-edited save, or a default someone changed in Tuning without updating
## the ladder here) resolves to the NEAREST offered one rather than snapping to
## the start — the player's intent survives, and the next press steps from where
## they actually were.
func _index_of(row: int) -> int:
	var values: Array = ROWS[row].values
	var current: Variant = SaveData.get_setting(ROWS[row].id)
	var best := 0
	var best_d := INF
	for i in values.size():
		if typeof(values[i]) == TYPE_BOOL:
			if bool(values[i]) == bool(current):
				return i
			continue
		var d: float = absf(float(values[i]) - float(current))
		if d < best_d:
			best_d = d
			best = i
	return best


func _refresh() -> void:
	for i in ROWS.size():
		_values[i].text = _value_text(ROWS[i].id, SaveData.get_setting(ROWS[i].id))


func _value_text(id: String, value: Variant) -> String:
	match id:
		"master_volume":
			var pct := int(round(float(value) * 100.0))
			return "‹  MUTED  ›" if pct <= 0 else "‹  %d%%  ›" % pct
		"aim_sensitivity":
			return "‹  %.1f×  ›" % float(value)
		"render_scale":
			# the number alone means nothing to a player, so each stop says what it
			# BUYS. 0.60 is named as the default because it is the one this game was
			# tuned and approved at on the target machine (PERFORMANCE_AUDIT item 2).
			var pct2 := int(round(float(value) * 100.0))
			var tag := ""
			if is_equal_approx(float(value), 1.0):
				tag = "  SHARPEST"
			elif is_equal_approx(float(value), float(SaveData.default_of("render_scale"))):
				tag = "  DEFAULT"
			elif float(value) <= 0.5:
				tag = "  FASTEST"
			return "‹  %d%%%s  ›" % [pct2, tag]
		_:
			return "‹  ON  ›" if bool(value) else "‹  OFF  ›"


func _reset() -> void:
	if _leaving:
		return
	SaveData.reset_settings()
	_refresh()


## Deferred like every other menu press in this project: a scene change from
## inside input dispatch tears MenuNav out of the tree while the engine is still
## walking it (2026-07-29). `_leaving` is the one-departure-per-screen guard.
func _back() -> void:
	if _leaving:
		return
	_leaving = true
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
