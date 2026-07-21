extends Node
## Tiny local save (GAME_SPEC §17): best results per arena + settings.
## No progression, no economy. Stub — wired up in Phase 5 (5.4).

const SAVE_PATH := "user://save.cfg"

var best_results := {}                   # arena_id -> {"humans": int, "date": String}
var settings := {}                       # audio volumes, aim_sensitivity, quality, ...


func load_data() -> void:
	pass # Phase 5: read SAVE_PATH via ConfigFile


func save_data() -> void:
	pass # Phase 5: write SAVE_PATH via ConfigFile
