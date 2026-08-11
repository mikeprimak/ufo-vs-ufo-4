extends Node
## Cloak — defensive slot item (4.4, WEAPONS_SPEC §3.4): the saucer becomes
## invisible to other players.
##
## 2026-07-28 USER RULING (second pass, supersedes the timerless version):
## "Cloak should NOT disappear when you take damage. It should last 20 sec, or
## disappear when you first fire." So there are exactly two ends now:
##   · the CLOCK — Tuning.cloak_s, 20 s, running down whatever you do;
##   · you FIRE — the consume_offensive chokepoint calls notify_fire(), so every
##     weapon breaks it without any weapon knowing cloaks exist. (The old §3.4
##     "half-visible for 0.4s per shot" reveal stays deleted: firing doesn't dim
##     you, it uncloaks you outright.)
## DAMAGE NO LONGER REVEALS YOU — that hook is gone. A cloak still doesn't phase
## you out, so flying through a stream of fire you couldn't see coming still
## hurts; it just doesn't switch the lights on any more. The item is a 20-second
## window to be somewhere else, and the only thing that spends it early is
## choosing to shoot from inside it.
##
## "Invisible" is two things at once:
##   render — a cloaked RIVAL is gone outright; the cloaked PLAYER stays a
##   SEMI-TRANSPARENT ghost of itself (you must still fly the thing); the blob
##   shadow hides with it;
##   senses — AI targeting, the aim assist, and missile retargeting all skip
##   any body whose is_cloaked() is true (their edits, this contract).
## Rams, swipes, and the beam still work — a cloak hides you, it doesn't phase
## you out. Ends early on wreck.
##
## 2026-07-27 REBUILD (user report: "when cloaked, to me my ufo should appear
## semi transparent"). It didn't, and couldn't: the old version drove
## GeometryInstance3D.transparency, which is documented as having NO EFFECT in
## the Compatibility renderer — and project.godot ships gl_compatibility. So
## the player's ghost was a silent no-op on the target hardware. This version
## uses a real ghost MATERIAL, which every renderer honours, and the ghost is
## tinted with the saucer's identity colour so your cloaked self reads as YOU
## rather than as a glass blob.
##
## ⚑ ONE SHELL, NOT NINE GHOSTS (2026-07-31 user report: "it simply makes all the
## individual pieces of the ufo model transparent, but it becomes visible they
## are all pieces — you can see the nose through the back of the dome. How do you
## make it look unified even when transparent?").
##
## The answer is that you don't make the PIECES unified — you stop drawing them.
## Alpha blending composites every surface a ray crosses, and a saucer is nine
## overlapping primitives, so a per-part ghost is an x-ray of its own parts list
## by construction: no alpha value fixes it, and sorting can't either (transparent
## renders back-to-front, so the near part lands on the far one on purpose).
## So a cloak now HIDES the hull outright and shows a single lathe of its outer
## silhouette in its place (`SaucerHulls.ghost_shell_mesh()`), back-face culled
## and writing depth. One surface per pixel, so the alpha you asked for is the
## alpha you see, everywhere, with no internal seams — and the cloaked hull costs
## ONE draw call instead of nine, which is the rare case of the better-looking
## version also being the cheaper one.
## The shell is parented under `Visual`, so it bobs, wobbles and tumbles with the
## craft, and it is listed in ArtPipeline.SKIP_IN_HULL so a repaint leaves it be.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const SaucerHulls := preload("res://scripts/saucer_hulls.gd")

var _left := 0.0                       # s of cloak remaining; > 0 IS "cloaked"
var _applied := -1.0                   # alpha currently on the hull; < 0 = none
var _hid := false                      # we're the one who hid the Visual
var _ghost: StandardMaterial3D = null  # the shell's material
var _shell: MeshInstance3D = null      # the unified silhouette, built on first cloak
var _hidden: Array[Node3D] = []        # hull parts WE hid — only these get restored

@onready var body: CharacterBody3D = get_parent()


## Deploy (from the defensive slot).
func activate() -> void:
	_left = Tuning.cloak_s
	# the glass whirr (reserved for special states), pitched DOWN — vanishing
	Sfx.play("special", body.global_position, 0.85)


func is_cloaked() -> bool:
	return _left > 0.0


## Every consume_offensive() lands here (the one chokepoint all five weapons
## share) — firing is the one thing that ends a cloak early (§3.4 as amended).
func notify_fire() -> void:
	_left = 0.0


## ⚡ Energy mode (2026-08-11): the battery is the clock, not cloak_s. The
## EnergySystem tops the timer up every tick the toggle is on, so the cloak
## lasts exactly as long as the meter does. No-ops in pickup mode.
func sustain(min_s: float) -> void:
	_left = maxf(_left, min_s)


