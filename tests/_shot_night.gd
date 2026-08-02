extends Node
## Windowed screenshot harness for the two NIGHT-palette arenas (Sector 51 +
## the Crucible) — the pair _shot_arenas doesn't cover. Run WINDOWED; saves
## PNGs to the dir in the first user arg. Loads the ARENA scenes alone (no
## player, no rivals), so frames are as repeatable as the arenas themselves —
## the one known noise source is the unseeded per-spawn model variety on
## abductables (same caveat as the 2026-07-31 merge A/B).

var _sets := {
	"res://scenes/arena/sector51.tscn": [
		{"name": "s51_overhead", "pos": Vector3(0.0, 230.0, 80.0), "look": Vector3(0.0, 0.0, 0.0)},
		{"name": "s51_crater", "pos": Vector3(60.0, 26.0, 60.0), "look": Vector3(0.0, -6.0, 0.0)},
		{"name": "s51_mesa_maze", "pos": Vector3(0.0, 18.0, -60.0), "look": Vector3(-30.0, 14.0, -150.0)},
		{"name": "s51_test_range", "pos": Vector3(80.0, 14.0, 0.0), "look": Vector3(185.0, 20.0, 0.0)},
		{"name": "s51_facility", "pos": Vector3(-70.0, 14.0, 0.0), "look": Vector3(-140.0, 8.0, -20.0)},
		{"name": "s51_dry_wash", "pos": Vector3(0.0, 16.0, 90.0), "look": Vector3(-10.0, 4.0, 160.0)},
		{"name": "s51_mountains", "pos": Vector3(0.0, 30.0, 120.0), "look": Vector3(120.0, 60.0, 300.0)},
	],
	"res://scenes/arena/crucible.tscn": [
		{"name": "cru_overhead", "pos": Vector3(0.0, 230.0, 80.0), "look": Vector3(0.0, 0.0, 0.0)},
		{"name": "cru_pit", "pos": Vector3(52.0, 22.0, 52.0), "look": Vector3(0.0, 0.0, 0.0)},
		{"name": "cru_lattice", "pos": Vector3(0.0, 18.0, -70.0), "look": Vector3(20.0, 12.0, -170.0)},
		{"name": "cru_gallery", "pos": Vector3(70.0, 16.0, 0.0), "look": Vector3(198.0, 24.0, 0.0)},
		{"name": "cru_spiral", "pos": Vector3(0.0, 18.0, 80.0), "look": Vector3(30.0, 6.0, 170.0)},
		{"name": "cru_works", "pos": Vector3(-70.0, 16.0, 20.0), "look": Vector3(-150.0, 10.0, 0.0)},
		{"name": "cru_wall", "pos": Vector3(120.0, 20.0, 120.0), "look": Vector3(170.0, 24.0, 170.0)},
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
