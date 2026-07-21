extends Node3D
## Human pool test scene (step 2.3) — the shared, depleting resource everyone
## fights over. NO hand-placed humans: the HumanSpawner scatters them from the
## pool (top-right HUD: POOL n / YOU n / RIVAL n). Grab them, watch the pool
## drain and your score climb; let the rival grab and watch its score climb off
## the same pool. Wreck the rival to spill half its catch back onto the field
## (pool jumps, its score drops). R = manual relocate (test scaffolding only).


func _enter_tree() -> void:
	# a compact arena so 16 humans read as a crowd and the boundary is reachable;
	# the full 220 is 3.1's problem
	Tuning.arena_radius = 80.0


func _ready() -> void:
	print("[pool_test] ready — the HUMAN POOL (step 2.3). Top-right HUD shows ",
			"POOL (the shared reserve), then YOU and RIVAL scores. Humans are ",
			"SCATTERED by the spawner (not hand-placed): fly over them, creep to ",
			"chain grabs — each abduction drains the pool by one and lifts your ",
			"score. The rival hunts the SAME pool, so it's a race. New humans ",
			"trickle in slowly (1 / 4s) from the reserve, so the field stays fed ",
			"until the pool runs low. Wreck the rival (missile crates are the ",
			"orange pillars) and HALF its catch spills back — the pool jumps and ",
			"its score drops. The match doesn't END yet (that's 2.4); this is ",
			"about whether contesting a draining pool feels good. R = relocate.")


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		$PlayerUFO.relocate_to(Vector3(0, 9, 30))
