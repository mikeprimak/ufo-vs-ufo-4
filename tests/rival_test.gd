extends Node3D
## Rival test scene (step 1.8) — one AI brawler contesting the human pool.
## ROADMAP: "If this is fun, the game works." R = relocate fallback (test
## scaffolding only; gameplay stays on the Input Map).


func _enter_tree() -> void:
	# TEST SCAFFOLDING: no ammo resupply exists until 2.2 crates, and a 100 HP
	# auto-healing rival outlasts the starting stock — flip the existing dev
	# toggle for this scene. (_enter_tree so the HUD labels read ∞ from boot.)
	Tuning.infinite_ammo = false  # gun is free now (energy-fed); missiles are the scarce pickup


func _ready() -> void:
	print("[rival_test] ready — the red saucer HUNTS the same humans you do: ",
			"race it to a cluster and hoover first. Get close (~45u) and it ",
			"turns to FIGHT: orbits you, burst-fires (scattered — dodgeable), ",
			"and about every 7s charges a full-speed RAM. Shoot/missile/ram it; ",
			"below 30 hp it FLEES until auto-heal recovers it. Wreck it while ",
			"it carries humans and HALF spill out — steal them. It slams into ",
			"walls like you do: shove it into the east wall for the 30 dmg hit. ",
			"R = relocate to spawn.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
