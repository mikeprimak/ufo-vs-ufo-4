extends Node3D
## WORST-CASE STRESS BENCH — PERFORMANCE_AUDIT.md item 3 (2026-07-31).
##
## The audit found the project had no way to reproduce the frame that actually
## decides whether this game holds up on the potato: all six saucers converged
## in ONE place, every pool saturated, heavy ordnance live, over the densest
## loot cluster in the arena. arena_test/kansas_test spawn a roster but never
## force convergence or saturation, so they measure a calm frame and tell you
## nothing about the worst one.
##
## The doctrine is HEADROOM, not a passing average (PERFORMANCE.md ⚑): "I don't
## want to be optimizing at the threshold of performance, I want to design for
## well below the threshold." So this bench reports WORST FRAME first and treats
## average FPS as the footnote. A bench that averages 60 and spikes to 40 ms is
## over budget and this readout is built to say so.
##
## ⚑ RUN IT WINDOWED, NOT HEADLESS. Headless returns 0 for every
## RENDERING_INFO_*, so draw calls and frame time are meaningless there — a
## headless run of this scene only proves it doesn't crash. The readout says so
## on screen rather than quietly printing zeroes.
##
## Keys:  1-5 swap arena (reloads)  ·  F3 normal overlay  ·  F5 render-scale
##        ladder  ·  SPACE pause the automation and fly it yourself
##
## Everything is built in code so the arena is swappable from one static — the
## .tscn is deliberately just this script on a bare Node3D.

const ARENAS := [
	{"name": "Kansas — BLUE palette", "path": "res://scenes/arena/kansas.tscn"},
	{"name": "Groom Lake — REAL palette", "path": "res://scenes/arena/nevada.tscn"},
	{"name": "Green River — REAL palette", "path": "res://scenes/arena/farmland.tscn"},
	{"name": "Sector 51 — NIGHT palette", "path": "res://scenes/arena/sector51.tscn"},
	{"name": "The Crucible — NIGHT palette", "path": "res://scenes/arena/crucible.tscn"},
]

const PLAYER_SCENE := preload("res://scenes/player/player_ufo.tscn")
const RIVAL_SCENE := preload("res://scenes/rivals/rival_ufo.tscn")
const CHASE_CAM := preload("res://scripts/chase_camera.gd")

## The heavy half of the arsenal, cycled through the player's one offensive
## slot. Ordered worst-first so the expensive ones are what you see if you only
## watch the bench for ten seconds.
const OFFENSIVE := ["mothership", "drone_swarm", "scatter", "radial",
		"missile", "sniper", "machine_gun"]
## Defensive rotation, led by the two biggest additive footprints the audit
## measured (the gravity-well line sheet and the 28 overlapping plasma puffs).
const DEFENSIVE := ["gravity_well", "plasma_trail", "mine", "shield",
		"boost", "decoy", "emp", "cloak"]

const RIVAL_IDS := ["mothership", "scout", "interceptor", "harvester", "classic"]

const CLUSTER_R := 26.0     # rivals start this close — converged from frame one
const SWAP_S := 2.0         # seconds between item-slot rotations
const DEPLOY_S := 1.5       # seconds between defensive deploys (PULSED, never held)
const REPORT_S := 5.0       # console summary interval
const TURN := 0.30          # gentle constant yaw so the whole loot cluster sweeps through view

## Survives reload_current_scene(), which is how the number keys swap arena.
static var arena_index := 0

var _arena: Node3D
var _player: CharacterBody3D
var _label: Label
var _auto := true

var _t := 0.0
var _swap_cd := 0.0
var _deploy_cd := 0.0
var _report_cd := REPORT_S
var _release_defensive := false
var _off_i := 0
var _def_i := 0

