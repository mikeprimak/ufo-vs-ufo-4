extends Control
## Heat gauge (LIFTED): slim bottom-center bar. Fill + color track heat
## (cool cyan -> hot red); flashes OVERHEAT during the stall. Immediate 2D
## drawing like the aim HUD — costs the GPU nothing meaningful.

# HUD cosmetics (visual only — gameplay dials live in Tuning)
const BAR_SIZE := Vector2(360.0, 13.0)  # wider/taller: the gauge now feeds the gun too
const BOTTOM_MARGIN := 40.0
const BACK_COLOR := Color(1, 1, 1, 0.14)
const EDGE_COLOR := Color(1, 1, 1, 0.35)
const COOL_COLOR := Color(0.45, 1.0, 1.0, 0.9)
const HOT_COLOR := Color(1.0, 0.3, 0.15, 0.95)
const OVERHEAT_FLASH_HZ := 5.0

@onready var boost: Node = get_node("../../../HeatBoost")


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var tl := Vector2((size.x - BAR_SIZE.x) * 0.5, size.y - BOTTOM_MARGIN)
	var t: float = boost.heat / Tuning.overheat_threshold
	draw_rect(Rect2(tl, BAR_SIZE), BACK_COLOR)
	if t > 0.0:
		draw_rect(Rect2(tl, Vector2(BAR_SIZE.x * t, BAR_SIZE.y)), COOL_COLOR.lerp(HOT_COLOR, t))
	draw_rect(Rect2(tl, BAR_SIZE), EDGE_COLOR, false, 1.0)

	if boost.overheat_left > 0.0 and \
			fmod(boost.overheat_left * OVERHEAT_FLASH_HZ, 1.0) < 0.6:
		var font := get_theme_default_font()
		draw_string(font, tl + Vector2(0.0, -8.0), "OVERHEAT",
			HORIZONTAL_ALIGNMENT_CENTER, BAR_SIZE.x, 18, HOT_COLOR)
