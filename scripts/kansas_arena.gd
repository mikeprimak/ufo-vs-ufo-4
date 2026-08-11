extends Node3D
## KANSAS FARMLAND — Arena 03 (spec: KANSAS_ARENA_SPEC.md), and the first world
## built in the BLUE palette (ART_DIRECTION_SPEC_BLUE_WORLD.md).
##
## Caricatured American Midwest at night: flat plains cut into the section grid,
## farmsteads and grain elevators around the edge, and the classic fantasy —
## saucers coming down on sleepy farm country to harvest it.
##
## THE SHAPE IS CENTER-AND-RING (spec §2), which is the whole design:
##   · an open, almost empty MIDDLE with the densest and best loot. No cover, no
##     hiding, long sightlines — entering it is a commitment, and the sniper and
##     the swipe both live out there.
##   · a cover-rich RING of farmsteads, silos, elevators and equipment where the
##     line-of-sight rule actually bites, reachable by four wide section roads so
##     that crossing between the two zones is a visible, readable act.
## The contrast IS the arena: "I need to fight safely" sends you to the ring,
## "I need the best loot" drags you into the open.
##
## It is a DROP-IN alternative to sector51_arena.gd / crucible_arena.gd — same
## contract, nothing shared, nothing overwritten:
##   - ground_height(x, z)      the one source of truth for elevation
##   - district_at(p) [static]  district key for a ground point
##   - groups "arena_obstacle" / "respawn_point"
##   - a DistrictRegen child fed with the abundance slot table
##   - free_spawn(want)         nudge a hand-typed coordinate off solid geometry
## so tests/kansas_test.tscn is tests/arena_test.tscn with one node swapped.
##
## The two load-bearing rules are unchanged (ARENA_SECTOR_51 §1):
## - Terrain is a SURFACE (saucers glide over any contour); objects are WALLS.
##   Nothing under hover_height 9 is cover, so everything meant AS cover clears
##   14 here, and everything shorter — fences, hay bales, troughs, crop rows —
##   is DECOR WITH NO COLLIDER. That is not a shortcut: a 2u fence collider
##   would be read as ground by the hover ray and would lift saucers onto it.
## - Anything you fly UNDER is visual only (the water tower's tank, the windmill
##   blades, the elevator's headhouse gantry); collision lives on the supports.
##
## Builds in _enter_tree so the terrain body exists before siblings ray-snap.

const SEED := 3                   # fixed: deterministic, rebuilt identically every load

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const ModelLib := preload("res://scripts/model_lib.gd")

const MILITARY_SCENE := preload("res://scenes/ground/military_vehicle.tscn")
const CIVILIAN_SCENE := preload("res://scenes/ground/civilian_vehicle.tscn")
const LIVESTOCK_SCENE := preload("res://scenes/ground/livestock.tscn")
const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const REGEN_SCRIPT := preload("res://scripts/district_regen.gd")

# ---- Layout (north = -Z; world units) ----
const CELL := 4.0                 # heightfield cell — low-detail on purpose (PERFORMANCE.md)
const HALF := 320.0               # mesh half-extent; play area is Tuning.arena_radius (220)
const CENTER_R := 92.0            # the open middle ends here
const RING_IN := 98.0             # cover band starts...
const RING_OUT := 206.0           # ...and ends (inside the 220 bounds circle)
const SECTION := 52.0             # the quarter-section grid pitch — the Kansas read
const ROAD_HALF := 5.0            # half-width of a dirt section road
const OPENING_HALF_DEG := 11.0    # angular half-width of each way through the ring

## The four ways in. Kept deliberately few and wide (spec open #5): with four
## openings the ring is a real wall you must choose a door in, and the middle
## can be watched. They run on the cardinals so the section roads and the
## approaches are the same lines — you learn one map, not two.
const OPENINGS := [0.0, 90.0, 180.0, 270.0]

## §5 DISTRIBUTION mapped onto this arena's five districts. Same bias-on-
## abundance rule as the other two arenas: every district keeps its full slot
## count, only the KIND of loot shifts.
##   center    — no cover, longest sightlines, most exposure: the BEST of both
##               pools (spec §6 wants the open middle worth crossing for)
##   barnyard  — tight farmstead cover to the north: close/area gear, NO sniper
##   elevators — the long elevator row east: the sniper's home
##   fields    — open crop country south: pursuit gear, boost, mines
##   yard      — the equipment yard west: mixed, everything
## 2026-07-31: scatter (close cover) + mothership (open ground) join the
## military pools; gravity well / plasma trail / EMP join the civilian ones.
const DISTRICT_MIL := {
	"center": ["sniper", "missile", "drone_swarm", "radial", "mothership"],
	"barnyard": ["radial", "drone_swarm", "machine_gun", "scatter"],
	"elevators": ["sniper", "missile", "machine_gun", "scatter"],
	"fields": ["machine_gun", "missile", "radial", "drone_swarm", "mothership"],
	"yard": ["machine_gun", "missile", "radial", "drone_swarm", "sniper", "scatter"],
}
const DISTRICT_CIV := {
	"center": ["shield", "boost", "cloak", "decoy", "emp"],
	"barnyard": ["cloak", "mine", "decoy", "shield", "plasma_trail"],
	"elevators": ["shield", "decoy", "boost", "gravity_well"],
	"fields": ["boost", "mine", "decoy", "plasma_trail"],
	"yard": ["shield", "boost", "mine", "cloak", "decoy", "gravity_well", "emp"],
}

# ---- BLUE WORLD palette (spec §2): ONE hue, distinguished only by VALUE and
# ---- silhouette. Hue variety is what kills a minimal palette; value variety
# ---- does not — so there is no second environmental hue anywhere in this file,
# ---- and NOTHING in the world is emissive. Sector 51 and the Crucible light
# ---- their scenery with cold blue glow strips; Kansas deliberately does not,
# ---- because in this palette the only glowing things in the world must be the
# ---- saucers and the loot (spec §4: the world glows warmest where the loot is).
const W_DARK := Color("131b2c")       # shaded fields, roofs
const W_GROUND := Color("1b2740")     # the plain
const W_LIGHT := Color("24334f")      # pasture, pivot circles
const W_MASS := Color("2e4062")       # barn/silo/elevator walls — read against the fields
const W_ROAD := Color("3d5075")       # dirt roads, concrete pads
const W_TRIM := Color("55688f")       # rails, lattice, tank bands

