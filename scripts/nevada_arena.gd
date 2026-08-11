extends Node3D
## GROOM LAKE — Arena 05, Nevada desert at night, in the REAL palette
## (2026-07-31 user ask: a secret military base with fences, lights, buildings
## and tanks; a canyon section; the rest by arena-design judgement; night;
## assets shown with their existing look — only the lighting touches them).
##
## THE TOP RULE IS LOW-SPEC PLAYABILITY, same as Green River: one heightfield,
## batched decor, no realtime shadows, no post, ZERO dynamic lights beyond the
## moon. Every "light" on the base is an emissive mesh (heads, window strips,
## runway edge lamps) plus an additive cone for the floodlights — the classic
## cheap trick: it looks lit without lighting anything.
##
## FIVE DISTRICTS, five different fights:
##   · THE BASE (centre): a fenced, floodlit compound — hangars, barracks, a
##     control tower, guard towers, parked armour. Rectilinear cover, the best
##     military loot, and lit like a target. The fence is DECOR (under hover
##     height — the Kansas rule), so entering is free; being SEEN entering is
##     the cost, because everything inside glows.
##   · THE CANYON (west): a 20u-deep slot winding through the western mesa
##     shelf. Drop in and you are invisible to the whole arena; so is whoever
##     is already in there. It gorges out through the rim at both ends.
##   · THE PLAYA (east): a dead-flat dry lake bed with the lit runway —
##     longest sightlines in the game, sniper country, nowhere to hide.
##   · THE BONEYARD (south): container stacks and junked cars — a scrap maze.
##   · THE RIDGE (north): rocky hills — broken ground, hull-down fighting.
##
## VERTICALITY: the canyon floor, the mesa shelf above it (+14), the playa at
## zero and the ridge hills (+11-14) tier the arena; the hover ray makes every
## tier a different fighting altitude, and the canyon is a level below all of it.
##
## Same drop-in contract as the other arenas: ground_height(x, z) ·
## district_at(p) [static] · "arena_obstacle"/"respawn_point" groups · a
## DistrictRegen child · free_spawn(want).

const SEED := 47

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const ModelLib := preload("res://scripts/model_lib.gd")

const MILITARY_SCENE := preload("res://scenes/ground/military_vehicle.tscn")
const CIVILIAN_SCENE := preload("res://scenes/ground/civilian_vehicle.tscn")
const LIVESTOCK_SCENE := preload("res://scenes/ground/livestock.tscn")
const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const REGEN_SCRIPT := preload("res://scripts/district_regen.gd")

# ---- Layout (north = -Z; world units) ----
const CELL := 4.0
const HALF := 320.0
# The base compound: a flattened apron, fenced at ±FENCE.
const PAD := Vector2(72.0, 62.0)          # flattening half-extents
const FENCE := Vector2(66.0, 56.0)        # fence line half-extents
const GATE_HALF := 7.0                    # gap in the fence at each cardinal
# The canyon: x = CANYON_X0 + A1*sin(z*F1) + A2*sin(z*F2), cut into the shelf.
const CANYON_X0 := -118.0
const CANYON_A1 := 22.0
const CANYON_F1 := 0.014
const CANYON_A2 := 7.0
const CANYON_F2 := 0.043
const CANYON_BED_HALF := 12.0
const CANYON_WALL := 30.0
# The playa (dry lake): ellipse, and the runway painted across it.
const PLAYA_C := Vector2(120.0, 20.0)
const PLAYA_R := Vector2(92.0, 132.0)
const RUNWAY_Z := 20.0
const RUNWAY_X0 := 24.0
const RUNWAY_X1 := 196.0

const DISTRICT_MIL := {
	"base": ["sniper", "missile", "radial", "drone_swarm", "mothership", "machine_gun"],
	"canyon": ["radial", "drone_swarm", "machine_gun", "scatter"],
	"playa": ["sniper", "missile", "machine_gun", "mothership"],
	"boneyard": ["machine_gun", "radial", "drone_swarm", "scatter"],
	"ridge": ["sniper", "missile", "machine_gun", "scatter"],
}
const DISTRICT_CIV := {
	"base": ["shield", "cloak", "decoy", "boost", "emp"],
	"canyon": ["cloak", "mine", "decoy", "shield", "plasma_trail"],
	"playa": ["boost", "shield", "decoy", "gravity_well"],
	"boneyard": ["mine", "decoy", "plasma_trail", "cloak"],
	"ridge": ["shield", "decoy", "boost", "gravity_well", "emp"],
}

