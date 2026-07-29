extends Node
## GAMEPAD MENU NAVIGATION (2026-07-28 user ask: "make title screen menu and end
## of game menu controllable with gamepad"). One node, added under a menu
## Control and handed that menu's buttons in order.
##
## Godot's default UI actions DO include a pad (A = ui_accept, D-pad = ui_up /
## ui_down), and when the viewport's GUI consumes an event this node never sees
## it — so this is a FALLBACK, not a replacement, and the two can't double-fire.
## What it actually fixes is the ways a pad goes dead on a menu that otherwise
## works:
##   · NOTHING HAS FOCUS — one mouse click on the background clears it and every
##     pad press after that goes nowhere. Any nav input with no focus owner
##     re-grabs the default button instead of being swallowed;
##   · THE LEFT STICK — the default bindings lean on the D-pad, and a pad player
##     reaches for the stick first. Read here directly, with a re-arm threshold
##     so one push moves one item rather than scrolling the list;
##   · MOUSE AND PAD DISAGREEING — hovering a button now focuses it, so A always
##     presses the thing under the cursor;
##   · ⚑ THE FACE BUTTONS (2026-07-28 user report: "the D-pad works but the face
##     buttons don't; they should ALL work to select"). Only A is bound to
##     ui_accept by default, and on a pad whose face buttons don't land on the
##     stock SDL indices even A does nothing. So EVERY face button is read raw
##     here and presses the selection: A, B, X, Y and START. That deliberately
##     costs the results screen its B-to-go-back shortcut — "all of them select"
##     and "B cancels" are the same button, and the user asked for the first.
##
## Deliberately raw InputEvent reads rather than more Input Map actions: menus
## are the one place the pad must work before anything is configured, and this
## keeps project.godot's action list about the GAME.

const STICK_ON := 0.6        # push past this to move
const STICK_OFF := 0.35      # ...and fall back under this before it'll move again
const AXIS_Y := JOY_AXIS_LEFT_Y
## Anything here presses the selection. The four face buttons plus START, so a
## pad that reports its buttons on non-standard indices still lands on one.
const SELECT_BUTTONS := [
	JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START,
]

var _buttons: Array[Button] = []
var _armed := true           # stick has returned to centre since the last move
var _cancel: Callable = Callable()


## `buttons` in screen order (top to bottom). `on_cancel`, if given, is what B /
## ui_cancel does — omitted means B does nothing.
func setup(buttons: Array[Button], on_cancel: Callable = Callable()) -> void:
	_buttons = buttons
	_cancel = on_cancel
	for b in _buttons:
		b.focus_mode = Control.FOCUS_ALL
		# mouse and pad must never disagree about what "the selected one" is
		b.mouse_entered.connect(b.grab_focus)


func _ready() -> void:
	# menus run over a frozen arena (the results screen pauses the tree)
	process_mode = Node.PROCESS_MODE_ALWAYS


## Face buttons are read in _input, which runs BEFORE the focused Control gets
## its shot at the event. That is deliberate: it is the only place a button the
## engine has no binding for (X, Y, or A on a pad whose indices don't match the
## stock mapping) can be seen at all. Taking the event here and marking it
## handled also means the stock A → ui_accept path never additionally fires, so
## one press is always exactly one press.
func _input(event: InputEvent) -> void:
	if _buttons.is_empty() or not _menu_showing():
		return
	var pad := event as InputEventJoypadButton
	if pad == null or not pad.pressed or pad.is_echo():
		return
	if not SELECT_BUTTONS.has(pad.button_index):
		return
	if get_viewport().is_input_handled():
		return  # the focused Button already took it (stock A / ui_accept)
	var f := _focused()
	if f == null:
		_move(0)   # nothing selected: the first press selects rather than firing
	else:
		_press(f)
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _buttons.is_empty() or not _menu_showing():
		return
	# NOTE the D-pad still comes through here as ui_up / ui_down — _input only
	# takes the SELECT_BUTTONS, and anything it takes it also marks handled, so
	# a select press can never reach this far.
	# the stick, read as a two-state axis
	var stick := event as InputEventJoypadMotion
	if stick != null:
		if stick.axis != AXIS_Y:
			return
		var v := stick.axis_value
		if absf(v) < STICK_OFF:
			_armed = true
		elif _armed and absf(v) >= STICK_ON:
			_armed = false
			_move(1 if v > 0.0 else -1)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_down"):
		_move(1)
	elif event.is_action_pressed("ui_up"):
		_move(-1)
	elif event.is_action_pressed("ui_accept"):
		# a focused Button eats ui_accept itself, so reaching here means nothing
		# was selected — the first press selects rather than being swallowed
		var f := _focused()
		if f == null:
			_move(0)
		else:
			_press(f)
	elif event.is_action_pressed("ui_cancel") and _cancel.is_valid():
		_cancel.call()
	else:
		return
	get_viewport().set_input_as_handled()


## A hidden menu must be deaf. The results screen builds itself at _ready and
## then sits invisible for the whole match — without this it would be grabbing
## focus and eating input while you are flying.
func _menu_showing() -> bool:
	var menu := get_parent() as CanvasItem
	return menu == null or menu.is_visible_in_tree()


## Step `step` buttons from the current focus, wrapping. step 0 = just take
## focus, which is what a pad press with nothing selected should do.
func _move(step: int) -> void:
	var here := _buttons.find(_focused())
	if here < 0:
		_buttons[0].grab_focus()
		return
	var n := _buttons.size()
	_buttons[(here + step + n) % n].grab_focus()


func _focused() -> Button:
	return get_viewport().gui_get_focus_owner() as Button


func _press(b: Button) -> void:
	if b != null and not b.disabled:
		b.pressed.emit()