var _rng := RandomNumberGenerator.new()

# Every obstacle registers its XZ footprint here as it is built, so pickups and
# respawn points can be rejected off solid geometry without a hand-kept table.
var _foot: Array[Dictionary] = []       # {c: Vector2 centre, e: Vector2 half-extents, yaw}

# Repeated decor accumulates here and is flushed into ONE MultiMeshInstance3D
# per (mesh, material) group at the end of the build (2026-07-31 potato
# doctrine): ~300 fence sections + hay bales + the whole outskirts horizon were
# each a separate node, i.e. a separate draw call, and draw calls are exactly
# what integrated graphics can't afford. Same meshes, same materials, same
# transforms — identical pixels, a handful of draws instead of hundreds.
var _batches := {}                      # key -> {mesh, mat, xf: Array[Transform3D]}

# Diegetic regen entries (spec §5.3), by what walks or drives out of them.
var _doors: Array[Vector2] = []         # farmhouse/barn doorways — farmers walk out
var _pastures: Array[Vector2] = []      # field gates — cows wander in
var _road_gates: Array[Vector2] = []    # where the section roads leave the map — vehicles drive in

var _mat_mass := _mat(W_MASS)
var _mat_dark := _mat(W_DARK)
var _mat_road := _mat(W_ROAD)
var _mat_trim := _mat(W_TRIM)
## Roofs are the LIGHTEST face on a building, not the darkest — an overhead
## render caught the ring reading as a hole in the map with dark roofs, when its
## whole job is to read as mass. Moonlight landing on a roof is also just true.
var _mat_roof := _mat(W_ROAD)
## Fencing is deliberately dim: at W_TRIM the pasture fence ring was the
## brightest thing in the overhead shot, louder than the buildings it frames.
var _mat_fence := _mat(W_MASS)


func _enter_tree() -> void:
	var t0 := Time.get_ticks_msec()
	# THE PALETTE DECLARATION, and it must come first: saucers and abductables
	# paint themselves at _ready, which Godot runs only after every node in the
	# added subtree has entered the tree.
	ArtPipeline.declare_palette(ArtPipeline.PALETTE_BLUE)
	_rng.seed = SEED
	_place_entries()
	_build_terrain()
	_build_center()
	_build_ring()
	_build_outskirts()
	_flush_batches()
	_populate_abductables()
	_place_respawn_points()
	_add_harvest()
	# NO outlines (§3.2 — scenery never outlines), and since 2026-07-28 no banding
	# either: the blue world is plain lit low-poly, so this call is a no-op here
	# and is kept only so the arena still declares its intent through the pipeline
	ArtPipeline.toonify(self, false)
	_build_night.call_deferred()
	print("[kansas] arena built in %d ms (%d obstacles)" % [
			Time.get_ticks_msec() - t0, _foot.size()])


## Night over the plains. Like the Crucible this arena OWNS the host's
## environment — an arena that renders in someone else's daylight is the 6.1 bug
## all over again. Two blue-world departures from the night arenas:
##   · the sky is retuned to the world's single hue, and THE MOON IS COLD. A
##     warm moon would put warm light somewhere other than the loot, and "warm =
##     grabbable" is the palette's whole third class (spec §4).
##   · GLOW is on (spec §5): emissive + a TIGHT bloom is the entire trick behind
##     the look, and it is one full-screen pass rather than per-object cost.
##     Only levels 1-2 are lit, so the halo stays small and silhouettes stay
##     sharp — silhouette is load-bearing here, it is what tells a cow from a
##     tractor. `Tuning.blue_glow_strength = 0.0` turns it off outright.
func _build_night() -> void:
	var host := get_parent()
	if host == null:
		return
	var sky := Sky.new()
	sky.sky_material = ArtPipeline.sky_material({
		"zenith_color": Color("070c16"),
		"horizon_color": Color("14203a"),
		"haze_color": Color("1d2c4e"),
		"moon_color": Color("c2d6f2"),      # cold: the warm class belongs to the loot
		"moon_size": 0.13,
		"star_amount": 0.9972,
	})
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# RAISED 2026-07-28 with the banding removal. The toon shader guaranteed a
	# visible shadow band (lit × 0.55); real lambert doesn't — a face turned away
	# from the moon gets ambient and nothing else, and at the old 0.055 every
	# unlit wall in the arena went to black. This lands the shadow side at roughly
	# a third of the lit side: dark enough that the moon still models the shapes,
	# light enough that the value ladder survives on the shadow side too.
	env.ambient_light_color = Color(0.32, 0.38, 0.52)
	env.ambient_light_energy = Tuning.blue_ambient_energy
	if Tuning.blue_glow_strength > 0.0:
		env.glow_enabled = true
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_intensity = Tuning.blue_glow_strength
		env.glow_bloom = Tuning.blue_glow_bloom
		env.glow_hdr_threshold = Tuning.blue_glow_hdr_threshold
		# set_glow_level is 0-INDEXED (0..6 = the inspector's glow_levels/1..7);
		# passing 7 is the MAX_GLOW_LEVELS error. Levels 0 and 1 are the two
		# smallest blur radii — that is what "keep bloom tight" means in practice.
		for i in 7:
			env.set_glow_level(i, 1.0 if i <= 1 else 0.0)
	var we: WorldEnvironment = null
	var moon: DirectionalLight3D = null
	for n in host.get_children():
		if n is WorldEnvironment and we == null:
			we = n
		elif n is DirectionalLight3D and moon == null:
			moon = n
	if we == null:
		we = WorldEnvironment.new()
		we.name = "NightEnvironment"
		add_child(we)
	we.environment = env
	if moon == null:
		moon = DirectionalLight3D.new()
		moon.name = "Moon"
		add_child(moon)
	moon.light_color = Color("b9cdea")       # cold moonlight — the world's own hue
	moon.light_energy = 1.0
	moon.shadow_enabled = false
	moon.global_transform = Transform3D(
			Basis.looking_at(-ArtPipeline.MOON_DIR), Vector3(0.0, 80.0, 0.0))