var _rng := RandomNumberGenerator.new()
var _foot: Array[Dictionary] = []
var _batches := {}

var _doors: Array[Vector2] = []
var _pastures: Array[Vector2] = []
var _road_gates: Array[Vector2] = []

# Primitive materials — realistic desert-installation tones, matte.
var _mat_concrete := _mat(Color(0.44, 0.44, 0.46))
var _mat_metal := _mat(Color(0.35, 0.37, 0.40))
var _mat_rock := _mat(Color(0.46, 0.34, 0.26))
var _mat_rust := _mat(Color(0.44, 0.30, 0.22))
var _mat_olive := _mat(Color(0.33, 0.36, 0.26))
var _mat_sand := _mat(Color(0.52, 0.44, 0.33))
# The emissive family — the base's entire lighting rig, for free.
var _mat_flood := _emissive(Color(1.0, 0.95, 0.78), 2.6)
var _mat_window := _emissive(Color(1.0, 0.85, 0.55), 1.7)
var _mat_runway_lamp := _emissive(Color(0.85, 0.92, 1.0), 2.2)
var _mat_beacon := _emissive(Color(1.0, 0.25, 0.2), 2.6)
var _mat_cone: StandardMaterial3D = null


func _enter_tree() -> void:
	var t0 := Time.get_ticks_msec()
	ArtPipeline.declare_palette(ArtPipeline.PALETTE_REAL)
	_rng.seed = SEED
	_place_entries()
	_build_terrain()
	_build_base()
	_build_canyon()
	_build_playa()
	_build_boneyard()
	_build_ridge()
	_build_desert_scatter()
	_flush_batches()
	_populate_abductables()
	_place_respawn_points()
	_add_harvest()
	_build_night.call_deferred()
	print("[groomlake] arena built in %d ms (%d obstacles)" % [
			Time.get_ticks_msec() - t0, _foot.size()])


## Realistic desert night: near-black blue sky, a SMALL hard moon (the toon
## worlds' oversized moon is their signature, not this one's), plenty of stars.
## Ambient is deliberately generous — a real playable night, not a cave; the
## base's emissive glow does the drama. Scans host AND self, ASSIGNS (the 6.1
## rule: exactly one WorldEnvironment, one DirectionalLight).
func _build_night() -> void:
	var host := get_parent()
	if host == null:
		return
	var sky := Sky.new()
	sky.sky_material = ArtPipeline.sky_material({
		"zenith_color": Color(0.012, 0.015, 0.028),
		"horizon_color": Color(0.055, 0.065, 0.10),
		"haze_color": Color(0.085, 0.095, 0.145),
		"moon_color": Color(0.93, 0.95, 1.0),
		"moon_size": 0.075,
		"star_amount": 0.994,
	})
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.33, 0.37, 0.47)
	env.ambient_light_energy = 1.0
	var we: WorldEnvironment = null
	var moon: DirectionalLight3D = null
	for scope in [host, self]:
		for n in scope.get_children():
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
	moon.light_color = Color(0.74, 0.80, 0.94)
	moon.light_energy = 0.9
	moon.shadow_enabled = false
	moon.global_transform = Transform3D(
			Basis.looking_at(-ArtPipeline.MOON_DIR), Vector3(0.0, 80.0, 0.0))


# ------------------------------------------------------------ the terrain ----

static func _canyon_x(z: float) -> float:
	return CANYON_X0 + CANYON_A1 * sin(z * CANYON_F1) + CANYON_A2 * sin(z * CANYON_F2)


static func _canyon_dist(x: float, z: float) -> float:
	return absf(x - _canyon_x(z))


static func _playa_e(x: float, z: float) -> float:
	var dx := (x - PLAYA_C.x) / PLAYA_R.x
	var dz := (z - PLAYA_C.y) / PLAYA_R.y
	return dx * dx + dz * dz


