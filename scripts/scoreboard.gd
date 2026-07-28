extends Label
## Scoreboard HUD — the KILLS board since 3.4 (was the 2.3 pool board). Repaints
## only when GameState reports a change; no per-frame polling. Lives in the
## player's UI so it travels into any scene the player is dropped into.
##
## 2026-07-27: the CLOCK and YOUR OWN kill count moved out of here and into
## combat_hud.gd as large centre-top / top-right elements (user call). What's
## left is the rival ledger — the small print you check between fights to see
## who's farming you — so it sits below the big kill count and no longer draws
## a "TIME" line or a "KILLS" header that the big readouts already carry.

func _ready() -> void:
	GameState.changed.connect(_repaint)
	_repaint()


func _repaint() -> void:
	text = "\n".join(GameState.scoreboard_lines())