# ------------------------------------------------------------- the plains ----

## Elevation — the mesh, the collision and every placement read this.
## Kansas is FLAT (spec §3): the contour is gameplay-irrelevant and exists only
## so the ground isn't a mathematical plane. Long lazy swells at about a degree
## of slope, and a gentle lift toward the rim so the horizon frames the arena
## instead of running away flat forever.
func ground_height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := 1.7 * sin(x * 0.0105) * cos(z * 0.0092)
	h += 0.65 * sin((x + z) * 0.021)
	h += 5.0 * smoothstep(150.0, 240.0, r)
	if r > 250.0:                              # distant fields roll up to the sky
		h += 0.055 * (r - 250.0)
	return h


## The section grid does most of the "this is Kansas" work for free, painted
## into the terrain verts: a one-mile road grid, field patches at different
## values inside it, and center-pivot irrigation circles inscribed in the
## squares. All value-only — no second hue anywhere (spec rule 1).
func _terrain_color(x: float, z: float) -> Color:
	var r := Vector2(x, z).length()
	var c := W_GROUND

	# --- field patchwork: one value per section square, hashed so it never
	#     repeats visibly but is identical every load
	var gx := floori((x + HALF) / SECTION)
	var gz := floori((z + HALF) / SECTION)
	var hash := fposmod(sin(float(gx) * 12.9898 + float(gz) * 78.233) * 43758.5453, 1.0)
	c = c.lerp(W_DARK if hash < 0.45 else W_LIGHT, 0.25 + 0.45 * hash)

	# --- center-pivot irrigation: the circle inscribed in the square. Reads
	#     unmistakably as farmland from the air and costs one length().
	var cx := (float(gx) + 0.5) * SECTION - HALF
	var cz := (float(gz) + 0.5) * SECTION - HALF
	var pivot := Vector2(x - cx, z - cz).length()
	if hash > 0.38 and pivot < SECTION * 0.44:
		c = c.lerp(W_LIGHT, 0.55)
		# the crop rows inside the circle — concentric, very faint
		if fmod(pivot, 5.0) < 2.2:
			c = c.lerp(W_DARK, 0.18)

	# --- the open middle: mown pasture, lighter and unworked, so the zone you
	#     are being drawn into is legible from the air before you commit
	if r < CENTER_R:
		c = W_LIGHT.lerp(W_GROUND, 0.35 * smoothstep(0.0, CENTER_R, r))

	# --- the section roads: the grid lines themselves
	if fposmod(x + HALF, SECTION) < ROAD_HALF * 2.0 or fposmod(z + HALF, SECTION) < ROAD_HALF * 2.0:
		c = c.lerp(W_ROAD, 0.85)

	# --- the four ways through the ring: this is the "movement between ring and
	#     center should be readable" requirement (§2). Painted as a ROAD of fixed
	#     width, NOT as the angular wedge the structures are kept out of — a
	#     render caught that a ±11° wedge fans out to ~70u across at the rim and
	#     reads as a searchlight beam lying on the ground rather than as a track.
	if r > CENTER_R * 0.6 and r < RING_OUT + 16.0:
		var here := Vector2(x, z)
		for o in OPENINGS:
			var a := deg_to_rad(o)
			var dir := Vector2(sin(a), -cos(a))
			if here.dot(dir) > 0.0 and absf(here.dot(Vector2(dir.y, -dir.x))) < ROAD_HALF * 1.7:
				c = c.lerp(W_ROAD, 0.8)
				break

	# --- the boundary: a headland track around the whole arena, so the invisible
	#     bounds circle has a visible companion you can learn
	if absf(r - (RING_OUT + 10.0)) < 3.0:
		c = c.lerp(W_TRIM, 0.55)
	if r > RING_OUT + 26.0:                       # outside play: dead, unworked
		c = c.lerp(W_DARK, 0.75)
	return c


func _build_terrain() -> void:
	var n := int(HALF * 2.0 / CELL) + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			heights[j * n + i] = ground_height(-HALF + i * CELL, -HALF + j * CELL)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(n * n)
	norms.resize(n * n)
	cols.resize(n * n)
	for j in n:
		for i in n:
			var x := -HALF + i * CELL
			var z := -HALF + j * CELL
			verts[j * n + i] = Vector3(x, heights[j * n + i], z)
			var hl := heights[j * n + maxi(i - 1, 0)]
			var hr := heights[j * n + mini(i + 1, n - 1)]
			var ht := heights[maxi(j - 1, 0) * n + i]
			var hb := heights[mini(j + 1, n - 1) * n + i]
			norms[j * n + i] = Vector3(hl - hr, 2.0 * CELL, ht - hb).normalized()
			cols[j * n + i] = _terrain_color(x, z)

	var idx := PackedInt32Array()
	idx.resize((n - 1) * (n - 1) * 6)
	var k := 0
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			var b := a + 1
			var c := a + n
			var d := c + 1
			idx[k] = a; idx[k + 1] = b; idx[k + 2] = c
			idx[k + 3] = b; idx[k + 4] = d; idx[k + 5] = c
			k += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var body := StaticBody3D.new()
	body.name = "Terrain"
	var shape := mesh.create_trimesh_shape()
	(shape as ConcavePolygonShape3D).backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = ArtPipeline.terrain_material()
	body.add_child(mi)
	add_child(body)


# ------------------------------------------- the open middle (spec §2, §6) ----

