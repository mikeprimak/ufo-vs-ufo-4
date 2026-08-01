extends Node
## Windowed look harness for the 2026-08-01 ship-as-HUD pass: every hardpoint
## silhouette on the racks, and the four damage states, shot from a chase-like
## angle (the mounts live at the BACK — the player's own camera is the viewer
## that matters, HUD_SPEC §3.3). Run WINDOWED — headless has no GL to render.
##   Godot_console --path . tests/_shot_ship.tscn ++ <out_dir> <scene.tscn>
## First arg = output dir, second = backdrop test scene (default arena_test —
## night; run again with kansas_test for the blue palette).
## Rivals are removed (dev_no_rivals) so nobody shoots the patient mid-pose.

const LOADOUTS := [
	["", ""],                            # bare racks — the forward tell at rest
	["machine_gun", "shield"],
	["missile", "boost"],
	["radial", "mine"],
	["drone_swarm", "cloak"],
	["sniper", "decoy"],
	["scatter", "gravity_well"],
	["mothership", "plasma_trail"],
	["", "emp"],
]
const STATES := [
	["pristine", 1.0], ["light", 0.60], ["heavy", 0.40], ["critical", 0.10],
]

var _dir := "."


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if args.size() > 0 else "."
	var scene_path: String = args[1] if args.size() > 1 else "res://tests/arena_test.tscn"
	Tuning.dev_no_rivals = true
	var scene: Node = (load(scene_path) as PackedScene).instantiate()
	add_child(scene)
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	for i in 60:
		await get_tree().process_frame
	var player: Node3D = get_tree().get_nodes_in_group("player")[0]
	var ui := player.get_node_or_null("AimSystem/UI") as CanvasLayer
	if ui != null:
		ui.visible = false   # the ship is the subject — no HUD, no start card
	var slots: Node = player.get_node("ItemSlots")
	var h: Node = player.get_node("Health")
	# --- the loadout wall: every item silhouette from the chase-ish angle
	for i in LOADOUTS.size():
		var pair: Array = LOADOUTS[i]
		slots.offensive_id = pair[0]
		slots.offensive_ammo = 5 if pair[0] != "" else 0
		slots.defensive_id = pair[1]
		for f in 5:
			await get_tree().process_frame
		await _shot(cam, player, Vector3(2.2, 2.8, 3.0), "load_%02d_%s_%s"
				% [i, pair[0] if pair[0] != "" else "none",
					pair[1] if pair[1] != "" else "none"])
	# --- the state ladder, with a loadout mounted so the askew racks read
	slots.offensive_id = "machine_gun"
	slots.offensive_ammo = 30
	slots.defensive_id = "shield"
	for st in STATES:
		h.heal(h.max_health * 2.0)
		if st[1] < 1.0:
			h.take_hit(h.max_health * (1.0 - st[1]))
		for f in 45:
			await get_tree().process_frame   # smoke fills in, blinks get rolling
		await _shot(cam, player, Vector3(3.2, 2.6, 4.6), "state_%s_tq" % st[0])
		await _shot(cam, player, Vector3(10.0, 6.0, 16.0), "state_%s_far" % st[0])
	get_tree().quit()


func _shot(cam: Camera3D, hull: Node3D, off: Vector3, shot_name: String) -> void:
	cam.global_position = hull.global_position + off
	cam.look_at(hull.global_position)
	cam.make_current()
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join("%s.png" % shot_name))
	print("shot %s" % shot_name)
