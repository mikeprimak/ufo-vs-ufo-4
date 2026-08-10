extends Node3D
## Wreck test scene (step 1.6) — explode → regen → keep going + drop-on-wreck.
## Nothing shoots the player until 1.8/1.9, so damage comes from a debug key.
## K/R below are TEST SCAFFOLDING, not gameplay input — gameplay stays on the
## Input Map (CLAUDE.md); these never ship.


func _ready() -> void:
	print("[wreck_test] ready — grab a few humans first (they ride in the cargo ",
			"hold, H1), then press K for 40 damage: the bar CLAMPS at each notch ",
			"and the saucer falters — tumble, respawn on a permanently shorter ",
			"bar, and the WHOLE hold scatters around the wreck (drops blink out ",
			"after ~25s — grab them back). Three falters, then the last quarter ",
			"kills for real. R = relocate fallback to spawn (rolling start).")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_K:
		$PlayerUFO.take_hit(40.0)
	elif key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 20))
