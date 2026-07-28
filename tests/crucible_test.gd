extends Node3D
## THE CRUCIBLE test — the OPTIONAL second arena (spec: ARENA_CRUCIBLE.md).
## Same match as tests/arena_test.tscn (3.4 deathmatch, 5 rivals, the living
## abduction economy) with ONE node swapped: Sector 51's desert is replaced by a
## purpose-built combat arena. Nothing else in the project is touched, so any
## feel difference you notice here is the LEVEL, not the game.
## R = relocate to spawn while playing; R = play again after.

const SPAWN := Vector3(0.0, 0.0, 150.0)   # south approach lane; y snapped at ready


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[crucible_test] ready — THE CRUCIBLE: a purpose-built arena. ",
			"Five districts inside a containment wall: THE PIT (centre, lowest, ",
			"four lit gates, the Core spire), THE LATTICE (north, column grid + ",
			"the killbox lane), THE GALLERY (east, blast-wall sniping lanes, ",
			"Range Tower), THE SPIRAL (south, curving chase lanes + two hoops), ",
			"THE WORKS (west, module stacks, tanks, cranes, and the duct you can ",
			"fly through). Loot walks in from the lit service hatches. ",
			"F3 = FPS overlay (perf check!). R = relocate; R = play again.")


## Hand-placed actors ride the deck: snap each to the ground under it.
## (Humans already ray-snap themselves; saucers terrain-follow.)
## Saucers go through the arena's free_spawn(), which nudges them off anything
## solid — a built arena has walls exactly where a hand-typed coordinate wants
## to be, and nobody should start a match inside a blast wall.
func _snap_to_terrain() -> void:
	var arena: Node3D = $Crucible
	# (tanks and jets were cut from the game 2026-07-27 — user call)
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
			$PlayerUFO.relocate_to($Crucible.free_spawn(Vector2(SPAWN.x, SPAWN.z)))