static func _hill(x: float, z: float, h: Vector4) -> float:
	var d := Vector2(x - h.x, z - h.y).length()
	var k := clampf(1.0 - d / h.z, 0.0, 1.0)
	return h.w * k * k * (3.0 - 2.0 * k)


func ground_height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := 1.8 * sin(x * 0.019) * cos(z * 0.016)
	h += 0.9 * sin((x + z) * 0.012)
	# the western mesa shelf the canyon cuts through
	h += 14.0 * smoothstep(-70.0, -130.0, x)
	# the northern ridge
	h += _hill(x, z, Vector4(-20.0, -175.0, 58.0, 14.0))
	h += _hill(x, z, Vector4(72.0, -185.0, 50.0, 11.0))
	h += _hill(x, z, Vector4(-150.0, -150.0, 60.0, 9.0))
	# boundary rim, then the far waste climbing to the horizon
	h += 7.0 * smoothstep(180.0, 260.0, r)
	if r > 250.0:
		h += 0.07 * (r - 250.0)
	# the base apron: graded dead flat
	var kp := (1.0 - smoothstep(PAD.x - 14.0, PAD.x, absf(x))) \
			* (1.0 - smoothstep(PAD.y - 14.0, PAD.y, absf(z)))
	h = lerpf(h, 1.2, kp)
	# the playa: a lake bed is the flattest thing in nature
	var e := _playa_e(x, z)
	if e < 1.0:
		h = lerpf(h, 0.4, 1.0 - smoothstep(0.68, 1.0, e))
	# the canyon carves through everything west, rim included
	var w := 1.0 - smoothstep(CANYON_BED_HALF, CANYON_WALL, _canyon_dist(x, z))
	if x < -55.0:
		h = lerpf(h, -6.0 + 1.5 * sin(z * 0.01), w)
	return h


func _terrain_color(x: float, z: float) -> Color:
	var c := Color(0.54, 0.45, 0.33)                       # desert floor
	var hash := fposmod(sin(x * 0.031 + z * 0.047) * 43758.5453, 1.0)
	c = c.lerp(Color(0.44, 0.38, 0.28), 0.4 * hash)        # scrub mottle
	# mesa shelf: more rock as it climbs
	c = c.lerp(Color(0.49, 0.38, 0.29), smoothstep(-70.0, -130.0, x))
	# canyon: red rock walls, gravel bed
	if x < -55.0:
		var cd := _canyon_dist(x, z)
		if cd < CANYON_WALL + 4.0:
			c = c.lerp(Color(0.52, 0.31, 0.21),
					1.0 - smoothstep(CANYON_BED_HALF + 2.0, CANYON_WALL + 4.0, cd))
			if cd < CANYON_BED_HALF:
				c = c.lerp(Color(0.40, 0.33, 0.26), 0.65)
	# playa: pale cracked silt
	var e := _playa_e(x, z)
	if e < 1.0:
		var t := 1.0 - smoothstep(0.72, 1.0, e)
		var silt := Color(0.68, 0.63, 0.53)
		if fposmod(x * 0.9 + sin(z * 0.21) * 3.0, 17.0) < 0.8 \
				or fposmod(z * 0.9 + sin(x * 0.17) * 3.0, 23.0) < 0.8:
			silt = silt.lerp(Color(0.5, 0.46, 0.39), 0.7)   # the crack polygons
		c = c.lerp(silt, t)
	# the runway: asphalt + centreline dashes
	if absf(z - RUNWAY_Z) < 8.0 and x > RUNWAY_X0 and x < RUNWAY_X1:
		c = Color(0.16, 0.16, 0.18)
		if absf(z - RUNWAY_Z) < 0.8 and fposmod(x, 16.0) < 6.0:
			c = Color(0.72, 0.72, 0.66)
	# base apron concrete + its access roads
	var kp := (1.0 - smoothstep(PAD.x - 14.0, PAD.x, absf(x))) \
			* (1.0 - smoothstep(PAD.y - 14.0, PAD.y, absf(z)))
	c = c.lerp(Color(0.38, 0.38, 0.40), kp * 0.9)
	if absf(x) < 3.5 and absf(z) > PAD.y - 6.0:
		c = c.lerp(Color(0.45, 0.40, 0.31), 0.8)           # north/south road
	if absf(z) < 3.5 and absf(x) > PAD.x - 6.0 and x < RUNWAY_X0 + 30.0:
		c = c.lerp(Color(0.45, 0.40, 0.31), 0.8)           # east/west road
	var r := Vector2(x, z).length()
	if absf(r - 212.0) < 2.5:
		c = c.lerp(Color(0.42, 0.37, 0.29), 0.5)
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


