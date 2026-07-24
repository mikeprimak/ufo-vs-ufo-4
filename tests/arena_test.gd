extends Node3D
## Sector 51 arena test — the first FULL-SCALE arena (spec: ARENA_SECTOR_51.md,
## ~22s to cross at cruise). Terrain is a surface: dunes, the crater bowl and
## the wash swells are all glide-over contour. Objects are walls: mesas,
## hangars, rocks and wreckage all beat hover height. The whole 2.3/2.4 match
## (pool + timer + win banner) runs inside it with 4 rivals contesting.
## R = relocate to spawn while playing; R = play again once the match is over.

const SPAWN := Vector3(0.0, 0.0, 95.0)   # south crater rim; y snapped at ready


func _enter_tree() -> void:
	# TEST SCAFFOLDING: the full arena is ~7.5x the pool_test disc — 16 humans
	# would be a ghost town. Scaled up so density per district feels honest;
	# canonical numbers stay in NUMBERS.md (re-decide once 2.5's crowd lands).
	Tuning.human_pool_size = 60
	Tuning.human_field_cap = 24


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[arena_test] ready — SECTOR 51, full-scale arena. Crater dead centre ",
			"(lowest point, best crate, shotgunners guarding), Mesa Maze north ",
			"(slot canyons + straight killbox slot), Test Range east (open ground, ",
			"control tower landmark), Facility west (runway, fly-through hangar), ",
			"Dry Wash south (swooping chase lanes + rock arch). Crossing the map ",
			"takes ~20-25s at cruise — landmarks tell you where you are. ",
			"R = relocate; R = play again once the match ends.")


## Hand-placed actors ride the terrain: snap each to the ground under it.
## (Humans + crates already ray-snap themselves; saucers terrain-follow.)
func _snap_to_terrain() -> void:
	var arena: Node3D = $Sector51
	for tank in $Tanks.get_children():
		tank.position.y = arena.ground_height(tank.position.x, tank.position.z) - 0.3
	for plane in $Planes.get_children():
		plane.position.y = arena.ground_height(plane.position.x, plane.position.z) + 1.2
	for s in $Shotgunners.get_children():
		s.position.y = arena.ground_height(s.position.x, s.position.z) + 0.06
	$PracticeHuman.position.y = arena.ground_height(
			$PracticeHuman.position.x, $PracticeHuman.position.z) + 0.06
	for saucer in [$PlayerUFO, $Rivals/Rival1, $Rivals/Rival2, $Rivals/Rival3,
			$Rivals/Rival4, $PracticeUFO]:
		saucer.position.y = arena.ground_height(saucer.position.x, saucer.position.z) \
				+ Tuning.hover_height


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		if GameState.match_over:
			get_tree().paused = false
			get_tree().reload_current_scene()
		else:
			var y: float = $Sector51.ground_height(SPAWN.x, SPAWN.z) + Tuning.hover_height
			$PlayerUFO.relocate_to(Vector3(SPAWN.x, y, SPAWN.z))
