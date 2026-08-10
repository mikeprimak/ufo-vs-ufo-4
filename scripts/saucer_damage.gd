extends Node3D
## Diegetic damage states (2026-08-01, HUD_SPEC §2): the saucer doesn't have a
## health bar in the world — it DETERIORATES. Four discrete states at health
## thresholds, each an escalation in SILHOUETTE and BRIGHTNESS so approximate
## health reads at range, with surface detail (scorch, cracks) as the close-up
## reward. Discrete toggles of pre-built elements, never mesh deformation —
## potato doctrine.
##
##   0 PRISTINE  — everything lit, clean hull, antenna up, dish sweeping.
##   1 LIGHT     — two of the four landing lights dead + the first scorch smear.
##   2 HEAVY     — half the rim-lamp belt dead and the survivors dropping out in
##                 irregular blinks (saucer_flair.gd reads state()), the beacon
##                 dead, THE ANTENNA BENT OVER, THE SCANNER DISH SEIZED mid-sweep
##                 and knocked askew, dome cracks, more scorch, a thin smoke wisp.
##   3 CRITICAL  — all landing lights dead, the belt strobing unstably, the dome
##                 dark (the same dead-grey the EMP uses), THE ANTENNA SNAPPED
##                 OFF above the stub (the beacon ball goes with it), THE DISH
##                 HANGING off its post and dead grey, heavy smoke, and the hull
##                 LISTING — a slow lean the body adds to its visual tilt.
##
## ⚑ THE GREEBLES ARE WHERE THE DAMAGE SHOWS (2026-08-01 user ask: "add anything
## to the antenna and dish in terms of damage graphics"). That is not decoration:
## the mast and the dish ARE the forward tell since the canopy brow was removed
## (CLAUDE.md, saucer_hulls rule 1), so they are the two parts a player already
## reads every time they look at a saucer — bending one and dropping the other is
## a silhouette change landing on the exact pixels the eye is already on. It is
## also HUD_SPEC §2's own wording for the heavy state ("bent antenna"). The tell
## SURVIVES both states, which is the constraint: a bent mast and a hanging dish
## still say front-smooth / back-cluttered, and the critical stub still sits on
## the back-left quarter. Damage never costs you the ability to read a heading.
##
## A component on the saucer body (sibling of Health), shared by player and
## rivals: your own state is your HUD, theirs is the ambient "that one's hurt"
## read the enemy floating bar complements. Critical doubles as the low-health
## juice cue (JUICE_SPEC §4.6) — one feature, two rents.
##
## Ownership lines, because three systems touch the same parts:
##   · rim lamps + beacon — saucer_flair.gd owns their per-frame VISIBILITY and
##     asks us for state(); we never touch those flags here. We do move the mast
##     and beacon TRANSFORMS, which flair never touches. Two writers, no overlap.
##   · the dome and the dish — EMP blackout and this both write the SAME dead
##     material as a material_override, so overlap is a no-op; leaving critical
##     repaints via the body, which re-asserts an EMP's blackout itself.
##   · marks/smoke/landing lights/greeble transforms — ours alone. Marks live
##     under `DamageFX` (ArtPipeline.SKIP_IN_HULL: soot never takes identity paint).

const SaucerHulls := preload("res://scripts/saucer_hulls.gd")

## The mast's root on the hull, and the axis it folds over. Both fall straight
## out of saucer_hulls._flair: the greebles sit on the back diagonal at q 0.64,
## the mast cylinder is 0.5 tall centred at y 0.27, so its foot is y 0.02. The
## axis is up × outward, which tips the antenna OUTWARD off the hull rather than
## into the dome — a mast folded inward would clip the canopy.
const MAST_PIVOT := Vector3(-0.64, 0.02, 0.64)
const MAST_AXIS := Vector3(0.7071, 0.0, 0.7071)
const MAST_HALF := 0.25          # half the mast's height — how far the stub's centre drops