## Almost nothing. The centre's whole job is to have no cover, and the temptation
## to "just add a couple of things to break it up" is exactly the thing that
## would destroy the arena's one idea. What it gets instead is FURNITURE UNDER
## HOVER HEIGHT — decor only, no colliders — so the open middle still looks like
## a working pasture rather than a car park, while blocking nothing at all.
func _build_center() -> void:
	# a windmill and stock tank at dead centre: the landmark that tells you where
	# the middle is from anywhere in the ring. The tower is a real (thin) collider
	# — a landmark you can crash into is a better landmark — the blades are decor.
	_windmill(Vector2.ZERO)
	# open-range fencing: four long arcs of post-and-rail marking the pasture
	# boundary. Under hover height, so NO collider — these organise the eye and
	# tell you when you have crossed into the open, and nothing more.
	for q in 4:
		var base := TAU * float(q) / 4.0 + deg_to_rad(OPENING_HALF_DEG + 4.0)
		var span := TAU / 4.0 - deg_to_rad(2.0 * OPENING_HALF_DEG + 8.0)
		_fence_arc(CENTER_R - 4.0, base, span, 11)
	# stock troughs and hay rings scattered over the pasture — pure dressing
	for i in 9:
		var a := TAU * float(i) / 9.0 + 0.3
		var r := 30.0 + fmod(float(i) * 27.0, 46.0)
		var p := Vector2(cos(a) * r, sin(a) * r)
		_hay_bale(p, a * 1.7)
	_pastures.append(Vector2(0.0, CENTER_R - 10.0))


# ---------------------------------------------- the cover ring (spec §2) ----

## Twelve farmsteads and a grain-elevator row laid around the band between
## RING_IN and RING_OUT, skipping the four openings. Each farmstead is a
## CLUSTER, not a single box: barn + paired silos + farmhouse, with fences and
## equipment dressing the gaps. Clusters are what make ambush corners — a lone
## building is something you fly around, a yard is something you get lost in.
func _build_ring() -> void:
	var farms := 0
	for i in 14:
		var a := TAU * float(i) / 14.0 + 0.11
		if _in_opening(a):
			continue
		# alternate the two bands so the ring has depth rather than being a wall
		var r: float = 128.0 if i % 2 == 0 else 176.0
		_farmstead(Vector2(sin(a), -cos(a)) * r, a)
		farms += 1
	# THE ELEVATORS (east): the tallest things in the arena and the district the
	# sniper table points at. Two stacks FLANKING the eastern gate rather than one
	# row across it — a row centred on the cardinal would have parked a 34u bin
	# in the middle of a doorway. Flanking gives the same landmark and a better
	# shape: a long straight lane between two tall masses, running right through
	# the gate. That lane is this arena's answer to the Crucible's gallery.
	for side: float in [-1.0, 1.0]:
		_grain_elevator(Vector2(150.0, side * 62.0), deg_to_rad(-90.0))
	# water towers on the two diagonals: landmarks you can fly UNDER (legs carry
	# the collision, the tank is decor overhead — the fly-under rule)
	for a in [deg_to_rad(45.0), deg_to_rad(225.0)]:
		_water_tower(Vector2(sin(a), -cos(a)) * 152.0)
	# field dividers: long fence lines radiating out through the ring, dressing
	# the lanes between farmsteads. Decor, under hover height, blocking nothing.
	for i in 14:
		var a := TAU * (float(i) + 0.5) / 14.0
		if _in_opening(a):
			continue
		_fence_line(Vector2(sin(a), -cos(a)) * RING_IN,
				Vector2(sin(a), -cos(a)) * (RING_OUT + 6.0), 13)
	print("[kansas] ring: %d farmsteads, %d obstacles" % [farms, _foot.size()])


## One farmstead. Oriented so its yard opens toward the middle — you approach
## from the open and the buildings close behind you.
func _farmstead(at: Vector2, facing: float) -> void:
	var t := Vector2(cos(facing), sin(facing))       # tangential offset direction
	var yaw := -facing

	# THE BARN — the biggest footprint in the arena and the best hard cover.
	# 18u tall against hover 9: a saucer cannot see over it or through it.
	# 6.2: the visual is a Quaternius barn stretch-fitted OVER the collider box
	# (which stays byte-identical — the probe-verified mass IS the gameplay);
	# the shell is built slightly larger so coincident faces can't z-fight.
	_box_obstacle(_v3(at), Vector3(30.0, 18.0, 17.0), yaw, _mat_mass, 1.0)
	var barn := "BigBarn" if int(absf(at.x + at.y * 3.0)) % 2 == 0 else "Barn"
	_model_decor("res://assets/models/farm/%s.obj" % barn,
			Vector3(30.6, 24.0, 17.6), at, yaw)
	_doors.append(at + t.rotated(PI * 0.5) * 12.0)

	# PAIRED SILOS beside the barn — the classic profile, and full cover that
	# reads as a hard vertical edge you can hug and peek round.
	for side: float in [-1.0, 1.0]:
		var sp := at + t * (22.0 * side)
		_cyl_obstacle(_v3(sp), 4.6, 30.0, _mat_mass, 1.0, 12)
		_model_decor("res://assets/models/farm/Silo.obj", Vector3(9.8, 33.0, 9.8), sp, 0.0)

	# THE FARMHOUSE, set back across the yard — a second, smaller mass so the
	# yard between it and the barn is a real pocket rather than an alley.
	# 16u tall, NOT 13: at 13 it cleared hover height by exactly 3u and the probe
	# called it — cover that only just clears the hover ray is cover you can peek
	# over, which is worse than no cover because it looks like it should work.
	var hp := at + t.rotated(PI * 0.5) * 34.0
	_box_obstacle(_v3(hp), Vector3(15.0, 16.0, 13.0), yaw, _mat_mass, 1.0)
	var house: String = ["House", "House2", "House3", "House4", "House5"][
			int(absf(hp.x * 5.0 + hp.y)) % 5]
	_model_decor("res://assets/models/buildings/%s.obj" % house,
			Vector3(15.6, 19.0, 13.6), hp, yaw)
	_doors.append(hp + t.rotated(PI * 0.5) * 9.0)

	# yard dressing, all under hover height and all collider-free — the well and
	# the chicken coop are new 6.2 charm in the same contract
	_fence_line(at + t * 30.0, hp + t * 30.0, 6)
	for i in 3:
		_hay_bale(at + t * (10.0 * float(i) - 10.0) + t.rotated(PI * 0.5) * 15.0, yaw)
	_model_decor("res://assets/models/farm/Well.obj", Vector3.ONE * 3.0,
			at + t * 12.0 + t.rotated(PI * 0.5) * 20.0, yaw, true,
			Tuning.decor_cull_distance)
	_model_decor("res://assets/models/farm/ChickenCoop.obj", Vector3.ONE * 2.6,
			at - t * 12.0 + t.rotated(PI * 0.5) * 18.0, yaw, true,
			Tuning.decor_cull_distance)
	_pastures.append(at - t.rotated(PI * 0.5) * 22.0)


