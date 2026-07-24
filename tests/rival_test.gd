extends Node3D
## Rival test scene (step 1.8) — one AI brawler contesting the human pool.
## ROADMAP: "If this is fun, the game works." R = relocate fallback (test
## scaffolding only; gameplay stays on the Input Map).


func _ready() -> void:
	print("[rival_test] ready — the red saucer lives under YOUR economy now ",
			"(3.6): it spawns unarmed, beelines an olive military vehicle to ",
			"ARM ITSELF, then hunts and fights. Race it to the jeeps — eating ",
			"both is denial. Armed + close (~45u) it duels: orbits, slot-gated ",
			"gun bursts or MISSILES (it runs dry like you), rams every ~7s. It ",
			"steers AROUND the wall and pillars now instead of grinding. Below ",
			"30 hp it flees for food (no auto-heal). Kill it: half its eaten ",
			"humans spill — hoover the wreck. R = relocate to spawn.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
