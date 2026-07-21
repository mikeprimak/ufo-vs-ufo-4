extends Label
## Match-over banner (step 2.4). Hidden through the match; on `match_ended` it
## shows the reason (POOL EMPTY / TIME UP), the verdict, and the final board,
## then FREEZES the arena (pauses the tree) so the end reads as an end. The test
## scene owns "play again" (it must run while paused — process_mode ALWAYS).
## Full match flow (menu → results screen → replay) is Phase 5's job; this is
## the primitive that proves the win condition fires.

func _ready() -> void:
	visible = false
	# render + tick while the arena is frozen, so the banner survives the pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.match_ended.connect(_on_match_ended)


func _on_match_ended(winner: String, reason: String) -> void:
	var verdict := winner
	match winner:
		"DRAW": verdict = "IT'S A DRAW"
		"NOBODY": verdict = "NOBODY SCORED"
		"YOU": verdict = "YOU WIN"
		_: verdict = "%s WINS" % winner
	text = "MATCH OVER — %s\n%s\n\n%s\n\npress R to play again" % [
			reason, verdict, "     ".join(GameState.scoreboard_lines())]
	visible = true
	get_tree().paused = true  # freeze the arena on the result
