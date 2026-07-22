extends Control
## Draws the center dot + segmented lock-area circle + the red/gold target ring
## from AimSystem state (GAME_SPEC §6a). Pure 2D immediate drawing, redrawn per
## frame. Lives at AimSystem/UI/AimHUD.
##
## Both rings use the same shape — four short arcs at top/bottom/left/right with
## big gaps between. The big faint one is the lock ZONE; the small colored one
## is the target reticle (red = lockable, gold = locked).

# HUD cosmetics (visual only — the lock-circle SIZE is a gameplay dial in Tuning)
const CENTER_DOT_RADIUS := 2.0
const RETICLE_COLOR := Color(0.7, 1.0, 1.0, 0.95)
const LOCK_AREA_COLOR := Color(0.7, 1.0, 1.0, 0.30)  # faint = the lock area ring
const HIGHLIGHT_COLOR := Color(1.0, 0.25, 0.25, 0.95)  # red = lockable
const LOCK_COLOR := Color(1.0, 0.85, 0.2, 0.95)      # gold = LOCKED
const TARGET_LOOSE := 40.0    # target-ring radius when highlight starts
const TARGET_TIGHT := 22.0    # target-ring radius fully tightened
const AREA_SEGMENT_DEG := 32.0    # arc span of each visible segment on the big lock ring
const TARGET_SEGMENT_DEG := 46.0  # arc span of each visible segment on the target ring

@onready var aim: Node = get_node("../..")  # AimSystem


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# reticle: big segmented lock-zone ring + tiny center dot. The ring is the
	# lock area — any target whose screen position sits inside it turns red and
	# can be locked (radius matches AimSystem's gameplay gate).
	var c: Vector2 = aim.reticle_pos
	if not is_instance_valid(aim.locked_target):
		var r := get_viewport_rect().size.y * Tuning.lock_circle_frac
		_draw_segmented_ring(c, r, LOCK_AREA_COLOR, 1.5, AREA_SEGMENT_DEG)
	draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)

	if is_instance_valid(aim.locked_target):
		# LOCKED: gold, snaps tight fast, steady pulse — unmistakably engaged
		var lt: float = clampf(aim.lock_time / Tuning.bracket_tighten_time, 0.0, 1.0)
		var r := lerpf(TARGET_LOOSE, TARGET_TIGHT, lt)
		if lt >= 1.0:
			r += 2.0 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		_draw_segmented_ring(aim.target_screen, r, LOCK_COLOR, 3.0, TARGET_SEGMENT_DEG)
	elif is_instance_valid(aim.highlighted_target):
		var t: float = clampf(aim.highlight_time / Tuning.bracket_tighten_time, 0.0, 1.0)
		var r := lerpf(TARGET_LOOSE, TARGET_TIGHT, t)
		if t >= 1.0:  # subtle pulse once tightened
			r += 2.0 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		_draw_segmented_ring(aim.target_screen, r, HIGHLIGHT_COLOR, 2.0, TARGET_SEGMENT_DEG)


## Four short arcs centered on top/bottom/left/right, big gaps between them.
func _draw_segmented_ring(center: Vector2, radius: float, color: Color, width: float, seg_deg: float) -> void:
	var half := deg_to_rad(seg_deg) * 0.5
	for cardinal in [0.0, PI * 0.5, PI, PI * 1.5]:  # right, bottom, left, top
		draw_arc(center, radius, cardinal - half, cardinal + half, 10, color, width, true)