# ---------------------------------------------------------------- the base ----

func _build_base() -> void:
	_build_fence()
	# THE HANGARS — three big sheds along the west apron, the base's hard cover.
	for i in 3:
		var at := Vector2(-42.0, -38.0 + 38.0 * float(i))
		_box_obstacle(_v3(at), Vector3(20.0, 14.0, 26.0), 0.0, _mat_metal)
		var roof := CylinderMesh.new()
		roof.top_radius = 10.0
		roof.bottom_radius = 10.0
		roof.height = 26.0
		roof.radial_segments = 10
		_decor(roof, Transform3D(
				Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(1.0, 0.45, 1.0)),
				Vector3(at.x, ground_height(at.x, at.y) + 13.4, at.y)), _mat_metal)
		_doors.append(at + Vector2(12.0, 0.0))
	# BARRACKS + HQ — window strips glowing down both long faces.
	_lit_building(Vector2(6.0, 42.0), Vector3(18.0, 10.0, 10.0), 0.0)
	_lit_building(Vector2(-22.0, 42.0), Vector3(18.0, 10.0, 10.0), 0.0)
	_lit_building(Vector2(6.0, -42.0), Vector3(22.0, 12.0, 12.0), 0.0)
	# THE CONTROL TOWER — tallest thing on the base; cab and red beacon on top.
	var tp := Vector2(34.0, -30.0)
	_cyl_obstacle(_v3(tp), 2.6, 22.0, _mat_concrete, 1.0, 10)
	var ty := ground_height(tp.x, tp.y)
	var cab := BoxMesh.new()
	cab.size = Vector3(7.0, 3.2, 7.0)
	_decor(cab, Transform3D(Basis(), Vector3(tp.x, ty + 23.0, tp.y)), _mat_metal)
	var strip := BoxMesh.new()
	strip.size = Vector3(6.6, 1.0, 0.2)
	for a in 4:
		_decor(strip, Transform3D(Basis(Vector3.UP, PI * 0.5 * float(a)),
				Vector3(tp.x, ty + 23.2, tp.y) + Basis(Vector3.UP, PI * 0.5 * float(a))
				* Vector3(0.0, 0.0, 3.5)), _mat_window)
	var bcn := BoxMesh.new()
	bcn.size = Vector3(0.6, 0.6, 0.6)
	_decor(bcn, Transform3D(Basis(), Vector3(tp.x, ty + 25.2, tp.y)), _mat_beacon)
	# THE RADAR — dish on a mast beside the tower.
	var rp := Vector2(34.0, 28.0)
	_cyl_obstacle(_v3(rp), 0.7, 11.0, _mat_metal, 1.0, 6)
	var dish := CylinderMesh.new()
	dish.top_radius = 0.3
	dish.bottom_radius = 5.0
	dish.height = 2.0
	dish.radial_segments = 10
	_decor(dish, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-55.0)),
			Vector3(rp.x, ground_height(rp.x, rp.y) + 11.5, rp.y)), _mat_metal)
	# GUARD TOWERS on the fence corners — thin legs, lit cabs.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var gp := Vector2(FENCE.x * sx - 3.0 * sx, FENCE.y * sz - 3.0 * sz)
			_cyl_obstacle(_v3(gp), 1.0, 14.0, _mat_metal, 1.0, 6)
			var gcab := BoxMesh.new()
			gcab.size = Vector3(4.0, 3.0, 4.0)
			var gy := ground_height(gp.x, gp.y)
			_decor(gcab, Transform3D(Basis(), Vector3(gp.x, gy + 15.4, gp.y)), _mat_metal)
			var glow := BoxMesh.new()
			glow.size = Vector3(3.6, 0.9, 0.15)
			_decor(glow, Transform3D(Basis(), Vector3(gp.x, gy + 15.4, gp.y + 2.0)),
					_mat_window)
	# PARKED ARMOUR — two ranks of real tank models on the south apron, and a
	# staff car park by the HQ. All decor (under hover height): scenery you
	# read, never geometry that lies.
	for row in 2:
		for i in 4:
			_parked_model("res://assets/models/tanks/%s.obj" % ModelLib.TANKS[i],
					4.6, Vector2(-27.0 + 16.0 * float(i), 22.0 + 9.0 * float(row)),
					PI + _rng.randf_range(-0.06, 0.06))
	for i in 5:
		_parked_model("res://assets/models/cars/%s.obj" % ModelLib.CARS[i % 7],
				4.2, Vector2(24.0 + 7.0 * float(i), -44.0),
				PI * 0.5 + _rng.randf_range(-0.05, 0.05))
	_pastures.append(Vector2(0.0, PAD.y + 24.0))


