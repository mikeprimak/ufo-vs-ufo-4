extends Control
## THE SNIPER SCOPE (2026-07-27 user spec). Drawn only while the sniper is
## charging — the rest of the time this Control draws nothing at all.
##
## What the user asked for, in order:
##   · a CIRCLE reticle with a DOT in the middle — asked for LARGE on 2026-07-27
##     and then cut hard on 2026-07-28 ("much smaller, about 80% smaller"), so
##     the drawing scales itself off the radius rather than off fixed pixels
##     (and nudged back up "slightly larger" on 2026-07-31 — the cone dial moved)
##   · everything OUTSIDE the aperture covered by a dark semi-transparent overlay
##   · an enemy inside the aperture reads as TARGETED
##   · the countdown (2026-07-31 rework, "more obvious"): a circle INSIDE the
##     reticle that shrinks from the full aperture down to the centre dot over
##     the 2s charge — it replaces the old outer ring, which read as decoration
##   · a landed shot flashes "HIT!" in the scope during the post-shot camera hold
##
## ⚑ THE APERTURE IS A CIRCLE THAT RIDES UP AND DOWN (2026-07-29 user ruling:
## "the sniper visual shows a large bar — do not show that; make the reticle
## travel up/down vertically on the screen as you go left/right if there is a
## target, like the machine gun reticle does").
##
## The tall SLOT it replaces (2026-07-28) was drawing the weapon's elevation
## window as geometry — two rails 10° apart, which at scope FOV is most of the
## screen's height, so the honest thing it was saying ("height is taken care of")
## arrived as a bar across your view. Same information, better channel: the
## circle now sits at the HEIGHT THE SHOT LANDS. If a rival above you is
## reachable, the reticle is ON them; if nothing is marked it rides the terrain
## the aim line runs into. Nothing has to be drawn to say "the shot reaches up
## and down" — you watch it reach.
##
## This is not a new idea in this project: it is exactly the crosshair contract
## from 2026-07-26 (aim_system.gd), where the machine gun's reticle X stayed pure
## facing and only its HEIGHT followed the shot. AIMING_SPEC §7 holds either way —
## the axis that moves is the one you never aimed with.
##
## The circle's radius is still Tuning.sniper_hold_cone_deg through the camera's
## live FOV, so it visibly OPENS as the 0.2s zoom blends in and retuning the cone
## moves the weapon and the HUD together. The weapon's separate elevation window
## (Tuning.weapon_elev_cone_deg) is unchanged and no longer drawn: it is what
## decides whether the reticle can reach a target, and the reticle reaching it is
## the readout.
##
## This is the one place in the game with a target readout, and it is bounded to
## the scope: AIMING_SPEC §4's assist layer stays invisible everywhere else.
## Pure immediate-mode 2D — no textures, no shaders, nothing to import.

const RETICLE := Color(0.78, 0.95, 1.0, 0.92)      # idle: the crosshair's cold cyan
const TARGETED := Color(1.0, 0.32, 0.28, 0.98)     # red = offensive, same language as the HUD squares
const ARC_STEPS := 128
const RING_GAP := 12.0       # px clearance under the TARGET label (the outer ring it once hugged is gone)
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

var _ret_y := 0.0        # smoothed reticle HEIGHT in screen px
var _has_y := false      # ...seeded on the first frame of each charge, never eased in from a stale one


## The reticle height is tracked here rather than in _draw so it can EASE. A hard
## jump between a rival's altitude and the valley floor behind them would read as
## the scope twitching on its own — the same reason aim_system.gd smooths the
## machine gun's crosshair, and it uses the same dial.
func _process(delta: float) -> void:
	queue_redraw()
	var cam: Camera3D = aim.camera
	if cam == null or _sniper == null or not _sniper.is_charging():
		_has_y = false
		return
	var land: Vector3 = _sniper.aim_point()
	if cam.is_position_behind(land):
		_has_y = false
		return
	var want := cam.unproject_position(land).y
	if not _has_y:
		_ret_y = want
		_has_y = true
	else:
		_ret_y = lerpf(_ret_y, want, 1.0 - exp(-Tuning.reticle_elevation_lerp * delta))


