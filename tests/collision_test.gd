extends Node3D
## Collision test scene (step 1.7) — three-feel walls + ram-as-weapon.
## R below is TEST SCAFFOLDING (relocate fallback if stuck), not gameplay
## input — gameplay stays on the Input Map (CLAUDE.md).


func _ready() -> void:
	print("[collision_test] ready — GRAZE: fly nearly parallel along the long east ",
			"wall (slides you along, tiny speed trim). THUD: hit a wall steeper ",
			"than 45deg (speed crushed + bounced off + 10 dmg; head-on >=70deg ",
			"= 35 dmg). Damage is per impact — grinding doesn't re-hit. ",
			"RAM: full-speed into an orange saucer = it flies away + 5 dmg; ",
			"shove the one by the east wall INTO the wall within ~0.6s = 30 dmg ",
			"slam. A missile stagger can do the shoving too. Creeping into a ",
			"saucer is a harmless nudge. Wreck one twice and watch it regen. ",
			"R = relocate to spawn (rolling start).")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
