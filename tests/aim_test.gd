extends Node3D
## Aim test scene (step 1.2) — detached reticle over the arena plane.
## Fly one way, aim another; sweep the reticle near a dummy to see the
## lock bracket acquire and tighten.


func _ready() -> void:
	print("[aim_test] ready — WASD/left stick to fly, mouse/right stick to aim. ",
			"Check: aim fully independent of movement; reticle eases, no overshoot; ",
			"bracket locks on dummies (incl. the far one) and tracking assist follows.")
