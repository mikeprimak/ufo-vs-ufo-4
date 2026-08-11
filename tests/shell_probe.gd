extends Node
## PERMANENT SHELL PROBE (2026-07-29). The menu → arena → menu path had no test
## at all, and it broke twice without anything catching it, so this is the
## regression guard for the shell rather than for any one feature.
##
## What it asserts, and why each one is here:
##   · EVERY non-D-pad pad button starts the game. The face-button list kept
##     being wrong because it was a list; this walks all 16 indices.
##   · Pressing a menu button raises NO engine error. Menus change scene, and
##     doing that from inside input dispatch tore the menu out of the tree
##     mid-event — it threw "Cannot call method 'set_input_as_handled' on a null
##     value" on literally every pad select and nobody noticed for a day.
##   · The loaded arena has EXACTLY ONE WorldEnvironment and ONE DirectionalLight.
##     sector51.tscn ships a leftover daytime environment; the night builder
##     scanned the wrong node, found nothing, and added a second of each. Two
##     environments in one viewport is undefined — the arena was rolling a die
##     between its night sky and a stale day one on every single load.
##   · Loading twice in a session gives the same result as loading once (the
##     ArtPipeline material caches used to survive the scene they belonged to).
##
## Headless-safe: the luminance check and the PNGs only run with a real display.
## `Godot --headless --path . tests/shell_probe.tscn` → exit 0 on PASS.

const SettingsMenu := preload("res://scripts/settings_menu.gd")

const ROUNDS := 3
const SETTLE := 45          # frames to let an arena build and render

var _dir := ""
var _pass := 0
var _fail := 0
var _lums: Array[float] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_detach.call_deferred()


## Climb out of being the current scene, or the first change_scene_to_file frees
## the probe along with it.
func _detach() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.current_scene = null
	tree.root.add_child(self)
	_run()


func _ck(what: String, ok: bool, detail := "") -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("[shell_probe] FAIL %s %s" % [what, detail])


func _run() -> void:
	await _buttons()
	await _select_flow()
	await _settings_flow()
	await _frozen_transition()
	await _loads()
	print("[shell_probe] %s — %d/%d" % ["PASS" if _fail == 0 else "FAIL",
			_pass, _pass + _fail])
	get_tree().quit(1 if _fail > 0 else 0)


## Every button a pad can report, minus the four that have to keep navigating.
func _buttons() -> void:
	var nav := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
	var missed: Array[int] = []
	for b in 16:
		if nav.has(b):
			continue
		await _menu()
		_pad(b)
		await _frames(10)
		var cur: Node = get_tree().current_scene
		if cur == null or String(cur.name) == "MainMenu":
			missed.append(b)
	_ck("every_pad_button_selects", missed.is_empty(), "dead: %s" % str(missed))

	# ...and the D-pad must NOT select, or there is nothing left to navigate with
	await _menu()
	_pad(JOY_BUTTON_DPAD_DOWN)
	await _frames(10)
	var cur2: Node = get_tree().current_scene
	_ck("dpad_still_navigates",
			cur2 != null and String(cur2.name) == "MainMenu",
			"scene=%s" % (cur2.name if cur2 else "<null>"))


## The arena select screen (2026-07-31) sits between the menu and the match:
## START must land on it, and a select press on IT must load a real arena.
## The first entry is Sector 51, so this also leaves selected_arena on the
## default for the _loads rounds below.
func _select_flow() -> void:
	await _menu()
	_pad(JOY_BUTTON_A)
	await _frames(10)
	var cur: Node = get_tree().current_scene
	_ck("start_opens_arena_select",
			cur != null and String(cur.name) == "ArenaSelect",
			"scene=%s" % (cur.name if cur else "<null>"))
	if cur == null or String(cur.name) != "ArenaSelect":
		return
	_pad(JOY_BUTTON_A)          # first entry (SECTOR 51) has focus from frame one
	await _frames(SETTLE)
	cur = get_tree().current_scene
	_ck("select_press_loads_arena",
			cur != null and String(cur.name) != "ArenaSelect"
			and String(cur.name) != "MainMenu",
			"scene=%s" % (cur.name if cur else "<null>"))


