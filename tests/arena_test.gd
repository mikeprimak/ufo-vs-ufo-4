extends Node3D
## Sector 51 arena test — the first FULL-SCALE arena (spec: ARENA_SECTOR_51.md,
## ~22s to cross at cruise), running the 3.4 DEATHMATCH: timed match, real
## death → respawn at the district point farthest from enemies, most kills
## wins. Health comes ONLY from abduction (humans +15 / cows +30), weapons
## only from military vehicles, the shield only from vans. 4 rivals contest
## everything. R = relocate to spawn while playing; R = play again after.

const SPAWN := Vector3(0.0, 0.0, 95.0)   # south crater rim; y snapped at ready


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[arena_test] ready — SECTOR 51: THE FULL BRAWL (3.6). 6 saucers, ",
			"3:00, most kills wins. FIVE rivals live under your economy: they ",
			"spawn unarmed, race you to the military vehicles, eat the same ",
			"humans/cows (no auto-heal for anyone), bank + pop shields from ",
			"vans, fire missiles when loaded, fight EACH OTHER, dive for any ",
			"beam mid-transit within ~35u (guard your catch!), and steer ",
			"around mesas instead of grinding. The living economy underneath: ",
			"eaten abductables walk/drive back in on slow district clocks. ",
			"F3 = FPS overlay (perf check!). R = relocate; R = play again.")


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
			$Rivals/Rival4, $Rivals/Rival5]:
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
