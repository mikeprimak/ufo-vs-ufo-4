extends Node3D
## GREEN RIVER — Arena 04, daytime farm valley, and the first world in the REAL
## palette (2026-07-31 user ask: "do not follow any existing design spec…
## realistic color palette, keep the existing look of the 3D assets").
##
## THE TOP RULE IS LOW-SPEC PLAYABILITY. Every choice here is the potato
## doctrine applied: one heightfield, a handful of shared materials, all
## repeated decor in MultiMesh batches (one draw per group), no realtime
## shadows, no post, no lights beyond the one sun. The "realistic" look is
## carried by the imported Quaternius models AS THEY SHIPPED plus vertex-
## coloured terrain — none of it costs more than Kansas does.
##
## VERTICALITY (user ask: "not just flying over a flat field") — saucers ride
## the terrain at hover height, so the CONTOUR is the vertical game:
##   · TWO REAL HILLS tall enough (14-16u > hover 9) that the far side is
##     genuinely out of sight — terrain that is also cover. The north hill
##     carries the hilltop farm, the arena's king-of-the-hill landmark.
##   · THE RIVER is carved ~7u BELOW grade: a sunken lane you drop into, out
##     of sight of the fields, and follow like a trench. It cuts its own gorge
##     through the boundary rim at both ends.
##   · TWO BRIDGES span the river high on piers: river-runners fly UNDER the
##     deck while crossers ride OVER it — the one place two saucers can pass
##     at different heights.
##   · THE MOUNTAINSIDE (west) climbs from foothill knolls to a rock wall on
##     the horizon — the whole west edge is a diagonal fight on a slope.
##
## Same drop-in contract as the other three arenas, nothing shared:
##   ground_height(x, z) · district_at(p) [static] · groups "arena_obstacle" /
##   "respawn_point" · a DistrictRegen child · free_spawn(want).
## The two load-bearing rules are unchanged: terrain is a SURFACE, objects are
## WALLS (real cover clears 14u); anything under hover height or overhead
## (bridge decks aside — see _bridge) is DECOR with no collider.

const SEED := 7

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const ModelLib := preload("res://scripts/model_lib.gd")

const MILITARY_SCENE := preload("res://scenes/ground/military_vehicle.tscn")
const CIVILIAN_SCENE := preload("res://scenes/ground/civilian_vehicle.tscn")
const LIVESTOCK_SCENE := preload("res://scenes/ground/livestock.tscn")
const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const REGEN_SCRIPT := preload("res://scripts/district_regen.gd")

# ---- Layout (north = -Z; world units) ----
const CELL := 4.0                 # heightfield cell — low-detail on purpose
const HALF := 320.0               # mesh half-extent; play area is Tuning.arena_radius
const SECTION := 60.0             # field grid pitch — bigger, greener sections than Kansas
const ROAD_HALF := 3.5

# The two hills (centre, radius, height). North hill carries the hilltop farm.
const HILL_A := Vector4(70.0, -80.0, 74.0, 16.0)     # x, z, radius, height
const HILL_B := Vector4(-40.0, 110.0, 64.0, 13.0)
# The river: x = RIVER_X0 + RIVER_A1*sin(z*RIVER_F1) + RIVER_A2*sin(z*RIVER_F2)
const RIVER_X0 := 38.0
const RIVER_A1 := 26.0
const RIVER_F1 := 0.012
const RIVER_A2 := 10.0
const RIVER_F2 := 0.031
const RIVER_BED_HALF := 9.0       # full-depth channel half-width
const RIVER_BANK := 24.0          # carve fades to nothing here
const BRIDGE_Z := [-60.0, 90.0]   # the two crossings

## §5-style loot bias per district. Hilltop = commit-to-the-open gear;
## riverside = the chase lane; orchard = the close-cover pocket; pastures =
## open running battles; foothills = the elevation/long-view flank.
const DISTRICT_MIL := {
	"hilltop": ["sniper", "missile", "radial", "mothership"],
	"riverside": ["machine_gun", "missile", "drone_swarm", "scatter"],
	"orchard": ["radial", "drone_swarm", "machine_gun", "scatter"],
	"pastures": ["machine_gun", "missile", "radial", "drone_swarm", "mothership"],
	"foothills": ["sniper", "missile", "machine_gun", "scatter"],
}
const DISTRICT_CIV := {
	"hilltop": ["shield", "boost", "cloak", "decoy", "emp"],
	"riverside": ["boost", "mine", "decoy", "plasma_trail"],
	"orchard": ["cloak", "mine", "decoy", "shield", "plasma_trail"],
	"pastures": ["boost", "shield", "decoy", "gravity_well"],
	"foothills": ["shield", "decoy", "boost", "gravity_well", "emp"],
}

