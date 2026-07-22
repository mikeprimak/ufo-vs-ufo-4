extends Node3D
## Lock-on test scene (step 1.3) — the combat core.
## Lock a dummy, orbit it, switch targets, release.


func _ready() -> void:
	print("[lockon_test] ready — aim near a red-bracketed dummy, RB/Q locks ",
			"(gold bracket). Locked: left stick fwd/back = close/retreat, ",
			"left/right = orbit; right-stick flick = switch target; RB/Q again ",
			"= release; flying past lock_break_range breaks the lock. One dummy patrols.")
