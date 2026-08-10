extends Node
## Windowed harness for the FOUR DAMAGE STATES (2026-08-01, HUD_SPEC §2 —
## saucer_damage.gd). Drops the player's health onto each threshold in turn and
## shoots the craft from a near and a far angle, so both halves of the state
## design can be judged from pixels: the SILHOUETTE read at distance (bent then
## snapped antenna, hanging dish, dead lights, smoke) and the SURFACE read up
## close (scorch smears, dome cracks).
##
## Run WINDOWED — saves PNGs to the dir in the first user arg; second arg picks
## the arena (the craft is judged against a real world's lighting, not a void).
##   ..._console.exe --path . tests/_shot_damage.tscn -- <outdir> [arena.tscn]

## H4: the states ladder on BROKEN NOTCHES now (HARVEST_SPEC §5.1), so the
## harness sets notches_broken directly instead of dropping health fractions.
const STATES := [
	{"name": "pristine", "notches": 0},
	{"name": "light", "notches": 1},
	{"name": "heavy", "notches": 2},
	{"name": "critical", "notches": 3},
]

const VIEWS := [
	{"tag": "near", "off": Vector3(3.4, 1.9, 4.6)},
	{"tag": "far", "off": Vector3(11.0, 4.2, 14.0)},
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var scene_path: String = args[1] if args.size() > 1 else "res://tests/arena_test.tscn"
	var scene: Node = (load(scene_path) as PackedScene).instantiate()
	add_child(scene)
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	# long enough for the centred START CARD to finish and clear (_shot_saucer)
	for i in 340:
		await get_tree().process_frame
	var saucers := get_tree().get_nodes_in_group("player")
	if saucers.is_empty():
		print("no player saucer in %s" % scene_path)
		get_tree().quit()
		return
	var hull := saucers[0] as Node3D
	var health: Node = hull.get_node_or_null("Health")
	var dmg: Node = hull.get_node_or_null("DamageStates")
	if health == null or dmg == null:
		print("saucer has no Health/DamageStates")
		get_tree().quit()
		return
	cam.make_current()
	for st in STATES:
		health.notches_broken = int(st["notches"])
		health.health = health.segment_top()
		health.health_changed.emit(health.health)
		# the list eases in over ~1s and the smoke needs a moment to fill
		for i in 90:
			await get_tree().process_frame
		print("state %s -> %d" % [st["name"], dmg.state()])
		for v in VIEWS:
			cam.global_position = hull.global_position + v["off"]
			cam.look_at(hull.global_position)
			cam.make_current()
			for i in 6:
				await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			img.save_png(dir.path_join("damage_%s_%s.png" % [st["name"], v["tag"]]))
			print("  shot damage_%s_%s" % [st["name"], v["tag"]])
	get_tree().quit()