## THE SETTINGS SCREEN (7.3, 2026-08-10). Three things, and the third is the one
## a human would never catch:
##   · the menu's second entry opens it and ESC comes back — the shell's newest
##     edge, and every other shell edge in this file broke at least once;
##   · a change reaches Tuning AND survives a reload from disk. Settings that
##     apply but don't persist (or persist but don't apply) both look fine for
##     exactly as long as you stay on the screen;
##   · EVERY DEFAULT IS AN OFFERED VALUE. The screen picks the nearest legal
##     option when it can't find the current one, which is the right behaviour for
##     a hand-edited save and a silent disaster for a default: change
##     `Tuning.render_scale` to a value the ladder doesn't contain and every
##     player who opens settings gets quietly moved off the shipping value.
## ⚑ It mutates the REAL user://save.cfg — the dev's own settings — so the whole
## thing is bracketed by a capture and restore.
func _settings_flow() -> void:
	for i in SettingsMenu.ROWS.size():
		var row: Dictionary = SettingsMenu.ROWS[i]
		var default_v: Variant = SaveData.default_of(row.id)
		var found := false
		for v in row.values:
			if typeof(v) == TYPE_BOOL:
				found = found or bool(v) == bool(default_v)
			else:
				found = found or is_equal_approx(float(v), float(default_v))
		_ck("default_offered_%s" % row.id, found,
				"Tuning default %s is not in the settings ladder" % str(default_v))

	await _menu()
	_pad(JOY_BUTTON_DPAD_DOWN)      # START GAME -> SETTINGS
	await _frames(4)
	_pad(JOY_BUTTON_A)
	await _frames(10)
	var cur: Node = get_tree().current_scene
	_ck("menu_opens_settings", cur != null and String(cur.name) == "Settings",
			"scene=%s" % (cur.name if cur else "<null>"))
	if cur == null or String(cur.name) != "Settings":
		return
	_action("ui_cancel")
	await _frames(10)
	cur = get_tree().current_scene
	_ck("settings_back_to_menu", cur != null and String(cur.name) == "MainMenu",
			"scene=%s" % (cur.name if cur else "<null>"))

	var saved: Dictionary = SaveData.settings.duplicate()
	SaveData.set_setting("aim_sensitivity", 1.6)
	_ck("setting_reaches_tuning", is_equal_approx(Tuning.aim_sensitivity, 1.6),
			"aim_sensitivity=%.2f" % Tuning.aim_sensitivity)
	SaveData.settings.clear()
	SaveData.load_data()
	_ck("setting_survives_reload",
			is_equal_approx(float(SaveData.get_setting("aim_sensitivity")), 1.6),
			"reloaded %s" % str(SaveData.get_setting("aim_sensitivity")))
	# an out-of-range value in the file must come back clamped, never applied
	SaveData.settings["aim_sensitivity"] = SaveData._validate("aim_sensitivity", 99.0)
	_ck("setting_clamped",
			float(SaveData.get_setting("aim_sensitivity")) <= Tuning.aim_sensitivity_max)
	SaveData.settings = saved
	SaveData.apply()
	SaveData.save_data()
	_best_results()


## BEST RESULTS (7.4; keyed on BANKED since H3). The rule is "more banked wins,
## and only a real improvement is announced", and every clause of it has a way
## to be wrong that looks fine: a first result must store, a worse one must not
## overwrite, an equal one must not either (or every replay would claim a
## record), and a 0-banked first match must store WITHOUT crowing about it.
## Bracketed by capture/restore like the settings block — this writes the dev's
## real save file.
func _best_results() -> void:
	var saved: Dictionary = SaveData.best_results.duplicate(true)
	var id := "res://tests/__probe_arena.tscn"
	SaveData.best_results.erase(id)

	_ck("best_absent_at_start", SaveData.best_for(id).is_empty())
	var first := SaveData.record_match(id, 0, 4)
	_ck("best_stores_first_result", int(SaveData.best_for(id).get("banked", -1)) == 0)
	_ck("best_zero_is_not_celebrated", not first)
	_ck("best_improvement_celebrated", SaveData.record_match(id, 5, 2))
	_ck("best_improvement_stored", int(SaveData.best_for(id).get("banked", -1)) == 5)
	_ck("best_rank_rides_along", int(SaveData.best_for(id).get("rank", -1)) == 2)
	_ck("best_worse_result_ignored", not SaveData.record_match(id, 3, 1))
	_ck("best_worse_did_not_overwrite",
			int(SaveData.best_for(id).get("banked", -1)) == 5,
			"banked=%s" % str(SaveData.best_for(id).get("banked")))
	_ck("best_equal_is_not_a_record", not SaveData.record_match(id, 5, 1))
	_ck("best_needs_a_player", not SaveData.record_match(id, 9, 0))
	SaveData.best_results.erase(id)
	SaveData.save_data()
	SaveData.load_data()
	_ck("best_survives_reload_absent", SaveData.best_for(id).is_empty())

	SaveData.best_results = saved
	SaveData.save_data()


