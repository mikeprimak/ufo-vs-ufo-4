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

## ⚑ HIGH CONTRAST (2026-07-31 user ruling: "the reticle is a critical piece of
## gameplay UI and should pop as much as the ship and the projectiles"). It was a
## 1.5px pale-cyan line with nothing behind it, which is invisible over a lit
## saucer, a muzzle flash, the floodlit base or a daylight wheat field — i.e.
## exactly where you are looking when it matters.
##
## Every stroke is now drawn TWICE: a fat near-black shadow first, the bright
## core on top. That is what makes an overlay readable on ANY background rather
## than on a dark one — the same trick the HUD text has always used (`_text`'s
## outline) — and it costs nothing but a second immediate-mode call on ~20
## primitives. The core also went to near-white: a saturated hue competes with
## the six identity colours, white belongs to nobody. Strokes are thicker too.
## Every reticle goes through _line/_arc/_dot below; nothing draws raw.
const RETICLE_COLOR := Color(0.92, 1.0, 1.0, 1.0)
const SHADOW_COLOR := Color(0.0, 0.0, 0.04, 0.85)
const SHADOW_GROW := 2.4   # px added to a stroke's width for its shadow pass

const CENTER_DOT_RADIUS := 2.0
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
			_dot(c, CENTER_DOT_RADIUS)  # the real reticle
			      # is the ground ring at the strike point (mothership_strike.gd)
		_:
			_draw_default(c)


# ------------------------------------------------- the two-pass drawing kit
# Shadow first, core second. Nothing else in this file touches the canvas.

func _line(a: Vector2, b: Vector2, w: float) -> void:
	draw_line(a, b, SHADOW_COLOR, w + SHADOW_GROW, true)
	draw_line(a, b, RETICLE_COLOR, w, true)


func _arc(c: Vector2, r: float, from: float, to: float, segs: int, w: float) -> void:
	draw_arc(c, r, from, to, segs, SHADOW_COLOR, w + SHADOW_GROW, true)
	draw_arc(c, r, from, to, segs, RETICLE_COLOR, w, true)


func _dot(c: Vector2, r: float) -> void:
	draw_circle(c, r + SHADOW_GROW * 0.5, SHADOW_COLOR)
	draw_circle(c, r, RETICLE_COLOR)


## Empty slot: the original dot + four ticks — the plain "this is your facing".
func _draw_default(c: Vector2) -> void:
	_dot(c, CENTER_DOT_RADIUS)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		_line(c + dir * TICK_INNER, c + dir * TICK_OUTER, 2.2)


## User spec verbatim: "a circle with a gap at the top, where theres a short
## vertical iron sight style line."
##
## NO CENTRE DOT since 2026-07-31 ("in the machine gun reticle, remove the pixel
## dot in the very center"). The ring plus the post already state the aim, and
## the dot sat on top of the one thing the ring exists to frame — the saucer you
## are putting inside it.
func _draw_machine_gun(c: Vector2) -> void:
	var half_gap := deg_to_rad(MG_GAP_DEG) * 0.5
	# the circle, minus its top arc (top = -90°)
	_arc(c, MG_RADIUS, -PI * 0.5 + half_gap, PI * 1.5 - half_gap, 48, 2.4)
	# the iron-sight post standing in the gap, crossing the circle line
	_line(c + Vector2(0.0, -MG_RADIUS - 5.0), c + Vector2(0.0, -MG_RADIUS + 6.0), 3.0)


## The pellet cone made visible: the ring's pixel radius is the scatter cone
## through the camera's CURRENT FOV (same derivation as the sniper scope), so
## what the arcs enclose on screen is what the spray covers at range.
##
## 2026-07-31 round 4 (user spec: "not a full circle, just three parts of the
## circle — top, bottom right, bottom left"): the ring is now THREE arcs on a
## tripod, and the two gaps at the sides are the point — a full 48px circle at
## the centre of the screen is a hoop you look THROUGH at the fight, and the
## thing you most need to see (a saucer crossing your cone laterally) was the
## thing the ring sat on top of. Three marks still state the cone's width
## exactly; the eye closes the circle for free.
## The round-3 hull skip survives inside them: a HUD circle is always-on-top 2D,
## and the piece crossing your own saucer read as a layer pasted over the ship.
const SCATTER_ARC_DEG := 46.0     # angular width of each of the three marks
const SCATTER_ARCS := [-90.0, 30.0, 150.0]   # top · bottom-right · bottom-left (screen Y is down)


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
	var half := deg_to_rad(SCATTER_ARC_DEG) * 0.5
	var segs := 10
	for centre_deg in SCATTER_ARCS:
		var mid := deg_to_rad(centre_deg)
		for k in segs:
			var a1 := mid - half + (2.0 * half) * float(k) / float(segs)
			var a2 := mid - half + (2.0 * half) * float(k + 1) / float(segs)
			var p1 := c + Vector2.RIGHT.rotated(a1) * r
			var p2 := c + Vector2.RIGHT.rotated(a2) * r
			if hole.is_finite() and ((p1 + p2) * 0.5).distance_to(hole) < HULL_CLEAR_PX:
				continue
			_line(p1, p2, 2.4)
	_dot(c, CENTER_DOT_RADIUS)


## Snipery: fine hairs with a centre gap, inside a small ring — the unscoped
## promise of the scope you get when you pull the trigger.
func _draw_sniper(c: Vector2) -> void:
	_arc(c, SNIPE_RING, 0.0, TAU, 32, 1.8)
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		_line(c + dir * SNIPE_HAIR_IN, c + dir * SNIPE_HAIR_OUT, 1.6)
	_dot(c, 1.5)


## Torpedoes: a lock diamond around the dot.
func _draw_missile(c: Vector2) -> void:
	var pts := [c + Vector2(0, -DIAMOND), c + Vector2(DIAMOND, 0),
			c + Vector2(0, DIAMOND), c + Vector2(-DIAMOND, 0)]
	for i in 4:
		_line(pts[i], pts[(i + 1) % 4], 2.4)
	_dot(c, CENTER_DOT_RADIUS)


## Drones: three tiny saucer-lenses in a triangle around the dot — a swarm
## waiting to happen.
func _draw_drones(c: Vector2) -> void:
	for k in 3:
		var p := c + Vector2.UP.rotated(TAU * k / 3.0) * DRONE_ORBIT
		var lens := Rect2(p.x - 3.5, p.y - 1.2, 7.0, 2.4)
		var dome := Rect2(p.x - 1.5, p.y - 2.6, 3.0, 1.6)
		# BOTH shadows before EITHER core: the two glyphs touch, so interleaving
		# them would let the dome's shadow pass paint over the lens's lit edge
		draw_rect(lens.grow(SHADOW_GROW * 0.5), SHADOW_COLOR)
		draw_rect(dome.grow(SHADOW_GROW * 0.5), SHADOW_COLOR)
		draw_rect(lens, RETICLE_COLOR)
		draw_rect(dome, RETICLE_COLOR)
	_dot(c, CENTER_DOT_RADIUS)
