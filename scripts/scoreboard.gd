extends Label
## Scoreboard HUD (step 2.3): the shared pool count on top, then each
## combatant's current catch (YOU first). Repaints only when GameState reports a
## change — no per-frame polling. Lives in the player's UI so it travels into
## any scene the player is dropped into. The POOL line hides in scenes that
## never started a match (legacy test scenes with hand-placed humans).

func _ready() -> void:
	GameState.changed.connect(_repaint)
	_repaint()


func _repaint() -> void:
	var lines := PackedStringArray()
	if GameState.match_running or GameState.match_over:
		lines.append("TIME %s" % _clock(GameState.match_time_left))
		lines.append("POOL %d" % GameState.humans_remaining)
	for line in GameState.scoreboard_lines():
		lines.append(line)
	text = "\n".join(lines)


func _clock(t: float) -> String:
	var s := int(ceil(t))
	return "%d:%02d" % [s / 60, s % 60]
