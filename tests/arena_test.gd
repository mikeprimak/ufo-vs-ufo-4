extends Node3D
## Sector 51 arena test — the Harvest's proving arena (HARVEST_SPEC.md):
## abduct humans/cows into the hold, fly them to the drifting mothership beam,
## bank them for score AND health (the only heal in the game). First to the
## quota wins; the clock backstops with most-banked. Weapons still come only
## from military vehicles, defensives only from vans. R = relocate to spawn
## while playing; R = play again after.

const SPAWN := Vector3(0.0, 0.0, 95.0)   # south crater rim; y snapped at ready


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snap_to_terrain()
	print("[arena_test] ready — SECTOR 51: THE HARVEST. 6 saucers, %d s, " %
			int(Tuning.match_time),
			"first to bank %d specimens wins (or most banked at time up). " %
			Tuning.harvest_quota,
			"Hoover humans/cows into your HOLD (cap %d — the big bottom-left " %
			Tuning.cargo_hold_cap,
			"number), fly the drifting beam column, and upload one specimen ",
			"per half-second: each banks a point AND heals — the ONLY heal in ",
			"the game. Rivals play the same loop — they harvest, they run for ",
			"the bank when hurt or loaded, and they hunt whoever is carrying. ",
			"F3 = FPS overlay (perf check!). R = relocate; R = play again.")


## Hand-placed actors ride the terrain: snap each to the ground under it.
## (Humans already ray-snap themselves; saucers terrain-follow.)
func _snap_to_terrain() -> void:
	var arena: Node3D = $Sector51
	# (tanks and fighter jets were CUT 2026-07-27 — nothing but saucers shoots
	# at you now; the shotgunners stay, being abductables that bite back)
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
			GameState.play_again()  # the results screen's own button does the same
		else:
			var y: float = $Sector51.ground_height(SPAWN.x, SPAWN.z) + Tuning.hover_height
			$PlayerUFO.relocate_to(Vector3(SPAWN.x, y, SPAWN.z))
