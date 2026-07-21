extends Node3D
## Boot scene for step 0.1 — proves the project runs (headless smoke test).
## Replaced by real arena flow in later steps.


func _ready() -> void:
	# One-line boot report on _ready() — donor habit so problems surface headless.
	print("[main] UFO vs UFO Arena boot OK — Tuning loaded, max_move_speed=%s" % Tuning.max_move_speed)
