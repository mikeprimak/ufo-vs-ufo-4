## Bespoke saucer hulls — one silhouette per roster profile (ART_DIRECTION_SPEC
## open #3: "saucers are the hero asset and the one place bespoke geometry may
## be worth the effort"). LOOKS ONLY: nothing here touches stats, the collision
## disc, or any gameplay number — Phase 5's profiles still do all the work.
##
## Built from Godot primitives at low segment counts (faceted on purpose — the
## toon shader wants hard edges, and the inverted-hull outline doubles the draw
## call for every mesh, so each hull stays under ~10 parts, PERFORMANCE.md).
##
## Three rules every hull obeys, because they are load-bearing:
##  1. A FORWARD TELL at -Z. The facing IS the aim (AIMING_SPEC §3) — you must
##     read which way a saucer points from behind, above, and at range.
##  2. Hull parts use the shared dark StandardMaterial3D so `ArtPipeline` folds
##     them all into ONE cached toon material; accent parts are emissive, which
##     is what `apply_identity()` recolors to the per-player identity hue.
##  3. The `Lights` node is REUSED, never replaced — player_ufo.gd holds an
##     @onready reference to it and spins it (`rim_spin_deg`).
##
## Consumers `const SaucerHulls := preload(...)` this (no class_name: the global
## class cache doesn't survive fresh headless runs — same reason as ArtPipeline).

const HULL_COLOR := Color(0.102, 0.102, 0.141)   # #1A1A24, the §4.6 saucer hull

## Strangers living under Visual that a hull rebuild must NOT eat (found by the
## parked ship-as-hud branch's probe, 2026-08-01): the shield parents its bubble
## here on purpose and keeps a reference — a live profile swap used to free it
## out from under shield_item._process. Same set ArtPipeline.SKIP_IN_HULL
## protects from paint.
const KEEP_IN_REBUILD := ["ShieldBubble", "GhostShell"]

const SaucerFlair := preload("res://scripts/saucer_flair.gd")

static var _hull_mat: StandardMaterial3D = null
static var _accent_mat: StandardMaterial3D = null    # bright strips/lights
static var _glass_mat: StandardMaterial3D = null     # dim canopies — same hue, quieter
static var _dish_mat: StandardMaterial3D = null      # the scanner dish: metal with a standby lamp in it
static var _dead_mat: StandardMaterial3D = null      # EMP blackout — everything lit goes grey
static var _shell_mesh: ArrayMesh = null             # the cloak's one-layer ghost silhouette


## Rebuild `visual`'s geometry as the given profile's hull. Safe to call again
## at runtime (roster_test swaps profiles live) — everything except the Lights
## node is discarded and rebuilt from scratch, so nothing compounds.
##
## ⚑ HULL VARIETY IS SIDELINED (2026-07-28 user call: "all ufos should share the
## same shape as the current user ufo; sideline the ufo variety — do NOT delete
## the backend code, we will rework and re-implement it later"). So this is a
## ONE-LINE diversion at the single chokepoint and nothing below it changed: all
## five hull builders, their comments and their geometry are intact and still
## reachable. `Tuning.saucer_hull_override = ""` restores per-profile hulls
## immediately, with no other edit anywhere.
##
## Note this is SHAPE only. The roster's stats (speed/accel/turn/durability/beam
## and the `size` multiplier that scales the hull) are gameplay and still vary
## per profile — a Mothership is the same silhouette, bigger and tougher.
static func build(visual: Node3D, id: String) -> void:
	if Tuning.saucer_hull_override != "":
		id = Tuning.saucer_hull_override
	var lights := visual.get_node_or_null("Lights") as Node3D
	if lights == null:
		lights = Node3D.new()
		lights.name = "Lights"
		visual.add_child(lights)
	for n in visual.get_children():
		if n != lights and not KEEP_IN_REBUILD.has(String(n.name)):
			_discard(n)
	for n in lights.get_children():
		_discard(n)
	lights.rotation = Vector3.ZERO   # a live swap shouldn't inherit the old spin
	match id:
		"mothership": _mothership(visual, lights)
		"scout": _scout(visual, lights)
		"interceptor": _interceptor(visual, lights)
		"harvester": _harvester(visual, lights)
		_: _classic(visual, lights)


# ---- The roster ----------------------------------------------------------