# Wheat and corn fields — painted into the terrain AND planted with batched
# model tufts, so the gold patches you see from the air are real up close.
const WHEAT_FIELDS := [Rect2(-160.0, -60.0, 50.0, 44.0), Rect2(60.0, 130.0, 56.0, 40.0)]
const CORN_FIELD := Rect2(-90.0, -170.0, 48.0, 40.0)

var _rng := RandomNumberGenerator.new()
var _foot: Array[Dictionary] = []       # obstacle XZ footprints (centre, half-extents, yaw)
var _batches := {}                      # key -> {mesh, mat, xf} — flushed to MultiMeshes

var _doors: Array[Vector2] = []         # farmhouse/barn doorways — farmers walk out
var _pastures: Array[Vector2] = []      # field gates — livestock wanders in
var _road_gates: Array[Vector2] = []    # map-edge road mouths — vehicles drive in

# The few primitive materials (collider masses hidden inside model shells,
# bridge concrete/steel, water). Realistic muted tones, specular off — the
# imported models carry the colour, these carry the mass.
var _mat_mass := _mat(Color(0.45, 0.36, 0.28))       # hidden barn/house cores
var _mat_concrete := _mat(Color(0.58, 0.57, 0.54))
var _mat_steel := _mat(Color(0.38, 0.40, 0.43))
var _mat_wood := _mat(Color(0.42, 0.33, 0.22))
var _mat_water: StandardMaterial3D = null


func _enter_tree() -> void:
	var t0 := Time.get_ticks_msec()
	# THE PALETTE DECLARATION, first thing: REAL — assets keep their shipped
	# look, saucers keep whole-body identity colour (art_pipeline.gd header).
	ArtPipeline.declare_palette(ArtPipeline.PALETTE_REAL)
	_rng.seed = SEED
	_place_entries()
	_build_terrain()
	_build_river()
	_build_farms()
	_build_orchard()
	_build_foothills()
	_build_outskirts()
	_flush_batches()
	_populate_abductables()
	_place_respawn_points()
	_add_harvest()
	_build_day.call_deferred()
	print("[greenriver] arena built in %d ms (%d obstacles)" % [
			Time.get_ticks_msec() - t0, _foot.size()])


## Daylight. The arena OWNS the host's environment (the 6.1 lesson): scan host
## AND self, ASSIGN rather than skip, so there is exactly one WorldEnvironment
## and one DirectionalLight however the scene was assembled.
func _build_day() -> void:
	var host := get_parent()
	if host == null:
		return
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.50, 0.84)
	sky_mat.sky_horizon_color = Color(0.74, 0.83, 0.92)
	sky_mat.ground_bottom_color = Color(0.34, 0.39, 0.28)
	sky_mat.ground_horizon_color = Color(0.62, 0.67, 0.55)
	sky_mat.sun_angle_max = 30.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.0
	# a whisper of aerial perspective so the mountains sit BEHIND the valley —
	# fixed-function depth fog, no post pass, potato-safe
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.82, 0.93)
	env.fog_density = 0.0007
	env.fog_sky_affect = 0.1
	var we: WorldEnvironment = null
	var sun: DirectionalLight3D = null
	for scope in [host, self]:
		for n in scope.get_children():
			if n is WorldEnvironment and we == null:
				we = n
			elif n is DirectionalLight3D and sun == null:
				sun = n
	if we == null:
		we = WorldEnvironment.new()
		we.name = "DayEnvironment"
		add_child(we)
	we.environment = env
	if sun == null:
		sun = DirectionalLight3D.new()
		sun.name = "Sun"
		add_child(sun)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.25
	sun.shadow_enabled = false
	# late-morning sun out of the south-east, so the mountainside catches light
	sun.global_transform = Transform3D(
			Basis.looking_at(Vector3(-0.45, -0.7, -0.4).normalized()),
			Vector3(0.0, 80.0, 0.0))


# ------------------------------------------------------------- the valley ----

static func _river_x(z: float) -> float:
	return RIVER_X0 + RIVER_A1 * sin(z * RIVER_F1) + RIVER_A2 * sin(z * RIVER_F2)


