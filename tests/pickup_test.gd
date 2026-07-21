extends Node3D
## Pickup + boundary test scene (step 2.2) — the weapon economy and the edge of
## the world. You start with the machine gun and NOTHING else; the orange
## pillars are missile crates. Fly out past the rim to meet the invisible
## boundary. R = manual relocate (test scaffolding only).


func _enter_tree() -> void:
	# a small arena so the boundary is reachable in a few seconds of flying —
	# the real number (220) is for a full arena, which is 3.1's problem
	Tuning.arena_radius = 110.0


func _ready() -> void:
	print("[pickup_test] ready — you spawn with the GUN ONLY (top-left reads ",
			"GUN ∞). The orange spinning pillars are MISSILE crates: fly ",
			"through one, the readout flips to MSL 2, and RT throws missiles ",
			"until they're gone — then the trigger silently hands back to the ",
			"gun. A used crate blinks out and returns after 6s. Fly ~110u from ",
			"the middle in any direction: TURN BACK flashes and you get 8s to fly ",
			"back in on your own; ignore it and you're set back inside the rim, ",
			"still facing the same way, rolling — never a dead stop. The rival ",
			"still contests the humans. ",
			"R = relocate to spawn.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
