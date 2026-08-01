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

## Strangers living under Visual that a hull rebuild must NOT eat (found by
## _probe_ship, 2026-08-01): the shield parents its bubble here on purpose and
## keeps a reference — a live profile swap used to free it out from under
## shield_item._process. Same set ArtPipeline.SKIP_IN_HULL protects from paint,
## minus DamageFX, which its own driver rebuilds and WANTS wiped with the hull.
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
	# ⚑ THE GREEBLES ARE GONE, THE MOUNTS ARE THE TELL (2026-08-01 user ruling:
	# "i am open to you removing the existing hull ornaments ... it may be
	# necessary to make room for the weapons/defensive items ... with weapons/items
	# on the hull, there is less need for decorative hull ornaments"). The antenna
	# mast and the scanner dish are DELETED, and the two back quarters they held
	# now hold the HARDPOINT MOUNTS (HUD_SPEC §3): offensive rack back-RIGHT (RB),
	# defensive rack back-LEFT (LB) — the item's position on the hull maps to the
	# button that fires it. The forward tell (rule 1) survives the cull because the
	# racks are PERMANENT hull geometry: front-smooth / back-cluttered still reads
	# with two empty slots, and a loaded slot only ADDS to the back clutter. The
	# antenna beacon survives as a small lamp behind the defensive pylon — it is
	# functional, not decorative (the travel sound's accent bus keeps its one
	# visual subscriber, saucer_flair.gd).
	_mounts(v)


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


## ---- Hardpoint mounts (2026-08-01, HUD_SPEC §3) ------------------------------
## The two back-quarter pylons that carry the visible loadout. Geometry only:
## `saucer_hardpoints.gd` (a component on the saucer body) watches the ItemSlots
## and builds/clears the item shapes on these decks; this file just owns the
## racks, the shapes, and the materials — same split as the rest of the hull.
## The old flair (mast + dish) lived on these corners and was deleted to make
## room (2026-08-01 user ruling — see _classic). The pylons inherit its job as
## the back-cluttered half of the forward tell, which is why they are PERMANENT:
## an empty rack is still clutter, so the tell never depends on what you carry.
const MOUNT_Q := 0.72          # back-quarter diagonal (r ≈ 1.02 on the topside slope)
const MOUNT_Y := 0.05
const MOUNT_OFF := "MountOff"  # back-RIGHT — RB, the offensive slot
const MOUNT_DEF := "MountDef"  # back-LEFT — LB, the defensive slot

static func _mounts(v: Node3D) -> void:
	_mount(v, MOUNT_OFF, Vector3(MOUNT_Q, MOUNT_Y, MOUNT_Q))
	_mount(v, MOUNT_DEF, Vector3(-MOUNT_Q, MOUNT_Y, MOUNT_Q))
	var f := Node3D.new()
	f.name = "Flair"
	f.set_script(SaucerFlair)
	# the beacon, aft of the defensive pylon. Parts are built BEFORE add_child:
	# add_child on an in-tree parent runs the driver's _ready there and then, so
	# building afterwards would hand it nulls (shipped once as a dead beacon).
	_part(f, "Beacon", _sphere(0.05, 6),
			Vector3(-MOUNT_Q, MOUNT_Y + 0.14, MOUNT_Q + 0.30), Vector3.ZERO, _accent())
	v.add_child(f)


static func _mount(v: Node3D, mount_name: String, pos: Vector3) -> void:
	var m := Node3D.new()
	m.name = mount_name
	m.position = pos
	v.add_child(m)
	# one dark rack per quarter — rooted in the topside slope (surface y ≈ −0.02
	# at r 1.02, box bottom −0.03), flat item deck on top at local y 0.08
	_part(m, "Pylon", _box(Vector3(0.34, 0.16, 0.48)), Vector3.ZERO)


