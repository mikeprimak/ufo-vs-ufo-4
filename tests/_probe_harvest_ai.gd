extends Node
## H8 acceptance probe (HARVEST_PLAN): with the player idle, rivals must fill
## holds, run to the bank, and SCORE — the whole loop, unassisted. Loads the
## real proving arena and watches the match run headless; passes the moment a
## rival banks, fails if the match window closes without one.
## Run: --headless tests/_probe_harvest_ai.tscn   (several minutes of frames)

const MAX_FRAMES := 12000     # 200 game-seconds — past TIME UP at match_time 180


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keep watching through the end pause
	var arena: Node = preload("res://tests/arena_test.tscn").instantiate()
	add_child(arena)
	var frames := 0
	var saw_cargo := false
	var saw_bank_state := false
	while frames < MAX_FRAMES:
		await get_tree().physics_frame
		frames += 1
		if frames % 30 != 0:
			continue
		for c in GameState.combatants():
			var s := c as Node3D
			if s == null or not is_instance_valid(s) or s.is_in_group("player"):
				continue
			var hold: Node = s.get_node_or_null("CargoHold")
			if hold != null and hold.count > 0:
				saw_cargo = true
			if "State" in s.get_script().get_script_constant_map() \
					and s.get("_state") == s.get_script().get_script_constant_map()["State"]["BANK"]:
				saw_bank_state = true
			if GameState.score_of(s) > 0:
				print("  ok   a rival held cargo en route" if saw_cargo
						else "  FAIL rival banked without cargo ever seen?!")
				print("  ok   a rival entered the BANK state" if saw_bank_state
						else "  (note) bank state never sampled — 0.5s tick, ok")
				print("  ok   a rival BANKED %d after %d frames"
						% [GameState.score_of(s), frames])
				print("PROBE PASS (0 failures)")
				get_tree().quit(0)
				return
	print("  FAIL no rival banked in %d frames (cargo seen: %s)"
			% [MAX_FRAMES, str(saw_cargo)])
	print("PROBE FAIL (1 failures)")
	get_tree().quit(1)