## CLASSIC — the icon everyone pictures: bevelled disc, dome, rim lights. The
## baseline profile flies the baseline shape; every other hull is read against
## this one.
static func _classic(v: Node3D, lights: Node3D) -> void:
	# ⚑ THE TOPSIDE SLOPE MEETS THE DOME (2026-07-31 user ask: "there is a
	# flattened part between the topside slope and the dome — remove the flattened
	# area, make the slope meet the dome"). The disc's top radius was 0.9 while the
	# dome is only ~0.59 wide where it crosses the disc's top face, so the hull
	# wore a 0.3-wide flat collar around the canopy. Pulling the top radius in to
	# just UNDER the dome's width at that height (0.58 vs 0.5916) makes the cone
	# run straight into the sphere: no collar, one continuous profile, and the
	# dome overhangs by a hair so a segment-count mismatch can never open a seam.
	_part(v, "Disc", _cylinder(0.58, 1.4, 0.5, 16), Vector3.ZERO)
	_part(v, "Skirt", _cylinder(1.35, 0.5, 0.4, 16), Vector3(0, -0.42, 0))
	# The Dome is the canopy, so it is the GLASS — 2026-07-29, "the dome green
	# glass".
	# ⚑ IT CARRIES THE GLASS MATERIAL IN EVERY PALETTE SINCE 2026-07-31 (user:
	# "I want dome lit in all scenarios"). It used to ship the plain HULL material
	# with a glass TAG hung on it, so that the blue world could read the tag while
	# night stayed byte-identical — and byte-identical is exactly what the user is
	# overruling: night painted the dome as dark toon hull, so the lit canopy only
	# existed in two of the four arenas. Handing it `_glass()` outright makes night
	# paint from the material like it always has and get a dim identity-hued cap
	# (energy 0.45 vs the rim lamps' 1.6, so it reads as a lit canopy, never as a
	# lamp), and blue/real are untouched because they paint from the tag, which
	# `_part` now derives from this material anyway.
	_part(v, "Dome", _sphere(0.6, 12), Vector3(0, 0.35, 0), Vector3.ZERO, _glass())
	# ⚑ THE NOSE IS GONE (2026-07-31: "remove nose") AND SO IS THE CANOPY BROW
	# (2026-08-01 playtest verdict: "remove the peak. its fine without it" — the
	# forward-pushed Canopy that round 7 made the front tell). The forward tell
	# (rule 1 above, and facing IS the aim) now rests ENTIRELY on the back-quarter
	# greebles — mast left, dish right — reading as front-smooth / back-cluttered,
	# and the playtest says that is enough. If the flair placement ever changes,
	# it is the whole tell that changes.
	# ⚑ SILHOUETTE LAMPS, NOT A STRIP (2026-07-31 user ask, supersedes the round-5
	# RimStrip torus: "instead of the solid ring of light around the outside of the
	# ship make it closely spaced circular lights on the lower side of the ufo, at
	# its outer edge — like silhouette indicator lights, designed to make it
	# visible"). A continuous belt reads as a painted band; discrete lamps read as
	# a machine's marker lights, and the gaps between them are what make the belt
	# legible as lamps at all.
	#
	# Built as TWO MERGED MESHES holding alternate lamps rather than N nodes, and
	# that is load-bearing twice over: 24 separate MeshInstance3Ds would be 24 draw
	# calls per saucer (potato doctrine says no), and the interleaved split is
	# exactly what the boost blink needs — flipping A/B visibility alternates every
	# other lamp for free, with no per-lamp material work at all (saucer_flair.gd).
	# Static on the hull, NOT in Lights: that node spins, and a rotationally
	# symmetric ring spinning is a ring standing still — a wasted transform.
	#
	# ⚑ AND THEY SIT FLUSH (2026-07-31 user ask: "make the silhouette lights much
	# flatter, so they appear flush with the body of the craft, like pot lights in
	# a residential ceiling"). Round 6 hung little BALLS proud of the lower edge,
	# which reads as beads glued on. A pot light is a disc set INTO the surface, so
	# each lamp is squashed to rim_lamp_flatten in height and the belt is lifted to
	# rim_lamp_y — up against the skirt's sloped underside, where a flat disc is
	# bedded in the surface instead of hanging off it. Same 24 lamps, same two
	# draw calls, same A/B split for the boost chase.
	var n: int = Tuning.rim_lamp_count
	_part(v, "RimLampsA", _lamp_ring_mesh(n, 0, 1.30, Tuning.rim_lamp_y,
			Tuning.rim_lamp_radius, Tuning.rim_lamp_flatten),
			Vector3.ZERO, Vector3.ZERO, _accent())
	_part(v, "RimLampsB", _lamp_ring_mesh(n, 1, 1.30, Tuning.rim_lamp_y,
			Tuning.rim_lamp_radius, Tuning.rim_lamp_flatten),
			Vector3.ZERO, Vector3.ZERO, _accent())
	# LANDING LIGHTS — four, and BIG since 2026-07-31 ("make the four underside
	# lights large in diameter, think of them like large landing lights"). Squashed
	# into lenses rather than balls: a big sphere hanging under the belly is a
	# bauble, a wide flat one is a lamp housing pointing at the ground.
	_ring_lights(lights, 4, 0.78, Tuning.landing_light_radius, -0.50, 0.42)
	# The two bits of flair (antenna + scanner dish) and their driver.
	_flair(v)