## GRAIN ELEVATOR — the tallest structure in the arena: a block of joined bins
## with a headhouse on top. The headhouse gantry is decor you fly under.
func _grain_elevator(at: Vector2, yaw: float) -> void:
	for i in 4:
		var p := at + Vector2(cos(yaw), sin(yaw)) * (float(i) * 9.4 - 14.1)
		_cyl_obstacle(_v3(p), 4.8, 34.0, _mat_mass, 1.0, 10)
		_model_decor("res://assets/models/farm/Silo.obj", Vector3(10.2, 34.5, 10.2), p, 0.0)
	var head := BoxMesh.new()
	head.size = Vector3(40.0, 9.0, 11.0)
	_decor(head, Transform3D(Basis(Vector3.UP, -yaw),
			Vector3(at.x, ground_height(at.x, at.y) + 38.0, at.y)), _mat_roof)
	var rail := BoxMesh.new()
	rail.size = Vector3(41.0, 0.9, 1.0)
	_decor(rail, Transform3D(Basis(Vector3.UP, -yaw),
			Vector3(at.x, ground_height(at.x, at.y) + 43.0, at.y)), _mat_trim)
	# the loading apron beside it — a concrete pad, painted, no collision
	var pad := BoxMesh.new()
	pad.size = Vector3(46.0, 0.3, 20.0)
	var off := Vector2(cos(yaw + PI * 0.5), sin(yaw + PI * 0.5)) * 17.0
	_decor(pad, Transform3D(Basis(Vector3.UP, -yaw), Vector3(at.x + off.x,
			ground_height(at.x + off.x, at.y + off.y) + 0.16, at.y + off.y)), _mat_road)


## WATER TOWER — four legs carry the collision, the tank rides overhead as pure
## decor. You can fly between the legs and under the tank; a collider up there
## would read as ground and yank the saucer onto the roof (the §1 rule).
func _water_tower(at: Vector2) -> void:
	var base := ground_height(at.x, at.y)
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var p := at + Vector2(cos(a), sin(a)) * 5.2
		_cyl_obstacle(_v3(p), 0.85, 26.0, _mat_trim, 1.0, 6)
	var tank := CylinderMesh.new()
	tank.top_radius = 8.0
	tank.bottom_radius = 8.0
	tank.height = 9.0
	tank.radial_segments = 12
	_decor(tank, Transform3D(Basis(), Vector3(at.x, base + 30.0, at.y)), _mat_mass)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.4
	cone.bottom_radius = 8.2
	cone.height = 5.0
	cone.radial_segments = 12
	_decor(cone, Transform3D(Basis(), Vector3(at.x, base + 37.0, at.y)), _mat_roof)


## WINDMILL — a thin lattice tower (a real, slim collider: a landmark you can
## crash into) with a decor fan and vane on top, plus its stock tank at the foot.
func _windmill(at: Vector2) -> void:
	var base := ground_height(at.x, at.y)
	_cyl_obstacle(_v3(at), 1.1, 22.0, _mat_trim, 1.0, 6)
	# 6.2: the slim farm Windmill model around the same probe-verified collider;
	# the primitive pole reads as the pump shaft. NOT TowerWindmill — that one is
	# a building-wide Dutch mill over a 1.1u pole, i.e. geometry that lies.
	_model_decor("res://assets/models/farm/Windmill.obj",
			Vector3.ONE * 26.0, at, 0.0, true)
	var tank := CylinderMesh.new()
	tank.top_radius = 3.4
	tank.bottom_radius = 3.4
	tank.height = 1.6
	tank.radial_segments = 10
	_decor(tank, Transform3D(Basis(), Vector3(at.x + 5.0, base + 0.8, at.y)), _mat_road)


## Everything past the boundary: a far horizon of farmsteads and elevator
## silhouettes so the world doesn't stop at the play area. Decor only, and well
## outside the bounds circle, so it costs nothing but the draw.
func _build_outskirts() -> void:
	# three shared meshes, three batched draws — the horizon used to be ~35 nodes
	var tall_m := BoxMesh.new()
	tall_m.size = Vector3(22.0, 26.0, 15.0)
	var short_m := BoxMesh.new()
	short_m.size = Vector3(22.0, 13.0, 15.0)
	var silo_m := CylinderMesh.new()
	silo_m.top_radius = 3.6
	silo_m.bottom_radius = 3.6
	silo_m.height = 32.0
	silo_m.radial_segments = 8
	for i in 26:
		var a := TAU * float(i) / 26.0 + 0.2
		var r := 262.0 + fmod(float(i) * 37.0, 44.0)
		var p := Vector2(sin(a) * r, -cos(a) * r)
		var y := ground_height(p.x, p.y)
		var tall := i % 3 == 0
		var m := tall_m if tall else short_m
		_batch("outskirt_tall" if tall else "outskirt_short", m, _mat_dark,
				Transform3D(Basis(Vector3.UP, -a),
				Vector3(p.x, y + m.size.y * 0.5, p.y)))
		if tall:
			_batch("outskirt_silo", silo_m, _mat_dark,
					Transform3D(Basis(), Vector3(p.x + 16.0, y + 16.0, p.y)))


# ------------------------------------------------------------- dressing ----

