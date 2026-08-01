extends Node3D
## Diegetic damage states (2026-08-01, HUD_SPEC §2): the saucer doesn't have a
## health bar in the world — it DETERIORATES. Four discrete states at health
## thresholds, each an escalation in SILHOUETTE and BRIGHTNESS so approximate
## health reads at range, with surface detail (scorch, cracks) as the close-up
## reward. Discrete toggles of pre-built elements, never mesh deformation —
## potato doctrine.
##
##   0 PRISTINE  — everything lit, clean hull.
##   1 LIGHT     — two of the four landing lights dead + the first scorch smear.
##   2 HEAVY     — half the rim-lamp belt dead, the survivors dropping out in
##                 irregular blinks (saucer_flair.gd reads state()), the beacon
##                 dead, both hardpoint racks knocked askew, dome cracks, more
##                 scorch, a thin smoke wisp.
##   3 CRITICAL  — all landing lights dead, the belt strobing unstably, the dome
##                 dark (the same dead-grey the EMP uses), heavy smoke, and the
##                 hull LISTING — a slow lean the body adds to its visual tilt.
##
## A component on the saucer body (sibling of Health), shared by player and
## rivals: your own state is your HUD, theirs is the ambient "that one's hurt"
## read the enemy floating bar complements. Critical doubles as the low-health
## juice cue (JUICE_SPEC §4.6) — one feature, two rents.
##
## Ownership lines, because three systems touch the same parts:
##   · rim lamps + beacon — saucer_flair.gd owns their per-frame visibility and
##     asks us for state(); we never touch them here.
##   · the dome — EMP blackout and this both write the SAME dead material as a
##     material_override, so overlap is a no-op; leaving critical repaints via
##     the body, which re-asserts an EMP's blackout itself.
##   · marks/smoke/lights/mount-tilt — ours alone. Marks live under `DamageFX`
##     (ArtPipeline.SKIP_IN_HULL: soot never takes identity paint).

const SaucerHulls := preload("res://scripts/saucer_hulls.gd")

var _state := 0
var _t := 0.0
var _list := 0.0          # eased 0..1 into the critical lean
var _list_axis := 0.0     # which way it lists — rolled once per critical entry
var _fx: Node3D = null    # DamageFX under Visual; wiped by hull rebuilds
var _wisp: CPUParticles3D
var _smoke: CPUParticles3D
var _dome: MeshInstance3D = null

@onready var body: Node3D = get_parent()
@onready var _health: Node = body.get_node_or_null("Health")
@onready var _visual: Node3D = body.get_node_or_null("Visual")


func _ready() -> void:
	_wisp = _make_smoke(Tuning.damage_smoke_wisp, 0.16, 1.6)
	add_child(_wisp)
	_smoke = _make_smoke(Tuning.damage_smoke_heavy, 0.26, 3.2)
	add_child(_smoke)
	if _health != null:
		_health.health_changed.connect(_on_health)


## The one number everyone else reads (saucer_flair's lamp behaviour, tests).
func state() -> int:
	return _state


## The critical list, in radians, added by the body on top of its wobble/tumble/
## EMP-keel compose — pitch and roll only, never yaw (facing IS the aim).
func list_rot() -> Vector3:
	if _list <= 0.001:
		return Vector3.ZERO
	# a lean that breathes: mostly constant with a slow sway, so it reads as
	# "barely holding altitude" rather than as a new wobble
	var amp := deg_to_rad(Tuning.damage_list_deg) * _list \
			* (0.8 + 0.2 * sin(TAU * 0.45 * _t))
	return Vector3(amp * cos(_list_axis), 0.0, amp * sin(_list_axis))


func _on_health(h: float) -> void:
	var mx: float = maxf(_health.max_health, 0.001)
	var frac := clampf(h / mx, 0.0, 1.0)
	var s := 0
	if frac <= Tuning.damage_critical_frac:
		s = 3
	elif frac <= Tuning.damage_heavy_frac:
		s = 2
	elif frac <= Tuning.damage_light_frac:
		s = 1
	if s == _state:
		return
	if s == 3 and _state < 3:
		_list_axis = randf() * TAU
	_state = s
	_apply()


