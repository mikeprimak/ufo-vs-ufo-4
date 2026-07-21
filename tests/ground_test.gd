extends Node3D
## Ground forces test scene (step 1.9) — the MVP-milestone mix: fly, grab,
## fight the rival AND the ground forces, wreck/steal. R = relocate fallback
## (test scaffolding; gameplay stays on the Input Map).


func _enter_tree() -> void:
	# TEST SCAFFOLDING: no resupply until 2.2 crates (same call as rival_test)
	Tuning.infinite_ammo = false  # gun is free now (energy-fed); missiles are the scarce pickup


func _ready() -> void:
	print("[ground_test] ready — MVP mix. TANKS (green, by the human clusters): ",
			"slow orange shells aimed where you ARE — keep moving; orbiting ",
			"outruns the turret; ~60 hp rewards missiles; dead = scorched wreck. ",
			"SHOTGUNNERS (olive, in the crowds): pellet cones up close — GRAB ",
			"them (they score like humans) or shoot them (dead, no score). ",
			"PLANES (purple, parked east): rise when you're within ~70u, then ",
			"strafing passes at your height — lock and shred; they nose-dive. ",
			"The red rival still contests everything. MISSILE CRATES (orange pillars) are the only way to get missiles — grab one before taking on a tank. Fly far enough out and the invisible boundary sets you back. R = relocate to spawn.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
