extends Node
## THROWAWAY: windowed screenshot harness for the 6.2 Kansas mesh swap.
## Run WINDOWED. Saves PNGs to the dir in the first user arg.

var _shots := [
	{"name": "farmstead", "pos": Vector3(48.0, 26.0, -96.0), "look": Vector3(14.0, 10.0, -127.0)},
	{"name": "farmstead_close", "pos": Vector3(26.0, 12.0, -112.0), "look": Vector3(14.0, 8.0, -127.0)},
	{"name": "center_loot", "pos": Vector3(0.0, 16.0, 55.0), "look": Vector3(0.0, 2.0, 0.0)},
	{"name": "loot_ground", "pos": Vector3(14.0, 4.0, 14.0), "look": Vector3(0.0, 1.5, 0.0)},
	{"name": "elevators", "pos": Vector3(100.0, 30.0, 0.0), "look": Vector3(150.0, 18.0, -62.0)},
	{"name": "windmill", "pos": Vector3(20.0, 14.0, 20.0), "look": Vector3(0.0, 13.0, 0.0)},
	{"name": "overhead", "pos": Vector3(0.0, 190.0, 60.0), "look": Vector3(0.0, 0.0, 0.0)},
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var scene: Node = (load("res://tests/kansas_test.tscn") as PackedScene).instantiate()
	add_child(scene)
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	for i in 40:
		await get_tree().process_frame
	cam.make_current()
	for s in _shots:
		cam.global_position = s["pos"]
		cam.look_at(s["look"])
		cam.make_current()
		for i in 6:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("kansas_%s.png" % s["name"]))
		print("shot %s" % s["name"])
	get_tree().quit()