## The mounted item itself — one distinct silhouette per WEAPONS_SPEC id, built
## from the hull's own material classes so the painters need no new rules: hull
## metal for housings, ACCENT for the glowing signature shape (identity-coloured
## in every palette — a hardpoint is something the saucer emits information
## through), GLASS for the cloak's translucent fin. Silhouette-first (HUD_SPEC
## §3.1): each id is a different SHAPE, not a different colour, and every
## directional item points -Z because the facing is the aim.
## Caller (saucer_hardpoints.gd) parents it under a mount and repaints the hull.
static func build_hardpoint_item(mount: Node3D, id: String) -> Node3D:
	var item := Node3D.new()
	item.name = "Item"
	item.position = Vector3(0, 0.08, 0)   # the pylon's deck
	mount.add_child(item)
	match id:
		"machine_gun":     # stubby gun pod — box housing, fat barrel forward
			_part(item, "Housing", _box(Vector3(0.18, 0.13, 0.30)), Vector3(0, 0.08, 0.05))
			_part(item, "Barrels", _cylinder(0.05, 0.05, 0.36, 8), Vector3(0, 0.08, -0.24),
					Vector3(90, 0, 0), _accent())
		"missile":         # twin-tube rocket pod
			_part(item, "Frame", _box(Vector3(0.24, 0.12, 0.32)), Vector3(0, 0.06, 0))
			_part(item, "TubeL", _cylinder(0.05, 0.05, 0.34, 8), Vector3(-0.065, 0.11, -0.04),
					Vector3(90, 0, 0), _accent())
			_part(item, "TubeR", _cylinder(0.05, 0.05, 0.34, 8), Vector3(0.065, 0.11, -0.04),
					Vector3(90, 0, 0), _accent())
		"radial":          # charge orb on a post
			_part(item, "Post", _cylinder(0.04, 0.05, 0.12, 6), Vector3(0, 0.06, 0))
			_part(item, "Orb", _sphere(0.13, 8), Vector3(0, 0.23, 0), Vector3.ZERO, _accent())
		"drone_swarm":     # rack of three drone bays
			_part(item, "Rail", _box(Vector3(0.32, 0.05, 0.16)), Vector3(0, 0.025, 0))
			for i in 3:
				_part(item, "Bay%d" % i, _box(Vector3(0.085, 0.085, 0.11)),
						Vector3(-0.105 + 0.105 * i, 0.09, 0), Vector3.ZERO, _accent())
		"sniper":          # the long thin barrel — silhouette king
			_part(item, "Cradle", _box(Vector3(0.11, 0.11, 0.26)), Vector3(0, 0.06, 0.06))
			_part(item, "Barrel", _cylinder(0.032, 0.032, 0.66, 8), Vector3(0, 0.10, -0.24),
					Vector3(90, 0, 0))
			_part(item, "Tip", _cylinder(0.042, 0.042, 0.08, 8), Vector3(0, 0.10, -0.54),
					Vector3(90, 0, 0), _accent())
		"scatter":         # wide flat fan, broad edge forward — the spread, drawn
			_part(item, "Base", _box(Vector3(0.16, 0.09, 0.18)), Vector3(0, 0.05, 0.10))
			_part(item, "Fan", _prism(Vector3(0.36, 0.24, 0.10)), Vector3(0, 0.10, -0.08),
					Vector3(90, 0, 0), _accent())
		"mothership":      # uplink spire — the one vertical spike on the hull
			_part(item, "Drum", _cylinder(0.10, 0.12, 0.10, 8), Vector3(0, 0.05, 0))
			_part(item, "Spire", _cone(0.075, 0.42, 8), Vector3(0, 0.31, 0), Vector3.ZERO, _accent())
		"shield":          # squashed emitter bulb — a little dome on the deck
			_part(item, "Pad", _cylinder(0.15, 0.17, 0.06, 10), Vector3(0, 0.03, 0))
			var b := _part(item, "Bulb", _sphere(0.155, 10), Vector3(0, 0.07, 0),
					Vector3.ZERO, _accent())
			b.scale = Vector3(1, 0.55, 1)
		"boost":           # thruster nozzle flaring BACKWARD (+Z)
			_part(item, "Nozzle", _cylinder(0.12, 0.09, 0.30, 8), Vector3(0, 0.09, 0.04),
					Vector3(90, 0, 0))
			_part(item, "Exhaust", _cylinder(0.075, 0.075, 0.06, 8), Vector3(0, 0.09, 0.21),
					Vector3(90, 0, 0), _accent())
		"mine":            # depth-charge drum with a hot band
			_part(item, "Drum", _cylinder(0.12, 0.12, 0.16, 8), Vector3(0, 0.09, 0))
			_part(item, "Band", _cylinder(0.135, 0.135, 0.05, 8), Vector3(0, 0.09, 0),
					Vector3.ZERO, _accent())
		"cloak":           # projector fin — the one translucent hardpoint
			_part(item, "Base", _box(Vector3(0.14, 0.05, 0.30)), Vector3(0, 0.025, 0))
			_part(item, "Fin", _box(Vector3(0.035, 0.26, 0.34)), Vector3(0, 0.17, 0),
					Vector3.ZERO, _glass())
		"decoy":           # a little saucer, riding the big one
			_part(item, "MiniDisc", _cylinder(0.055, 0.15, 0.07, 10), Vector3(0, 0.10, 0))
			_part(item, "MiniDome", _sphere(0.065, 8), Vector3(0, 0.15, 0), Vector3.ZERO, _accent())
		"gravity_well":    # flat ring on a post
			_part(item, "Post", _cylinder(0.04, 0.05, 0.12, 6), Vector3(0, 0.06, 0))
			_part(item, "Ring", _torus(0.10, 0.16, 10, 5), Vector3(0, 0.17, 0), Vector3.ZERO, _accent())
		"plasma_trail":    # the emitter rail, running fore-aft
			_part(item, "Sled", _box(Vector3(0.10, 0.05, 0.42)), Vector3(0, 0.025, 0))
			_part(item, "Rail", _box(Vector3(0.07, 0.06, 0.48)), Vector3(0, 0.08, 0),
					Vector3.ZERO, _accent())
		"emp":             # tesla coil — stacked rings on a core
			_part(item, "Core", _cylinder(0.035, 0.05, 0.26, 6), Vector3(0, 0.13, 0))
			_part(item, "CoilA", _torus(0.05, 0.10, 8, 4), Vector3(0, 0.10, 0), Vector3.ZERO, _accent())
			_part(item, "CoilB", _torus(0.05, 0.10, 8, 4), Vector3(0, 0.19, 0), Vector3.ZERO, _accent())
		_:                 # future/unknown id: a generic glowing crate, never nothing
			_part(item, "Crate", _box(Vector3(0.15, 0.15, 0.15)), Vector3(0, 0.09, 0),
					Vector3.ZERO, _accent())
	return item