## ⚡ Energy mode: the toggle switched off, or the battery emptied. Same effect
## as the clock running out — the restore path in _physics_process handles it.
func shut_down() -> void:
	_left = 0.0


func _physics_process(delta: float) -> void:
	var was := _left > 0.0
	if body.is_wrecked():
		_left = 0.0
	else:
		_left = maxf(_left - delta, 0.0)
	if _left > 0.0:
		# a rival vanishes outright; you stay a ghost of yourself, because you
		# still have to fly the thing
		var alpha := Tuning.cloak_self_alpha if body.is_in_group("player") else 0.0
		_set_ghost(alpha)
		_set_shadow(false)
	elif _applied >= 0.0 or was:
		# restore keyed on "is anything still on the hull", not only on "did it
		# just switch off": the cloak is cleared from three places (the clock,
		# firing, a wreck), any of which can land between physics ticks, so the
		# was-flag alone would miss a frame and strand a saucer invisible.
		# Self-healing this way.
		_set_ghost(-1.0)
		_set_shadow(true)


## alpha < 0 restores the normal hull. Only touches the meshes when the value
## actually changes, so this is free on the ~600 frames a cloak is up.
func _set_ghost(alpha: float) -> void:
	if is_equal_approx(alpha, _applied):
		return
	_applied = alpha
	var visual := body.get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	if alpha < 0.0:
		_show_hull(visual)
		# ⚑ AND THEN PUT THE REAL PAINT BACK (2026-07-29 user report: "my UFO
		# starts all green, respawns silver with green lights"). Under the BLUE
		# palette the identity colour IS a material_override, so anything that
		# borrows the hull has to hand it back through repaint_hull rather than by
		# clearing overrides — otherwise the saucer comes back as the raw #1A1A24
		# metal the hull builder ships (a silver body with green lamps, since the
		# lamps have their own emissive material underneath and survive). Ending a
		# cloak includes DYING, so that stuck for the rest of the match.
		if body.has_method("repaint_hull"):
			body.repaint_hull()
		if _hid:
			_hid = false
			visual.visible = true   # only un-hide what WE hid (a wreck hides its own)
		return
	# alpha 0 (every rival) is gone outright — no shell, no draw calls at all
	if alpha <= 0.0:
		_show_hull(visual)
		_hid = true
		visual.visible = false
		return
	_build_shell(visual)
	_ghost.albedo_color.a = alpha
	_hide_hull(visual)
	_shell.visible = true
	visual.visible = true


## Everything under Visual except the shell goes dark for the duration — that IS
## the unification (see the header). Only parts that were VISIBLE get recorded,
## so restoring can never switch something on that was off for its own reasons
## (a blinking rim lamp mid-boost, a wreck's hidden part).
func _hide_hull(visual: Node3D) -> void:
	_hidden.clear()
	for n in visual.get_children():
		var n3 := n as Node3D
		if n3 == null or n3 == _shell or not n3.visible:
			continue
		n3.visible = false
		_hidden.append(n3)


func _show_hull(visual: Node3D) -> void:
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	if _shell != null:
		_shell.visible = false


func _build_shell(visual: Node3D) -> void:
	if _shell != null and is_instance_valid(_shell):
		return
	_ghost = StandardMaterial3D.new()
	_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# CULL_BACK + DEPTH_DRAW_ALWAYS is the whole trick: one front-facing surface
	# per pixel on a convex lathe, and the nose's buried root (appended after the
	# lathe, so the disc is already in the depth buffer) is rejected rather than
	# blended. Washed toward white so the tint still reads at a low alpha.
	_ghost.cull_mode = BaseMaterial3D.CULL_BACK
	_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	# H6 (HARVEST_SPEC §10.1): the ghost shell is CLOAK WHITE for everyone —
	# a cloaking saucer stops broadcasting anything, colour included
	var c := ArtPipeline.weapon_color("cloak")
	_ghost.albedo_color = Color(c.r, c.g, c.b, 1.0)
	_shell = MeshInstance3D.new()
	_shell.name = "GhostShell"     # ArtPipeline.SKIP_IN_HULL — a repaint leaves it alone
	_shell.mesh = SaucerHulls.ghost_shell_mesh()
	_shell.material_override = _ghost
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.visible = false
	visual.add_child(_shell)


func _set_shadow(on: bool) -> void:
	var shadow := body.get_node_or_null("Shadow")
	if shadow:
		shadow.visible = on and not body.is_wrecked()
