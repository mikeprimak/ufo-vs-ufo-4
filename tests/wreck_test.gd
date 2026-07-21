extends Node3D
## Wreck test scene (step 1.6) — explode → regen → keep going + drop-on-wreck.
## Nothing shoots the player until 1.8/1.9, so damage comes from a debug key.
## K/R below are TEST SCAFFOLDING, not gameplay input — gameplay stays on the
## Input Map (CLAUDE.md); these never ship.


func _ready() -> void:
	print("[wreck_test] ready — grab a few humans first (hover ~0.6s each), then ",
			"press K to take 40 damage (3x = wreck): saucer bursts + vanishes, ",
			"world keeps running, ~1.5s regen with a rolling speed ramp, and HALF ",
			"the carried humans scatter around the wreck — grab them back. ",
			"Auto-heal: take one K, hold fire 3s, watch HP climb at 15/s. ",
			"R = relocate fallback to spawn (rolling start). HP bottom-left.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_K:
		$PlayerUFO.take_hit(40.0)
	elif key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 20))