func _process(delta: float) -> void:
	_t += delta
	_list = lerpf(_list, 1.0 if _state == 3 else 0.0,
			1.0 - exp(-Tuning.damage_list_lerp * delta))
	if _visual == null:
		return
	# a roster swap rebuilds the hull and wipes DamageFX, the hidden lights and
	# the mount tilt with it — the vanished marker node is how we notice
	if _state > 0 and (_fx == null or not is_instance_valid(_fx)):
		_apply()
	# the dome override is contested: any repaint_hull (cloak end, EMP end, a
	# hardpoint landing) replaces it with the palette's glass — re-assert. Writes
	# the same material object the EMP uses, so mid-EMP this changes nothing.
	if _state == 3 and _dome != null and is_instance_valid(_dome) \
			and _dome.material_override != SaucerHulls.dead_material():
		_dome.material_override = SaucerHulls.dead_material()
	# smoke follows the live hull only: not a hidden corpse waiting on respawn,
	# and never a cloaked saucer (a smoke column is a position broadcast)
	var show: bool = _visual.visible \
			and not (body.has_method("is_cloaked") and body.is_cloaked())
	var wisp_on: bool = _state == 2 and show
	if _wisp.emitting != wisp_on:
		_wisp.emitting = wisp_on
	var smoke_on: bool = _state == 3 and show
	if _smoke.emitting != smoke_on:
		_smoke.emitting = smoke_on


## Idempotent: sets every element it owns to the current state outright, so it
## doubles as the restore path (state 0 puts everything back) and as the
## re-assert after a hull rebuild.
func _apply() -> void:
	if _visual == null:
		return
	_ensure_fx()
	# landing lights: "a few dead lights" at light, none left at critical
	var lights := _visual.get_node_or_null("Lights")
	if lights != null:
		for i in 4:
			var lamp := lights.get_node_or_null("Light%d" % i) as MeshInstance3D
			if lamp == null:
				continue
			var dead: bool = _state >= 3 or (_state >= 1 and i % 2 == 0)
			if lamp.visible != not dead:
				lamp.visible = not dead
	# the racks get knocked askew at heavy — a real silhouette change, and it
	# reads on whatever item is mounted too
	var askew := deg_to_rad(Tuning.damage_mount_askew_deg) if _state >= 2 else 0.0
	var m_off := _visual.get_node_or_null(SaucerHulls.MOUNT_OFF) as Node3D
	if m_off != null:
		m_off.rotation = Vector3(-askew * 0.4, 0.0, -askew)
	var m_def := _visual.get_node_or_null(SaucerHulls.MOUNT_DEF) as Node3D
	if m_def != null:
		m_def.rotation = Vector3(askew * 0.7, 0.0, askew * 0.5)
	# the mark ladder: one smear, then cracks + more soot, then all of it
	_show_mark("Scorch0", _state >= 1)
	_show_mark("Scorch1", _state >= 2)
	_show_mark("Crack0", _state >= 2)
	_show_mark("Crack1", _state >= 2)
	_show_mark("Scorch2", _state >= 3)
	_show_mark("Crack2", _state >= 3)
	# the dome: dark at critical (asserted here AND per-frame — see _process),
	# restored by repaint the moment we leave, because under BLUE/REAL "no
	# override" is not a restore (same trap as the cloak's)
	_dome = _visual.get_node_or_null("Dome") as MeshInstance3D
	if _dome != null and _state < 3 \
			and _dome.material_override == SaucerHulls.dead_material():
		_dome.material_override = null
		if body.has_method("repaint_hull"):
			body.repaint_hull()


func _ensure_fx() -> void:
	if _fx != null and is_instance_valid(_fx):
		return
	_fx = Node3D.new()
	_fx.name = "DamageFX"    # ArtPipeline.SKIP_IN_HULL — painters prune it
	_visual.add_child(_fx)
	SaucerHulls.build_damage_marks(_fx)


func _show_mark(mark_name: String, on: bool) -> void:
	var mi := _fx.get_node_or_null(mark_name) as MeshInstance3D
	if mi != null and mi.visible != on:
		mi.visible = on


## Smoke, code-built like every other FX pool (PERFORMANCE.md): dark unshaded
## boxes drifting up. Global-space particles under a Node3D riding the body, so
## the column trails a moving saucer and stretches with speed for free.
func _make_smoke(amount: int, size: float, rate: float) -> CPUParticles3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.16, 0.16, 0.18)
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = amount
	p.lifetime = 1.1
	p.position = Vector3(0, 0.35, 0)
	p.spread = 24.0
	p.direction = Vector3.UP
	p.initial_velocity_min = rate * 0.6
	p.initial_velocity_max = rate
	p.gravity = Vector3(0, 1.5, 0)   # smoke accelerates upward, gently
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	p.mesh = mesh
	return p