static func _river_dist(x: float, z: float) -> float:
	return absf(x - _river_x(z))


static func _bed_level(z: float) -> float:
	return -5.5 + 1.2 * sin(z * 0.008)


static func _hill(x: float, z: float, h: Vector4) -> float:
	var d := Vector2(x - h.x, z - h.y).length()
	var k := clampf(1.0 - d / h.z, 0.0, 1.0)
	return h.w * k * k * (3.0 - 2.0 * k)


## Elevation — the one source of truth. Rolling ground + the two hills + the
## western mountainside + the boundary rim, with the river carved through last
## (an absolute bed level, so the water can sit flat inside it).
func ground_height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := 2.6 * sin(x * 0.017) * cos(z * 0.014)
	h += 1.4 * sin((x - z) * 0.011)
	h += _hill(x, z, HILL_A)
	h += _hill(x, z, HILL_B)
	# the mountains: a wall the west edge of the fight leans against
	var mt := clampf((-x - 160.0) / 120.0, 0.0, 1.0)
	h += 70.0 * mt * mt + 6.0 * sin(z * 0.05) * mt
	# boundary rim so the horizon frames the arena…
	h += 6.0 * smoothstep(170.0, 260.0, r)
	if r > 250.0:
		h += 0.06 * (r - 250.0)
	# …and the river carves through everything, rim included (its gorge is the
	# north and south gate of the whole valley)
	var w := 1.0 - smoothstep(RIVER_BED_HALF, RIVER_BANK, _river_dist(x, z))
	return lerpf(h, _bed_level(z), w)


## Realistic vertex colours: green field patchwork with gold wheat and brown
## plough sections, sandy river banks, grey-brown rock as the mountains climb,
## dirt roads. All cheap hash-and-lerp, computed once at build.
func _terrain_color(x: float, z: float) -> Color:
	var c := Color(0.36, 0.47, 0.22)                       # valley grass
	var gx := floori((x + HALF) / SECTION)
	var gz := floori((z + HALF) / SECTION)
	var hash := fposmod(sin(float(gx) * 12.9898 + float(gz) * 78.233) * 43758.5453, 1.0)
	if hash < 0.20:
		c = Color(0.44, 0.34, 0.22)                        # ploughed earth
	elif hash < 0.45:
		c = Color(0.42, 0.52, 0.24)                        # brighter crop green
	elif hash > 0.82:
		c = Color(0.55, 0.55, 0.28)                        # dry hay field
	c = c.lerp(Color(0.30, 0.42, 0.20), 0.35 * fposmod(hash * 7.31, 1.0))
	# the planted fields read gold/green-gold from the air
	for f: Rect2 in WHEAT_FIELDS:
		if f.has_point(Vector2(x, z)):
			c = Color(0.72, 0.60, 0.28)
	if CORN_FIELD.has_point(Vector2(x, z)):
		c = Color(0.34, 0.46, 0.20)
		if fposmod(x, 4.0) < 1.6:
			c = c.lerp(Color(0.24, 0.34, 0.15), 0.5)       # the rows themselves
	# river: wet sand banks, gravel bed
	var rd := _river_dist(x, z)
	if rd < RIVER_BANK + 6.0:
		var t := 1.0 - smoothstep(RIVER_BED_HALF, RIVER_BANK + 6.0, rd)
		c = c.lerp(Color(0.56, 0.50, 0.36), t)
		if rd < RIVER_BED_HALF + 3.0:
			c = c.lerp(Color(0.42, 0.40, 0.32), 0.6)
	# mountains: grass gives way to rock with height
	var mt := clampf((-x - 160.0) / 120.0, 0.0, 1.0)
	c = c.lerp(Color(0.46, 0.41, 0.36), smoothstep(0.15, 0.7, mt))
	# dirt lanes: two east-west (aimed at the bridges) and one north-south
	for bz in BRIDGE_Z:
		if absf(z - float(bz)) < ROAD_HALF:
			c = c.lerp(Color(0.52, 0.45, 0.32), 0.8)
	if absf(x + 60.0) < ROAD_HALF:
		c = c.lerp(Color(0.52, 0.45, 0.32), 0.8)
	# headland track shadowing the invisible bounds circle
	var r := Vector2(x, z).length()
	if absf(r - 212.0) < 2.5:
		c = c.lerp(Color(0.50, 0.44, 0.32), 0.5)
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


# ------------------------------------------------------------- the river ----

