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
##   · ⚑ EVERY BUTTON SELECTS (2026-07-29 user report: "the face buttons work
##     now, but not all of them — map every single face button so I can choose
##     START GAME with any button"). The 2026-07-28 version listed five SDL
##     indices (A/B/X/Y/START) and that is exactly the assumption that keeps
##     failing: a pad Godot has no mapping for reports raw hardware indices, so
##     "the face buttons" can land anywhere in 0-15 and a hard-coded list will
##     always miss some of them. So the list is gone. ANY joypad button presses
##     the selection, with ONE exception — the four D-pad directions, which have
##     to keep navigating or there would be nothing left to select WITH.
##     That deliberately costs the results screen its B-to-go-back shortcut:
##     "all of them select" and "B cancels" are the same button, and the user
##     asked for the first. ESC still backs out.
##
## Deliberately raw InputEvent reads rather than more Input Map actions: menus
## are the one place the pad must work before anything is configured, and this
## keeps project.godot's action list about the GAME.

const STICK_ON := 0.6        # push past this to move
const STICK_OFF := 0.35      # ...and fall back under this before it'll move again
const AXIS_Y := JOY_AXIS_LEFT_Y
## The ONLY buttons that do NOT select — they navigate instead. Everything else
## on the pad, mapped or not, presses the selection (see the header).
const NAV_BUTTONS := [
	JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
]

var _buttons: Array[Button] = []
var _armed := true           # stick has returned to centre since the last move
var _cancel: Callable = Callable()
var _was_showing := false    # see _process: the menu's OWN opening focus must be silent
var _shown_frame := -10


## `buttons` in screen order (top to bottom). `on_cancel`, if given, is what B /
## ui_cancel does — omitted means B does nothing.
func setup(buttons: Array[Button], on_cancel: Callable = Callable()) -> void:
	_buttons = buttons
	_cancel = on_cancel
	for b in _buttons:
		b.focus_mode = Control.FOCUS_ALL
		# mouse and pad must never disagree about what "the selected one" is
		b.mouse_entered.connect(b.grab_focus)
		# ⚑ MENU SOUND LIVES HERE, ONCE (2026-08-01 — JUICE §3's minimum list names
		# "UI: menu clicks, selection" and all three screens were silent). Hanging
		# it off focus_entered rather than off each menu's own navigation covers
		# mouse hover, keyboard arrows, the D-pad and the stick with one line —
		# every one of those paths ends in a focus change, which is the actual
		# event "the cursor moved" describes. Same argument as the damage_dealt
		# hook: subscribe to the chokepoint, not to each caller.
		b.focus_entered.connect(_on_focus)
		b.pressed.connect(_on_press)


func _ready() -> void:
	# menus run over a frozen arena (the results screen pauses the tree)
	process_mode = Node.PROCESS_MODE_ALWAYS


## A MENU OPENING IS NOT A CURSOR MOVE. Every screen here focuses its first
## button the moment it appears — main_menu and arena_select at build time, the
## results screen when the match ends — and that opening grab is a focus_entered
## like any other. Without this the shell would tick at the player before they
## had touched anything, and on the results screen it would tick straight over
## the match-end sting. So the rising edge of "the menu is showing" is recorded
## and focus changes on that frame are silent. Polling costs one bool compare.
func _process(_delta: float) -> void:
	var showing := _menu_showing()
	if showing != _was_showing:
		_was_showing = showing
		if showing:
			_shown_frame = Engine.get_process_frames()


func _on_focus() -> void:
	if Engine.get_process_frames() - _shown_frame > 1:
		Sfx.play_flat("ui_move")


func _on_press() -> void:
	Sfx.play_flat("ui_select")


## Pad buttons are read in _input, which runs BEFORE the focused Control gets
## its shot at the event. That is deliberate: it is the only place a button the
## engine has no binding for (any face button on a pad whose indices don't match
## the stock SDL mapping) can be seen at all. Taking the event here and marking
## it handled also means the stock A → ui_accept path never additionally fires,
## so one press is always exactly one press.
func _input(event: InputEvent) -> void:
	if _buttons.is_empty() or not _menu_showing():
		return
	var pad := event as InputEventJoypadButton
	if pad == null or not pad.pressed or pad.is_echo():
		return
	if NAV_BUTTONS.has(pad.button_index):
		return  # the D-pad steers the list; everything else presses it
	if get_viewport().is_input_handled():
		return  # the focused Button already took it (stock A / ui_accept)
	# CONSUME FIRST, ACT SECOND (2026-07-29). _press() is deferred (see below), so
	# by the time the scene starts changing we are long out of input dispatch —
	# but the ordering here is what guarantees the event is marked handled even
	# then, because the old order called set_input_as_handled() AFTER the press
	# and the press had already taken the menu out of the tree.
	get_viewport().set_input_as_handled()
	var f := _focused()
	if f == null:
		_move(0)   # nothing selected: the first press selects rather than firing
	else:
		_press(f)


func _unhandled_input(event: InputEvent) -> void:
	if _buttons.is_empty() or not _menu_showing():
		return
	# NOTE the D-pad still comes through here as ui_up / ui_down — _input lets the
	# NAV_BUTTONS past untouched and marks everything else handled, so a select
	# press can never reach this far.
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
		_cancel.call_deferred()   # it changes scene — same reason as _press()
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


## ⚑ DEFERRED, and that is load-bearing (2026-07-29). Every button on both of
## this project's menus changes the scene, and doing that from inside input
## dispatch tears the menu — including this node — out of the tree WHILE the
## engine is still walking it. It showed up as a hard error on every single pad
## select ("Cannot call method 'set_input_as_handled' on a null value": by the
## line after the press, get_viewport() was already null), and an aborted _input
## is the good outcome of that situation rather than the bad one.
## Emitting on the next idle costs one frame nobody can perceive and means the
## scene change starts from a settled tree.
func _press(b: Button) -> void:
	if b != null and not b.disabled:
		b.pressed.emit.call_deferred()
