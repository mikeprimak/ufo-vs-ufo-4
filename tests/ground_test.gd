extends Node3D
## Ground forces test scene (step 1.9) — the MVP-milestone mix: fly, grab,
## fight the rival AND the ground forces, wreck/steal. R = relocate fallback
## (test scaffolding; gameplay stays on the Input Map).
##
## 2026-07-27: TANKS and FIGHTER JETS were cut from the game (user call), so
## the only ground threat left here is the shotgunner — which is an abductable
## first and a threat second. The scene keeps its walls and its rival; it is
## now the "hover low over armed humans" sandbox.


func _ready() -> void:
	print("[ground_test] ready — SHOTGUNNERS (olive, in the crowds): pellet ",
			"cones up close — GRAB them (they heal like humans) or shoot them ",
			"(dead, no yield). Tanks and jets are GONE as of 2026-07-27: the ",
			"only thing that shoots at you now is another saucer, and it does ",
			"it in ITS OWN COLOUR. The rival still contests everything. NO ",
			"crates since 3.1 — weapons come from abducting military vehicles ",
			"(see arena/slots tests). Fly far enough out and the invisible ",
			"boundary sets you back. R = relocate to spawn.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
