extends Node
## Windowed render harness for the ARENA SELECT screen's saved records (7.4).
## Seeds a spread of fake bests — one arena never flown, one with a poor result,
## one with a good one, one with a two-digit score — and shoots the screen, so
## the right-hand record column can be judged for fit and for the "never flown =
## nothing at all" case. Restores the real save on the way out.
##
##   Godot_console --path . tests/_shot_select.tscn -- <outdir>

const ArenaSelect := preload("res://scripts/arena_select.gd")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var saved: Dictionary = SaveData.best_results.duplicate(true)

	# index 0 is left untouched: an arena with no record must draw NOTHING on the
	# right, and "nothing" is the case a layout change is most likely to break
	SaveData.best_results.erase(ArenaSelect.ARENAS[0].scene)
	_seed(1, 3, 4)
	_seed(2, 9, 1)
	_seed(3, 14, 2)      # two digits — the widest the column ever gets in practice

	var scene: Node = (load("res://scenes/ui/arena_select.tscn") as PackedScene).instantiate()
	add_child(scene)
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/select_bests.png" % dir)

	SaveData.best_results = saved
	SaveData.save_data()
	print("[_shot_select] wrote select_bests.png to %s" % dir)
	get_tree().quit()


func _seed(index: int, kills: int, rank: int) -> void:
	if index >= ArenaSelect.ARENAS.size():
		return
	SaveData.best_results[ArenaSelect.ARENAS[index].scene] = {
		"kills": kills, "rank": rank, "date": "2026-08-10",
	}
