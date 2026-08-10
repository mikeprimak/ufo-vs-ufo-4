extends Node
## Windowed render harness for the MATCH BEATS (2026-08-01) — the start card,
## the FINAL COUNTDOWN (added the same day the warning was built) and the
## results-screen assembly. Run WINDOWED: headless never calls `_draw`,
## so this is the only way either beat's pixels get looked at rather than
## assumed. PNGs land in the dir given as the first user arg.
##
##   Godot --path . tests/_shot_beats.tscn -- <outdir>
##
## The intro is replayed by re-emitting `match_started` once the arena has
## settled — the same signal and the same code path the real start uses, just
## without the build stall sitting in the middle of the frames being judged.

## seconds into the card: the fly-in, then one frame on each of 3 · 2 · 1 · GO!,
## then the tail. The countdown beats live in match_intro.gd as fractions.
const INTRO_SHOTS := [0.25, 0.98, 1.78, 2.58, 3.62, 4.05]
const END_SHOTS := [0.02, 0.16, 0.40, 0.72, 1.30]           # seconds into the results screen
## The final countdown is driven straight off GameState.match_time_left, so the
## harness just parks the clock at each interesting value and shoots: the banner
## landing at 10, the clock mid-swell, and two of the big numerals.
const WARN_SHOTS := [10.0, 9.6, 7.2, 4.85, 2.6, 1.2]

var _dir := "."


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	var scene: Node = (load("res://tests/arena_test.tscn") as PackedScene).instantiate()
	add_child(scene)
	for i in 120:
		await get_tree().process_frame
	await _intro()
	await _warning()
	await _results()
	get_tree().quit()


func _intro() -> void:
	GameState.match_started.emit()
	var t := 0.0
	var next := 0
	while next < INTRO_SHOTS.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= INTRO_SHOTS[next]:
			await _shot("intro_%02d" % next)
			next += 1


## THE LAST TEN SECONDS. `match_clock_hold` has to be cleared by hand — the real
## clock is still holding at full while the intro plays, and match_intro.gd
## refuses to open the warning card during the count-in on purpose.
func _warning() -> void:
	# let the start card finish first — one canvas, and the intro owns it while
	# it is up (a real match can never have both, the round is 2 minutes long)
	for i in 40:
		await get_tree().process_frame
	GameState.match_clock_hold = 0.0
	for i in WARN_SHOTS.size():
		GameState.match_time_left = WARN_SHOTS[i]
		GameState.changed.emit()
		# two frames: one for the card to notice the window, one to draw it
		await get_tree().process_frame
		await get_tree().process_frame
		await _shot("warn_%02d" % i)
	GameState.match_time_left = 60.0          # out of the window before the results run


## ⚑ The results screen WRITES a best result now (7.4), to the dev's real
## save.cfg. The arena's record is cleared first so the NEW ARENA BEST line is
## actually in these shots — it is a state that needs looking at, and otherwise
## it would appear or not depending on how well somebody last played — and the
## whole save is put back at the end.
func _results() -> void:
	var saved: Dictionary = SaveData.best_results.duplicate(true)
	var scene := get_tree().current_scene
	if scene != null:
		SaveData.best_results.erase(scene.scene_file_path)
	await _results_body()
	SaveData.best_results = saved
	SaveData.save_data()


func _results_body() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	var rivals: Array = []
	for c in GameState.combatants():
		if c != player:
			rivals.append(c)
	# a real board to print, and a LOSS — the losing tint is the harder read of
	# the two (the winning one is green on a dark wash; red is what has to work)
	if rivals.size() >= 2:
		for i in 4:
			GameState.record_kill(rivals[0], player, true)
		GameState.record_kill(rivals[1], rivals[0], true)
	GameState.record_kill(player, rivals[0] if not rivals.is_empty() else null, true)
	GameState.match_time_left = 0.01          # let the clock end it for real
	for i in 6:
		await get_tree().process_frame
	var t := 0.0
	var next := 0
	while next < END_SHOTS.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= END_SHOTS[next]:
			await _shot("end_%02d" % next)
			next += 1


func _shot(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join("%s.png" % name))
	print("shot %s" % name)
