extends Control
## THE SNIPER SCOPE (2026-07-27 user spec). Drawn only while the sniper is
## charging — the rest of the time this Control draws nothing at all.
##
## What the user asked for, in order:
##   · a LARGE CIRCLE reticle with a DOT in the middle
##   · everything OUTSIDE the circle covered by a dark semi-transparent overlay
##   · an enemy inside the circle reads as TARGETED
##   · a CIRCULAR BAR around the reticle counting the 2 seconds down
##
## The circle is not decoration: its radius is DERIVED from the weapon's own
## hold cone (Tuning.sniper_hold_cone_deg) and the camera's live FOV, so the
## ring you see is exactly the angle sniper_laser.gd tests at zero. Inside it
## the shot lands, outside it the shot misses — and because the radius rides the
## live FOV, the circle visibly OPENS as the 0.2s zoom blends in.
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
const BRACKET := 22.0        # half-size of the corner bracket drawn on a targeted enemy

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
	var radius := _scope_radius(cam, vp)
	if radius < 4.0:
		return

	var target: Node3D = _sniper.scope_target()
	var hot: bool = target != null
	var ink := TARGETED if hot else RETICLE

	# 1. blackout everything outside the circle. One fat ring whose INNER edge is
	#    the scope circle — reaches past the far corner of any viewport.
	var cover := vp.length() + radius
	draw_arc(centre, radius + cover * 0.5, 0.0, TAU, ARC_STEPS,
			Color(0.0, 0.0, 0.02, Tuning.sniper_scope_dim), cover)

	# 2. the circle itself, a hairline crosshair inside it, and the centre dot
	draw_arc(centre, radius, 0.0, TAU, ARC_STEPS, ink, 2.0, true)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		draw_line(centre + dir * (radius - 18.0), centre + dir * radius, ink, 1.0, true)
	draw_circle(centre, 3.0, ink)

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
		_draw_target_mark(cam, target, centre, radius)


## Corner brackets on the victim plus a word, so "this one is going to be hit"
## is unmistakable at a glance. Clamped inside the circle — the mark belongs to
## the scope, so it never wanders out into the blackout.
func _draw_target_mark(cam: Camera3D, target: Node3D, centre: Vector2, radius: float) -> void:
	if cam.is_position_behind(target.global_position):
		return
	var p := cam.unproject_position(target.global_position)
	var off := p - centre
	if off.length() > radius - BRACKET:
		p = centre + off.normalized() * maxf(radius - BRACKET, 0.0)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := p + Vector2(sx, sy) * BRACKET
			draw_line(corner, corner - Vector2(sx * 9.0, 0.0), TARGETED, 2.0, true)
			draw_line(corner, corner - Vector2(0.0, sy * 9.0), TARGETED, 2.0, true)
	var font := ThemeDB.fallback_font
	var label := "TARGET"
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, p + Vector2(-w * 0.5, BRACKET + 20.0), label,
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
## viewport's half-HEIGHT is the reference span.
func _scope_radius(cam: Camera3D, vp: Vector2) -> float:
	var half_fov := deg_to_rad(cam.fov) * 0.5
	if half_fov < 0.001:
		return 0.0
	return (vp.y * 0.5) * tan(deg_to_rad(Tuning.sniper_hold_cone_deg)) / tan(half_fov)