var _state := 0
var _t := 0.0
var _list := 0.0          # eased 0..1 into the critical lean
var _list_axis := 0.0     # which way it lists — rolled once per critical entry
var _fx: Node3D = null    # DamageFX under Visual; wiped by hull rebuilds
var _wisp: CPUParticles3D
var _smoke: CPUParticles3D
var _dark: Array[MeshInstance3D] = []   # parts currently wearing the dead-grey override

@onready var body: Node3D = get_parent()
@onready var _health: Node = body.get_node_or_null("Health")
@onready var _visual: Node3D = body.get_node_or_null("Visual")


func _ready() -> void:
	# the wisp sits over the bent mast, the column over the middle: at heavy the
	# smoke points at the part that just broke, at critical the whole craft is gone
	_wisp = _make_smoke(Tuning.damage_smoke_wisp, 0.16, 1.6, Vector3(-0.5, 0.3, 0.55))
	add_child(_wisp)
	_smoke = _make_smoke(Tuning.damage_smoke_heavy, 0.26, 3.2, Vector3(0, 0.35, 0.15))
	add_child(_smoke)
	if _health != null:
		_health.health_changed.connect(_on_health)


## The one number everyone else reads (saucer_flair's lamp/beacon/dish behaviour,
## and the tests).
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


## H4 (HARVEST_SPEC §5.1): the ladder reads BROKEN NOTCHES, not a health
## fraction — the four damage states map 1:1 onto the four bar segments, so
## the states ARE the notches made visible, the ladder is correctly one-way
## for free (notches never un-break), and the ship can never visually repair
## as the bar shrinks. The old damage_*_frac thresholds are dormant dials.
## Falls back to notch state 0 on a Health without notches (test dummies).
func _on_health(_h: float) -> void:
	var s: int = 0
	if "notches_broken" in _health:
		s = clampi(_health.notches_broken, 0, 3)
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
	# the greeble transforms with it — the vanished marker node is how we notice
	if _state > 0 and _fx_lost():
		_apply()
	# the dead-grey overrides are contested: any repaint_hull (cloak end, EMP end,
	# a profile swap) replaces them with the palette's material — re-assert. This
	# writes the same material object the EMP uses, so mid-EMP it changes nothing.
	if _state == 3:
		for mi in _dark:
			if is_instance_valid(mi) and mi.material_override != SaucerHulls.dead_material():
				mi.material_override = SaucerHulls.dead_material()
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
	_apply_greebles()
	# the mark ladder: one smear, then cracks + more soot, then all of it
	_show_mark("Scorch0", _state >= 1)
	_show_mark("Scorch1", _state >= 2)
	_show_mark("Crack0", _state >= 2)
	_show_mark("Crack1", _state >= 2)
	_show_mark("Scorch2", _state >= 3)
	_show_mark("Crack2", _state >= 3)
	_apply_dark()


