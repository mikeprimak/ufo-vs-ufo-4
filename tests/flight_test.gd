extends Node3D
## Flight test scene (step 1.1) — hand-fly check for omnidirectional movement,
## analog creep, hover-stop, and contour-following over the mounds.


func _ready() -> void:
	print("[flight_test] ready — WASD/left stick to fly, F3 for FPS. ",
			"Check: push-a-direction = go-that-direction on screen, always; ",
			"small stick = creep; zero input = hover; height follows the mounds.")
