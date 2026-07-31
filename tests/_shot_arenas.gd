extends Node
## Windowed screenshot harness for the two REAL-palette arenas (Green River +
## Groom Lake). Run WINDOWED. Saves PNGs to the dir in the first user arg.
## Kept, like _shot_kansas — the pixels keep earning their keep.

var _sets := {
	"res://tests/farmland_test.tscn": [
		{"name": "gr_overhead", "pos": Vector3(0.0, 210.0, 70.0), "look": Vector3(0.0, 0.0, 0.0)},
		{"name": "gr_hilltop_farm", "pos": Vector3(20.0, 40.0, -30.0), "look": Vector3(70.0, 18.0, -80.0)},
		{"name": "gr_river_lane", "pos": Vector3(30.0, 4.0, 150.0), "look": Vector3(48.0, 2.0, 90.0)},
		{"name": "gr_bridge", "pos": Vector3(6.0, 8.0, 118.0), "look": Vector3(58.0, 6.0, 90.0)},
		{"name": "gr_orchard", "pos": Vector3(100.0, 16.0, -80.0), "look": Vector3(150.0, 6.0, -120.0)},
		{"name": "gr_mountains", "pos": Vector3(-60.0, 20.0, 0.0), "look": Vector3(-220.0, 40.0, 0.0)},
		{"name": "gr_farm_ground", "pos": Vector3(-52.0, 8.0, -30.0), "look": Vector3(-72.0, 6.0, -40.0)},
	],
	"res://tests/nevada_test.tscn": [
		{"name": "gl_overhead", "pos": Vector3(0.0, 210.0, 70.0), "look": Vector3(0.0, 0.0, 0.0)},
		{"name": "gl_base_gate", "pos": Vector3(0.0, 10.0, 96.0), "look": Vector3(0.0, 4.0, 0.0)},
		{"name": "gl_base_inside", "pos": Vector3(30.0, 9.0, 10.0), "look": Vector3(-42.0, 8.0, 0.0)},
		{"name": "gl_canyon", "pos": Vector3(-118.0, 6.0, 60.0), "look": Vector3(-122.0, 0.0, -10.0)},
		{"name": "gl_runway", "pos": Vector3(20.0, 12.0, 40.0), "look": Vector3(140.0, 2.0, 20.0)},
		{"name": "gl_boneyard", "pos": Vector3(-10.0, 14.0, 80.0), "look": Vector3(0.0, 6.0, 130.0)},
	],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	for scene_path in _sets:
		var scene: Node = (load(scene_path) as PackedScene).instantiate()
		add_child(scene)
		var cam := Camera3D.new()
		cam.fov = 60.0
		add_child(cam)
		for i in 40:
			await get_tree().process_frame
		cam.make_current()
		for s in _sets[scene_path]:
			cam.global_position = s["pos"]
			cam.look_at(s["look"])
			cam.make_current()
			for i in 6:
				await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			img.save_png(dir.path_join("%s.png" % s["name"]))
			print("shot %s" % s["name"])
		scene.free()
		cam.free()
		GameState.reset()
	get_tree().quit()
