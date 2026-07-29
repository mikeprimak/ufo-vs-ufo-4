extends Node3D
## KANSAS test — the third arena, and the first world in the BLUE palette
## (KANSAS_ARENA_SPEC.md + ART_DIRECTION_SPEC_BLUE_WORLD.md).
##
## Same match as tests/arena_test.tscn (3.4 deathmatch, five rivals, the living
## abduction economy) with ONE node swapped: Sector 51's desert is replaced by
## Kansas farmland. Nothing else in the project is touched, so any feel
## difference you notice here is the LEVEL and the PALETTE, not the game.
## R = relocate to spawn while playing; R = play again after.

const SPAWN := Vector3(0.0, 0.0, 170.0)   # south road, outside the ring; y snapped at ready


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[kansas_test] ready — KANSAS FARMLAND in the BLUE palette. ",
			"CENTER-AND-RING: an open pasture in the middle with the densest and ",
			"best loot and NOWHERE to hide, inside a ring of farmsteads, paired ",
			"silos, a grain-elevator row (east) and water towers where the cover ",
			"fighting happens. Four wide section roads are the only ways in. ",
			"THE PALETTE IS THE TEST: the world is one desaturated blue hue, ",
			"every saucer is a whole-body vivid colour, and every abductable ",
			"glows the same warm white — nothing borrows anyone else's colour. ",
			"All six saucers now share ONE hull shape (variety sidelined). ",
			"F3 = FPS overlay (perf check — glow is new!). R = relocate; R = play again.")


## Hand-placed actors ride the plain: snap each to the ground under it.
## (Humans already ray-snap themselves; saucers terrain-follow.) Saucers go
## through the arena's free_spawn(), which nudges them off anything solid — a
## built arena has barns exactly where a hand-typed coordinate wants to be.
func _snap_to_terrain() -> void:
	var arena: Node3D = $Kansas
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
			get_tree().paused = false
			get_tree().reload_current_scene()
		else:
			$PlayerUFO.relocate_to($Kansas.free_spawn(Vector2(SPAWN.x, SPAWN.z)))
