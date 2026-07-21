extends Control
## Draws the center crosshair + the red "lockable" highlight bracket from
## AimSystem state (GAME_SPEC §6a). Pure 2D immediate drawing, redrawn per
## frame. Bracket code LIFTED verbatim from the racer. Lives at AimSystem/UI/AimHUD.

# HUD cosmetics (visual only — gameplay dials live in Tuning)
const CROSSHAIR_RADIUS := 10.0
const CROSSHAIR_GAP := 4.0    # tick starts this far outside the ring
const CROSSHAIR_ARM := 7.0    # tick length
const RETICLE_COLOR := Color(0.7, 1.0, 1.0, 0.95)
const BRACKET_COLOR := Color(1.0, 0.25, 0.25, 0.95)  # red = lockable highlight
const LOCK_COLOR := Color(1.0, 0.85, 0.2, 0.95)      # gold = LOCKED
const BRACKET_LOOSE := 46.0   # half-size when highlight starts
const BRACKET_TIGHT := 26.0   # half-size fully tightened
const BRACKET_ARM := 9.0      # corner arm length

@onready var aim: Node = get_node("../..")  # AimSystem


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# center crosshair: ring + four ticks (nose-aim — facing = aim)
	var c: Vector2 = aim.reticle_pos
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
	elif is_instance_valid(aim.highlighted_target):
		var t: float = clampf(aim.highlight_time / Tuning.bracket_tighten_time, 0.0, 1.0)
		var half := lerpf(BRACKET_LOOSE, BRACKET_TIGHT, t)
		if t >= 1.0:  # subtle pulse once tightened
			half += 2.0 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		_draw_bracket(aim.target_screen, half, BRACKET_COLOR, 2.0)


func _draw_bracket(center: Vector2, half: float, color: Color, width: float) -> void:
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := center + Vector2(sx * half, sy * half)
			draw_line(corner, corner + Vector2(-sx * BRACKET_ARM, 0), color, width)
			draw_line(corner, corner + Vector2(0, -sy * BRACKET_ARM), color, width)