## Post-and-rail fencing. DECOR ONLY, always — a fence is shorter than hover
## height, so a collider on it would be invisible cover that silently lifts
## saucers off the ground. Its whole job is to draw the eye down the lanes.
## 6.2: built from the Quaternius Fence section, ~6u per segment, ground-snapped
## per segment so a line over a rise doesn't float. `_posts` kept for callers.
## BATCHED since 2026-07-31 (potato doctrine): ~300 sections were ~300 nodes —
## the arena's single biggest draw-call bill. The fit math is ModelLib.fitted's,
## baked into each instance transform instead of a wrapper node.
func _fence_line(from: Vector2, to: Vector2, _posts: int) -> void:
	var mesh := ModelLib.mesh("res://assets/models/farm/Fence.obj")
	var aabb := mesh.get_aabb()
	var dist := from.distance_to(to)
	var segs := maxi(int(dist / 6.0), 1)
	var yaw := atan2(-(to - from).y, (to - from).x)
	var size := Vector3(dist / float(segs) + 0.05, 2.2, 0.4)
	var s := Vector3(size.x / maxf(aabb.size.x, 0.001),
			size.y / maxf(aabb.size.y, 0.001),
			size.z / maxf(aabb.size.z, 0.001))
	var c := aabb.get_center()
	var fit := Transform3D(Basis.from_scale(s),
			Vector3(-c.x * s.x, -aabb.position.y * s.y, -c.z * s.z))
	for i in segs:
		var p := from.lerp(to, (float(i) + 0.5) / float(segs))
		var world := Transform3D(Basis(Vector3.UP, yaw),
				Vector3(p.x, ground_height(p.x, p.y), p.y))
		_batch("fence", mesh, _mat_fence, world * fit)


func _fence_arc(radius: float, from_angle: float, span: float, posts: int) -> void:
	for i in posts - 1:
		var a0 := from_angle + span * float(i) / float(posts - 1)
		var a1 := from_angle + span * float(i + 1) / float(posts - 1)
		_fence_line(Vector2(cos(a0), sin(a0)) * radius,
				Vector2(cos(a1), sin(a1)) * radius, 2)


var _hay_mesh: CylinderMesh = null   # shared across every bale — batched


func _hay_bale(at: Vector2, yaw: float) -> void:
	if _hay_mesh == null:
		_hay_mesh = CylinderMesh.new()
		_hay_mesh.top_radius = 1.5
		_hay_mesh.bottom_radius = 1.5
		_hay_mesh.height = 2.6
		_hay_mesh.radial_segments = 8
	_batch("hay", _hay_mesh, _mat_road,
			Transform3D(Basis(Vector3.FORWARD, PI * 0.5).rotated(Vector3.UP, yaw),
			Vector3(at.x, ground_height(at.x, at.y) + 1.5, at.y)))


func _in_opening(angle: float) -> bool:
	var deg := rad_to_deg(angle)
	for o in OPENINGS:
		if absf(wrapf(deg - o, -180.0, 180.0)) < OPENING_HALF_DEG + 7.0:
			return true
	return false


## Regen entries (spec §5.3): farmers walk out of doorways, cows wander in off
## the pasture gates, tractors and the Guard convoy drive in along the section
## roads. Doors and pastures are filled by the farmstead builder; the road gates
## are where the four openings leave the map.
func _place_entries() -> void:
	for o in OPENINGS:
		var a := deg_to_rad(o)
		_road_gates.append(Vector2(sin(a), -cos(a)) * (RING_OUT + 18.0))
	for i in 4:                                    # the diagonal grid roads too
		var a := deg_to_rad(45.0 + 90.0 * float(i))
		_road_gates.append(Vector2(sin(a), -cos(a)) * (RING_OUT + 18.0))
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		_pastures.append(Vector2(cos(a), sin(a)) * (RING_OUT + 10.0))
	# a fallback door in case a farmstead is ever skipped — _nearest never
	# receives an empty list
	_doors.append(Vector2(0.0, RING_IN + 10.0))


# ------------------- abductable population (3.3 yields → 3.5 regen slots) ----

## ABUNDANCE ECONOMY (2026-07-24 ruling) with the spec §6 loot geography on top:
## the OPEN MIDDLE is the densest ground in the arena, so crossing into it is
## worth the exposure, and the ring is stocked more thinly but next to cover.
## Total density is held near Sector 51's on purpose — this arena is a LEVEL
## swap, so the economy must not be the variable a playtest ends up measuring.
func _populate_abductables() -> void:
	var slots: Array[Dictionary] = []
	var mil_idx := {}
	var civ_idx := {}
	var tally := {}
	var pts: Array[Vector2] = []
	# the middle: three tight rings — 22 points inside r=92
	for ring in [[26.0, 6], [56.0, 8], [84.0, 8]]:
		_ring_points(pts, ring[0], ring[1])
	# the ring: 24 points spread over four times the area, so it is materially
	# thinner ground than the middle even though nowhere is ever bare
	for ring in [[120.0, 9], [162.0, 9], [196.0, 6]]:
		_ring_points(pts, ring[0], ring[1])

	# The military/civilian/livestock cycle runs PER DISTRICT, not globally. A
	# global counter is what the other two arenas use and it worked there because
	# every district had a dozen points; here the ring sectors get four or five,
	# and the probe caught the barnyard drawing three civilians in a row and
	# ending up with no offensive loot at all. Per-district, any district with
	# three points is guaranteed one of each.
	var kind_idx := {}
	for p in pts:
		var d := district_at(p)
		var k: int = kind_idx.get(d, 0)
		kind_idx[d] = k + 1
		slots.append(_slot(HUMAN_SCENE, p, _nearest(_doors, p),
				Tuning.regen_human_s, Tuning.human_walk_speed))
		var off := Vector2(_rng.randf_range(4.0, 8.0), 0).rotated(_rng.randf() * TAU)
		match k % 3:
			0:
				# THE NATIONAL GUARD (spec §5.1, recommended option 1): farmland
				# has no military hardware, so the offensive yield arrives as a
				# response to the invasion — Guard vehicles that DRIVE IN along
				# the section roads. Keeps the yield taxonomy intact and gives
				# the farm a reason to fight back.
				var mil: Array = DISTRICT_MIL[d]
				var mi: int = mil_idx.get(d, 0)
				mil_idx[d] = mi + 1
				var mitem: String = mil[mi % mil.size()]
				slots.append(_slot(MILITARY_SCENE, p + off, _nearest(_road_gates, p),
						Tuning.regen_military_s, Tuning.vehicle_drive_speed, mitem))
				_tally(tally, d, mitem)
			1:
				# tractors, combines and pickups — also road arrivals
				var civ: Array = DISTRICT_CIV[d]
				var ci: int = civ_idx.get(d, 0)
				civ_idx[d] = ci + 1
				var citem: String = civ[ci % civ.size()]
				slots.append(_slot(CIVILIAN_SCENE, p + off, _nearest(_road_gates, p),
						Tuning.regen_civilian_s, Tuning.vehicle_drive_speed, citem))
				_tally(tally, d, citem)
			2:
				slots.append(_slot(LIVESTOCK_SCENE, p + off, _nearest(_pastures, p),
						Tuning.regen_livestock_s, Tuning.livestock_walk_speed))

	var regen: Node = REGEN_SCRIPT.new()
	regen.name = "DistrictRegen"
	regen.slots = slots
	add_child(regen)
	print("[kansas] abundance economy: %d slots at %d points" % [slots.size(), pts.size()])
	print("[kansas] §5 distribution: %s" % str(tally))


