extends Node3D
## GROOM LAKE test — Nevada desert night in the REAL palette (models as
## shipped, only the moonlight and the base's emissive glow touching them).
##
## Same match as tests/arena_test.tscn with ONE node swapped: the arena.
## R = relocate to spawn while playing; R = play again after.

const SPAWN := Vector3(0.0, 0.0, 185.0)   # south road; y snapped at ready


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[nevada_test] ready — GROOM LAKE: Nevada night, REAL palette. ",
			"FIVE FIGHTS: the floodlit BASE in the middle (fences, hangars, ",
			"guard towers, parked armour — the best military loot, lit like a ",
			"target), the 20u-deep CANYON west (drop in and vanish), the dead-",
			"flat PLAYA east with the lit runway (sniper country), the container ",
			"BONEYARD south, the rocky RIDGE north. Every light is an emissive ",
			"mesh — zero light nodes, potato doctrine. ",
			"F3 = FPS overlay (perf check!). R = relocate; R = play again.")


func _snap_to_terrain() -> void:
	var arena: Node3D = $GroomLake
	for s in $Shotgunners.get_children():
		s.position.y = arena.ground_height(s.position.x, s.position.z) + 0.06
	for saucer in [$PlayerUFO, $Rivals/Rival1, $Rivals/Rival2, $Rivals/Rival3,
			$Rivals/Rival4, $Rivals/Rival5]:
		saucer.position = arena.free_spawn(Vector2(saucer.position.x, saucer.position.z))


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		if GameState.match_over:
			GameState.play_again()
		else:
			$PlayerUFO.relocate_to($GroomLake.free_spawn(Vector2(SPAWN.x, SPAWN.z)))
