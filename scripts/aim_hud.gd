extends Control
## Fixed crosshair (AIMING_SPEC §3): a small dot + four ticks at the facing
## point projected ahead — a visual indicator of facing ONLY. It never moves
## independently, and nothing on screen marks targets: the assist layer is
## deliberately invisible (§4). Pure 2D immediate drawing, redrawn per frame.
## Lives at AimSystem/UI/AimHUD.

const CENTER_DOT_RADIUS := 2.0
const RETICLE_COLOR := Color(0.7, 1.0, 1.0, 0.95)
const TICK_INNER := 7.0    # crosshair ticks span inner→outer radius
const TICK_OUTER := 13.0

@onready var aim: Node = get_node("../..")  # AimSystem


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = aim.reticle_pos
	draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		draw_line(c + dir * TICK_INNER, c + dir * TICK_OUTER, RETICLE_COLOR, 1.5, true)