func _ring_points(into: Array[Vector2], radius: float, count: int) -> void:
	for i in count:
		var a := TAU * float(i) / float(count) + _rng.randf_range(-0.12, 0.12)
		var p := _free_point(Vector2(sin(a), -cos(a)) * radius)
		if p != Vector2.INF:
			into.append(p)


## Which district a ground point belongs to — STATIC so probes can audit the
## same geography without an instance. The open middle first; outside it the
## compass quadrant names the sector of the ring.
static func district_at(p: Vector2) -> String:
	if p.length() < CENTER_R:
		return "center"
	if absf(p.x) >= absf(p.y):
		return "elevators" if p.x > 0.0 else "yard"
	return "barnyard" if p.y < 0.0 else "fields"


static func _tally(tally: Dictionary, district: String, item: String) -> void:
	if not tally.has(district):
		tally[district] = {}
	tally[district][item] = tally[district].get(item, 0) + 1


## Public: the nearest clear hover position to a wanted XZ spot. Test scenes
## place saucers with hand-typed coordinates, and in a built arena a barn is
## usually exactly where a round number lands — nobody starts inside one.
func free_spawn(want: Vector2) -> Vector3:
	var p := _free_point(want, 12.0)
	if p == Vector2.INF:
		p = want
	return Vector3(p.x, ground_height(p.x, p.y) + Tuning.hover_height, p.y)


## Nudge a wanted point off solid geometry: spiral outward a little until it is
## clear. Vector2.INF = give this one up (the rings have plenty of others).
func _free_point(want: Vector2, margin := 7.0) -> Vector2:
	for i in 16:
		var p := want if i == 0 else want + Vector2(3.0 + 2.5 * i, 0).rotated(float(i) * 2.4)
		if not _blocked(p, margin) and p.length() < RING_OUT:
			return p
	return Vector2.INF


## True if the XZ point is inside (or within margin of) any obstacle footprint.
## Exact oriented-box distance, not a circumscribed radius: a 30u barn is 17u
## deep, and treating it as a 15u circle would sterilise its whole yard — and
## the yard is where the ring's fights are supposed to happen.
func _blocked(p: Vector2, margin: float) -> bool:
	for f in _foot:
		var local: Vector2 = (p - f.c).rotated(f.yaw)
		var d := Vector2(maxf(absf(local.x) - f.e.x, 0.0),
				maxf(absf(local.y) - f.e.y, 0.0))
		if d.length() < margin:
			return true
	return false


static func _nearest(pool: Array[Vector2], p: Vector2) -> Vector2:
	var best := p
	var bd := INF
	for q in pool:
		var d := q.distance_squared_to(p)
		if d < bd:
			bd = d
			best = q
	return best


## Respawn points (3.4 deathmatch): eight, on the eight compass bearings just
## inside the outer headland, at hover height. A respawning saucer takes the one
## farthest from living enemies.
##
## None of them is in the middle — you come back at the EDGE and have to choose
## to cross, which is this arena's whole question asked again on every death.
##
## Two lessons the probe taught, both here: hand-typed coordinates land on barns
## (so every point is nudged), and a single fixed margin can fail to find
## anything at all near a farmstead and then silently fall back to the blocked
## spot it started from — so the margin RELAXES rather than giving up.
## THE HARVEST (H9): every arena plays the same mode — the roving bank plus
## the scientist's three contests, sites derived from this arena's respawn
## pads (open ground by construction) and labelled by district_at.
func _add_harvest() -> void:
	add_child(preload("res://scenes/arena/mothership_bank.tscn").instantiate())
	var director: Node3D = preload("res://scripts/scientist_director.gd").new()
	director.name = "ScientistDirector"
	director.label_fn = Callable(self, "district_at")
	add_child(director)


func _place_respawn_points() -> void:
	for i in 8:
		var a := TAU * float(i) / 8.0
		var want := Vector2(sin(a), -cos(a)) * 190.0
		var at := Vector2.INF
		for margin in [16.0, 12.0, 8.0]:
			at = _free_point(want, margin)
			if at != Vector2.INF:
				break
		if at == Vector2.INF:
			at = want
		var p := Node3D.new()
		p.position = Vector3(at.x, ground_height(at.x, at.y) + Tuning.hover_height, at.y)
		p.add_to_group("respawn_point", true)
		add_child(p)


