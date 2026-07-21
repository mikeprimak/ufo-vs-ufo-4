extends Control
## Draws the twin reticles + lock bracket from AimSystem state. Pure 2D
## immediate drawing, redrawn per frame — costs the GPU nothing meaningful.
## LIFTED verbatim from the racer. Lives at AimSystem/UI/AimHUD.

# HUD cosmetics (visual only — gameplay dials live in Tuning)
const NEAR_RADIUS := 14.0
const RETICLE_COLOR := Color(0.7, 1.0, 1.0, 0.95)
const AIM_LINE_ALPHA := 0.12
const BRACKET_COLOR := Color(1.0, 0.25, 0.25, 0.95)
const BRACKET_LOOSE := 46.0   # half-size when lock starts
const BRACKET_TIGHT := 26.0   # half-size fully tightened
const BRACKET_ARM := 9.0      # corner arm length

@onready var aim: Node = get_node("../..")  # AimSystem


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# faint aim line between the markers sells the depth angle
	draw_line(aim.near_screen, aim.far_screen,
		Color(RETICLE_COLOR, AIM_LINE_ALPHA), 1.0)

	# near reticle: where the gun points
	draw_arc(aim.near_screen, NEAR_RADIUS, 0, TAU, 24, RETICLE_COLOR, 2.0)
	# far reticle: where the shot heads — smaller, dimmer
	draw_arc(aim.far_screen, NEAR_RADIUS * Tuning.far_reticle_size_scale, 0, TAU, 24,
		Color(RETICLE_COLOR, RETICLE_COLOR.a * Tuning.far_reticle_opacity), 1.5)

	if is_instance_valid(aim.locked_target):
		var t: float = clampf(aim.lock_time / Tuning.bracket_tighten_time, 0.0, 1.0)
		var half := lerpf(BRACKET_LOOSE, BRACKET_TIGHT, t)
		if t >= 1.0:  # subtle pulse once tightened
			half += 2.0 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		_draw_bracket(aim.target_screen, half)


func _draw_bracket(center: Vector2, half: float) -> void:
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := center + Vector2(sx * half, sy * half)
			draw_line(corner, corner + Vector2(-sx * BRACKET_ARM, 0), BRACKET_COLOR, 2.0)
			draw_line(corner, corner + Vector2(0, -sy * BRACKET_ARM), BRACKET_COLOR, 2.0)
