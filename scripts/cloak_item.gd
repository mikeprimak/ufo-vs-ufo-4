extends Node
## Cloak — defensive slot item (4.4, WEAPONS_SPEC §3.4): the saucer becomes
## COMPLETELY invisible to other players for cloak_s. Firing any weapon shows
## it at ~50% transparency for a moment (§3.4) — the consume_offensive
## chokepoint calls notify_fire(), so every weapon reveals without any weapon
## knowing cloaks exist. "Invisible" is two things at once:
##   render — this hull's meshes go transparent (a cloaked RIVAL is fully
##   gone; the cloaked PLAYER stays a faint ghost to themself — you must
##   still fly the thing); the blob shadow hides with it;
##   senses — AI targeting, the aim assist, and missile retargeting all skip
##   any body whose is_cloaked() is true (their edits, this contract).
## Rams, swipes, and the beam still work — a cloak hides you, it doesn't
## phase you out. Ends early on wreck.

var _t := 0.0
var _reveal_t := 0.0

@onready var body: CharacterBody3D = get_parent()


## Deploy (from the defensive slot). Re-deploying restarts the clock.
func activate() -> void:
	_t = Tuning.cloak_s


func is_cloaked() -> bool:
	return _t > 0.0


## Every consume_offensive() lands here (the one chokepoint all five weapons
## share) — firing while cloaked is a half-visible moment (§3.4).
func notify_fire() -> void:
	if _t > 0.0:
		_reveal_t = Tuning.cloak_fire_reveal_s


func _physics_process(delta: float) -> void:
	var was := _t > 0.0
	_t = maxf(_t - delta, 0.0)
	_reveal_t = maxf(_reveal_t - delta, 0.0)
	if body.is_wrecked():
		_t = 0.0
	if _t > 0.0:
		var alpha := 1.0 if not body.is_in_group("player") else Tuning.cloak_self_ghost
		if _reveal_t > 0.0:
			alpha = 0.5  # the firing reveal
		_set_transparency(alpha)
		_set_shadow(false)
	elif was:  # just ended — restore
		_set_transparency(0.0)
		_set_shadow(true)


func _set_transparency(value: float) -> void:
	var visual := body.get_node_or_null("Visual")
	if visual:
		_apply(visual, value)


func _apply(node: Node, value: float) -> void:
	if node is GeometryInstance3D:
		node.transparency = value
	for child in node.get_children():
		_apply(child, value)


func _set_shadow(on: bool) -> void:
	var shadow := body.get_node_or_null("Shadow")
	if shadow:
		shadow.visible = on and not body.is_wrecked()
