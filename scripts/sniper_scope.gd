extends Control
## THE SNIPER SCOPE (2026-07-27 user spec). Drawn only while the sniper is
## charging — the rest of the time this Control draws nothing at all.
##
## What the user asked for, in order:
##   · a CIRCLE reticle with a DOT in the middle — asked for LARGE on 2026-07-27
##     and then cut hard on 2026-07-28 ("much smaller, about 80% smaller"), so
##     the drawing scales itself off the radius rather than off fixed pixels
##   · everything OUTSIDE the aperture covered by a dark semi-transparent overlay
##   · an enemy inside the aperture reads as TARGETED
##   · a CIRCULAR BAR around the reticle counting the 2 seconds down
##
## THE APERTURE IS A TALL SLOT, NOT A CIRCLE (2026-07-28): the weapon now tests
## bearing and elevation separately — tight horizontally, generous vertically,
## because facing has no vertical axis to aim with (sniper_laser._best_in_reticle).
## So the drawing has two parts: the small CIRCLE, which is the bearing test and
## the thing your eye centres on, and two vertical RAILS marking how far up and
## down the shot will reach. Everything between the rails is live; everything
## outside them is blacked out, so nothing reachable is ever hidden and nothing
## visible is ever unreachable.
##
## None of it is decoration: the half-width comes from Tuning.sniper_hold_cone_deg
## and the half-height from Tuning.weapon_elev_cone_deg, both through the camera's
## live FOV — so the aperture visibly OPENS as the 0.2s zoom blends in, and
## retuning either cone moves the weapon and the HUD together.
##
## This is the one place in the game with a target readout, and it is bounded to
## the scope: AIMING_SPEC §4's assist layer stays invisible everywhere else.
## Pure immediate-mode 2D — no textures, no shaders, nothing to import.

const RETICLE := Color(0.78, 0.95, 1.0, 0.92)      # idle: the crosshair's cold cyan
const TARGETED := Color(1.0, 0.32, 0.28, 0.98)     # red = offensive, same language as the HUD squares
const RING_BG := Color(1.0, 1.0, 1.0, 0.16)        # the countdown's unspent track
const ARC_STEPS := 128
const RING_GAP := 12.0       # px between the reticle circle and the countdown ring
const RING_WIDTH := 5.0
# Bracket and crosshair-tick sizes RIDE the circle (2026-07-28). They used to be
# fixed pixels, tuned when the 8° circle was ~190px across; at the 1.6° circle
# the user asked for (~38px) a fixed 22px bracket would be bigger than the scope
# it lives inside. Proportional, then floored so they never vanish.
const BRACKET_FRAC := 0.55
const BRACKET_MIN := 7.0
const BRACKET_MAX := 22.0
## Below this circle radius the corner brackets are DELETED rather than shrunk
## (caught in a render): inside a ~38px reticle a bracket box is the same size
## as the reticle, so it reads as a smudge in the middle of the scope. At that
## size the whole circle going red already says "this one is going to be hit",
## which is a louder signal than four 6px ticks ever were.
const BRACKET_MIN_RADIUS := 60.0
const TICK_FRAC := 0.45      # length of the inward hairline ticks, as a fraction of the radius
const TICK_MAX := 18.0