## The antenna and the dish — the two greebles, and the whole of the user's ask.
## Every move is a TRANSFORM off the part's pristine one (cached in a meta on the
## node itself, so a hull rebuild's fresh nodes re-cache their own pristine and a
## second _apply on the same nodes never compounds a bend).
func _apply_greebles() -> void:
	var flair := _visual.get_node_or_null("Flair")
	if flair == null:
		return
	# ANTENNA. Straight while pristine/light, folded over at heavy, and at
	# critical folded AND snapped: the mast shrinks to a stub and the beacon ball
	# goes with the missing top (saucer_flair hides both balls off state()).
	var bend := deg_to_rad(Tuning.damage_mast_bend_deg) if _state >= 2 else 0.0
	var fold := Basis(MAST_AXIS, bend)
	for part_name in ["Mast", "Tip", "TipOff"]:
		var mi := flair.get_node_or_null(part_name) as Node3D
		if mi == null:
			continue
		var t0 := _pristine(mi)
		if part_name == "Mast" and _state >= 3:
			# snap: keep the foot, drop the top. Scaling about the part's own
			# centre would sink it into the hull, so the centre rises to match.
			var f: float = Tuning.damage_mast_stub
			t0 = Transform3D(t0.basis.scaled(Vector3(1.0, f, 1.0)),
					t0.origin - Vector3(0.0, MAST_HALF * (1.0 - f), 0.0))
		mi.transform = Transform3D(fold * t0.basis,
				MAST_PIVOT + fold * (t0.origin - MAST_PIVOT))
	# SCANNER DISH. At heavy it stops sweeping (saucer_flair reads state() and
	# skips the rotate) and sits knocked off true — a sweep that stopped mid-arc
	# reads as broken equipment in a way a still-level dish never would. At
	# critical it hangs off the post, and goes dead grey with the dome below.
	var dish := flair.get_node_or_null("DishPivot/Dish") as Node3D
	if dish != null:
		var d0 := _pristine(dish)
		var tilt := 0.0
		var drop := 0.0
		if _state >= 3:
			tilt = Tuning.damage_dish_droop_deg
			drop = 0.05
		elif _state >= 2:
			tilt = Tuning.damage_dish_askew_deg
			drop = 0.02
		dish.transform = Transform3D(
				d0.basis * Basis.from_euler(Vector3(deg_to_rad(tilt), 0.0,
						deg_to_rad(tilt * 0.45))),
				d0.origin - Vector3(0.0, drop, 0.0))


## The lit parts that go dead grey at critical: the dome (HUD_SPEC's "dome
## dark") and the dish's standby lamp with it — a craft whose scanner is hanging
## off should not still have it glowing. Restoring CLEARS the override and then
## repaints, because under BLUE/REAL "no override" is not a restore (the same
## trap the cloak's restore hit on 2026-07-29).
func _apply_dark() -> void:
	var want: Array[MeshInstance3D] = []
	if _state >= 3:
		for path in ["Dome", "Flair/DishPivot/Dish"]:
			var mi := _visual.get_node_or_null(path) as MeshInstance3D
			if mi != null:
				want.append(mi)
	var restored := false
	for mi in _dark:
		if is_instance_valid(mi) and not want.has(mi) \
				and mi.material_override == SaucerHulls.dead_material():
			mi.material_override = null
			restored = true
	_dark = want
	for mi in _dark:
		mi.material_override = SaucerHulls.dead_material()
	if restored and body.has_method("repaint_hull"):
		body.repaint_hull()


## A part's transform as the hull built it. Stored on the node the first time we
## touch it — and the first touch is always pristine, because this file is the
## only writer and a hull rebuild hands us brand-new nodes.
func _pristine(n: Node3D) -> Transform3D:
	if not n.has_meta("pristine_xform"):
		n.set_meta("pristine_xform", n.transform)
	return n.get_meta("pristine_xform") as Transform3D


## ⚑ "STILL VALID" IS NOT "STILL OURS". `SaucerHulls._discard` removes a node
## from the tree AND THEN queue_frees it, so for the rest of the frame the old
## DamageFX is a perfectly valid orphan — an `is_instance_valid` check alone
## sails straight past a hull rebuild and the marks never come back (caught by
## _probe_damage). The parent is the real question.
func _fx_lost() -> bool:
	return _fx == null or not is_instance_valid(_fx) or _fx.get_parent() != _visual


func _ensure_fx() -> void:
	if not _fx_lost():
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
func _make_smoke(amount: int, size: float, rate: float, at: Vector3) -> CPUParticles3D:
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
	p.position = at
	p.spread = 24.0
	p.direction = Vector3.UP
	p.initial_velocity_min = rate * 0.6
	p.initial_velocity_max = rate
	p.gravity = Vector3(0, 1.5, 0)   # smoke accelerates upward, gently
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	p.mesh = mesh
	return p