## One regen slot (3.5): spot jittered by the seeded rng, both ends snapped.
func _slot(scene: PackedScene, spot: Vector2, source: Vector2,
		interval: float, speed: float, item := "") -> Dictionary:
	var x := spot.x + _rng.randf_range(-2.0, 2.0)
	var z := spot.y + _rng.randf_range(-2.0, 2.0)
	return {
		scene = scene,
		spot = Vector3(x, ground_height(x, z) + 0.05, z),
		source = Vector3(source.x, ground_height(source.x, source.y) + 0.05, source.y),
		interval = interval,
		speed = speed,
		item = item,
	}


# ---------------------------------------------------------------- helpers ----

func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


## World surfaces: plain lit matte. Specular off since 2026-07-28 — with the
## banding gone (see art_pipeline's palette header) the moon's highlight was the
## only shiny thing left in a world that is supposed to read as painted mass.
func _mat(color: Color, rough := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


## Hard obstruction: solid body + mesh, footprint recorded. Tagged
## "arena_obstacle" so spawners reject points that land on top of cover.
func _obstacle(mesh: Mesh, shape: Shape3D, xform: Transform3D, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.transform = xform
	body.add_to_group("arena_obstacle", true)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)
	_foot.append(_footprint(shape, xform))


## XZ footprint of a shape: centre, half-extents and yaw.
func _footprint(shape: Shape3D, xform: Transform3D) -> Dictionary:
	var e := Vector2(6.0, 6.0)
	var box := shape as BoxShape3D
	if box != null:
		e = Vector2(box.size.x, box.size.z) * 0.5
	var cyl := shape as CylinderShape3D
	if cyl != null:
		e = Vector2(cyl.radius, cyl.radius)
	return {
		c = Vector2(xform.origin.x, xform.origin.z),
		e = e,
		yaw = atan2(-xform.basis.x.z, xform.basis.x.x),
	}


## Visual only — everything under hover height, everything you fly under, and
## the whole outer horizon. In this arena that is MOST of the prop count.
func _decor(mesh: Mesh, xform: Transform3D, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.transform = xform
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)


## Queue one instance of a repeated (mesh, material) decor group; _flush_batches
## turns each group into a single MultiMeshInstance3D at the end of the build.
## Identical pixels to the per-node version — the instances carry the same
## transforms — but the whole group costs one draw call instead of one per node.
## The trade is per-instance frustum culling (a MultiMesh's AABB spans all of
## it), which for a few thousand low-poly verts is nothing next to the draws.
func _batch(key: String, mesh: Mesh, mat: Material, xform: Transform3D) -> void:
	if not _batches.has(key):
		_batches[key] = {mesh = mesh, mat = mat, xf = []}
	_batches[key].xf.append(xform)


func _flush_batches() -> void:
	var groups := 0
	var instances := 0
	for key in _batches:
		var b: Dictionary = _batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = b.mesh
		mm.instance_count = b.xf.size()
		for i in b.xf.size():
			mm.set_instance_transform(i, b.xf[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Batch_" + key
		mmi.multimesh = mm
		mmi.material_override = b.mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		groups += 1
		instances += b.xf.size()
	_batches.clear()
	print("[kansas] decor batched: %d instances in %d draws" % [instances, groups])


## 6.2 (2026-07-31): an imported model as decor, DRESSED ONTO THE LADDER —
## each surface's source-MTL luminance picks one of the arena's blue values,
## so a many-coloured Quaternius barn arrives already speaking §2's one-hue
## value language. Colliders are NEVER these models: the probe-verified
## obstacle masses stay primitive underneath, and every model shell is built
## a shade larger so coincident faces can't z-fight.
## `cull` > 0 sets a visibility range: the model stops rendering past that
## distance (potato doctrine). Only for SMALL charm — a 3u well is sub-pixel at
## 240u, so the cutoff is unseeable; landmarks and cover must never use it.
func _model_decor(path: String, size: Vector3, at: Vector2, yaw: float,
		uniform := false, cull := 0.0) -> Node3D:
	var wrapper := ModelLib.fitted(path, size, uniform)
	for mi in wrapper.get_children():
		_ladder_dress(mi as MeshInstance3D)
		if cull > 0.0:
			(mi as MeshInstance3D).visibility_range_end = cull
	wrapper.position = Vector3(at.x, ground_height(at.x, at.y), at.y)
	wrapper.rotation.y = yaw
	add_child(wrapper)
	return wrapper


## Luminance → the blue value ladder. Thresholds chosen so a typical pack
## palette (near-black roofs, mid walls, white trim) lands as dark / mass /
## road / trim in that order.
func _ladder_dress(mi: MeshInstance3D) -> void:
	if mi == null or mi.mesh == null:
		return
	for s in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(s) as StandardMaterial3D
		var lum := 0.5
		if src != null:
			# MTL Kd values are LINEAR-space (Blender): the coop's "brown" is
			# 0.117 raw but ~0.36 as seen. Ladder on the PERCEIVED value or every
			# mid-brown lands on W_DARK and reads as a black blob (render-caught).
			var c := src.albedo_color.linear_to_srgb()
			lum = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
		var mat: Material
		if lum < 0.18:
			mat = _mat_dark
		elif lum < 0.42:
			mat = _mat_mass
		elif lum < 0.68:
			mat = _mat_road
		else:
			mat = _mat_trim
		mi.set_surface_override_material(s, mat)


func _cyl_obstacle(pos: Vector3, radius: float, hgt: float, mat: Material,
		sink := 1.0, segments := 12) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = hgt
	mesh.radial_segments = segments
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = hgt
	var p := pos
	p.y = ground_height(pos.x, pos.z) + hgt * 0.5 - sink
	_obstacle(mesh, shape, Transform3D(Basis(), p), mat)


func _box_obstacle(pos: Vector3, size: Vector3, yaw: float, mat: Material,
		sink := 1.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape := BoxShape3D.new()
	shape.size = size
	var p := pos
	p.y = ground_height(pos.x, pos.z) + size.y * 0.5 - sink
	_obstacle(mesh, shape, Transform3D(Basis(Vector3.UP, yaw), p), mat)
