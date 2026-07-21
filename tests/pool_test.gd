extends Node3D
## Human pool + win-condition test scene (steps 2.3 / 2.4) — the shared,
## depleting resource everyone fights over, and the match that ends over it. NO
## hand-placed humans: the HumanSpawner scatters them from the pool (top-right
## HUD: TIME / POOL / YOU / RIVAL). Drain the pool (or run out the clock) and the
## match ENDS — most-carried wins, the arena freezes on the result.
## R = relocate while playing; R = play again once the match is over.


func _enter_tree() -> void:
	# a compact arena so 16 humans read as a crowd and the boundary is reachable;
	# the full 220 is 3.1's problem
	Tuning.arena_radius = 80.0
	# TEST SCAFFOLDING: shorten the match so the TIMER end is reachable without a
	# long idle (real backstop is 180 — NUMBERS.md). Grab aggressively and the
	# POOL-EMPTY end fires first instead, as designed.
	Tuning.match_time = 120.0


func _ready() -> void:
	# run input while the tree is paused, so "play again" works on the frozen result
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("[pool_test] ready — POOL + WIN CONDITION (steps 2.3/2.4). Top-right ",
			"HUD: TIME (match clock), POOL (shared reserve), then YOU / RIVAL ",
			"scores. Humans are SCATTERED by the spawner (not hand-placed): creep ",
			"to chain grabs — each abduction drains the pool and lifts your score; ",
			"the rival hunts the SAME pool, so it's a race. New humans trickle in ",
			"(1 / 4s) until the reserve runs low. Wreck the rival (missile crates ",
			"= orange pillars) and HALF its catch spills back (pool jumps, its ",
			"score drops). Empty the pool OR run out the clock and the MATCH ENDS ",
			"— most-carried wins, arena freezes. R = relocate; R = play again once ",
			"it's over.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		if GameState.match_over:
			get_tree().paused = false
			get_tree().reload_current_scene()
		else:
			$PlayerUFO.relocate_to(Vector3(0, 9, 30))
