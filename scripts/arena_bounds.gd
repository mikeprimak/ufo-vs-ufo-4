extends Node
## Invisible arena boundary + relocate (GAME_SPEC §8). PATTERN lifted from the
## donor's boundary_system (LIFT_MAP §7b) — dwell timer so brief excursions are
## forgiven, flashing warning, then a rolling-restart relocate — but the
## GEOMETRY is new: the donor tested a tube around a course spline; an arena is
## just a circle. Stray outside `arena_radius` for `oob_grace` seconds and you
## get put back on the rim you left from, facing however you were facing.
##
## Invisible on purpose: a wall you can see is a wall you fight. The arena
## should feel open, and the boundary should only ever be a nudge (GAME_SPEC:
## the cost is always time, never a game-over).
##
## Player-only for now, like the donor. The rival's wander ring keeps it well
## inside; ground forces don't move far. Revisit at 2.5 with five rivals.

@export var player_path: NodePath
@export var center := Vector3.ZERO

var _oob_time := 0.0          # s the player has been outside the circle
var _relocate_left := 0.0     # s the RELOCATING banner stays up
var _label: Label

@onready var player: CharacterBody3D = get_node(player_path)


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH  # stay centered as the text changes
	_label.position.y = 90
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_label.visible = false
	layer.add_child(_label)


func _physics_process(delta: float) -> void:
	if Tuning.dev_no_bounds:  # DEV: turn-back zones off — fly anywhere, no relocate
		_label.visible = false
		return

	if _relocate_left > 0.0:  # rolling re-start: banner up while speed ramps
		_relocate_left -= delta
		if _relocate_left <= 0.0:
			_label.visible = false
		return

	if player.is_wrecked():  # exploding — boundary checks paused, no double banner
		_oob_time = 0.0
		_label.visible = false
		return

	if _distance_out() > 0.0:
		_oob_time += delta
		_label.text = "TURN BACK"
		_label.visible = fmod(_oob_time, 0.2) < 0.12  # flash
		if _oob_time >= Tuning.oob_grace:
			relocate()
	else:
		_oob_time = 0.0
		_label.visible = false


## How far outside the circle we are, in units (0 = in bounds). Flat XZ test —
## height is terrain-followed, so there's no ceiling to police.
func _distance_out() -> float:
	var flat := player.global_position - center
	flat.y = 0.0
	return maxf(flat.length() - Tuning.arena_radius, 0.0)


## Put the player back on the rim they left from — the shortest way in, so the
## relocate never disorients (you reappear looking at the same thing, just
## inside). relocate_to() supplies the rolling start; facing is untouched
## because facing IS aim in this game.
func relocate() -> void:
	var flat := player.global_position - center
	flat.y = 0.0
	var dir := flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var rim := center + dir * (Tuning.arena_radius - Tuning.relocate_inset)
	player.relocate_to(Vector3(rim.x, player.global_position.y, rim.z))

	_oob_time = 0.0
	_relocate_left = Tuning.relocate_time_cost
	_label.text = "RELOCATING"
	_label.visible = true
