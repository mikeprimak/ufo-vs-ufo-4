extends Node
## Hardpoint visibility driver (2026-08-01, HUD_SPEC §3): what a saucer is
## CARRYING is readable off its hull. The two-slot loadout appears as mounted
## shapes on the permanent back-quarter pylons saucer_hulls.gd builds —
## offensive on the back-right rack (RB), defensive on the back-left (LB), so
## the item's position on the ship maps to the button that fires it.
##
## A component on the saucer body (sibling of ItemSlots), shared verbatim by the
## player and the rivals — the spec stages "your own ship first, then enemies",
## but here the enemy half is the SAME code against the same slots node, so both
## stages ship together for free and the open question is only readability.
##
## POLLED, not signalled, on purpose: the player's ItemSlots has a `changed`
## signal but the rivals' doesn't, and the hull is REBUILT out from under us by
## apply_profile (a roster swap wipes everything under Visual, mounts included).
## Two string compares plus an is_instance_valid per frame covers slot changes,
## hull rebuilds and sandbox grant-replace uniformly, and costs nothing.

const SaucerHulls := preload("res://scripts/saucer_hulls.gd")

var _off_built := "@init"     # sentinel forces the first pass to settle
var _def_built := "@init"
var _off_item: Node3D = null
var _def_item: Node3D = null

@onready var body: Node3D = get_parent()
@onready var _slots: Node = body.get_node_or_null("ItemSlots")


func _process(_delta: float) -> void:
	if _slots == null:
		return
	var off: String = _slots.offensive_id
	var def: String = _slots.defensive_id
	# stale = the slot changed, OR the built shape was freed under us (hull rebuild)
	if off == _off_built and def == _def_built \
			and (_off_built == "" or is_instance_valid(_off_item)) \
			and (_def_built == "" or is_instance_valid(_def_item)):
		return
	_refresh(off, def)


func _refresh(off: String, def: String) -> void:
	var visual := body.get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	var m_off := visual.get_node_or_null(SaucerHulls.MOUNT_OFF) as Node3D
	var m_def := visual.get_node_or_null(SaucerHulls.MOUNT_DEF) as Node3D
	if m_off == null or m_def == null:
		return  # placeholder hull, first frames — try again next tick
	_off_item = _rebuild(m_off, off)
	_def_item = _rebuild(m_def, def)
	_off_built = off
	_def_built = def
	# fresh parts ship the raw shared materials; repaint_hull runs the palette's
	# painter over them (and keeps an EMP blackout dark — the body handles that).
	# Safe mid-cloak: the mounts are hidden children of Visual, and paint is
	# materials, not visibility.
	if body.has_method("repaint_hull"):
		body.repaint_hull()


## Clear the mount's item and build the new one. Removal is immediate (same
## reasoning as SaucerHulls._discard): a queued free would leave two shapes on
## the rack for a frame.
func _rebuild(mount: Node3D, id: String) -> Node3D:
	var old := mount.get_node_or_null("Item")
	if old != null:
		mount.remove_child(old)
		old.queue_free()
	if id == "":
		return null  # empty slot = a bare rack, which is the honest read
	return SaucerHulls.build_hardpoint_item(mount, id)
