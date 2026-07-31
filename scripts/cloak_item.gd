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
## swaps a real ghost MATERIAL onto the hull's meshes via material_override
## instead, which every renderer honours. Two things fall out for free:
##   - material_override also replaces the 6.1 inverted-hull outline next_pass,
##     which closes the "does a ghost outline float around a cloaked saucer?"
##     bug the 6.1 handoff left open;
##   - the ghost is tinted with the saucer's identity colour, so your cloaked
##     self reads as YOU rather than as a glass blob.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

var _left := 0.0                       # s of cloak remaining; > 0 IS "cloaked"
var _applied := -1.0                   # alpha currently on the hull; < 0 = none
var _hid := false                      # we're the one who hid the Visual
var _ghost: StandardMaterial3D = null  # one material shared by this saucer's meshes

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
	var visual := body.get_node_or_null("Visual")
	if visual == null:
		return
	if alpha < 0.0:
		_apply(visual, null)
		# ⚑ AND THEN PUT THE REAL PAINT BACK (2026-07-29 user report: "my UFO
		# starts all green, respawns silver with green lights"). Clearing
		# material_override is the whole restore under the NIGHT palette, where
		# the identity lives in per-surface overrides — but the BLUE palette
		# paints the hull THROUGH material_override, so nulling it didn't restore
		# the saucer, it stripped it back to the raw #1A1A24 metal the hull
		# builder ships. Which is exactly a silver body with green lamps: the
		# lamps have their own emissive material underneath and survived.
		# Ending a cloak includes DYING (is_wrecked zeroes the clock), so the
		# saucer that came back from the next respawn was the wrong colour for
		# the rest of the match.
		if body.has_method("repaint_hull"):
			body.repaint_hull()
		if _hid:
			_hid = false
			visual.visible = true   # only un-hide what WE hid (a wreck hides its own)
		return
	if _ghost == null:
		_ghost = StandardMaterial3D.new()
		_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# BACK-face culled and washed toward white, both screenshot-tuned: a hull
		# is half a dozen overlapping primitives, so every extra surface the alpha
		# stacks through pushes it back toward opaque. Two-sided at a readable
		# alpha came out a solid blue blob rather than a ghost.
		var c := ArtPipeline.body_color(body).lerp(Color(1, 1, 1), 0.35)
		_ghost.albedo_color = Color(c.r, c.g, c.b, 1.0)
	_ghost.albedo_color.a = alpha
	# alpha 0 with a transparent material still costs a draw call per mesh, so
	# a fully invisible saucer just hides its hull outright
	_apply(visual, null if alpha <= 0.0 else _ghost)
	_hid = alpha <= 0.0
	visual.visible = alpha > 0.0


func _apply(node: Node, mat: Material) -> void:
	if node is GeometryInstance3D:
		node.material_override = mat
	for child in node.get_children():
		_apply(child, mat)


func _set_shadow(on: bool) -> void:
	var shadow := body.get_node_or_null("Shadow")
	if shadow:
		shadow.visible = on and not body.is_wrecked()
