extends Node
## Windowed HUD render harness (2026-07-31 HUD buildout). Loads the full
## Sector 51 match, forces the states the HUD has to carry — loaded slots
## with the longest item name, a chewed health bar, a sorted spread of kills
## on the leaderboard, and the kill pop + KILL callout mid-flight — and saves
## PNGs to the dir in the first user arg. Run WINDOWED; headless never calls
## _draw, so this is the only way the HUD's pixels get judged.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var scene: Node = (load("res://tests/arena_test.tscn") as PackedScene).instantiate()
	add_child(scene)
	for i in 90:
		await get_tree().process_frame
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		print("no player saucer")
		get_tree().quit()
		return
	await _shot(dir, "hud_empty")

	# loaded slots + a chewed bar. Machine gun part-spent = the pip-row test
	# (fifty small bars, some dark); gravity well = a long defensive name.
	var slots: Node = player.get_node("ItemSlots")
	slots.grant_offensive("machine_gun", Tuning.item_mg_rounds)
	slots.offensive_ammo = 97
	slots.grant_defensive("gravity_well")
	var health: Node = player.get_node("Health")
	health.take_hit(60.0)
	for i in 40:
		await get_tree().process_frame
	await _shot(dir, "hud_loaded")

	# swap to the longest offensive name (the fit test + READY + one big pip)
	slots.offensive_id = ""
	slots.grant_offensive("mothership", 1)

	# a spread of kills so the board sorts — victims attached so the kill FEED
	# has lines to print: one rival leads, a tie below, then the player scores
	# — pop + callout caught mid-flight
	var rivals: Array = []
	for c in GameState.combatants():
		if c != player:
			rivals.append(c)
	if rivals.size() >= 2:
		for i in 3:
			GameState.record_kill(rivals[0], player if i == 0 else rivals[1], true)
		GameState.record_kill(rivals[1], rivals[0], true)
	GameState.record_kill(player, rivals[0] if rivals.size() > 0 else null, true)
	for i in 8:
		await get_tree().process_frame
	await _shot(dir, "hud_kill_pop")
	for i in 60:
		await get_tree().process_frame
	await _shot(dir, "hud_settled")
	get_tree().quit()


func _shot(dir: String, name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join("%s.png" % name))
	print("shot %s" % name)
