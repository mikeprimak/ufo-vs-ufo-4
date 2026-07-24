extends Node3D
## Rival test scene (step 1.8) — one AI brawler contesting the human pool.
## ROADMAP: "If this is fun, the game works." R = relocate fallback (test
## scaffolding only; gameplay stays on the Input Map).


func _ready() -> void:
	print("[rival_test] ready — the red saucer HUNTS the same humans you do: ",
			"race it to a cluster and hoover first. Get close (~45u) and it ",
			"turns to FIGHT: orbits you, burst-fires (scattered — dodgeable), ",
			"and about every 7s charges a full-speed RAM. Shoot/missile/ram it; ",
			"below 30 hp it FLEES and hunts humans to eat (no auto-heal). Kill ",
			"it and HALF its eaten humans spill out — hoover the wreck site. It ",
			"slams into walls like you do: shove it into the east wall for the ",
			"30 dmg hit. R = relocate to spawn.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
