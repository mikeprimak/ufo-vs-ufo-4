extends Node3D
## GREEN RIVER test — the daytime farm-valley arena in the REAL palette
## (assets shown as shipped; realistic colours; the first daylight world).
##
## Same match as tests/arena_test.tscn (3.4 deathmatch, five rivals, the living
## abduction economy) with ONE node swapped: the arena. Any difference you feel
## is the LEVEL and the LIGHT, not the game.
## R = relocate to spawn while playing; R = play again after.

const SPAWN := Vector3(0.0, 0.0, 185.0)   # south pasture; y snapped at ready


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[farmland_test] ready — GREEN RIVER: daytime farm valley, REAL ",
			"palette (the models keep their shipped look; only the sun touches ",
			"them). VERTICALITY IS THE LEVEL: two hills tall enough to hide ",
			"behind, a river carved 7u below the fields you can run like a ",
			"trench, two bridges you can fly UNDER (or ride over), and the ",
			"mountainside climbing the whole west edge. Orchard = tight tree ",
			"cover NE; hilltop farm = the king-of-the-hill landmark. ",
			"F3 = FPS overlay (perf check!). R = relocate; R = play again.")


func _snap_to_terrain() -> void:
	var arena: Node3D = $GreenRiver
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
			$PlayerUFO.relocate_to($GreenRiver.free_spawn(Vector2(SPAWN.x, SPAWN.z)))