@onready var aim: Node = get_node("../..")            # AimSystem
@onready var player: CharacterBody3D = get_node("../../..")
@onready var _sniper: Node = player.get_node_or_null("SniperLaser")


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _sniper == null or not _sniper.is_charging():
		return
	var cam: Camera3D = aim.camera
	if cam == null:
		return
	var vp := get_viewport_rect().size
	var centre := _scope_centre(cam, vp)
	var radius := _cone_px(cam, vp, Tuning.sniper_hold_cone_deg)
	var half_h: float = maxf(_cone_px(cam, vp, Tuning.weapon_elev_cone_deg), radius)
	if radius < 4.0:
		return

	var target: Node3D = _sniper.scope_target()
	var hot: bool = target != null
	var ink := TARGETED if hot else RETICLE

	# 1. blackout everything outside the SLOT — four rects around the live
	#    aperture. (It was one fat ring around a circle until the weapon grew its
	#    vertical window; a circle would now be hiding targets the shot can reach.)
	var dim := Color(0.0, 0.0, 0.02, Tuning.sniper_scope_dim)
	var slot := Rect2(centre - Vector2(radius, half_h), Vector2(radius, half_h) * 2.0)
	var far := vp.length()
	draw_rect(Rect2(centre.x - far, centre.y - far, far - radius, far * 2.0), dim)
	draw_rect(Rect2(centre.x + radius, centre.y - far, far, far * 2.0), dim)
	draw_rect(Rect2(centre.x - radius, centre.y - far, radius * 2.0, far - half_h), dim)
	draw_rect(Rect2(centre.x - radius, centre.y + half_h, radius * 2.0, far), dim)

	# 1b. the rails: how far up and down this shot reaches. Faint, because the
	#     circle is what you aim with — these only say "height is taken care of".
	var rail := Color(ink.r, ink.g, ink.b, ink.a * 0.32)
	for sx in [-1.0, 1.0]:
		draw_line(Vector2(centre.x + sx * radius, slot.position.y),
				Vector2(centre.x + sx * radius, slot.end.y), rail, 1.0, true)
	for sy in [-1.0, 1.0]:
		var y: float = centre.y + float(sy) * half_h
		draw_line(Vector2(centre.x - radius, y), Vector2(centre.x + radius, y), rail, 1.0, true)

	# 2. the circle itself, a hairline crosshair inside it, and the centre dot
	draw_arc(centre, radius, 0.0, TAU, ARC_STEPS, ink, 2.0, true)
	var tick: float = minf(TICK_MAX, radius * TICK_FRAC)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		draw_line(centre + dir * (radius - tick), centre + dir * radius, ink, 1.0, true)
	draw_circle(centre, 2.5, ink)

	# 3. the countdown: a ring just outside the circle that empties clockwise
	#    from 12 o'clock over sniper_charge_s
	var left: float = _sniper.charge_frac()
	var r_ring := radius + RING_GAP
	draw_arc(centre, r_ring, 0.0, TAU, ARC_STEPS, RING_BG, RING_WIDTH, true)
	if left > 0.001:
		draw_arc(centre, r_ring, -PI * 0.5, -PI * 0.5 + TAU * left, ARC_STEPS,
				ink, RING_WIDTH, true)

	# 4. TARGETED: bracket whoever the shot is currently going to take
	if hot:
		_draw_target_mark(cam, target, centre, radius, slot)


## Corner brackets on the victim plus a word, so "this one is going to be hit"
## is unmistakable at a glance. Clamped inside the circle — the mark belongs to
## the scope, so it never wanders out into the blackout.
func _draw_target_mark(cam: Camera3D, target: Node3D, centre: Vector2, radius: float,
		slot: Rect2) -> void:
	if cam.is_position_behind(target.global_position):
		return
	if radius >= BRACKET_MIN_RADIUS:
		var bracket: float = clampf(radius * BRACKET_FRAC, BRACKET_MIN, BRACKET_MAX)
		var p := cam.unproject_position(target.global_position)
		# the mark belongs to the scope — it never wanders out into the blackout
		p.x = clampf(p.x, slot.position.x + bracket, slot.end.x - bracket)
		p.y = clampf(p.y, slot.position.y + bracket, slot.end.y - bracket)
		var arm: float = bracket * 0.42
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner := p + Vector2(sx, sy) * bracket
				draw_line(corner, corner - Vector2(sx * arm, 0.0), TARGETED, 2.0, true)
				draw_line(corner, corner - Vector2(0.0, sy * arm), TARGETED, 2.0, true)
	var font := ThemeDB.fallback_font
	var label := "TARGET"
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	# clear of the countdown ring, which now sits close outside a small circle
	draw_string(font, centre + Vector2(-w * 0.5, radius + RING_GAP + 34.0), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TARGETED)


## Where the cone's axis lands on screen. The weapon aims along the flat facing,
## so the scope centres on that line's far end — which converges on the middle
## of the screen exactly as the zoom camera settles onto the aim line (§2.5).
func _scope_centre(cam: Camera3D, vp: Vector2) -> Vector2:
	var axis: Vector3 = player.global_position + aim.aim_dir * Tuning.sniper_range
	if cam.is_position_behind(axis):
		return vp * 0.5
	return cam.unproject_position(axis)


## Cone half-angle → pixels, through the camera's CURRENT (mid-blend) FOV.
## Godot's Camera3D.fov is vertical under the default KEEP_HEIGHT, so the
## viewport's half-HEIGHT is the reference span for both axes.
func _cone_px(cam: Camera3D, vp: Vector2, deg: float) -> float:
	var half_fov := deg_to_rad(cam.fov) * 0.5
	if half_fov < 0.001:
		return 0.0
	return (vp.y * 0.5) * tan(deg_to_rad(deg)) / tan(half_fov)
