extends Control
## Draws the big SOFT-LOCK reticle, the center crosshair, and the target
## bracket from AimSystem state (GAME_SPEC §6a). Pure 2D immediate drawing,
## redrawn per frame. Lives at AimSystem/UI/AimHUD.
##
## The big circle is the whole UI of the button-free lock (2.2r): it is the
## `soft_lock_cone_deg` cone drawn at true size, so "inside the circle = your
## shots go there" is something you read rather than learn. It brightens the
## moment it claims something.

# HUD cosmetics (visual only — gameplay dials live in Tuning)
const CROSSHAIR_RADIUS := 10.0
const CROSSHAIR_GAP := 4.0    # tick starts this far outside the ring
const CROSSHAIR_ARM := 7.0    # tick length
const RETICLE_COLOR := Color(0.7, 1.0, 1.0, 0.95)
const SOFT_RING_IDLE := Color(0.7, 1.0, 1.0, 0.16)   # empty circle — barely there
const SOFT_RING_HOT := Color(1.0, 0.35, 0.3, 0.5)    # circle holding a target
const BRACKET_COLOR := Color(1.0, 0.25, 0.25, 0.95)  # red = soft-locked
const LOCK_COLOR := Color(1.0, 0.85, 0.2, 0.95)      # gold = hard LOCKED
const BRACKET_LOOSE := 46.0   # half-size when the claim starts
const BRACKET_TIGHT := 26.0   # half-size fully tightened
const BRACKET_ARM := 9.0      # corner arm length
const SOFT_RING_TICKS := 4    # break the ring into arcs — reads as a reticle, not a bubble
const SOFT_RING_GAP_DEG := 12.0

@onready var aim: Node = get_node("../..")  # AimSystem


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = aim.reticle_pos

	# the soft-lock circle, drawn at the true size of the cone that claims
	# targets — hidden while hard-locked, when the gold bracket says it all
	if not is_instance_valid(aim.locked_target):
		var claimed := is_instance_valid(aim.soft_target)
		var ring_color := SOFT_RING_HOT if claimed else SOFT_RING_IDLE
		var r := _soft_ring_radius()
		var arc := TAU / SOFT_RING_TICKS
		var gap := deg_to_rad(SOFT_RING_GAP_DEG)
		for i in SOFT_RING_TICKS:
			draw_arc(c, r, i * arc + gap, (i + 1) * arc - gap, 12, ring_color, 2.0)

	# center crosshair: ring + four ticks (nose-aim — facing = aim)
	draw_arc(c, CROSSHAIR_RADIUS, 0, TAU, 24, RETICLE_COLOR, 2.0)
	var inner := CROSSHAIR_RADIUS + CROSSHAIR_GAP
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		draw_line(c + dir * inner, c + dir * (inner + CROSSHAIR_ARM), RETICLE_COLOR, 2.0)

	if is_instance_valid(aim.locked_target):
		# LOCKED: gold, snaps tight fast, steady pulse — unmistakably engaged
		var lt: float = clampf(aim.lock_time / Tuning.bracket_tighten_time, 0.0, 1.0)
		var lhalf := lerpf(BRACKET_LOOSE, BRACKET_TIGHT, lt)
		if lt >= 1.0:
			lhalf += 2.0 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		_draw_bracket(aim.target_screen, lhalf, LOCK_COLOR, 3.0)
	elif is_instance_valid(aim.soft_target):
		var t: float = clampf(aim.soft_time / Tuning.bracket_tighten_time, 0.0, 1.0)
		var half := lerpf(BRACKET_LOOSE, BRACKET_TIGHT, t)
		if t >= 1.0:  # subtle pulse once tightened
			half += 2.0 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		_draw_bracket(aim.target_screen, half, BRACKET_COLOR, 2.0)


## The claim cone in screen pixels. Godot's Camera3D.fov is the VERTICAL angle
## (keep_aspect defaults to height), so the cone maps onto half the viewport
## height by the ratio of their tangents — the drawn circle is then literally
## the volume that soft-locks, at any FOV (it widens when boost widens the FOV).
func _soft_ring_radius() -> float:
	var cam: Camera3D = aim.camera
	if cam == null:
		return 100.0
	var half_h := get_viewport_rect().size.y * 0.5
	return half_h * tan(deg_to_rad(Tuning.soft_lock_cone_deg)) \
			/ maxf(tan(deg_to_rad(cam.fov * 0.5)), 0.001)


func _draw_bracket(center: Vector2, half: float, color: Color, width: float) -> void:
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := center + Vector2(sx * half, sy * half)
			draw_line(corner, corner + Vector2(-sx * BRACKET_ARM, 0), color, width)
			draw_line(corner, corner + Vector2(0, -sy * BRACKET_ARM), color, width)
