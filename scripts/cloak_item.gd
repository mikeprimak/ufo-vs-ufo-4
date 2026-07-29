extends Node
## Cloak — defensive slot item (4.4, WEAPONS_SPEC §3.4): the saucer becomes
## invisible to other players.
##
## 2026-07-28 USER RULING — THERE IS NO TIMER. "Cloak should last until you fire
## a weapon, or take damage (you can still get hit if you happen to be in a
## bullet's path). Remove the timer element of the cloak." So the cloak ends on
## a CONDITION, and the two conditions are the two ways you stop being a ghost:
##   · you FIRE — the consume_offensive chokepoint calls notify_fire(), so every
##     weapon breaks it without any weapon knowing cloaks exist. (The old §3.4
##     "half-visible for 0.4s per shot" reveal is gone with the clock: firing no
##     longer dims you, it uncloaks you outright.)
##   · you TAKE DAMAGE — hooked to GameState.damage_dealt, the one chokepoint
##     every weapon, ram and wall in the game passes through. A cloak hides you,
##     it never made you intangible: fly through a stream of fire you couldn't
##     see coming and it finds you, and finding you switches the lights on.
## What this buys: cloak is now a POSITIONING tool with an honest price. Stay
## hidden as long as you like — but you cannot shoot from inside it, and the
## clock never bails you out of a bad hiding place.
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

var _on := false                       # no clock — this is the whole state now
var _applied := -1.0                   # alpha currently on the hull; < 0 = none
var _hid := false                      # we're the one who hid the Visual
var _ghost: StandardMaterial3D = null  # one material shared by this saucer's meshes

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	GameState.damage_dealt.connect(_on_damage)


## Deploy (from the defensive slot).
func activate() -> void:
	_on = true


func is_cloaked() -> bool:
	return _on


## Every consume_offensive() lands here (the one chokepoint all five weapons
## share) — firing is one of the two things that ends a cloak (§3.4 as amended).
func notify_fire() -> void:
	_on = false


## The other one. Any damage at all, from anyone, including a wall.
func _on_damage(_attacker: Node, victim: Node, _amount: float, _lethal: bool) -> void:
	if victim == body:
		_on = false


func _physics_process(_delta: float) -> void:
	var was := _on
	if body.is_wrecked():
		_on = false
	if _on:
		# a rival vanishes outright; you stay a ghost of yourself, because you
		# still have to fly the thing
		var alpha := Tuning.cloak_self_alpha if body.is_in_group("player") else 0.0
		_set_ghost(alpha)
		_set_shadow(false)
	elif _applied >= 0.0 or was:
		# restore keyed on "is anything still on the hull", not only on "did it
		# just switch off": the flag is now cleared from THREE places (firing, a
		# damage signal, a wreck), any of which can land between physics ticks, so
		# the was-flag alone would miss a frame and strand a saucer invisible.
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