## A barracks/HQ block: primitive collider mass + emissive window strips on
## both long faces. The strips ARE the base lighting — no light nodes anywhere.
func _lit_building(at: Vector2, size: Vector3, yaw: float) -> void:
	_box_obstacle(_v3(at), size, yaw, _mat_concrete)
	var y := ground_height(at.x, at.y)
	var strip := BoxMesh.new()
	strip.size = Vector3(size.x - 2.0, 0.9, 0.15)
	for side: float in [-1.0, 1.0]:
		_decor(strip, Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, y + 3.6, at.y)
				+ Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, side * (size.z * 0.5 + 0.1))),
				_mat_window)
	_doors.append(at + Vector2(0.0, size.z * 0.5 + 3.0).rotated(-yaw))


## The perimeter: chain-link read as posts + three rails (opaque, batched — a
## see-through alpha fence would cost sorting on ~90 panels). DECOR ONLY: at 3u
## it is under hover height, so a collider would be invisible ground (the
## Kansas fence rule). Floodlight poles every ~30u, heads glowing, additive
## cones faking the throw. Gates at all four cardinals.
func _build_fence() -> void:
	var post := CylinderMesh.new()
	post.top_radius = 0.09
	post.bottom_radius = 0.09
	post.height = 3.2
	post.radial_segments = 5
	var rail := BoxMesh.new()
	rail.size = Vector3(6.0, 0.1, 0.1)
	var step := 6.0
	var flood_i := 0
	for side in 4:
		var horizontal := side % 2 == 0            # 0/2 = north/south runs
		var fixed := (FENCE.y if horizontal else FENCE.x) * (1.0 if side < 2 else -1.0)
		var span := FENCE.x if horizontal else FENCE.y
		var count := int(span * 2.0 / step)
		for i in count + 1:
			var along := -span + step * float(i)
			if absf(along) < GATE_HALF:
				continue                           # the cardinal gates
			var p := Vector2(along, fixed) if horizontal else Vector2(fixed, along)
			var y := ground_height(p.x, p.y)
			_batch("fence_post", post, _mat_metal,
					Transform3D(Basis(), Vector3(p.x, y + 1.6, p.y)))
			if i < count:
				var q := Vector2(along + step * 0.5, fixed) if horizontal \
						else Vector2(fixed, along + step * 0.5)
				var yaw := 0.0 if horizontal else PI * 0.5
				for hgt in [0.7, 1.8, 2.9]:
					_batch("fence_rail", rail, _mat_metal,
							Transform3D(Basis(Vector3.UP, yaw),
							Vector3(q.x, ground_height(q.x, q.y) + hgt, q.y)))
			# a floodlight every fifth post, lighting inward
			if i % 5 == 2:
				_floodlight(p, flood_i)
				flood_i += 1


var _flood_pole: CylinderMesh = null
var _flood_head: BoxMesh = null
var _flood_cone: CylinderMesh = null