func _draw() -> void:
	if _sniper == null:
		return
	if not _sniper.is_charging():
		# the post-shot follow-through: the blackout is gone but the camera is
		# still down the barrel (camera_hold) — if the shot connected, say so
		# right where you're looking (2026-07-31 user ask)
		if _sniper.camera_hold() and _sniper.shot_hit():
			_draw_hit()
		return
	var cam: Camera3D = aim.camera
	if cam == null:
		return
	var vp := get_viewport_rect().size
	var centre := _scope_centre(cam, vp)
	var radius := _cone_px(cam, vp, Tuning.sniper_hold_cone_deg)
	if radius < 4.0:
		return

	var target: Node3D = _sniper.scope_target()
	var hot: bool = target != null
	var ink := TARGETED if hot else RETICLE

	# 1. blackout everything outside the circle — ONE fat ring, back from the
	#    four-rect slot (2026-07-29). The aperture is a circle again because the
	#    elevation window is expressed by MOVING it, not by drawing it.
	#    One fat ring whose INNER edge is the scope circle. Doubled reach vs the
	#    pre-slot version, because the circle no longer sits near screen centre:
	#    a reticle chasing a target's height can be most of a viewport away from
	#    the middle, and the blackout has to still clear the far corner.
	var dim := Color(0.0, 0.0, 0.02, Tuning.sniper_scope_dim)
	var cover := vp.length() * 2.0 + radius
	draw_arc(centre, radius + cover * 0.5, 0.0, TAU, ARC_STEPS, dim, cover)

	# 2. the circle itself, a hairline crosshair inside it, and the centre dot
	draw_arc(centre, radius, 0.0, TAU, ARC_STEPS, ink, 2.0, true)
	var tick: float = minf(TICK_MAX, radius * TICK_FRAC)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		draw_line(centre + dir * (radius - tick), centre + dir * radius, ink, 1.0, true)
	draw_circle(centre, 2.5, ink)

	# 3. the countdown (2026-07-31 user rework — "a circle in the reticle that
	#    gradually gets smaller until the centre at 2 secs"): a second circle
	#    INSIDE the aperture, collapsing from the full reticle onto the centre
	#    dot as the charge burns. Where the circle is IS how long you have —
	#    when it kisses the dot, the shot goes.
	var left: float = _sniper.charge_frac()
	if left > 0.001:
		var r_count: float = maxf(radius * left, 3.0)
		draw_circle(centre, r_count, Color(ink.r, ink.g, ink.b, 0.07))
		draw_arc(centre, r_count, 0.0, TAU, ARC_STEPS,
				Color(ink.r, ink.g, ink.b, 0.95), 3.0, true)

	# 4. TARGETED: bracket whoever the shot is currently going to take
	if hot:
		_draw_target_mark(cam, target, centre, radius)


## Corner brackets on the victim plus a word, so "this one is going to be hit"
## is unmistakable at a glance. Clamped inside the circle — the mark belongs to
## the scope, so it never wanders out into the blackout.
func _draw_target_mark(cam: Camera3D, target: Node3D, centre: Vector2,
		radius: float) -> void:
	if cam.is_position_behind(target.global_position):
		return
	if radius >= BRACKET_MIN_RADIUS:
		var bracket: float = clampf(radius * BRACKET_FRAC, BRACKET_MIN, BRACKET_MAX)
		var p := cam.unproject_position(target.global_position)
		# the mark belongs to the scope — it never wanders out into the blackout.
		# Clamped into the CIRCLE now (2026-07-29): with the reticle riding to the
		# shot's height the target is normally inside it anyway, and this only
		# catches the frame or two where the ease is still catching up.
		var reach: float = maxf(radius - bracket, 0.0)
		var off := p - centre
		if off.length() > reach:
			p = centre + off.normalized() * reach
		var arm: float = bracket * 0.42
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner := p + Vector2(sx, sy) * bracket
				draw_line(corner, corner - Vector2(sx * arm, 0.0), TARGETED, 2.0, true)
				draw_line(corner, corner - Vector2(0.0, sy * arm), TARGETED, 2.0, true)
	var font := ThemeDB.fallback_font
	var label := "TARGET"
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, centre + Vector2(-w * 0.5, radius + RING_GAP + 34.0), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TARGETED)


## "HIT!" — drawn during the post-shot zoom hold when the beam connected, so the
## reward lands in the same view the shot did (2026-07-31 user ask).
func _draw_hit() -> void:
	var vp := get_viewport_rect().size
	var font := ThemeDB.fallback_font
	var label := "HIT!"
	var px := 44
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(vp.x * 0.5 - w * 0.5, vp.y * 0.5 - 70.0)
	draw_string(font, at + Vector2(2.5, 2.5), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, 0.75))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, TARGETED)


## Where the reticle sits. TWO DIFFERENT SOURCES, on purpose (2026-07-29):
##   X — the flat facing line's far end, projected back. That is the bearing, it
##       is the whole skill test, and AIMING_SPEC §7 says it never moves on its
##       own. It converges on screen centre as the zoom settles onto the aim
##       line (§2.5), which is why it looks centred once the blend finishes.
##   Y — the smoothed height of wherever the shot actually LANDS (_process).
##       Elevation is automatic (AIMING_SPEC §4), so this axis is a readout, not
##       a control: it is telling you what the weapon is already doing for you.
func _scope_centre(cam: Camera3D, vp: Vector2) -> Vector2:
	var axis: Vector3 = player.global_position + aim.aim_dir * Tuning.sniper_range
	var x: float = vp.x * 0.5 if cam.is_position_behind(axis) \
			else cam.unproject_position(axis).x
	return Vector2(x, _ret_y if _has_y else vp.y * 0.5)


## Cone half-angle → pixels, through the camera's CURRENT (mid-blend) FOV.
## Godot's Camera3D.fov is vertical under the default KEEP_HEIGHT, so the
## viewport's half-HEIGHT is the reference span.
func _cone_px(cam: Camera3D, vp: Vector2, deg: float) -> float:
	var half_fov := deg_to_rad(cam.fov) * 0.5
	if half_fov < 0.001:
		return 0.0
	return (vp.y * 0.5) * tan(deg_to_rad(deg)) / tan(half_fov)