## Water: one PlaneMesh instanced down the channel in a single MultiMesh — one
## draw for the whole river. Specular stays ON here (the one shiny surface in
## the arena): a sun glint on moving-looking water is information, not noise.
## DECOR — no collider; the hover ray reads the riverbed, so saucers skim ~4u
## above the surface, inside the gorge.
func _build_river() -> void:
	_mat_water = StandardMaterial3D.new()
	_mat_water.albedo_color = Color(0.15, 0.32, 0.38)
	_mat_water.roughness = 0.08
	_mat_water.metallic = 0.1
	var plane := PlaneMesh.new()
	plane.size = Vector2(26.0, 20.0)
	var z := -HALF + 10.0
	while z < HALF - 8.0:
		_batch("river", plane, _mat_water, Transform3D(Basis(),
				Vector3(_river_x(z), _bed_level(z) + 1.3, z)))
		z += 18.0
	for bz in BRIDGE_Z:
		_bridge(float(bz))
	# willows leaning over the banks — real obstacles (they beat hover height),
	# the river lane's only cover
	for i in 8:
		var wz := -190.0 + 52.0 * float(i) + _rng.randf_range(-8.0, 8.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var wx := _river_x(wz) + side * (RIVER_BANK + 2.0)
		_cyl_obstacle(Vector3(wx, 0.0, wz), 2.6, 15.0, _mat_wood, 1.0, 8, false)
		_model_decor("res://assets/models/nature/Willow_%d.obj" % (1 + i % 2),
				Vector3.ONE * 18.0, Vector2(wx, wz), _rng.randf() * TAU, true)


## A bridge: the deck is a REAL (thin) collider at bed+13.5 — high enough that
## a saucer in the river (hover 9 over the bed) passes clean underneath, and a
## saucer crossing the valley rides up onto it (its hover ray reads the deck as
## ground, which is exactly what "flying over the bridge" should do). This is
## the deliberate exception to "overhead = visual only": here BOTH behaviours
## are wanted, and the deck is wide enough that riding onto it never snags.
func _bridge(z: float) -> void:
	var cx := _river_x(z)
	var deck_y := _bed_level(z) + 13.5
	var tangent := atan((_river_x(z + 2.0) - _river_x(z - 2.0)) * 0.5)  # deck ⟂ flow
	var mesh := BoxMesh.new()
	mesh.size = Vector3(60.0, 1.2, 9.0)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	_obstacle(mesh, shape, Transform3D(Basis(Vector3.UP, -tangent),
			Vector3(cx, deck_y, z)), _mat_concrete)
	# side rails, decor
	var rail := BoxMesh.new()
	rail.size = Vector3(60.0, 1.1, 0.4)
	for side: float in [-1.0, 1.0]:
		_decor(rail, Transform3D(Basis(Vector3.UP, -tangent),
				Vector3(cx, deck_y + 1.1, z) +
				Basis(Vector3.UP, -tangent) * Vector3(0.0, 0.0, side * 4.4)), _mat_steel)
	# dirt approach embankments under each deck end (decor): the road climbs
	# onto the bridge instead of the deck hanging in the air
	for side: float in [-1.0, 1.0]:
		var ex := cx + side * 32.0
		var eg := ground_height(ex, z)
		var ramp := BoxMesh.new()
		ramp.size = Vector3(16.0, deck_y - eg + 1.0, 8.0)
		_decor(ramp, Transform3D(
				Basis(Vector3.UP, -tangent).rotated(Vector3.FORWARD, side * 0.16),
				Vector3(ex, eg + (deck_y - eg) * 0.42, z)),
				_mat(Color(0.50, 0.43, 0.31)))
	# piers: banks + mid-channel, real colliders from the ground to the deck
	for off: float in [-19.0, -6.5, 6.5, 19.0]:
		var p := Vector3(cx, 0.0, z) + Basis(Vector3.UP, -tangent) * Vector3(off, 0.0, 0.0)
		var base := ground_height(p.x, p.z)
		var hgt := deck_y - base
		var pier := CylinderMesh.new()
		pier.top_radius = 1.1
		pier.bottom_radius = 1.3
		pier.height = hgt
		pier.radial_segments = 8
		var pshape := CylinderShape3D.new()
		pshape.radius = 1.2
		pshape.height = hgt
		_obstacle(pier, pshape, Transform3D(Basis(),
				Vector3(p.x, base + hgt * 0.5, p.z)), _mat_concrete)


# ------------------------------------------------------------- the farms ----

## Eight farmsteads scattered where real farms would sit — valley floor, river
## flats, one on each hill. No ring, no symmetry: the cover map is the terrain
## plus wherever the farms happened to grow.
func _build_farms() -> void:
	var sites := [
		[Vector2(70.0, -80.0), 0.4, true],     # THE HILLTOP FARM — the landmark
		[Vector2(-70.0, -40.0), 1.9, false],
		[Vector2(-100.0, 60.0), 2.8, false],
		[Vector2(16.0, 58.0), 5.6, false],
		[Vector2(104.0, -28.0), 4.1, false],
		[Vector2(-20.0, -128.0), 0.9, false],
		[Vector2(112.0, 122.0), 3.5, false],
		[Vector2(-64.0, 172.0), 2.2, false],
	]
	for s in sites:
		_farmstead(s[0], s[1], s[2])
	# the windmill crowns the south hill; the water tower marks the open middle
	_windmill(Vector2(HILL_B.x, HILL_B.y))
	_water_tower(Vector2(-8.0, 8.0))
	# wheat tufts and corn rows — hundreds of instances, ONE draw each
	for f: Rect2 in WHEAT_FIELDS:
		for i in 110:
			var p := Vector2(f.position.x + _rng.randf() * f.size.x,
					f.position.y + _rng.randf() * f.size.y)
			_batch_model("wheat", "res://assets/models/nature/Wheat.obj",
					Vector3.ONE * 1.7, true, p, _rng.randf() * TAU)
	var cols := int(CORN_FIELD.size.x / 4.0)
	for ci in cols:
		var x := CORN_FIELD.position.x + 2.0 + 4.0 * float(ci)
		var rows := int(CORN_FIELD.size.y / 3.0)
		for ri in rows:
			_batch_model("corn", "res://assets/models/nature/Corn_%d.obj" % (1 + (ci + ri) % 2),
					Vector3.ONE * 2.2, true,
					Vector2(x, CORN_FIELD.position.y + 1.5 + 3.0 * float(ri)), 0.0)
	# lone pasture trees — real cover dotted through the open ground
	for p in [Vector2(-30.0, 40.0), Vector2(60.0, 30.0), Vector2(-110.0, -100.0),
			Vector2(150.0, 60.0), Vector2(30.0, 150.0), Vector2(-150.0, 110.0)]:
		_tree(p)


## One farmstead: primitive collider masses (the gameplay) hidden inside
## stretch-fitted Quaternius shells shown WITH THEIR OWN MATERIALS — the whole
## point of the REAL palette. `hilltop` gets the big barn and a stock yard.
func _farmstead(at: Vector2, facing: float, hilltop: bool) -> void:
	var t := Vector2(cos(facing), sin(facing))
	var yaw := -facing

	_box_obstacle(_v3(at), Vector3(30.0, 18.0, 17.0), yaw, _mat_mass, 1.0)
	_model_decor("res://assets/models/farm/%s.obj" % ("BigBarn" if hilltop else
			(["Barn", "SmallBarn", "OpenBarn"][int(absf(at.x + at.y * 3.0)) % 3])),
			Vector3(30.6, 24.0, 17.6), at, yaw)
	_doors.append(at + t.rotated(PI * 0.5) * 12.0)

	for side: float in [-1.0, 1.0]:
		var sp := at + t * (22.0 * side)
		_cyl_obstacle(_v3(sp), 4.6, 30.0, _mat_mass, 1.0, 12)
		_model_decor("res://assets/models/farm/Silo.obj", Vector3(9.8, 33.0, 9.8), sp, 0.0)

	var hp := at + t.rotated(PI * 0.5) * 34.0
	_box_obstacle(_v3(hp), Vector3(15.0, 16.0, 13.0), yaw, _mat_mass, 1.0)
	var house: String = ["House", "House2", "House3", "House4", "House5"][
			int(absf(hp.x * 5.0 + hp.y)) % 5]
	_model_decor("res://assets/models/buildings/%s.obj" % house,
			Vector3(15.6, 19.0, 13.6), hp, yaw)
	_doors.append(hp + t.rotated(PI * 0.5) * 9.0)

	_fence_line(at + t * 30.0, hp + t * 30.0)
	_model_decor("res://assets/models/farm/Well.obj", Vector3.ONE * 3.0,
			at + t * 12.0 + t.rotated(PI * 0.5) * 20.0, yaw, true,
			Tuning.decor_cull_distance)
	_model_decor("res://assets/models/farm/ChickenCoop.obj", Vector3.ONE * 2.6,
			at - t * 12.0 + t.rotated(PI * 0.5) * 18.0, yaw, true,
			Tuning.decor_cull_distance)
	_pastures.append(at - t.rotated(PI * 0.5) * 22.0)


## THE ORCHARD (north-east): a loose grid of real trees — the arena's tight-
## cover pocket, all trunk-and-canopy colliders you weave between.
func _build_orchard() -> void:
	for col in 5:
		for row in 4:
			var p := Vector2(112.0 + 20.0 * float(col) + _rng.randf_range(-4.0, 4.0),
					-150.0 + 20.0 * float(row) + _rng.randf_range(-4.0, 4.0))
			if p.length() < Tuning.arena_radius - 8.0:
				_tree(p)


## One orchard/pasture tree: a slim full-height collider through the trunk and
## canopy core (real cover — 15u beats hover 9), the model drawn as shipped.
## The canopy overhangs the collider by a couple of units on purpose: brushing
## leaves shouldn't feel like hitting a wall.
func _tree(at: Vector2) -> void:
	_cyl_obstacle(_v3(at), 2.8, 15.0, _mat_wood, 1.0, 8, false)
	_model_decor("res://assets/models/nature/CommonTree_%d.obj"
			% (1 + int(absf(at.x * 3.1 + at.y)) % 5),
			Vector3.ONE * 17.0, at, _rng.randf() * TAU, true)


## THE FOOTHILLS (west): rocky knolls climbing toward the mountain wall —
## boulder cover on a slope, and pines running up out of the play area so the
## mountainside reads alive rather than like a painted backdrop.
func _build_foothills() -> void:
	for i in 7:
		var p := Vector2(-128.0 - 26.0 * fposmod(float(i) * 1.7, 3.0),
				-150.0 + 46.0 * float(i))
		if p.length() > Tuning.arena_radius - 6.0:
			continue
		_cyl_obstacle(_v3(p), 4.5, 14.0, _mat_mass, 2.0, 9, false)
		_model_decor("res://assets/models/nature/Rock_%d.obj" % (1 + i % 7),
				Vector3(13.0, 16.0, 13.0), p, _rng.randf() * TAU)
	for i in 30:
		var p := Vector2(_rng.randf_range(-250.0, -150.0), _rng.randf_range(-240.0, 240.0))
		_batch_model("pine", "res://assets/models/nature/PineTree_%d.obj" % (1 + i % 3),
				Vector3.ONE * _rng.randf_range(14.0, 20.0), true, p, _rng.randf() * TAU)
	for i in 14:
		var p := Vector2(_rng.randf_range(-215.0, -160.0), _rng.randf_range(-200.0, 200.0))
		_batch_model("bush", "res://assets/models/nature/Bush_%d.obj" % (1 + i % 2),
				Vector3.ONE * _rng.randf_range(3.0, 5.0), true, p, _rng.randf() * TAU)


## Beyond the boundary: distant farms east, pine stands north and south — the
## world keeps going. Batched, decor, costs a handful of draws.
func _build_outskirts() -> void:
	for i in 20:
		var a := TAU * float(i) / 20.0 + 0.15
		var r := 258.0 + fmod(float(i) * 41.0, 40.0)
		var p := Vector2(sin(a) * r, -cos(a) * r)
		if p.x < -150.0:
			continue        # the mountains own the west horizon
		if i % 3 == 0:
			_batch_model("far_barn", "res://assets/models/farm/Barn.obj",
					Vector3(26.0, 20.0, 16.0), false, p, a)
		else:
			_batch_model("far_pine", "res://assets/models/nature/PineTree_%d.obj"
					% (1 + i % 3), Vector3.ONE * 17.0, true, p, a * 2.0)


# --------------------------------------------------------------- dressing ----

## Post-and-rail fence out of the Quaternius section — decor, batched, never a
## collider (under hover height; the Kansas rule).
func _fence_line(from: Vector2, to: Vector2) -> void:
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
		_batch("fence", mesh, null, Transform3D(Basis(Vector3.UP, yaw),
				Vector3(p.x, ground_height(p.x, p.y), p.y)) * fit)


func _windmill(at: Vector2) -> void:
	_cyl_obstacle(_v3(at), 1.1, 22.0, _mat_steel, 1.0, 6)
	_model_decor("res://assets/models/farm/Windmill.obj", Vector3.ONE * 26.0, at, 0.0, true)


func _water_tower(at: Vector2) -> void:
	var base := ground_height(at.x, at.y)
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var p := at + Vector2(cos(a), sin(a)) * 5.2
		_cyl_obstacle(_v3(p), 0.85, 26.0, _mat_steel, 1.0, 6)
	var tank := CylinderMesh.new()
	tank.top_radius = 8.0
	tank.bottom_radius = 8.0
	tank.height = 9.0
	tank.radial_segments = 12
	_decor(tank, Transform3D(Basis(), Vector3(at.x, base + 30.0, at.y)),
			_mat(Color(0.62, 0.28, 0.22)))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.4
	cone.bottom_radius = 8.2
	cone.height = 5.0
	cone.radial_segments = 12
	_decor(cone, Transform3D(Basis(), Vector3(at.x, base + 37.0, at.y)),
			_mat(Color(0.45, 0.44, 0.42)))


# ------------------- abductable population (3.3 yields → 3.5 regen slots) ----

## Abundance economy, spread evenly (2026-07-24 ruling) — five loose rings,
## every point rejected off geometry, water and the mountain wall. Density held
## near the other arenas'.
func _populate_abductables() -> void:
	var slots: Array[Dictionary] = []
	var mil_idx := {}
	var civ_idx := {}
	var kind_idx := {}
	var tally := {}
	var pts: Array[Vector2] = []
	for ring in [[30.0, 6], [70.0, 8], [110.0, 9], [150.0, 9], [188.0, 8]]:
		for i in ring[1]:
			var a := TAU * float(i) / float(ring[1]) + _rng.randf_range(-0.14, 0.14)
			var p := _free_point(Vector2(sin(a), -cos(a)) * ring[0])
			if p != Vector2.INF:
				pts.append(p)

	for p in pts:
		var d := district_at(p)
		var k: int = kind_idx.get(d, 0)
		kind_idx[d] = k + 1
		slots.append(_slot(HUMAN_SCENE, p, _nearest(_doors, p),
				Tuning.regen_human_s, Tuning.human_walk_speed))
		var off := Vector2(_rng.randf_range(4.0, 8.0), 0).rotated(_rng.randf() * TAU)
		match k % 3:
			0:
				# the National Guard answer again: farmland has no armour of its
				# own, so the offensive yield drives in along the lanes
				var mil: Array = DISTRICT_MIL[d]
				var mi: int = mil_idx.get(d, 0)
				mil_idx[d] = mi + 1
				var mitem: String = mil[mi % mil.size()]
				slots.append(_slot(MILITARY_SCENE, p + off, _nearest(_road_gates, p),
						Tuning.regen_military_s, Tuning.vehicle_drive_speed, mitem))
				_tally(tally, d, mitem)
			1:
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
	print("[greenriver] abundance economy: %d slots at %d points" % [slots.size(), pts.size()])
	print("[greenriver] §5 distribution: %s" % str(tally))


## District geography — STATIC so probes can audit without an instance.
## Hilltop first (it overlaps everything), then the river corridor, then the
## mountain flank; the remaining valley splits north (orchard) / south.
static func district_at(p: Vector2) -> String:
	if Vector2(p.x - HILL_A.x, p.y - HILL_A.y).length() < 56.0:
		return "hilltop"
	if absf(p.x - _river_x(p.y)) < 34.0:
		return "riverside"
	if p.x < -110.0:
		return "foothills"
	return "orchard" if p.y < 0.0 else "pastures"


static func _tally(tally: Dictionary, district: String, item: String) -> void:
	if not tally.has(district):
		tally[district] = {}
	tally[district][item] = tally[district].get(item, 0) + 1


func _place_entries() -> void:
	# road mouths: the two bridge lanes and the north-south lane leave the map
	for bz in BRIDGE_Z:
		_road_gates.append(Vector2(228.0, float(bz)))
		_road_gates.append(Vector2(-228.0, float(bz)))
	_road_gates.append(Vector2(-60.0, 228.0))
	_road_gates.append(Vector2(-60.0, -228.0))
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		_pastures.append(Vector2(cos(a), sin(a)) * 208.0)
	_doors.append(Vector2(0.0, 40.0))     # fallback — _nearest never gets an empty list


func free_spawn(want: Vector2) -> Vector3:
	var p := _free_point(want, 12.0)
	if p == Vector2.INF:
		p = want
	return Vector3(p.x, ground_height(p.x, p.y) + Tuning.hover_height, p.y)


## Clear-point search: off geometry, out of the water, off the mountain wall.
func _free_point(want: Vector2, margin := 7.0) -> Vector2:
	for i in 16:
		var p := want if i == 0 else want + Vector2(3.0 + 2.5 * i, 0).rotated(float(i) * 2.4)
		if p.length() >= Tuning.arena_radius - 10.0:
			continue
		if p.x < -168.0:
			continue                               # too far up the mountains
		if _river_dist(p.x, p.y) < 13.0:
			continue                               # in the water
		if not _blocked(p, margin):
			return p
	return Vector2.INF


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
		var want := Vector2(sin(a), -cos(a)) * 185.0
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


func _mat(color: Color, rough := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _obstacle(mesh: Mesh, shape: Shape3D, xform: Transform3D, mat: Material,
		draw := true) -> void:
	var body := StaticBody3D.new()
	body.transform = xform
	body.add_to_group("arena_obstacle", true)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	if draw:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		body.add_child(mi)
	add_child(body)
	_foot.append(_footprint(shape, xform))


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


func _decor(mesh: Mesh, xform: Transform3D, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.transform = xform
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## REAL-palette model decor: the imported mesh with ITS OWN materials —
## no ladder, no repaint. This one function is the user's whole art direction.
func _model_decor(path: String, size: Vector3, at: Vector2, yaw: float,
		uniform := false, cull := 0.0) -> Node3D:
	var wrapper := ModelLib.fitted(path, size, uniform)
	if cull > 0.0:
		for mi in wrapper.get_children():
			(mi as MeshInstance3D).visibility_range_end = cull
	wrapper.position = Vector3(at.x, ground_height(at.x, at.y), at.y)
	wrapper.rotation.y = yaw
	add_child(wrapper)
	return wrapper


## Batch queue. `mat` null = the mesh keeps its own surface materials (how the
## imported models render as shipped); a MultiMesh still collapses the whole
## group to one draw per surface.
func _batch(key: String, mesh: Mesh, mat: Material, xform: Transform3D) -> void:
	if not _batches.has(key):
		_batches[key] = {mesh = mesh, mat = mat, xf = []}
	_batches[key].xf.append(xform)


func _batch_model(key: String, path: String, size: Vector3, uniform: bool,
		at: Vector2, yaw: float) -> void:
	var mesh := ModelLib.mesh(path)
	var aabb := mesh.get_aabb()
	var s: Vector3
	if uniform:
		var k := size.y / maxf(aabb.size.y, 0.001)
		s = Vector3(k, k, k)
	else:
		s = Vector3(size.x / maxf(aabb.size.x, 0.001),
				size.y / maxf(aabb.size.y, 0.001),
				size.z / maxf(aabb.size.z, 0.001))
	var c := aabb.get_center()
	var fit := Transform3D(Basis.from_scale(s),
			Vector3(-c.x * s.x, -aabb.position.y * s.y, -c.z * s.z))
	var world := Transform3D(Basis(Vector3.UP, yaw),
			Vector3(at.x, ground_height(at.x, at.y), at.y))
	_batch(key + "|" + path, mesh, null, world * fit)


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
		mmi.name = "Batch_" + str(key).get_slice("|", 0)
		mmi.multimesh = mm
		if b.mat != null:
			mmi.material_override = b.mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		groups += 1
		instances += b.xf.size()
	_batches.clear()
	print("[greenriver] decor batched: %d instances in %d draws" % [instances, groups])


func _cyl_obstacle(pos: Vector3, radius: float, hgt: float, mat: Material,
		sink := 1.0, segments := 12, draw := true) -> void:
	var mesh: CylinderMesh = null
	if draw:
		mesh = CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = hgt
		mesh.radial_segments = segments
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = hgt
	var p := pos
	p.y = ground_height(pos.x, pos.z) + hgt * 0.5 - sink
	_obstacle(mesh, shape, Transform3D(Basis(), p), mat, draw)


func _box_obstacle(pos: Vector3, size: Vector3, yaw: float, mat: Material,
		sink := 1.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape := BoxShape3D.new()
	shape.size = size
	var p := pos
	p.y = ground_height(pos.x, pos.z) + size.y * 0.5 - sink
	_obstacle(mesh, shape, Transform3D(Basis(Vector3.UP, yaw), p), mat)