## A hit-stop (2026-08-01 juice pass) drives Engine.time_scale down to a crawl,
## and Engine.time_scale is GLOBAL and survives a scene change. So a kill landing
## in the last tenth of a second of a match — which is exactly when kills land —
## could hand the results screen, or the next arena, a world running at 5%.
## GameState._leave_match clears it; this is the guard that says so, and it is in
## the shell probe rather than a juice test because the hazard is the TRANSITION.
func _frozen_transition() -> void:
	await _menu()
	Juice.hit_stop(30.0)          # a freeze that would never end on its own
	GameState.start_game()
	await _frames(SETTLE)
	_ck("hit_stop_cleared_by_transition", is_equal_approx(Engine.time_scale, 1.0),
			"time_scale=%.3f" % Engine.time_scale)
	Juice.reset()


## Load the arena repeatedly. Everything here has to be identical every round —
## the failures this guards against were all "the second one is different".
func _loads() -> void:
	for r in ROUNDS:
		await _menu()
		GameState.start_game()
		await _frames(SETTLE)
		var root: Node = get_tree().current_scene
		_ck("round%d_arena_loaded" % r,
				root != null and String(root.name) != "MainMenu",
				"scene=%s" % (root.name if root else "<null>"))
		if root == null:
			continue
		var envs := _count(root, "WorldEnvironment")
		var lights := _count(root, "DirectionalLight3D")
		_ck("round%d_one_environment" % r, envs == 1, "env=%d" % envs)
		_ck("round%d_one_sun" % r, lights == 1, "light=%d" % lights)
		# H9: the Harvest runs in every arena — exactly ONE bank column (two
		# would mean two drifting deposit points and a broken compass)
		var banks := get_tree().get_nodes_in_group("bank").size()
		_ck("round%d_one_bank" % r, banks == 1, "banks=%d" % banks)
		# 7.6: the coach is wired in the REAL player scene, not just in its own
		# probe — it teaches through the banner beside it, so a rename or a move
		# of either node silently un-teaches the whole game
		var players := get_tree().get_nodes_in_group("player")
		var coach: Node = null
		if not players.is_empty():
			coach = players[0].get_node_or_null("AimSystem/UI/Coach")
		var wired: bool = coach != null
		if coach != null:
			for part in ["_cargo", "_health", "_slots", "_intro"]:
				wired = wired and coach.get(part) != null
		_ck("round%d_coach_wired" % r, wired,
				"coach=%s" % ("missing" if coach == null else "unwired"))
		if not _headless():
			_ck("round%d_camera_current" % r,
					get_viewport().get_camera_3d() != null)
			_lums.append(_luminance())
	if _lums.size() >= 2:
		var lo: float = _lums.min()
		var hi: float = _lums.max()
		# a black screen is lum ~0; a DIFFERENT screen is a big spread
		_ck("frame_is_lit", lo > 0.02, "min lum=%.4f" % lo)
		_ck("every_load_looks_the_same", hi - lo < 0.04,
				"spread %.4f over %s" % [hi - lo, str(_lums)])


# ---------------------------------------------------------------- plumbing ---

func _menu() -> void:
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	await _frames(8)


func _pad(index: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = index
		e.pressed = down
		Input.parse_input_event(e)


## ESC / B, without caring which device is bound to it.
func _action(name: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = name
		e.pressed = down
		Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _luminance() -> float:
	var img := get_viewport().get_texture().get_image()
	if _dir != "":
		img.save_png("%s/shell_r%d.png" % [_dir, _lums.size()])
	var acc := 0.0
	var n := 0
	for y in range(0, img.get_height(), 8):
		for x in range(0, img.get_width(), 8):
			var c := img.get_pixel(x, y)
			acc += c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			n += 1
	return acc / maxf(float(n), 1.0)


## ⚑ SUBVIEWPORTS ARE NOT DESCENDED INTO (2026-08-01). The rule this counts for
## is "two WorldEnvironments / two suns in ONE viewport is undefined" — the bug
## it caught was the arena rolling a die between its night sky and a stale day
## one. A SubViewport with `own_world_3d` is a different world by construction,
## so its contents cannot participate in that. The results screen's 3D saucer
## portrait carries its own key and fill light, and without this the probe would
## report three suns in every arena and fail on a correct build.
func _count(root: Node, cls: String) -> int:
	var n := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.is_class(cls):
			n += 1
		if node is SubViewport:
			continue
		for c in node.get_children():
			stack.append(c)
	return n