## MOTHERSHIP — a stepped barge. Wide slab, second deck, blocky bridge, and a
## fat collector ring slung under it: the biggest beam in the game should look
## like industrial plant, and the widest hull should look impossible to miss.
static func _mothership(v: Node3D, lights: Node3D) -> void:
	_part(v, "Plate", _cylinder(1.35, 1.55, 0.3, 16), Vector3(0, -0.1, 0))
	_part(v, "Deck", _cylinder(0.95, 1.3, 0.42, 16), Vector3(0, 0.24, 0))
	_part(v, "Bridge", _box(Vector3(0.9, 0.3, 1.15)), Vector3(0, 0.6, 0.1))
	_part(v, "PodL", _box(Vector3(0.34, 0.34, 0.9)), Vector3(-1.05, 0.1, 0.55))
	_part(v, "PodR", _box(Vector3(0.34, 0.34, 0.9)), Vector3(1.05, 0.1, 0.55))
	_part(v, "Collector", _torus(0.62, 1.0, 14, 6), Vector3(0, -0.34, 0))
	_part(v, "Prow", _box(Vector3(0.5, 0.16, 0.8)), Vector3(0, 0.5, -0.75), Vector3.ZERO, _accent())
	_ring_lights(lights, 6, 1.45, 0.13, -0.04)


## SCOUT — a needle, not a saucer. Long flattened teardrop, coned nose, swept
## fins: the fast/fragile profile should look like it is already leaving.
static func _scout(v: Node3D, lights: Node3D) -> void:
	var body := _part(v, "Body", _sphere(0.62, 12), Vector3(0, 0.02, 0.15))
	body.scale = Vector3(0.95, 0.5, 1.9)
	_part(v, "Nose", _cone(0.34, 1.1, 10), Vector3(0, 0.02, -1.35), Vector3(-90, 0, 0))
	_part(v, "FinL", _box(Vector3(0.07, 0.42, 0.95)), Vector3(-0.62, 0.16, 0.75), Vector3(0, 0, 32))
	_part(v, "FinR", _box(Vector3(0.07, 0.42, 0.95)), Vector3(0.62, 0.16, 0.75), Vector3(0, 0, -32))
	_part(v, "Canopy", _sphere(0.3, 10), Vector3(0, 0.22, -0.35), Vector3.ZERO, _glass())
	_part(v, "Tip", _box(Vector3(0.12, 0.12, 0.22)), Vector3(0, 0.02, -1.85), Vector3.ZERO, _accent())
	_wing_lights(lights, 0.95, 0.1, 0.1, 0.95)


## INTERCEPTOR — an arrowhead with guns. Delta wing, twin nacelles, chin
## barrel: turn rate is aim speed, so the duelist is the one hull whose nose
## you can read from any angle.
static func _interceptor(v: Node3D, lights: Node3D) -> void:
	_part(v, "Wing", _prism(Vector3(2.5, 2.3, 0.26)), Vector3(0, 0, 0.2), Vector3(-90, 0, 0))
	_part(v, "Spine", _box(Vector3(0.55, 0.3, 1.5)), Vector3(0, 0.2, 0.35))
	_part(v, "NacelleL", _cylinder(0.2, 0.2, 1.5, 10), Vector3(-0.8, 0.02, 0.35), Vector3(90, 0, 0))
	_part(v, "NacelleR", _cylinder(0.2, 0.2, 1.5, 10), Vector3(0.8, 0.02, 0.35), Vector3(90, 0, 0))
	_part(v, "Cannon", _box(Vector3(0.13, 0.13, 1.0)), Vector3(0, -0.14, -0.85))
	_part(v, "Canopy", _sphere(0.32, 10), Vector3(0, 0.33, -0.1), Vector3.ZERO, _glass())
	_part(v, "Muzzle", _box(Vector3(0.16, 0.16, 0.2)), Vector3(0, -0.14, -1.4), Vector3.ZERO, _accent())
	_wing_lights(lights, 0.8, 0.05, 0.11, 1.15)


