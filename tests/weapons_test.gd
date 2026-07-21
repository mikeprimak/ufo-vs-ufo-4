extends Node3D
## Weapons test scene (step 1.4) — lock + shred; watch a missile chase.


func _ready() -> void:
	print("[weapons_test] ready — LMB/RT = machine gun (hold), RMB/LT = missile. ",
			"Lock (LB/Q) then shred: bullets bend toward the mark, missiles chase. ",
			"Dummies flash on hit and pop back ~2s after wrecking; the far dummy ",
			"tests range, the patroller tests tracking. Wheel switches targets ",
			"while locked (up = left, down = right); stick flick still works.")
