extends Node3D
## Flight test scene (step 1.1) — hand-fly check for omnidirectional movement,
## analog creep, hover-stop, and contour-following over the mounds.


func _ready() -> void:
	print("[flight_test] ready — WASD/left stick: move (fwd/back + strafe), ",
			"mouse/right stick: look (turns saucer + camera together). F3 for FPS. ",
			"Check: camera swings behind on turns; small stick = creep; ",
			"zero input = hover; height follows the mounds.")