## HARVESTER — a farm rig. Octagonal drum, flared intake funnel underneath,
## two silo tanks: the economy profile wears its job, and the flare telegraphs
## the fastest draw-up in the roster.
static func _harvester(v: Node3D, lights: Node3D) -> void:
	_part(v, "Drum", _cylinder(0.92, 1.02, 0.62, 8), Vector3(0, 0.08, 0))
	# The funnel flares WIDER than the drum: the intake mouth is the read, and
	# it telegraphs the roster's fastest draw-up from above.
	_part(v, "Funnel", _cylinder(0.45, 1.4, 0.55, 8), Vector3(0, -0.5, 0))
	_part(v, "Cap", _cylinder(0.6, 0.85, 0.24, 8), Vector3(0, 0.48, 0))
	_part(v, "SiloL", _capsule(0.24, 0.85, 8), Vector3(-1.22, 0.22, 0.15))
	_part(v, "SiloR", _capsule(0.24, 0.85, 8), Vector3(1.22, 0.22, 0.15))
	_part(v, "Boom", _box(Vector3(0.2, 0.2, 0.9)), Vector3(0, -0.05, -1.15))
	_part(v, "Lamp", _box(Vector3(0.42, 0.18, 0.24)), Vector3(0, -0.05, -1.6), Vector3.ZERO, _accent())
	_ring_lights(lights, 3, 1.1, 0.12, -0.45)


# ---- Parts ---------------------------------------------------------------

## Lights ride the reused `Lights` node so the player's rim spin still turns
## them; `y` lets a hull hang its lights under the rim (the harvester's funnel).
## `flatten` squashes the ball into a LENS (1.0 = untouched) — a landing light is
## a wide shallow housing, and a big sphere would just be a bauble.
static func _ring_lights(lights: Node3D, count: int, radius: float, size: float,
		y: float, flatten := 1.0) -> void:
	for i in count:
		var a := TAU * float(i) / float(count)
		var mi := _part(lights, "Light%d" % i, _sphere(size, 8),
				Vector3(sin(a) * radius, y, cos(a) * radius), Vector3.ZERO, _accent())
		if not is_equal_approx(flatten, 1.0):
			mi.scale = Vector3(1.0, flatten, 1.0)


## ---- Flair (2026-07-31 user ask) -------------------------------------------
## "Two bits of flair": an ANTENNA on the back-left corner with a tiny beacon on
## top (wired to the engine's accent bus — the travel sound has always emitted
## `accent_started`/`accent_env` for exactly this, ufo_engine.gd §the accent bus),
## and — the "somewhere else, open to suggestions" half — a SCANNER DISH on the
## back-right that sweeps slowly on its own.
##
## Why a dish: a saucer is rotationally symmetric, so past the nose there is
## nothing to read its orientation from. A tall thin mast on one back quarter and
## a low wide dish on the other give the hull a legible LEFT and RIGHT — free
## information every time somebody circle-strafes you — and the sweep is idle
## motion that costs one rotate_y a frame.
## BOTH LIVE AT THE BACK, and that is the forward tell talking (rule 1): the dish
## is accent-class, so it glows in the identity hue, and the first cut had it on
## the front-right where from above it sat right beside the nose and competed
## with the one part whose whole job is saying which way you point. Behind the
## dome, it can't.
## Both are static geometry on the hull; `saucer_flair.gd` on the parent drives
## the spin, the beacon and the boost blink.
static func _flair(v: Node3D) -> void:
	var f := Node3D.new()
	f.name = "Flair"
	f.set_script(SaucerFlair)
	# ⚑ ADDED TO THE TREE LAST. add_child on a parent that is already in the tree
	# runs the child's _ready THERE AND THEN, so building the greebles afterwards
	# means the driver caches null for every one of them — which shipped once as a
	# beacon that never lit and a dish that never turned.
	# where the topside slope sits at radius 0.9 (the cone runs r 1.4 @ y −0.25 to
	# r 0.58 @ y +0.25), so both greebles are ROOTED in the hull, not floating
	var base_y := 0.05
	var q := 0.64                      # 0.9 × sin 45° — the diagonal corners
	# antenna, back-left (nose is −Z, so back is +Z)
	_part(f, "Mast", _cylinder(0.02, 0.045, 0.5, 6), Vector3(-q, base_y + 0.22, q))
	# ⚑ THE BEACON IS TWO BALLS, ONE VISIBLE AT A TIME (2026-08-01 user report:
	# "the UFO model antenna ball only appears when illuminated — when not it
	# appears invisible"). Exactly right, and it was the whole implementation: the
	# blink was `_tip.visible = on`, so between flashes the mast ended in nothing
	# and the antenna read as broken rather than as off.
	#
	# The fix is GEOMETRY, not materials, and that is deliberate. The obvious
	# alternative — dim the lamp's albedo/emission on the off beat — cannot be done
	# without fighting the paint pipeline: NIGHT hands each part its own duplicated
	# emissive material (art_pipeline.apply_identity) while BLUE/REAL assign a
	# SHARED cached material through material_override, so dimming in place would
	# either be repainted away or would dim every light-class part on every saucer
	# wearing that colour. Two parts in two CLASSES sidestep all of it: the lamp is
	# accent, the unlit ball is hull, and each palette paints them correctly with no
	# special case anywhere. Same mesh, same spot, so the swap is a lamp going out
	# on a ball that never moves. Cost is one hidden MeshInstance3D — never both
	# visible, so the draw count is unchanged.
	_part(f, "TipOff", _sphere(0.06, 6), Vector3(-q, base_y + 0.50, q))
	_part(f, "Tip", _sphere(0.06, 6), Vector3(-q, base_y + 0.50, q), Vector3.ZERO, _accent())
	# scanner dish, back-right — pivot node so it sweeps around its own mount
	# while sitting tilted, without the tilt being spun away
	# ⚑ THE DISH IS ITS OWN CLASS: MOSTLY METAL, A LITTLE LIT (2026-07-31 user ask:
	# "make the tiny rotating satellite dish less bright lit and more metallic —
	# still a little lit, but mostly metal"). It shipped as a full ACCENT, which
	# put it at the rim lamps' 1.6 emission and made a piece of equipment as hot as
	# a marker light. It cannot go to plain hull either — that was the round-6
	# screenshot fix: a shallow bowl aimed at the sky takes the moon at a grazing
	# angle and rendered a dark hexagonal wart on the topside. `_dish()` is the
	# in-between (metallic, dish_emission 0.35 against the lamps' 1.6), and because
	# it is still an emissive StandardMaterial3D, night's apply_identity keeps
	# tinting it the owner's hue while blue/real class it as hull metal.
	_part(f, "ScanPost", _cylinder(0.035, 0.05, 0.16, 6), Vector3(q, base_y + 0.08, q))
	var pivot := Node3D.new()
	pivot.name = "DishPivot"
	pivot.position = Vector3(q, base_y + 0.17, q)
	f.add_child(pivot)
	_part(pivot, "Dish", _cylinder(0.17, 0.05, 0.05, 8), Vector3(0, 0.02, 0),
			Vector3(26, 0, 0), _dish())
	v.add_child(f)