func _floodlight(at: Vector2, _i: int) -> void:
	if _flood_pole == null:
		_flood_pole = CylinderMesh.new()
		_flood_pole.top_radius = 0.22
		_flood_pole.bottom_radius = 0.28
		_flood_pole.height = 8.5
		_flood_pole.radial_segments = 6
		_flood_head = BoxMesh.new()
		_flood_head.size = Vector3(1.3, 0.5, 0.7)
		_flood_cone = CylinderMesh.new()
		_flood_cone.top_radius = 0.35
		_flood_cone.bottom_radius = 4.6
		_flood_cone.height = 8.2
		_flood_cone.radial_segments = 8
		_mat_cone = StandardMaterial3D.new()
		_mat_cone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_cone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_cone.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		# back faces culled + alpha doubled (PERFORMANCE_AUDIT item 7): the cone
		# is a closed convex shell, so every ray through it used to shade one
		# front AND one back face, each adding 0.055 — one front face at 0.11 is
		# the same picture at half the fill. (From INSIDE the cone the glow now
		# vanishes instead of showing the far wall — a saucer clipping a
		# floodlight, and the cheap trade.)
		_mat_cone.cull_mode = BaseMaterial3D.CULL_BACK
		_mat_cone.albedo_color = Color(1.0, 0.93, 0.72, 0.11)
	var y := ground_height(at.x, at.y)
	_batch("flood_pole", _flood_pole, _mat_metal,
			Transform3D(Basis(), Vector3(at.x, y + 4.25, at.y)))
	# head leans inward, toward the compound
	var inward := (-at).normalized()
	var head_p := Vector3(at.x + inward.x * 0.7, y + 8.6, at.y + inward.y * 0.7)
	_batch("flood_head", _flood_head, _mat_flood, Transform3D(
			Basis(Vector3.UP, atan2(-inward.y, inward.x)), head_p))
	_batch("flood_cone", _flood_cone, _mat_cone, Transform3D(
			Basis(Vector3(inward.y, 0.0, -inward.x).normalized(), -0.32),
			Vector3(at.x + inward.x * 2.2, y + 4.4, at.y + inward.y * 2.2)))


## A parked vehicle model, shown as shipped. Decor: 2-3u tall sits under hover
## height, so a collider would be a lie the hover ray trips over.
func _parked_model(path: String, length: float, at: Vector2, yaw: float) -> void:
	var wrapper := ModelLib.fitted_length(path, length)
	wrapper.position = Vector3(at.x, ground_height(at.x, at.y), at.y)
	wrapper.rotation.y += yaw
	for mi in wrapper.get_children():
		(mi as MeshInstance3D).visibility_range_end = Tuning.decor_cull_distance
	add_child(wrapper)


# -------------------------------------------------------------- the canyon ----

## Boulder chokes on the floor and rock lips on the rims. The canyon itself is
## terrain — these give the slot its corners.
func _build_canyon() -> void:
	for i in 6:
		var z := -170.0 + 62.0 * float(i) + _rng.randf_range(-10.0, 10.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := Vector2(_canyon_x(z) + side * 6.0, z)
		_cyl_obstacle(_v3(p), 4.2, 13.0, _mat_rock, 2.0, 9, false)
		_model_decor("res://assets/models/nature/Rock_%d.obj" % (1 + i % 7),
				Vector3(12.0, 15.0, 12.0), p, _rng.randf() * TAU)
	for i in 22:
		var z := -230.0 + 21.0 * float(i)
		var side := 1.0 if i % 3 == 0 else -1.0
		var p := Vector2(_canyon_x(z) + side * (CANYON_WALL + _rng.randf_range(2.0, 12.0)), z)
		_batch_model("rim_rock", "res://assets/models/nature/Rock_%d.obj" % (1 + i % 7),
				Vector3.ONE * _rng.randf_range(5.0, 9.0), true, p, _rng.randf() * TAU)


# --------------------------------------------------------------- the playa ----

## Mostly the point of the playa is what ISN'T here. Runway edge lamps (one
## batched emissive draw), a wind-sock mast, two rock outcrops at the fringes
## so a chase has exactly two commas in it.
func _build_playa() -> void:
	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.4, 0.5, 0.4)
	var x := RUNWAY_X0 + 4.0
	while x < RUNWAY_X1:
		for side: float in [-1.0, 1.0]:
			var z := RUNWAY_Z + side * 8.6
			_batch("runway_lamp", lamp, _mat_runway_lamp,
					Transform3D(Basis(), Vector3(x, ground_height(x, z) + 0.3, z)))
		x += 14.0
	_cyl_obstacle(Vector3(RUNWAY_X0 - 6.0, 0.0, RUNWAY_Z - 14.0), 0.5, 10.0,
			_mat_metal, 1.0, 6)
	for p in [Vector2(150.0, -78.0), Vector2(96.0, 118.0)]:
		_cyl_obstacle(_v3(p), 5.0, 15.0, _mat_rock, 2.0, 9, false)
		_model_decor("res://assets/models/nature/Rock_%d.obj"
				% (1 + int(absf(p.x + p.y)) % 7), Vector3(14.0, 17.0, 14.0), p,
				_rng.randf() * TAU)


