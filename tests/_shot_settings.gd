extends Node
## Windowed render harness for the SETTINGS screen (7.3, 2026-08-10). Loads the
## real scene, shoots it at rest, then walks the input paths a player has —
## focus moved down a row, a value stepped LEFT, and a value stepped RIGHT — and
## shoots each, so the readouts can be READ rather than asserted about. Headless
## never calls _draw; this is the only way these pixels get judged.
##
## Throwaway-adjacent but kept: every other UI in this project has one, and the
## next person to touch a row layout will want it.
##
## `Godot_console --path . tests/_shot_settings.tscn -- <outdir>`

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	# the harness must not eat the dev's own settings
	var saved: Dictionary = SaveData.settings.duplicate()

	var scene: Node = (load("res://scenes/ui/settings.tscn") as PackedScene).instantiate()
	add_child(scene)
	await _frames(30)
	await _shot(dir, "settings_rest")

	# down two rows to SCREEN SHAKE, and turn it off — a boolean row's OFF state
	_action("ui_down")
	_action("ui_down")
	await _frames(6)
	_action("ui_left")
	await _frames(10)
	await _shot(dir, "settings_shake_off")

	# top row, volume all the way down: the MUTED string is its own case
	_action("ui_up")
	_action("ui_up")
	await _frames(6)
	for i in 12:
		_action("ui_left")
		await _frames(2)
	await _shot(dir, "settings_muted")

	# ...and up to a loud, wide value plus the RENDER SCALE tags
	for i in 8:
		_action("ui_right")
		await _frames(2)
	_action("ui_down")
	_action("ui_down")
	_action("ui_down")
	await _frames(6)
	_action("ui_left")            # off DEFAULT, onto a plain stop
	await _frames(10)
	await _shot(dir, "settings_scale")

	SaveData.settings = saved
	SaveData.apply()
	SaveData.save_data()
	print("[_shot_settings] wrote 4 PNGs to %s" % dir)
	get_tree().quit()


func _action(name: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = name
		e.pressed = down
		Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