## ---- Damage dressing (2026-08-01, HUD_SPEC §2) -------------------------------
## The close-up half of the four damage states: soot smears bedded on the topside
## slope and crack shards laid on the dome. Built once under a `DamageFX` node
## (listed in `ArtPipeline.SKIP_IN_HULL` — these are soot, not saucer, and must
## never take the identity paint), all hidden; `saucer_damage.gd` raises them with
## the state ladder. The DISTANCE half of the states is lights, greebles and
## smoke, not this — see that file's header for the split.
##
## Placement is trigonometric, not eyeballed, because both surfaces are curved:
## a flat box laid on either needs its local +Y along the surface normal, and
## under Godot's YXZ euler order that is exactly `Vector3(tilt, bearing, 0)` for
## a position built as `(sin(bearing)·h, y, cos(bearing)·h)`. Same identity for
## the cone and the sphere; only the tilt differs (the slope's constant 31°, the
## dome's polar angle).
static func build_damage_marks(fx: Node3D) -> void:
	# soot on the topside slope, at bearings that dodge both greebles (mast −45°,
	# dish +45°) — a smear ON the antenna would read as the antenna, not as damage
	_scorch_mark(fx, "Scorch0", Vector2(0.40, 0.30), -139.8, 7)
	_scorch_mark(fx, "Scorch1", Vector2(0.34, 0.26), 77.0, 5)
	_scorch_mark(fx, "Scorch2", Vector2(0.46, 0.30), 170.2, 6)
	# cracks across the dome — thin shards, each on the sphere's surface
	_dome_crack(fx, "Crack0", Vector3(0.02, 0.015, 0.40), 45.0, 155.0)
	_dome_crack(fx, "Crack1", Vector3(0.34, 0.015, 0.02), 58.0, -55.0)
	_dome_crack(fx, "Crack2", Vector3(0.02, 0.015, 0.30), 28.0, 95.0)
	for mi in fx.get_children():
		(mi as MeshInstance3D).visible = false


## One soot smear, yawed to its bearing and pitched onto the topside slope (the
## cone climbs ~31° from r 1.4 @ y −0.25 to r 0.58 @ y +0.25, so +31° about local
## X beds a flat disc against it). Sat a hair proud of the surface at r 0.95.
## ⚑ A SQUASHED LOW-SEG CYLINDER, NOT A BOX. The first cut used a flat box and
## the render showed exactly what a box is: a hard-edged rectangle lying on the
## hull, which reads as a PANEL, not as a burn — and night's toon shader collapses
## it to one flat black quad, making it worse. Five to seven sides scaled into an
## oval is an irregular splotch for the same one draw call, and each mark gets a
## different count so three burns on one hull never read as three of the same
## decal. Same trick as the rest of the geometry: shape does the work, no texture.
static func _scorch_mark(fx: Node3D, mark_name: String, size: Vector2,
		bearing_deg: float, sides: int) -> void:
	var b := deg_to_rad(bearing_deg)
	var mi := _part(fx, mark_name, _cylinder(0.5, 0.5, 0.015, sides),
			Vector3(sin(b) * 0.95, 0.045, cos(b) * 0.95),
			Vector3(31, bearing_deg, 0), _scorch())
	mi.scale = Vector3(size.x, 1.0, size.y)   # the unit disc stretched into an oval smear


