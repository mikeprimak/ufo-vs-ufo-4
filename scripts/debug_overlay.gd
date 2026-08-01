extends CanvasLayer
## Debug overlay autoload: perf readout toggled with F3 (debug_toggle).
## Upgraded 2026-07-31 from a bare FPS counter after Kansas showed graphical lag
## on the target machine (integrated graphics — PERFORMANCE.md): the point is to
## SAY where a slow frame goes, not just that it is slow.
##
## Reading it:
##   frame vs cpu — frame ms far above process+physics ms = the GPU is the
##     bottleneck (fill rate / full-screen passes); close together = scripts are.
##   draw calls   — node count cost. The night arenas are the baseline; if a
##     world doubles them, that world's prop discipline is the problem.
##   glow         — the blue world's one full-screen effect and the first
##     suspect on weak GPUs (Tuning.blue_glow_strength). F4 (debug_glow) flips
##     it LIVE on the current environment for an in-flight A/B.

## The reading guide, on the HUD itself — the person reading this overlay is
## mid-flight on the target machine, not next to the docs.
const HELP := """HOW TO READ:
· frame ms >> cpu ms  =  GPU-bound (glow / fill rate)
· frame ms ~= cpu ms  =  scripts are the cost
· worst = biggest frame hitch in the last second (stutter)
· draw calls: compare Kansas vs Sector 51 — big gap = prop count
· F4 flips glow live: if the jank dies, glow is the lag
· F5 cycles 3D render scale (sharpness for speed; HUD stays crisp)"""

## F5's ladder. 3D-only scaling: the 2D layer (HUD, menus) renders at native
## resolution regardless, so this trades world sharpness for fill rate and
## nothing else. Boot default is Tuning.render_scale.
## 0.6 added 2026-07-31 with the new default (PERFORMANCE_AUDIT item 2) — the
## ladder has to contain the value you ship at, or F5 can't A/B against it.
const SCALES := [1.0, 0.85, 0.7, 0.6, 0.5]

var _label: Label
var _worst := 0.0          # worst frame in the current 1s window
var _worst_shown := 0.0    # ...held from the last completed window
var _window := 0.0


func _ready() -> void:
	layer = 100
	visible = false
	# The potato dial (2026-07-31 doctrine): the root viewport outlives every
	# scene change, so setting it once at boot covers menu and arenas alike.
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = Tuning.render_scale
	_label = Label.new()
	_label.position = Vector2(8, 8)
	_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	var help := Label.new()
	help.position = Vector2(8, 130)
	help.text = HELP
	help.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	help.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	help.add_theme_constant_override("outline_size", 4)
	_label.add_child(help)   # child of the metrics label: hides with the overlay


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("debug_toggle"):
		visible = not visible
	if Input.is_action_just_pressed("debug_glow"):
		_toggle_glow()
	if Input.is_action_just_pressed("debug_scale"):
		_cycle_scale()
	if not visible:
		return
	_worst = maxf(_worst, delta)
	_window += delta
	if _window >= 1.0:
		_worst_shown = _worst
		_worst = 0.0
		_window = 0.0
	var cpu_process := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var cpu_physics := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var draws := RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var objects := RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var vram := RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	_label.text = "FPS %d   frame %.1f ms (worst %.1f)\ncpu process %.1f ms + physics %.1f ms\ndraw calls %d   prims %s   objects %d\nvram %d MB   glow %s (F4)   3D scale %d%% (F5)" % [
		Engine.get_frames_per_second(),
		delta * 1000.0, _worst_shown * 1000.0,
		cpu_process, cpu_physics,
		draws, _fmt_k(prims), objects,
		vram / 1048576, _glow_state(),
		roundi(get_viewport().scaling_3d_scale * 100.0),
	]


## Step the 3D render scale down the ladder (wrapping) — an in-flight A/B for
## the fill-rate half of the potato doctrine.
func _cycle_scale() -> void:
	var vp := get_viewport()
	var nearest := 0
	for i in SCALES.size():
		if absf(SCALES[i] - vp.scaling_3d_scale) < absf(SCALES[nearest] - vp.scaling_3d_scale):
			nearest = i
	vp.scaling_3d_scale = SCALES[(nearest + 1) % SCALES.size()]


## Flip glow on whatever Environment is live right now — an in-game A/B that
## needs no reload and no editor. Works in any arena that has one.
func _toggle_glow() -> void:
	var env := _current_env()
	if env != null:
		env.glow_enabled = not env.glow_enabled


func _glow_state() -> String:
	var env := _current_env()
	if env == null:
		return "n/a"
	return "ON" if env.glow_enabled else "OFF"


func _current_env() -> Environment:
	var world := get_viewport().find_world_3d()
	return world.environment if world != null else null


func _fmt_k(n: int) -> String:
	if n >= 1000000:
		return "%.1fM" % (n / 1000000.0)
	if n >= 1000:
		return "%dk" % (n / 1000)
	return str(n)
