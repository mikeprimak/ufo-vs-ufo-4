extends Node3D
## Boost + shield test scene (step 2.1) — the shared heat gauge under fire:
## boost across the open ground, hold the shield against the rival's bursts,
## ride the edge of the gauge. R = relocate fallback (test scaffolding only).


func _enter_tree() -> void:
	# The gun is energy-fed now, so running dry is no longer a thing —
	# the scarce resource is pickup-weapon ammo (crates land at 2.2).
	Tuning.infinite_ammo = false  # gun is free now (energy-fed); missiles are the scarce pickup


func _ready() -> void:
	print("[boost_test] ready — SHIFT/Space (LT) = BOOST: watch the bottom bar ",
			"climb; max it and you OVERHEAT (1.5s crawl — boost, shield AND ",
			"the gun all locked out). E (LB) = SHIELD: the rival's tracers ricochet off the bubble ",
			"— some snap straight back at it — and missiles/tank shells burst ",
			"harmlessly on the shell. Both drain the SAME gauge, and the ",
			"shield holds it from cooling: guard too long and you stall. ",
			"RT/LMB = FIRE (the only shoot button): the gun never runs out ",
			"but every shot eats the same gauge — hose ~7s and you stall. ",
			"Start with 3 missiles: RT fires those first, then hands the ",
			"trigger back to the gun when they run dry. RB/Q = lock on. ",
			"Boost into the east wall to feel the crash tax at speed. ",
			"R = relocate to spawn.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
