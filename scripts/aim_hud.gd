extends Control
## Weapon-aware crosshair (2026-07-31 user spec — supersedes the one-dot-fits-
## all reticle). Still the fixed facing indicator of AIMING_SPEC §3/§7: it sits
## at aim.reticle_pos, never moves independently of facing, and marks no
## targets. What changed is its SHAPE — each offensive item draws its own
## reticle, so "what does RB do right now" is readable at the crosshair without
## glancing at the slot square:
##   · empty          — the original small dot + four ticks
##   · machine gun    — a circle with a GAP at the top and a short vertical
##                      iron-sight post standing in the gap (user spec)
##   · scatter        — a LARGE circle: the actual pellet cone projected
##                      through the camera's live FOV, so the ring on screen is
##                      the true spread at range (the sniper scope's trick)
##   · sniper         — fine scope hairs: thin lines with a centre gap inside a
##                      small ring (the scope itself takes over once charging)
##   · missile        — a lock diamond around the dot (torpedo language)
##   · drone swarm    — three tiny saucers in a triangle around the dot
##   · radial blast   — NO reticle: the weapon has no aim, so showing one would
##                      lie; the slot square + a bare dot carry "loaded"
##   · mothership     — a bare dot up here; the REAL reticle is the big ground
##                      circle at the strike point (mothership_strike.gd)
## Pure immediate-mode 2D, no textures. Lives at AimSystem/UI/AimHUD.

const CENTER_DOT_RADIUS := 2.0
const RETICLE_COLOR := Color(0.7, 1.0, 1.0, 0.95)
const TICK_INNER := 7.0    # crosshair ticks span inner→outer radius
const TICK_OUTER := 13.0
const MG_RADIUS := 14.0    # machine gun's gapped circle
const MG_GAP_DEG := 52.0   # angular width of the top gap
const SNIPE_RING := 9.0
const SNIPE_HAIR_IN := 5.0
const SNIPE_HAIR_OUT := 22.0
const DIAMOND := 13.0      # missile lock diamond half-diagonal
const DRONE_ORBIT := 12.0  # drone triangle ring

@onready var aim: Node = get_node("../..")  # AimSystem
@onready var _slots: Node = get_node_or_null("../../../ItemSlots")
@onready var _player: Node3D = get_node_or_null("../../..")

const HULL_CLEAR_PX := 90.0  # ring segments this close to the hull's screen spot are dropped


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = aim.reticle_pos
	var id: String = _slots.offensive_id if _slots != null else ""
	match id:
		"machine_gun":
			_draw_machine_gun(c)
		"scatter":
			_draw_scatter(c)
		"sniper":
			_draw_sniper(c)
		"missile":
			_draw_missile(c)
		"drone_swarm":
			_draw_drones(c)
		"radial":
			pass  # no aim, no reticle (user-approved recommendation) — the
			      # hitmarker still anchors at reticle_pos when the wave lands
		"mothership":
			draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)  # the real reticle
			      # is the ground ring at the strike point (mothership_strike.gd)
		_:
			_draw_default(c)


## Empty slot: the original dot + four ticks — the plain "this is your facing".
func _draw_default(c: Vector2) -> void:
	draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		draw_line(c + dir * TICK_INNER, c + dir * TICK_OUTER, RETICLE_COLOR, 1.5, true)


## User spec verbatim: "a circle with a gap at the top, where theres a short
## vertical iron sight style line."
func _draw_machine_gun(c: Vector2) -> void:
	var half_gap := deg_to_rad(MG_GAP_DEG) * 0.5
	# the circle, minus its top arc (top = -90°)
	draw_arc(c, MG_RADIUS, -PI * 0.5 + half_gap, PI * 1.5 - half_gap, 48,
			RETICLE_COLOR, 1.8, true)
	# the iron-sight post standing in the gap, crossing the circle line
	draw_line(c + Vector2(0.0, -MG_RADIUS - 5.0), c + Vector2(0.0, -MG_RADIUS + 6.0),
			RETICLE_COLOR, 2.2, true)
	draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)


## The pellet cone made visible: the ring's pixel radius is the scatter cone
## through the camera's CURRENT FOV (same derivation as the sniper scope), so
## what the circle covers on screen is what the spray covers at range.
## 2026-07-31 round 3: PLAIN — the pellet ticks are gone — and the ring is
## drawn as segments so it can SKIP the player's own hull: a HUD circle is
## always-on-top 2D, and the piece crossing your saucer read as a layer pasted
## over the ship. Segments near the hull's screen position are simply dropped.
func _draw_scatter(c: Vector2) -> void:
	var r := 48.0
	var cam: Camera3D = aim.camera
	if cam != null:
		var half_fov := deg_to_rad(cam.fov) * 0.5
		if half_fov > 0.001:
			r = (get_viewport_rect().size.y * 0.5) \
					* tan(deg_to_rad(Tuning.scatter_cone_deg)) / tan(half_fov)
	var hole := Vector2(INF, INF)
	if cam != null and _player != null \
			and not cam.is_position_behind(_player.global_position):
		hole = cam.unproject_position(_player.global_position)
	var segs := 72
	for k in segs:
		var p1 := c + Vector2.RIGHT.rotated(TAU * k / segs) * r
		var p2 := c + Vector2.RIGHT.rotated(TAU * (k + 1) / segs) * r
		if hole.is_finite() and ((p1 + p2) * 0.5).distance_to(hole) < HULL_CLEAR_PX:
			continue
		draw_line(p1, p2, RETICLE_COLOR, 1.6, true)
	draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)


## Snipery: fine hairs with a centre gap, inside a small ring — the unscoped
## promise of the scope you get when you pull the trigger.
func _draw_sniper(c: Vector2) -> void:
	draw_arc(c, SNIPE_RING, 0.0, TAU, 32, RETICLE_COLOR, 1.2, true)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		draw_line(c + dir * SNIPE_HAIR_IN, c + dir * SNIPE_HAIR_OUT,
				RETICLE_COLOR, 1.0, true)
	draw_circle(c, 1.5, RETICLE_COLOR)


## Torpedoes: a lock diamond around the dot.
func _draw_missile(c: Vector2) -> void:
	var pts := [c + Vector2(0, -DIAMOND), c + Vector2(DIAMOND, 0),
			c + Vector2(0, DIAMOND), c + Vector2(-DIAMOND, 0)]
	for i in 4:
		draw_line(pts[i], pts[(i + 1) % 4], RETICLE_COLOR, 1.8, true)
	draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)


## Drones: three tiny saucer-lenses in a triangle around the dot — a swarm
## waiting to happen.
func _draw_drones(c: Vector2) -> void:
	for k in 3:
		var p := c + Vector2.UP.rotated(TAU * k / 3.0) * DRONE_ORBIT
		draw_rect(Rect2(p.x - 3.5, p.y - 1.2, 7.0, 2.4), RETICLE_COLOR)
		draw_rect(Rect2(p.x - 1.5, p.y - 2.6, 3.0, 1.6), RETICLE_COLOR)
	draw_circle(c, CENTER_DOT_RADIUS, RETICLE_COLOR)
