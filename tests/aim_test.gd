extends Node3D
## Aim test scene (step 1.2) — detached reticle over the arena plane.
## Fly one way, aim another; sweep the reticle near a dummy to see the
## lock bracket acquire and tighten.


func _ready() -> void:
	print("[aim_test] ready — WASD/left stick: move, mouse/right stick: look/aim ",
			"(center crosshair, facing = aim). Check: dummies highlight red when ",
			"near your sights inside 80u (the far one only once you close in); ",
			"pitch down reaches ground, up reaches height.")