# rolling window
var _worst := 0.0
var _worst_shown := 0.0
var _frames := 0
var _sum := 0.0
var _avg_shown := 0.0
# whole-run worst, which is the number that actually matters
var _worst_ever := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# scriptable A/Bs: `-- <n>` after the scene picks the arena without a keypress
	# (e.g. `godot tests/stress_test.tscn --quit-after 2100 -- 3` benches Sector 51)
	var user_args := OS.get_cmdline_user_args()
	if user_args.size() > 0 and user_args[0].is_valid_int():
		arena_index = int(user_args[0])
	# ⚑ `-- <n> uncapped` TURNS VSYNC OFF, AND WITHOUT IT THIS BENCH CANNOT SEE A
	# FILL-RATE CHANGE AT ALL (2026-08-10, ROADMAP 7.5). Vsync pins a healthy frame
	# at 16.7 ms, so every measurement of anything CHEAPER than the frame budget
	# reads as exactly 16.7 — which is why PERFORMANCE_AUDIT item 2 recorded that
	# dropping `render_scale` "measured nothing on this machine". It measured
	# nothing because the instrument was capped, not because the change was free.
	# Uncapped, `avg` becomes the true cost of a frame and the headroom the potato
	# doctrine actually asks about ("design for well below the threshold") is
	# finally a number you can read.
	if user_args.has("uncapped"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print("[stress] VSYNC OFF — avg is now true frame cost, not the 60 fps cap")
	# `-- <n> uncapped scale=1.0` benches a render scale without a keypress, so the
	# fill-rate question item 2 could never answer is now a scriptable A/B.
	for arg in user_args:
		if arg.begins_with("scale="):
			Tuning.render_scale = clampf(float(arg.trim_prefix("scale=")), 0.25, 2.0)
			get_viewport().scaling_3d_scale = Tuning.render_scale
			print("[stress] render_scale forced to %.2f" % Tuning.render_scale)
	# the bench needs slots that never run dry — this is a measurement rig, not
	# a balance test, and an empty slot measures nothing
	Tuning.dev_infinite_items = true

	var entry: Dictionary = ARENAS[arena_index % ARENAS.size()]
	# added FIRST and synchronously: the arena declares the palette in its
	# _enter_tree, and every saucer/pickup _ready after this depends on that
	# having already happened (ArtPipeline.palette is a static that outlives
	# scene changes — an arena that hasn't declared yet inherits the last world)
	_arena = (load(entry.path) as PackedScene).instantiate()
	add_child(_arena)

	_spawn_saucers()
	_build_readout()

	print("[stress] %s — 6 saucers converged at the centre cluster, heavy " % entry.name,
			"ordnance on rotation. WORST FRAME is the number to read.")
	if DisplayServer.get_name() == "headless":
		print("[stress] HEADLESS: rendering counters are all zero here. ",
				"This run only proves the bench builds and doesn't crash — ",
				"run it windowed for real numbers.")


## Player at the middle of the arena (every arena puts its densest, most
## contested loot there) with the rivals ringed tight around it, so convergence
## is the STARTING state instead of something you wait for.
func _spawn_saucers() -> void:
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.global_position = _spawn_at(Vector2.ZERO, 14.0)

	var cam := Camera3D.new()
	cam.set_script(CHASE_CAM)
	cam.target_path = _player.get_path()
	add_child(cam)
	cam.make_current()

	var rivals := Node3D.new()
	rivals.name = "Rivals"
	add_child(rivals)
	for i in RIVAL_IDS.size():
		var r: Node3D = RIVAL_SCENE.instantiate()
		r.saucer_id = RIVAL_IDS[i]
		rivals.add_child(r)
		var a := TAU * float(i) / float(RIVAL_IDS.size())
		r.global_position = _spawn_at(
				Vector2(cos(a), sin(a)) * CLUSTER_R, 15.0)


## Arena-agnostic placement: free_spawn nudges off anything solid where the
## arena offers it (Sector 51 doesn't), otherwise ride the terrain.
func _spawn_at(xz: Vector2, height: float) -> Vector3:
	if _arena.has_method("free_spawn"):
		var p: Vector3 = _arena.free_spawn(xz)
		p.y = maxf(p.y, _arena.ground_height(xz.x, xz.y) + height)
		return p
	return Vector3(xz.x, _arena.ground_height(xz.x, xz.y) + height, xz.y)


func _build_readout() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 99
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(8, 300)
	_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_label.add_theme_constant_override("outline_size", 5)
	layer.add_child(_label)


func _process(delta: float) -> void:
	_t += delta
	_sample(delta)
	if _auto and not GameState.match_over:
		_drive(delta)
	_paint()


## Hold the trigger, sweep the nose, and rotate the slots. The rivals need no
## driving — their own AI converges on the player, which is the point.
func _drive(delta: float) -> void:
	Input.action_press("fire_gun")
	Input.action_press("aim_right", TURN)

	# defensive is PULSED, never held: _deploy_defensive runs per press and with
	# dev_infinite_items the slot never empties, so holding it would spew a mine
	# every frame — that isn't the worst case, it's a leak wearing its costume.
	if _release_defensive:
		Input.action_release("defensive")
		_release_defensive = false
	_deploy_cd -= delta
	if _deploy_cd <= 0.0:
		_deploy_cd = DEPLOY_S
		Input.action_press("defensive")
		_release_defensive = true

	_swap_cd -= delta
	if _swap_cd <= 0.0:
		_swap_cd = SWAP_S
		_rotate_items()


func _rotate_items() -> void:
	var slots := _player.get_node_or_null("ItemSlots")
	if slots == null:
		return
	var off: String = OFFENSIVE[_off_i % OFFENSIVE.size()]
	_off_i += 1
	slots.grant_offensive(off, 99)
	var def: String = DEFENSIVE[_def_i % DEFENSIVE.size()]
	_def_i += 1
	slots.grant_defensive(def)


func _sample(delta: float) -> void:
	_worst = maxf(_worst, delta)
	_worst_ever = maxf(_worst_ever, delta)
	_sum += delta
	_frames += 1
	_report_cd -= delta
	if _report_cd > 0.0:
		return
	_report_cd = REPORT_S
	_worst_shown = _worst
	_avg_shown = _sum / maxf(float(_frames), 1.0)
	_worst = 0.0
	_sum = 0.0
	_frames = 0
	print("[stress] worst %.1f ms (run worst %.1f) | avg %.1f ms (%.0f fps) | %s" % [
			_worst_shown * 1000.0, _worst_ever * 1000.0,
			_avg_shown * 1000.0, 1.0 / maxf(_avg_shown, 0.0001), _counters()])


func _counters() -> String:
	return "draws %d  prims %d  objects %d  vram %d MB" % [
		RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		RenderingServer.get_rendering_info(
				RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576,
	]


func _paint() -> void:
	var draws := RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var arena_name: String = ARENAS[arena_index % ARENAS.size()].name
	_label.text = "STRESS BENCH — %s%s\n" % [
			arena_name, "" if _auto else "   [AUTOMATION PAUSED]"]
	# worst first, on purpose: the doctrine is headroom, not a passing average
	_label.text += "WORST FRAME  %.1f ms this 5s   |   %.1f ms all run\n" % [
			_worst_shown * 1000.0, _worst_ever * 1000.0]
	_label.text += "avg %.1f ms (%.0f fps)   draw calls %d\n" % [
			_avg_shown * 1000.0, 1.0 / maxf(_avg_shown, 0.0001), draws]
	_label.text += "cpu %.1f ms + physics %.1f ms   3D scale %d%%\n" % [
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			roundi(get_viewport().scaling_3d_scale * 100.0)]
	_label.text += "slot: %s / %s\n" % [
			OFFENSIVE[(_off_i - 1) % OFFENSIVE.size()] if _off_i > 0 else "-",
			DEFENSIVE[(_def_i - 1) % DEFENSIVE.size()] if _def_i > 0 else "-"]
	_label.text += "1-5 arena · SPACE %s automation · F3 overlay · F5 scale" % [
			"pause" if _auto else "resume"]
	if DisplayServer.get_name() == "headless":
		_label.text += "\n(headless: counters are zero, run windowed)"


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_SPACE:
		_auto = not _auto
		if not _auto:
			Input.action_release("fire_gun")
			Input.action_release("aim_right")
			Input.action_release("defensive")
		return
	var n := key.physical_keycode - KEY_1
	if n >= 0 and n < ARENAS.size():
		arena_index = n
		# release everything first: held actions outlive a scene reload and the
		# next arena would boot with the trigger already down
		Input.action_release("fire_gun")
		Input.action_release("aim_right")
		Input.action_release("defensive")
		get_tree().paused = false
		get_tree().reload_current_scene()


func _exit_tree() -> void:
	Input.action_release("fire_gun")
	Input.action_release("aim_right")
	Input.action_release("defensive")
	Tuning.dev_infinite_items = false
