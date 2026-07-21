extends Node3D
## Abduction test scene (step 1.5) — hoover a row by creeping.


func _ready() -> void:
	print("[abduct_test] ready — NO button: hover over a human ~0.6s and the beam ",
			"grabs it. Creep (small stick / WASD taps) along the sidewalk row to ",
			"chain grabs voomp-voomp; the cluster tests bunches, the mound humans ",
			"test slope grabs. CARRIED counts top-left. Dummies still lock/shoot ",
			"(Q/LB, LMB/RMB) — humans never highlight or lock.")