## One crack shard on the dome (a sphere of radius 0.6 centred at y 0.35), placed
## by polar angle from straight up and bearing from +Z, and laid tangent.
static func _dome_crack(fx: Node3D, mark_name: String, size: Vector3,
		polar_deg: float, bearing_deg: float) -> void:
	const R := 0.605                      # 0.6 + half the shard's thickness, so it never z-fights
	var p := deg_to_rad(polar_deg)
	var b := deg_to_rad(bearing_deg)
	_part(fx, mark_name, _box(size),
			Vector3(sin(b) * sin(p) * R, 0.35 + cos(p) * R, cos(b) * sin(p) * R),
			Vector3(polar_deg, bearing_deg, 0), _scorch())


## ONE MESH holding every OTHER lamp of the silhouette ring (offset 0 = evens,
## 1 = odds). Merged rather than one node per lamp because 24 MeshInstance3Ds is
## 24 draw calls per saucer and there are six of them; merged, the whole belt is
## two. The A/B split is the blink: alternate lamps live in different meshes, so
## "one off while its neighbour is on" is two `visible` flags, not 24 materials.
## Cached — the geometry is identical on every saucer (all hulls are the same
## shape now), so all six share the same two meshes.
static var _lamp_rings := {}

## `flatten` squashes each lamp in Y (1.0 = a ball) — that is what makes it a pot
## light rather than a bead. Baked into the merged geometry rather than set on the
## node, because the whole belt is one mesh: there is no per-lamp node to scale.
static func _lamp_ring_mesh(count: int, offset: int, radius: float, y: float,
		size: float, flatten := 1.0) -> ArrayMesh:
	var key := "%d/%d/%.3f/%.3f/%.3f/%.3f" % [count, offset, radius, y, size, flatten]
	if _lamp_rings.has(key):
		return _lamp_rings[key]
	var proto := SphereMesh.new()
	proto.radius = size
	proto.height = size * 2.0
	proto.radial_segments = 6     # a lamp this small is a dot at any real range
	proto.rings = 3
	var squash := Basis().scaled(Vector3(1.0, flatten, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var i := offset
	while i < count:
		var a := TAU * float(i) / float(count)
		st.append_from(proto, 0,
				Transform3D(squash, Vector3(sin(a) * radius, y, cos(a) * radius)))
		i += 2
	var m: ArrayMesh = st.commit()
	_lamp_rings[key] = m
	return m


## ---- The cloak's ghost shell -----------------------------------------------
## ⚑ ONE SURFACE, ONE LAYER (2026-07-31 user report: "the cloak makes all the
## individual pieces of the ufo model transparent, but it becomes visible they
## are all pieces — you can see the nose through the back of the dome. How do you
## make it look unified even when transparent?").
##
## You cannot fix that by tuning alpha. A hull is ~9 overlapping primitives, and
## alpha blending composites EVERY surface a ray crosses — so the interior of the
## craft is drawn on top of itself and the ghost turns into an x-ray of its own
## parts list. Nor can you sort your way out: transparent draws back-to-front, so
## the near part lands on top of the far one by design.
##
## The fix is to stop drawing the parts at all and draw the SILHOUETTE instead:
## one lathe of the hull's outer profile, back-face culled, so every pixel of the
## ghost has exactly ONE surface behind it and the alpha is whatever you asked for
## — uniformly, everywhere. The nose is appended into the SAME surface, after the
## lathe, so where it enters the disc the disc's triangles are already in the
## depth buffer and the buried part is rejected instead of blended (the material
## writes depth, cloak_item.gd). Bonus: the whole cloaked hull is now ONE draw
## call instead of nine, and the shape is shared by every saucer in the match.
static func ghost_shell_mesh() -> ArrayMesh:
	if _shell_mesh != null:
		return _shell_mesh
	# the classic hull's outer profile as (radius, y), bottom centre → apex
	var prof: Array[Vector2] = [
		Vector2(0.0, -0.64), Vector2(0.52, -0.63), Vector2(1.42, -0.26),
		Vector2(0.60, 0.26),
	]
	for i in range(0, 7):                       # the dome, as an arc
		var a := PI * 0.5 * float(i) / 6.0
		prof.append(Vector2(cos(a) * 0.6, 0.35 + sin(a) * 0.6))
	var seg := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		for j in seg:
			var t0 := TAU * float(j) / float(seg)
			var t1 := TAU * float(j + 1) / float(seg)
			var a0 := _lathe(prof[i], t0)
			var b0 := _lathe(prof[i + 1], t0)
			var a1 := _lathe(prof[i], t1)
			var b1 := _lathe(prof[i + 1], t1)
			# wound so the face normal points OUTWARD (the profile climbs in y)
			_tri(st, a0, b0, a1)
			_tri(st, b0, b1, a1)
	# The nose used to be appended here, last, so its buried root was depth-
	# rejected rather than blended. The hull has no nose since 2026-07-31, so the
	# shell is a pure lathe again — which is the ideal case for this trick: a
	# convex surface of revolution, exactly one front face per pixel.
	_shell_mesh = st.commit()
	return _shell_mesh


static func _lathe(p: Vector2, theta: float) -> Vector3:
	return Vector3(p.x * cos(theta), p.y, p.x * sin(theta))


## One triangle with its flat face normal, right-hand rule — so a→b→c wound
## counter-clockwise seen from OUTSIDE is a front face, which is what CULL_BACK
## on the ghost material relies on.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	st.set_normal(n); st.add_vertex(a)
	st.set_normal(n); st.add_vertex(b)
	st.set_normal(n); st.add_vertex(c)


## ---- EMP BLACKOUT -----------------------------------------------------------
## ⚑ 2026-07-31 user spec: "when someone is hit by an EMP, their lights and dome
## light should turn off, so they look grey... then it should light back up."
##
## The bodies own the tilt and the sink; this owns the going-dark half, because
## this is the file that knows which parts are lights. Every LIGHT- and GLASS-
## class part takes a shared dead-grey `material_override` — override beats both
## the surface overrides night paints with and the overrides blue paints with, so
## ONE mechanism blacks a saucer out in all three palettes.
##
## Turning it back on clears the overrides and the caller then repaints
## (`body.repaint_hull()`): under BLUE the identity colour IS a material_override,
## so "clear the override" and "restore the saucer" are opposites — the same trap
## the cloak's restore hit on 2026-07-29. Clearing first and repainting second is
## correct under all three.
static func blackout(visual: Node3D, on: bool) -> void:
	var dead: StandardMaterial3D = _dead() if on else null
	for mi in _lit_parts(visual):
		mi.material_override = dead


## Everything on the hull that EMITS: the rim lamp belts, the four landing
## lights, the dome, the antenna beacon, and the dish's standby lamp.
## Not the bare metal — a dead saucer is unlit, not invisible.
## GhostShell/ShieldBubble are strangers under Visual with their own rules
## (ArtPipeline.SKIP_IN_HULL).
static func _lit_parts(visual: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [visual]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if String(n.name) == "GhostShell" or String(n.name) == "ShieldBubble":
			continue
		var mi := n as MeshInstance3D
		if mi != null:
			var kind := mi.get_meta("part_class", PART_HULL) as String
			if kind == PART_LIGHT or kind == PART_GLASS or kind == PART_DISH:
				out.append(mi)
		for c in n.get_children():
			stack.append(c)
	return out


## The dead grey, for strangers: `saucer_damage.gd` darkens the dome and the
## scanner dish with it at critical health. The SAME material object the EMP
## blackout uses, on purpose — the two systems can both write it onto the dome
## without fighting, because assigning the same override twice is a no-op.
static func dead_material() -> StandardMaterial3D:
	return _dead()


## Dead grey. Lit (not unshaded) so the shape still reads under whatever the
## arena's moon or sun is doing — a powerless machine, not a silhouette.
static func _dead() -> StandardMaterial3D:
	if _dead_mat == null:
		_dead_mat = StandardMaterial3D.new()
		_dead_mat.albedo_color = Color(0.24, 0.24, 0.27)
		_dead_mat.metallic = 0.25
		_dead_mat.roughness = 0.75
	return _dead_mat


## Two lights on the wingtips instead of a ring — the aircraft-shaped hulls
## have no rim to run one around.
static func _wing_lights(lights: Node3D, x: float, y: float, size: float, z: float) -> void:
	_part(lights, "LightL", _sphere(size, 8), Vector3(-x, y, z), Vector3.ZERO, _accent())
	_part(lights, "LightR", _sphere(size, 8), Vector3(x, y, z), Vector3.ZERO, _accent())


## What KIND of part this is, stamped on the MeshInstance as metadata. Rule 2
## above says the material tells you — and it did, until the blue world wanted
## three classes instead of two (2026-07-29 user ruling: "the body should look
## like green metal, the dome green glass, the lights green lights"). Hull and
## accent were separable by `emission_enabled`; GLASS is emissive too, so it was
## indistinguishable from a rim light by inspection. The tag says it outright.
## Node.duplicate() copies metadata, so a drone built from a duplicated hull
## (drone.gd) inherits the right classes for free.
const PART_HULL := "hull"
const PART_GLASS := "glass"
const PART_LIGHT := "light"
## The scanner dish: metal to the painters (ArtPipeline._saucer_material has no
## "dish" case, so it falls through to the hull/metal branch — which is the whole
## point of the 2026-07-31 "more metallic" ask) but a LIGHT to the EMP blackout,
## because the standby lamp in it is still something a power cut takes out.
const PART_DISH := "dish"


## The `kind_override` argument is GONE (2026-07-31): its only ever caller was the
## classic Dome, tagged glass while shipping the hull material so night could stay
## byte-identical — and the user has since asked for a lit dome in every palette,
## so the Dome carries `_glass()` outright and the material tells the truth again.
static func _part(parent: Node, name: String, mesh: Mesh, pos: Vector3,
		rot_deg := Vector3.ZERO, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))
	var use: Material = mat if mat != null else _hull()
	mi.set_surface_override_material(0, use)
	var kind := PART_HULL
	if use == _glass_mat:
		kind = PART_GLASS
	elif use == _accent_mat:
		kind = PART_LIGHT
	elif use == _dish_mat:
		kind = PART_DISH
	mi.set_meta("part_class", kind)
	parent.add_child(mi)
	return mi


static func _discard(n: Node) -> void:
	n.get_parent().remove_child(n)   # gone THIS frame — a live profile swap must not double up
	n.queue_free()


# ---- Materials (shared: one toon material covers every saucer hull) -------

static func _hull() -> StandardMaterial3D:
	if _hull_mat == null:
		_hull_mat = StandardMaterial3D.new()
		_hull_mat.albedo_color = HULL_COLOR
		_hull_mat.metallic = 0.4
		_hull_mat.roughness = 0.35
	return _hull_mat


static func _accent() -> StandardMaterial3D:
	if _accent_mat == null:
		_accent_mat = StandardMaterial3D.new()
		_accent_mat.albedo_color = Color(0.1, 0.2, 0.2)
		_accent_mat.emission_enabled = true      # = apply_identity() repaints it
		_accent_mat.emission = Color(0.35, 1.0, 0.85)
		_accent_mat.emission_energy_multiplier = 1.6
	return _accent_mat


## Soot. Non-emissive near-black — it lives under `DamageFX`, which the saucer
## painters skip entirely, and night's toonify collapsing it to one dark band is
## exactly what a burn mark wants to be.
static var _scorch_mat: StandardMaterial3D = null

static func _scorch() -> StandardMaterial3D:
	if _scorch_mat == null:
		_scorch_mat = StandardMaterial3D.new()
		_scorch_mat.albedo_color = Color(0.045, 0.045, 0.055)
		_scorch_mat.roughness = 1.0
	return _scorch_mat


## The scanner dish (2026-07-31): brushed metal that happens to have a standby
## lamp in it. Emissive, so night's apply_identity still tints it the owner's hue
## and toonify still leaves it alone — but at a fraction of the lamps' energy, and
## with a real metallic/roughness pair underneath so the moon does the rest.
static func _dish() -> StandardMaterial3D:
	if _dish_mat == null:
		_dish_mat = StandardMaterial3D.new()
		_dish_mat.albedo_color = Color(0.34, 0.35, 0.40)   # plain grey equipment
		_dish_mat.metallic = 0.9
		_dish_mat.roughness = 0.28
		_dish_mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		_dish_mat.emission_enabled = true
		_dish_mat.emission = Color(0.35, 1.0, 0.85)
		_dish_mat.emission_energy_multiplier = Tuning.dish_emission
	return _dish_mat


static func _glass() -> StandardMaterial3D:
	if _glass_mat == null:
		_glass_mat = StandardMaterial3D.new()
		_glass_mat.albedo_color = Color(0.08, 0.1, 0.16)
		_glass_mat.emission_enabled = true
		_glass_mat.emission = Color(0.35, 1.0, 0.85)
		_glass_mat.emission_energy_multiplier = 0.45   # identity hue, half-lit
	return _glass_mat


# ---- Primitives (low segment counts: faceted for the toon shader, cheap) --

static func _cylinder(top: float, bottom: float, height: float, seg: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = seg
	m.rings = 0
	return m


static func _cone(radius: float, height: float, seg: int) -> CylinderMesh:
	return _cylinder(0.02, radius, height, seg)


static func _sphere(radius: float, seg: int) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = seg
	m.rings = maxi(seg / 2, 4)
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _capsule(radius: float, height: float, seg: int) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = seg
	m.rings = 3
	return m


static func _torus(inner: float, outer: float, rings: int, sides: int) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = rings
	m.ring_segments = sides
	return m


static func _prism(size: Vector3) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = size
	return m