# ------------------------------------------------------------ the boneyard ----

## Scrap maze: container stacks tall enough to be REAL cover (14u > hover 9),
## lanes of junked cars between them (decor), rock piles closing some alleys.
func _build_boneyard() -> void:
	var mats: Array = [_mat_rust, _mat_olive, _mat_metal]
	var stacks := [
		Vector2(-52.0, 108.0), Vector2(-20.0, 96.0), Vector2(14.0, 112.0),
		Vector2(44.0, 96.0), Vector2(-38.0, 142.0), Vector2(2.0, 150.0),
		Vector2(40.0, 138.0), Vector2(-70.0, 130.0),
	]
	for i in stacks.size():
		var p: Vector2 = stacks[i]
		var yaw := 0.35 * float(i % 5)
		_box_obstacle(_v3(p), Vector3(12.0, 14.0, 3.8), yaw, mats[i % 3])
		# the visible seams: thin darker bands so a stack reads as three boxes
		var seam := BoxMesh.new()
		seam.size = Vector3(12.1, 0.25, 3.9)
		for lvl in 2:
			_decor(seam, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x,
					ground_height(p.x, p.y) + 4.4 + 4.5 * float(lvl), p.y)),
					_mat(Color(0.16, 0.15, 0.14)))
	for row in 3:
		for i in 6:
			var p := Vector2(-58.0 + 19.0 * float(i) + 5.0 * float(row % 2),
					170.0 + 11.0 * float(row))
			_parked_model("res://assets/models/cars/%s.obj"
					% ModelLib.CARS[(i + row * 2) % 7], 4.2, p,
					PI * 0.5 + _rng.randf_range(-0.2, 0.2))
	for p in [Vector2(-6.0, 128.0), Vector2(26.0, 152.0)]:
		_cyl_obstacle(_v3(p), 3.6, 12.0, _mat_rock, 2.0, 8, false)
		_model_decor("res://assets/models/nature/Rock_%d.obj"
				% (1 + int(absf(p.x * 2.0 + p.y)) % 7), Vector3(10.0, 13.0, 10.0), p,
				_rng.randf() * TAU)


# --------------------------------------------------------------- the ridge ----

func _build_ridge() -> void:
	for i in 5:
		var p := Vector2(-110.0 + 52.0 * float(i), -168.0 - 14.0 * float(i % 2))
		if p.length() > Tuning.arena_radius - 6.0:
			continue
		_cyl_obstacle(_v3(p), 4.5, 14.0, _mat_rock, 2.0, 9, false)
		_model_decor("res://assets/models/nature/Rock_%d.obj" % (1 + (i * 3) % 7),
				Vector3(13.0, 16.0, 13.0), p, _rng.randf() * TAU)


