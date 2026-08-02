extends Node
## Windowed close-up harness for the SAUCER ITSELF (2026-07-31 look pass:
## metal-tinted hull, opaque tinted-glass dome, underside landing lights, rim
## strip, no outlines). Run WINDOWED — saves PNGs to the dir in the first user
## arg. The arena underneath is whichever test scene is loaded, so the craft is
## judged against a real world's lighting rather than against a void.

const SHOTS := [
	{"name": "saucer_three_quarter", "off": Vector3(4.0, 2.2, 5.5)},
	{"name": "saucer_side", "off": Vector3(7.0, 0.6, 0.0)},
	{"name": "saucer_below", "off": Vector3(3.0, -3.2, 4.0)},
	{"name": "saucer_above", "off": Vector3(2.5, 5.0, 4.0)},
	{"name": "saucer_far", "off": Vector3(14.0, 5.0, 18.0)},
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var scene_path: String = args[1] if args.size() > 1 else "res://tests/farmland_test.tscn"
	var scene: Node = (load(scene_path) as PackedScene).instantiate()
	add_child(scene)
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	# long enough for the START CARD to finish and clear. It used to be 60 frames,
	# which was fine while the card lived at the bottom of the screen; since
	# 2026-08-01 it is CENTRED (match_intro.gd) and sat straight across the craft
	# this harness exists to look at.
	for i in 340:
		await get_tree().process_frame
	var saucers := get_tree().get_nodes_in_group("player")
	if saucers.is_empty():
		print("no player saucer in %s" % scene_path)
		get_tree().quit()
		return
	var hull := saucers[0] as Node3D
	cam.make_current()
	for s in SHOTS:
		cam.global_position = hull.global_position + s["off"]
		cam.look_at(hull.global_position)
		cam.make_current()
		for i in 6:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("%s.png" % s["name"]))
		print("shot %s" % s["name"])
	get_tree().quit()