## ---- Damage dressing (2026-08-01, HUD_SPEC §2) -------------------------------
## The close-up half of the damage states: scorch smears on the topside slope and
## crack shards draped over the dome. Built once under a `DamageFX` node (listed
## in ArtPipeline.SKIP_IN_HULL — these are soot, not saucer, and must never take
## the identity paint), all hidden; `saucer_damage.gd` raises them with the state
## ladder. The DISTANCE half of the states is lights and smoke, not this.
static func build_damage_marks(fx: Node3D) -> void:
	_scorch_mark(fx, "Scorch0", Vector3(0.40, 0.015, 0.30), -2.44)
	_scorch_mark(fx, "Scorch1", Vector3(0.34, 0.015, 0.26), 1.05)
	_scorch_mark(fx, "Scorch2", Vector3(0.46, 0.015, 0.30), 2.97)
	_part(fx, "Crack0", _box(Vector3(0.02, 0.015, 0.42)), Vector3(0.18, 0.74, -0.20),
			Vector3(18, 30, 0), _scorch())
	_part(fx, "Crack1", _box(Vector3(0.02, 0.015, 0.34)), Vector3(-0.16, 0.70, 0.14),
			Vector3(-14, -40, 8), _scorch())
	_part(fx, "Crack2", _box(Vector3(0.30, 0.015, 0.02)), Vector3(0.02, 0.82, 0.05),
			Vector3(0, 12, 20), _scorch())
	for mi in fx.get_children():
		(mi as MeshInstance3D).visible = false


## One soot smear, yawed to its bearing and pitched to lie on the topside slope
## (the cone climbs ~31° from r 1.4 to r 0.58, so +31° about local X beds a flat
## box against it).
static func _scorch_mark(fx: Node3D, mark_name: String, size: Vector3, bearing: float) -> void:
	_part(fx, mark_name, _box(size),
			Vector3(sin(bearing) * 0.95, 0.045, cos(bearing) * 0.95),
			Vector3(31, rad_to_deg(bearing), 0), _scorch())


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


## The dead grey, for strangers: saucer_damage.gd darkens the dome with it at
## critical health. Same material object the EMP blackout uses on purpose — the
## two systems can overlap on the dome without fighting, because writing the
## same override twice is a no-op.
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


## Soot. Non-emissive near-black — under DamageFX the saucer painters never see
## it, and night's toonify converting it to a dark band is exactly right.
static var _scorch_mat: StandardMaterial3D = null

static func _scorch() -> StandardMaterial3D:
	if _scorch_mat == null:
		_scorch_mat = StandardMaterial3D.new()
		_scorch_mat.albedo_color = Color(0.045, 0.045, 0.055)
		_scorch_mat.roughness = 1.0
	return _scorch_mat


## The scanner dish material. ⚑ UNUSED SINCE 2026-08-01 (the dish went with the
## greeble cull — see _classic) but kept with PART_DISH for the sidelined hull-
## variety rework, which is allowed to bring equipment-class parts back.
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
