extends Node
## Windowed FX harness for the 2026-07-31 round-5 look changes that only exist
## for a fraction of a second: the SPIKE hit-flash (which had to stop looking
## like the shield bubble) and the punched-up MINE detonation. Run WINDOWED;
## saves PNGs to the dir in the first user arg.

const STEP := 1.0 / 60.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var scene: Node = (load("res://tests/weapons4_test.tscn") as PackedScene).instantiate()
	add_child(scene)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	for i in 60:
		await get_tree().process_frame
	var player: Node3D = get_tree().get_nodes_in_group("player")[0]

	# --- the hit flash, and the shield next to it for the A/B the user asked for
	cam.global_position = player.global_position + Vector3(5.0, 2.0, 7.0)
	cam.look_at(player.global_position)
	cam.make_current()
	player.get_node("ShieldItem").activate()
	for i in 12:
		await get_tree().process_frame
	await _shoot(dir, "fx_shield_bubble")
	player.get_node("ShieldItem").active = false
	for i in 6:
		await get_tree().process_frame
	player.take_hit(5.0, player)
	for i in 3:
		await get_tree().process_frame
	await _shoot(dir, "fx_hit_flash_early")
	for i in 4:
		await get_tree().process_frame
	await _shoot(dir, "fx_hit_flash_late")

	# --- the mine: drop it, wait out the fuse, catch the detonation
	player.get_node("MineItem").activate()
	cam.global_position = player.global_position + Vector3(0.0, 26.0, 46.0)
	cam.look_at(player.global_position)
	cam.make_current()
	var t := 0.0
	while t < Tuning.mine_fuse_s - 0.25:
		t += STEP
		await get_tree().physics_frame
	await _shoot(dir, "fx_mine_fuse")
	while t < Tuning.mine_fuse_s + 0.06:
		t += STEP
		await get_tree().physics_frame
	await _shoot(dir, "fx_mine_boom")
	for i in 10:
		await get_tree().process_frame
	await _shoot(dir, "fx_mine_ring")
	get_tree().quit()


func _shoot(dir: String, name: String) -> void:
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join("%s.png" % name))
	print("shot %s" % name)
