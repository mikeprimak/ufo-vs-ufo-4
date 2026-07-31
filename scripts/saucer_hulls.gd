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

static var _hull_mat: StandardMaterial3D = null
static var _accent_mat: StandardMaterial3D = null    # bright strips/noses/lights
static var _glass_mat: StandardMaterial3D = null     # dim canopies — same hue, quieter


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
		if n != lights:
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
	_part(v, "Disc", _cylinder(0.9, 1.4, 0.5, 16), Vector3.ZERO)
	_part(v, "Skirt", _cylinder(1.35, 0.5, 0.4, 16), Vector3(0, -0.42, 0))
	# the Dome is the canopy you can see (the Canopy proper sits inside it), so in
	# the blue world it is the GLASS — 2026-07-29, "the dome green glass". Night
	# keeps painting it as hull, which is why this is a tag and not a material.
	_part(v, "Dome", _sphere(0.6, 12), Vector3(0, 0.35, 0), Vector3.ZERO, null, PART_GLASS)
	_part(v, "Canopy", _sphere(0.42, 10), Vector3(0, 0.42, -0.22), Vector3.ZERO, _glass())
	_part(v, "Nose", _box(Vector3(0.25, 0.15, 0.7)), Vector3(0, 0.1, -1.2), Vector3.ZERO, _accent())
	# THE RIM STRIP (2026-07-31 user ask: "put a ring/strip of lights around the
	# outside of the edge of the ufo disc"). Static on the hull, NOT in Lights:
	# the Lights node spins, and a rotationally symmetric strip spinning is a
	# strip standing still — a wasted transform. One thin torus, one draw call.
	# sits at the disc's WIDEST point (y = -0.25, radius 1.4) so it belts the edge
	# instead of floating off it
	_part(v, "RimStrip", _torus(1.38, 1.47, 24, 4), Vector3(0, -0.25, 0),
			Vector3.ZERO, _accent())
	# LANDING LIGHTS (same ask: "the lights appear as balls sitting on top of the
	# hull — make them smaller, and put them on the bottom so they look like
	# landing lights"). Under the skirt, half the old size, tucked inboard of the
	# rim so the strip above owns the edge.
	_ring_lights(lights, 4, 0.78, 0.06, -0.52)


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
static func _ring_lights(lights: Node3D, count: int, radius: float, size: float, y: float) -> void:
	for i in count:
		var a := TAU * float(i) / float(count)
		_part(lights, "Light%d" % i, _sphere(size, 8),
				Vector3(sin(a) * radius, y, cos(a) * radius), Vector3.ZERO, _accent())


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


static func _part(parent: Node, name: String, mesh: Mesh, pos: Vector3,
		rot_deg := Vector3.ZERO, mat: Material = null,
		kind_override := "") -> MeshInstance3D:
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
	# `kind_override` classifies a part WITHOUT changing the material it ships
	# with — which is the only way to give the blue world a glass dome while
	# leaving the night look byte-identical (night ignores the tag entirely and
	# paints from the material, so a dome that is night-hull and blue-glass has
	# to say so out of band). See the classic hull's Dome.
	if kind_override != "":
		kind = kind_override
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