## Cacti and small rocks across the open desert (never the playa, never the
## apron), plus giant silhouette rocks on the far horizon. All batched.
func _build_desert_scatter() -> void:
	var placed := 0
	var guard := 0
	while placed < 46 and guard < 400:
		guard += 1
		var p := Vector2(_rng.randf_range(-230.0, 230.0), _rng.randf_range(-230.0, 230.0))
		if _playa_e(p.x, p.y) < 1.1:
			continue
		if absf(p.x) < PAD.x + 8.0 and absf(p.y) < PAD.y + 8.0:
			continue
		if p.x < -55.0 and _canyon_dist(p.x, p.y) < CANYON_WALL + 4.0:
			continue
		if placed % 3 == 0:
			_batch_model("cactus", "res://assets/models/nature/Cactus_%d.obj"
					% (1 + placed % 5), Vector3.ONE * _rng.randf_range(2.6, 4.2),
					true, p, _rng.randf() * TAU)
		else:
			_batch_model("scatter_rock", "res://assets/models/nature/Rock_%d.obj"
					% (1 + placed % 7), Vector3.ONE * _rng.randf_range(1.2, 3.0),
					true, p, _rng.randf() * TAU)
		placed += 1
	for i in 12:
		var a := TAU * float(i) / 12.0 + 0.26
		var r := 268.0 + fmod(float(i) * 43.0, 36.0)
		_batch_model("far_rock", "res://assets/models/nature/Rock_%d.obj" % (1 + i % 7),
				Vector3.ONE * _rng.randf_range(26.0, 44.0), true,
				Vector2(sin(a) * r, -cos(a) * r), a)


# ------------------- abductable population (3.3 yields → 3.5 regen slots) ----

func _populate_abductables() -> void:
	var slots: Array[Dictionary] = []
	var mil_idx := {}
	var civ_idx := {}
	var kind_idx := {}
	var tally := {}
	var pts: Array[Vector2] = []
	for ring in [[34.0, 6], [74.0, 8], [114.0, 9], [154.0, 9], [190.0, 8]]:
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
	print("[groomlake] abundance economy: %d slots at %d points" % [slots.size(), pts.size()])
	print("[groomlake] §5 distribution: %s" % str(tally))


## STATIC district geography. Canyon first (it lives inside the mesa), then
## the fenced compound, the lake bed, and south/north splits the rest.
static func district_at(p: Vector2) -> String:
	if p.x < -55.0 and absf(p.x - _canyon_x(p.y)) < 34.0:
		return "canyon"
	if absf(p.x) < PAD.x and absf(p.y) < PAD.y:
		return "base"
	if _playa_e(p.x, p.y) < 1.0:
		return "playa"
	return "boneyard" if p.y > 60.0 else "ridge"


static func _tally(tally: Dictionary, district: String, item: String) -> void:
	if not tally.has(district):
		tally[district] = {}
	tally[district][item] = tally[district].get(item, 0) + 1


func _place_entries() -> void:
	# vehicles arrive down the cardinal roads and out of the canyon mouths
	_road_gates.append(Vector2(0.0, 228.0))
	_road_gates.append(Vector2(0.0, -228.0))
	_road_gates.append(Vector2(228.0, 0.0))
	_road_gates.append(Vector2(_canyon_x(-225.0), -225.0))
	_road_gates.append(Vector2(_canyon_x(225.0), 225.0))
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		_pastures.append(Vector2(cos(a), sin(a)) * 208.0)
	_doors.append(Vector2(0.0, 40.0))     # fallback


func free_spawn(want: Vector2) -> Vector3:
	var p := _free_point(want, 12.0)
	if p == Vector2.INF:
		p = want
	return Vector3(p.x, ground_height(p.x, p.y) + Tuning.hover_height, p.y)


## Clear-point search: off geometry and off the canyon WALLS (the sloped band —
## the bed itself is fair loot ground, that's the canyon's whole bargain).
func _free_point(want: Vector2, margin := 7.0) -> Vector2:
	for i in 16:
		var p := want if i == 0 else want + Vector2(3.0 + 2.5 * i, 0).rotated(float(i) * 2.4)
		if p.length() >= Tuning.arena_radius - 10.0:
			continue
		if p.x < -55.0:
			var cd := _canyon_dist(p.x, p.y)
			if cd > CANYON_BED_HALF - 2.0 and cd < CANYON_WALL + 2.0:
				continue                           # on the wall slope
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


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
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
	print("[groomlake] decor batched: %d instances in %d draws" % [instances, groups])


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
