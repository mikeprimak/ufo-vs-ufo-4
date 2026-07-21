extends CanvasLayer
## Debug overlay autoload: FPS readout, toggled with F3 (debug_toggle).
## Built in code — no scene file needed for a dev-only label.

var _label: Label


func _ready() -> void:
	layer = 100
	visible = false
	_label = Label.new()
	_label.position = Vector2(8, 8)
	_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	add_child(_label)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("debug_toggle"):
		visible = not visible
	if visible:
		_label.text = "FPS %d" % Engine.get_frames_per_second()
