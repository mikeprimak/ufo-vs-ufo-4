extends Node3D
## Sector 51 arena test — the first FULL-SCALE arena (spec: ARENA_SECTOR_51.md,
## ~22s to cross at cruise), running the 3.4 DEATHMATCH: timed match, real
## death → respawn at the district point farthest from enemies, most kills
## wins. Health comes ONLY from abduction (humans +15 / cows +30), weapons
## only from military vehicles, the shield only from vans. 4 rivals contest
## everything. R = relocate to spawn while playing; R = play again after.

const SPAWN := Vector3(0.0, 0.0, 95.0)   # south crater rim; y snapped at ready


func _enter_tree() -> void:
	# TEST SCAFFOLDING: the full arena is ~7.5x the old pool_test disc — 16
	# humans would be a ghost town. Scaled up so density per district feels
	# honest; the canonical number stays in NUMBERS.md.
	Tuning.human_field_cap = 24


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[arena_test] ready — SECTOR 51 DEATHMATCH (3.4). 3:00 on the clock, ",
			"most kills wins; dying respawns you across the map after ",
			str(Tuning.respawn_delay), "s. NO auto-heal: humans +",
			str(int(Tuning.yield_health_human)), " hp, cows +",
			str(int(Tuning.yield_health_livestock)), " hp (dry wash south). ",
			"Weapons: military vehicles (test range east); shield: vans ",
			"(facility west). Kills spill the victim's eaten abductees — ",
			"swoop the wreck. R = relocate; R = play again once it ends.")


## Hand-placed actors ride the terrain: snap each to the ground under it.
## (Humans already ray-snap themselves; saucers terrain-follow.)
func _snap_to_terrain() -> void:
	var arena: Node3D = $Sector51
	for tank in $Tanks.get_children():
		tank.position.y = arena.ground_height(tank.position.x, tank.position.z) - 0.3
	for plane in $Planes.get_children():
		plane.position.y = arena.ground_height(plane.position.x, plane.position.z) + 1.2
	for s in $Shotgunners.get_children():
		s.position.y = arena.ground_height(s.position.x, s.position.z) + 0.06
	for saucer in [$PlayerUFO, $Rivals/Rival1, $Rivals/Rival2, $Rivals/Rival3,
			$Rivals/Rival4]:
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
