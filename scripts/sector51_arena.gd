extends Node3D
## Sector 51 — the first full-scale arena (spec: ARENA_SECTOR_51.md).
## Five districts around a central crater: Mesa Maze (N, slot canyons), Test
## Range (E, long sightlines), Dry Wash (S, swooping chase lanes), Facility
## (W, rectilinear + the arena's ONE interior), Crash Site (centre, lowest
## point, cover-dense bowl). Everything is built here from data tables + a
## SEEDED rng at load — nothing hand-placed in the scene file, same discipline
## as pickup_field (CLAUDE.md guardrail).
##
## Two load-bearing rules from the spec:
## - Terrain is a SURFACE (saucers glide over any contour); objects are WALLS
##   (every cover piece must beat hover_height 9 or it isn't cover).
## - Saucers hover via a straight-down ray, so anything they fly UNDER (engine
##   ring, rock arch, hangar roofs, tower cab, target crossbars) is VISUAL
##   ONLY — collision lives on the side supports. A collider overhead would
##   read as "ground" and yank the saucer onto the roof.
##
## Builds in _enter_tree so the terrain body exists before sibling spawners
## (humans/crates) ray-snap to it in their _ready.

const SEED := 51                  # fixed: the arena is deterministic, rebuilt identically every load

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const DecorMerge := preload("res://scripts/decor_merge.gd")

# abductable population (3.3 yields, 3.5 diegetic regen) — slot table built
# by _populate_abductables, run by a DistrictRegen child
const MILITARY_SCENE := preload("res://scenes/ground/military_vehicle.tscn")
const CIVILIAN_SCENE := preload("res://scenes/ground/civilian_vehicle.tscn")
const LIVESTOCK_SCENE := preload("res://scenes/ground/livestock.tscn")
const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const REGEN_SCRIPT := preload("res://scripts/district_regen.gd")

# 4.5 DISTRIBUTION TABLE (WEAPONS_SPEC §5) — per-district item CYCLES, a BIAS
# on top of the abundance layout (2026-07-24 ruling): every district keeps its
# full slot count and everywhere still has weapons + health; only the KIND of
# loot shifts with the terrain. Long sightlines get the sniper (its identity
# weapon); the maze gets close/area gear and NO sniper (near-useless there —
# correct and intentional, §5); the wash's chase lanes get pursuit weapons +
# boost/mine; the facility mixes everything; the crater carries the best of
# both slots — max risk, best loot.
## 2026-07-31: scatter (close cover) + mothership (open ground) join the
## military pools; gravity well / plasma trail / EMP join the civilian ones.
const DISTRICT_MIL := {
	"crater": ["missile", "sniper", "drone_swarm", "radial", "mothership"],
	"test_range": ["sniper", "missile", "machine_gun", "mothership"],
	"mesa_maze": ["radial", "drone_swarm", "machine_gun", "scatter"],
	"dry_wash": ["machine_gun", "missile", "radial", "drone_swarm", "scatter"],
	"facility": ["machine_gun", "missile", "radial", "drone_swarm", "sniper", "scatter"],
}
## (Chaff was CUT from the game 2026-07-27 — user call. Its slots in these
## cycles went to the neighbouring items, so every district keeps the same
## count and the abundance ruling is untouched.)
const DISTRICT_CIV := {
	"crater": ["shield", "cloak", "decoy", "boost", "emp"],
	"test_range": ["shield", "decoy", "boost", "gravity_well"],
	"mesa_maze": ["cloak", "mine", "decoy", "shield", "plasma_trail"],
	"dry_wash": ["boost", "mine", "decoy", "plasma_trail"],
	"facility": ["shield", "boost", "mine", "cloak", "decoy", "gravity_well", "emp"],
}

# ---- Terrain field (north = -Z; all in world units) ----
const CELL := 4.0                 # heightfield cell — low-detail on purpose (PERFORMANCE.md)
const HALF := 340.0               # mesh half-extent; play area is Tuning.arena_radius (220)
const RIM := 235.0                # past here the desert falls away into the outer waste
const CRATER_R := 58.0            # crash-site bowl radius
const CRATER_DEPTH := 13.0        # bowl floor below local grade — arena's lowest point
const PAD_LEVEL := 4.0            # facility apron is dead flat at this height

var _rng := RandomNumberGenerator.new()

# Every obstacle/decor visual accumulates here and is flushed into ONE
# MeshInstance3D per material at the end of the build (audit item 4, 2026-08-01
# — this arena had no batcher; ~150 draws collapse to one per material).
var _merge := DecorMerge.new()

# shared materials (few, flat-colored, unshadowed world — low-spec target).
# NIGHT PALETTE (6.1, ART_DIRECTION_SPEC §4.1): the whole world lives in dark
# saturated blue-violet — never black; warmth is reserved for things that
# matter. These are the LIT band colors; the toon shader derives the shadow
# band. Mesas darker + cooler than the ground so they read as MASS (cover).
var _mat_mesa := _mat(Color("3a3448"))                      # spec moonlit mesa
var _mat_rock := _mat(Color("453c50"))                      # wash rock — a touch warmer
var _mat_hull := _mat(Color("22333d"), 0.55, 0.6)           # alien wreck — dark teal sheen
var _mat_concrete := _mat(Color("4e4a5e"))
var _mat_rust := _mat(Color("5a4148"))                      # muted warm hint, no glow
var _mat_metal := _mat(Color("444c58"))
var _mat_asphalt := _mat(Color("24222e"))
var _mat_frame := _mat(Color("6a667e"))                     # light lattice structures
var _mat_mountain := _mat(Color("322c42"))                  # horizon ring — dark shapes


func _enter_tree() -> void:
	var t0 := Time.get_ticks_msec()
	# every arena declares its palette before anything paints itself (2026-07-28,
	# the blue-world scheme) — this one is the §4 night look, unchanged
	ArtPipeline.declare_palette(ArtPipeline.PALETTE_NIGHT)
	_rng.seed = SEED
	_build_terrain()
	_build_crater()
	_build_mesa_maze()
	_build_test_range()
	_build_facility()
	_build_dry_wash()
	_build_outskirts()
	_merge.flush(self, "sector51")
	_populate_abductables()
	_place_respawn_points()
	# THE HARVEST (H2): the roving mothership bank — one per arena, the shared
	# deposit point. Added before toonify, but it builds its own FX in _ready
	# (after), so its additive column stays unbanded.
	add_child(preload("res://scenes/arena/mothership_bank.tscn").instantiate())
	# H7: the scientist's three contests. Candidate sites are OPEN GROUND, one
	# per district flavour, checked against _inside_building by construction —
	# the director picks per spawn (unseeded: the contest must vary per match).
	var director: Node3D = preload("res://scripts/scientist_director.gd").new()
	director.name = "ScientistDirector"
	var sci_sites: Array[Dictionary] = [
		{"at": Vector2(-92.0, 30.0), "label": "FACILITY APRON"},
		{"at": Vector2(130.0, 20.0), "label": "TEST RANGE"},
		{"at": Vector2(0.0, 120.0), "label": "DRY WASH"},
		{"at": Vector2(46.0, 46.0), "label": "CRATER RIM"},
		{"at": Vector2(0.0, -100.0), "label": "NORTH LANE"},
	]
	director.sites = sci_sites
	add_child(director)
	# 6.1 toon pipeline: every arena material to banded moonlight, NO outlines
	# (§3.2 — scenery never outlines; abductables/saucers toonify themselves)
	ArtPipeline.toonify(self, false)
	# environment needs the HOST scene's light — siblings may not exist yet
	_build_night.call_deferred()
	print("[sector51] arena built in %d ms" % (Time.get_ticks_msec() - t0))


## Sector 51 is night under moonlight (6.1, spec §4.2): procedural sky
## (gradient + haze band + stars + the oversized moon) and ONE directional
## light — the scene's existing sun is retargeted into the moon so the sky
## disc and the banding provably agree. No realtime shadows (PERFORMANCE.md).
##
## ⚑ IT SCANS ITSELF AS WELL AS THE HOST, and it OVERWRITES rather than skipping
## (fixed 2026-07-29; brings this in line with kansas_arena/crucible_arena, which
## already did it this way). sector51.tscn still ships the pre-6.1 daytime
## `WorldEnvironment` (blue sky, tan horizon, fog) and a `Sun` as its OWN
## children, and this only ever looked at get_parent() — so it found neither,
## declared the scene environment-less, and added a SECOND WorldEnvironment plus
## a second DirectionalLight next to them.
##
## Two WorldEnvironments in one viewport is undefined: the winner is whichever
## one the engine last applied, which is load-order dependent and therefore not
## the same every run. That is what "sometimes it loads into a black/wrong
## screen and I have to try again" was — the arena was rolling a die between the
## night sky it was built for and a leftover daytime one, and being lit by two
## suns either way. There is exactly one of each now.
func _build_night() -> void:
	var host := get_parent()
	if host == null:
		return
	var sky := Sky.new()
	sky.sky_material = ArtPipeline.sky_material()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.09, 0.16)  # faint violet for the accents
	var we: WorldEnvironment = null
	var moon: DirectionalLight3D = null
	# OWN children first: the ones that ship in sector51.tscn are the ones that
	# would otherwise be duplicated. The host is scanned second so a test scene
	# supplying its own light still wins nothing but gets used.
	for n in get_children() + host.get_children():
		if n is WorldEnvironment and we == null:
			we = n
		elif n is DirectionalLight3D and moon == null:
			moon = n
	if we == null:
		we = WorldEnvironment.new()
		we.name = "NightEnvironment"
		add_child(we)
	we.environment = env    # never inherit whatever was already on it
	if moon == null:
		moon = DirectionalLight3D.new()
		moon.name = "Moon"
		add_child(moon)
	moon.light_color = ArtPipeline.MOON_LIGHT_COLOR
	moon.light_energy = 1.0
	moon.shadow_enabled = false
	moon.global_transform = Transform3D(
			Basis.looking_at(-ArtPipeline.MOON_DIR), Vector3(0.0, 80.0, 0.0))


# ---------------------------------------------------------------- terrain ----

## The single source of truth for ground elevation — the mesh, the collision,
## and every object placement all read this. Districts live in the masks.
func ground_height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	# the whole arena tilts: mesas high in the north, wash low in the south
	var h := lerpf(-5.0, 13.0, clampf((220.0 - z) / 440.0, 0.0, 1.0))
	# crash-site bowl — smooth cosine ramp down, always a descent to the centre
	if r < CRATER_R:
		h -= CRATER_DEPTH * (0.5 + 0.5 * cos(PI * r / CRATER_R))
	# raised rim lip = the exposed high ground ringing the bowl
	h += 2.5 * exp(-pow((r - CRATER_R - 8.0) / 10.0, 2.0))
	var pad := _rect_mask(x, z, -175.0, -72.0, -80.0, 80.0, 12.0)
	var east := _rect_mask(x, z, 75.0, 205.0, -95.0, 95.0, 20.0)
	var south := smoothstep(40.0, 90.0, z) * (1.0 - smoothstep(185.0, 215.0, r))
	# gentle dunes everywhere the flat districts don't suppress them
	var dunes := 1.2 * sin(x * 0.045 + 1.7) * sin(z * 0.05 + 0.4) \
			+ 0.8 * sin(x * 0.021 - 0.9) * sin(z * 0.024 + 2.1)
	# dry-wash swells — the terrain-following showcase: swoop down, rise over banks
	var wash := 3.2 * sin(z * 0.16 + 1.2 * sin(x * 0.05))
	h += (dunes + wash * south) * (1.0 - pad) * (1.0 - east)
	h = lerpf(h, PAD_LEVEL, pad)   # facility apron: dead flat, man-made contrast
	if r > RIM:
		h -= (r - RIM) * 0.6       # world falls away past the boundary circle
	return h


## Soft-edged rectangle mask, 0 outside → 1 inside.
func _rect_mask(x: float, z: float, x0: float, x1: float,
		z0: float, z1: float, m: float) -> float:
	var mx := smoothstep(x0 - m, x0 + m, x) * (1.0 - smoothstep(x1 - m, x1 + m, x))
	var mz := smoothstep(z0 - m, z0 + m, z) * (1.0 - smoothstep(z1 - m, z1 + m, z))
	return mx * mz


## District tinting rides the terrain verts — at speed you read WHERE you are
## from the ground color alone (spec: readability).
func _terrain_color(x: float, z: float, h: float) -> Color:
	# NIGHT PALETTE (6.1, §4.1): moonlit sand base; district reads survive in
	# violet — the toon terrain shader derives the shadow band from these.
	var c := Color("4a4258")           # spec moonlit sand
	var r := Vector2(x, z).length()
	if r < 75.0:                       # scorch darkens toward the crash site
		c = c.lerp(Color("221e30"), (1.0 - r / 75.0) * 0.8)
	# high ground gets the sparing warm dune-top hint (spec #5A4E5C)
	c = c.lerp(Color("5a4e5c"), clampf((h - 6.0) / 10.0, 0.0, 0.6))
	if z > 50.0:                       # washes lift paler — the chase floor reads
		c = c.lerp(Color("5c5468"), smoothstep(50.0, 90.0, z) * 0.7)
	c = c.lerp(Color("45425a"),        # facility apron — man-made grey-violet
			_rect_mask(x, z, -175.0, -72.0, -80.0, 80.0, 12.0) * 0.65)
	# faint mottling so the open flats aren't dead flat color
	c = c.darkened(0.06 * (sin(x * 0.31) * sin(z * 0.29) * 0.5 + 0.5))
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
			var h := heights[j * n + i]
			verts[j * n + i] = Vector3(x, h, z)
			# normals from the height grid (finite differences — no extra samples)
			var hl := heights[j * n + maxi(i - 1, 0)]
			var hr := heights[j * n + mini(i + 1, n - 1)]
			var ht := heights[maxi(j - 1, 0) * n + i]
			var hb := heights[mini(j + 1, n - 1) * n + i]
			norms[j * n + i] = Vector3(hl - hr, 2.0 * CELL, ht - hb).normalized()
			cols[j * n + i] = _terrain_color(x, z, h)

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
	# hover/snap probes must land whichever way a triangle happens to wind
	(shape as ConcavePolygonShape3D).backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	# banded vertex-color terrain shader (6.1) — two-sided for the grid winding
	mi.material_override = ArtPipeline.terrain_material()
	body.add_child(mi)
	add_child(body)


# ------------------------------------------------- centre: the Crash Site ----

func _build_crater() -> void:
	# half-buried craft hull — a dome mound at the heart of the site
	var dome_pos := Vector3(24.0, 0.0, -16.0)
	dome_pos.y = ground_height(dome_pos.x, dome_pos.z) - 5.0
	var dome := SphereMesh.new()
	dome.radius = 20.0
	dome.height = 40.0
	dome.radial_segments = 24
	dome.rings = 12
	var dome_shape := SphereShape3D.new()
	dome_shape.radius = 20.0
	_obstacle(dome, dome_shape, Transform3D(Basis(), dome_pos), _mat_hull)

	# broken engine ring — a portal aimed at the centre crate; fly THROUGH it
	var ring_pos := Vector3(-14.0, 0.0, 10.0)
	ring_pos.y = ground_height(ring_pos.x, ring_pos.z) + 5.0
	var axis := Vector3(14.0, 0.0, -10.0).normalized()   # hole points at the centre
	var basis := Basis(Vector3.UP, atan2(axis.x, axis.z)) * Basis(Vector3.RIGHT, PI / 2.0)
	var torus := TorusMesh.new()
	torus.inner_radius = 7.5
	torus.outer_radius = 12.5
	_decor(torus, Transform3D(basis, ring_pos), _mat_hull)
	# collision on the standing sides only — hole and top arc stay open air
	var d := axis.cross(Vector3.UP)
	for side in [-1.0, 1.0]:
		var p: Vector3 = ring_pos + d * 9.5 * side
		p.y = ground_height(p.x, p.z) + 4.25
		var box := BoxShape3D.new()
		box.size = Vector3(5.0, 8.5, 5.0)
		_collider(box, Transform3D(Basis(), p))

	# hull fragments standing on end — scattered hard cover, never a wall
	var placed := 0
	var tries := 0
	while placed < 6 and tries < 40:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(16.0, 42.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if p.distance_to(Vector3(24.0, 0.0, -16.0)) < 27.0 \
				or p.distance_to(Vector3(-14.0, 0.0, 10.0)) < 16.0:
			continue
		var size := Vector3(_rng.randf_range(7.0, 11.0), _rng.randf_range(13.0, 17.0), 1.4)
		var b := Basis(Vector3.UP, _rng.randf() * TAU) \
				* Basis(Vector3.RIGHT, _rng.randf_range(-0.3, 0.3))
		p.y = ground_height(p.x, p.z) + size.y * 0.5 - 2.0
		var shape := BoxShape3D.new()
		shape.size = size
		var mesh := BoxMesh.new()
		mesh.size = size
		_obstacle(mesh, shape, Transform3D(b, p), _mat_hull)
		placed += 1

	# debris columns — thin talls, weave-through spacing
	placed = 0
	tries = 0
	while placed < 8 and tries < 60:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(12.0, 48.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if r < 8.0 or p.distance_to(Vector3(24.0, 0.0, -16.0)) < 24.0 \
				or p.distance_to(Vector3(-14.0, 0.0, 10.0)) < 14.0:
			continue
		_cyl_obstacle(p, _rng.randf_range(1.0, 1.7), _rng.randf_range(13.0, 16.0),
				_mat_hull if placed % 2 == 0 else _mat_rock, 1.5, 10)
		placed += 1


# --------------------------------------------------- north: the Mesa Maze ----

func _build_mesa_maze() -> void:
	# concentric ARCS of fat mesas around the north sector → slot canyons at
	# hover altitude that curve with the arena. Spacing is load-bearing: arcs
	# 33-35 apart / ~35u along each arc vs radius ≤12.5 keeps every gap ~10u
	# (threading, never a dead end); staggered arcs make the diagonals weave.
	# The |x|<6 lane stays open through all four arcs — the straight killbox
	# slot from the crater to the north rim. Outermost edge ≤ ~200 so the
	# outer loop lane along the boundary survives.
	var arcs := [85.0, 120.0, 155.0, 188.0]
	var half_span := deg_to_rad(55.0)   # sector around due north (-Z)
	var count := 0
	for arc_i in arcs.size():
		var ar: float = arcs[arc_i]
		var dth := 35.0 / ar
		var th := -half_span + (dth * 0.5 if arc_i % 2 == 1 else 0.0)
		while th <= half_span:
			var jx := sin(th) * ar + _rng.randf_range(-2.0, 2.0)
			var jz := -cos(th) * ar + _rng.randf_range(-4.0, 4.0)
			var radius := _rng.randf_range(9.5, 12.5)
			var hgt := _rng.randf_range(26.0, 40.0)
			var keep := _rng.randf() > 0.1   # dropouts open plazas + loops
			if keep and absf(jx) - radius >= 6.0:
				if count % 4 == 2:
					var size := Vector3(radius * 1.5, hgt, radius * 1.4)
					_box_obstacle(Vector3(jx, 0.0, jz), size,
							_rng.randf_range(-0.4, 0.4) + th, _mat_mesa, 2.0)
				else:
					_cyl_obstacle(Vector3(jx, 0.0, jz), radius, hgt, _mat_mesa, 2.0)
				count += 1
			th += dth
	print("[sector51] mesa maze: %d mesas" % count)


# --------------------------------------------------- east: the Test Range ----

func _build_test_range() -> void:
	# bunkers — isolated cover, wide apart: moving between them is the commitment
	var bunkers: Array[Vector3] = [Vector3(96, 0, -45), Vector3(138, 0, -18),
			Vector3(108, 0, 42), Vector3(172, 0, 58)]
	var yaws := [0.3, -0.2, 0.55, 0.1]
	for i in bunkers.size():
		_box_obstacle(bunkers[i], Vector3(14, 12, 10), yaws[i], _mat_concrete, 1.0)

	# rusted hangar row — the district's one weave-through pocket (gaps of 12)
	for i in 3:
		var pos := Vector3(115.0 + i * 28.0, 0.0, -65.0)
		_box_obstacle(pos, Vector3(16, 13, 26), 0.0, _mat_rust, 1.0)
		var roof := CylinderMesh.new()
		roof.top_radius = 8.0
		roof.bottom_radius = 8.0
		roof.height = 26.0
		roof.radial_segments = 12
		var roof_pos := Vector3(pos.x, ground_height(pos.x, pos.z) + 12.0, pos.z)
		_decor(roof, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), roof_pos), _mat_rust)

	# target frames — fly-through gates on the open ground
	for x in [100.0, 130.0, 160.0]:
		for side in [-6.0, 6.0]:
			_box_obstacle(Vector3(x + side, 0.0, 70.0), Vector3(1.2, 13, 1.2),
					0.0, _mat_frame, 0.5)
		var bar := BoxMesh.new()
		bar.size = Vector3(13.5, 1.1, 1.2)
		var bar_pos := Vector3(x, ground_height(x, 70.0) + 12.3, 70.0)
		_decor(bar, Transform3D(Basis(), bar_pos), _mat_frame)

	# control tower — the arena-wide landmark (trunk collides; cab is overhead
	# decor so the probe under it still sees ground)
	_cyl_obstacle(Vector3(185, 0, 0), 3.2, 50.0, _mat_concrete, 1.0, 12)
	var cab := BoxMesh.new()
	cab.size = Vector3(11, 5, 11)
	var cab_pos := Vector3(185.0, ground_height(185.0, 0.0) + 51.0, 0.0)
	_decor(cab, Transform3D(Basis(), cab_pos), _mat_frame)


# ----------------------------------------------------- west: the Facility ----

func _build_facility() -> void:
	# runway — the long open lane down the flat apron (visual strip, no collision)
	var strip := BoxMesh.new()
	strip.size = Vector3(16, 0.3, 130)
	_decor(strip, Transform3D(Basis(), Vector3(-92.0, PAD_LEVEL + 0.18, 0.0)), _mat_asphalt)

	# the OPEN hangar — the arena's only interior: two solid walls, roof is
	# visual-only (hover probe must see the floor), open at both ends. An
	# ambush pocket and a shortcut; dangerous because the exits are few.
	for side in [-1.0, 1.0]:
		_box_obstacle(Vector3(-130.0 + 10.75 * side, 0.0, -45.0),
				Vector3(1.5, 14, 26), 0.0, _mat_metal, 0.5)
	var roof := BoxMesh.new()
	roof.size = Vector3(24, 1.2, 26)
	var roof_pos := Vector3(-130.0, ground_height(-130.0, -45.0) + 14.1, -45.0)
	_decor(roof, Transform3D(Basis(), roof_pos), _mat_metal)

	# two solid hangars complete the row (weave gaps of 12-14 between them)
	for z in [-8.0, 24.0]:
		_box_obstacle(Vector3(-130.0, 0.0, z), Vector3(20, 13, 20), 0.0, _mat_metal, 1.0)
		var r := CylinderMesh.new()
		r.top_radius = 10.0
		r.bottom_radius = 10.0
		r.height = 20.0
		r.radial_segments = 12
		var rp := Vector3(-130.0, ground_height(-130.0, z) + 12.0, z)
		_decor(r, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), rp), _mat_metal)

	# radar dishes — tall thin masts, dish is overhead decor
	for p in [Vector2(-155, 55), Vector2(-158, -58)]:
		_cyl_obstacle(Vector3(p.x, 0.0, p.y), 1.4, 12.0, _mat_metal, 0.5, 10)
		var dish := CylinderMesh.new()
		dish.top_radius = 5.5
		dish.bottom_radius = 5.5
		dish.height = 0.7
		dish.radial_segments = 16
		var dp := Vector3(p.x, ground_height(p.x, p.y) + 12.6, p.y)
		_decor(dish, Transform3D(Basis(Vector3.RIGHT, -0.9), dp), _mat_frame)

	# comms mast cluster — thin-obstruction weaving, a texture nothing else has
	for off in [Vector2(0, 0), Vector2(9, 7), Vector2(-3, 13), Vector2(6, -9)]:
		_cyl_obstacle(Vector3(-105.0 + off.x, 0.0, 52.0 + off.y), 0.8, 24.0,
				_mat_frame, 0.5, 8)

	# barracks blocks
	_box_obstacle(Vector3(-152, 0, -2), Vector3(10, 11, 16), 0.0, _mat_metal, 1.0)
	_box_obstacle(Vector3(-155, 0, 32), Vector3(12, 11, 10), 0.0, _mat_metal, 1.0)


# --------------------------------------------------- south: the Dry Wash ----

func _build_dry_wash() -> void:
	# two sinuous rock chains split the wash into parallel lanes that pinch and
	# bulge (27-77u apart); every 4th slot is skipped = reconnection gaps.
	var count := 0
	var i := 0
	var z := 82.0
	while z <= 198.0:
		if i % 4 != 3:
			for chain in [[-26.0, 0.8], [26.0, 2.2]]:
				var cx: float = chain[0] + 18.0 * sin(z * 0.045 + chain[1])
				_rock(Vector3(cx + _rng.randf_range(-3.0, 3.0), 0.0,
						z + _rng.randf_range(-3.0, 3.0)))
				count += 1
		i += 1
		z += 14.0
	# outer banks — sparser walls so the wash edges still read as canyon
	z = 78.0
	i = 0
	while z <= 192.0:
		if i % 5 != 4:
			for sx in [-95.0, 95.0]:
				var cx: float = sx + 14.0 * sin(z * 0.05 + (1.0 if sx > 0.0 else 4.0))
				if Vector2(cx, z).length() < 205.0:
					_rock(Vector3(cx, 0.0, z))
					count += 1
		i += 1
		z += 18.0

	# the natural arch — landmark + risk-reward shortcut on the middle lane.
	# Torus is decor; the pillars carry the collision. Flanked by rock so the
	# shoulders read attached, not floating.
	var ax := (-26.0 + 18.0 * sin(138.0 * 0.045 + 0.8)
			+ 26.0 + 18.0 * sin(138.0 * 0.045 + 2.2)) * 0.5
	var arch_pos := Vector3(ax, 0.0, 138.0)
	arch_pos.y = ground_height(arch_pos.x, arch_pos.z) + 4.5
	var torus := TorusMesh.new()
	torus.inner_radius = 7.5
	torus.outer_radius = 12.5
	_decor(torus, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), arch_pos), _mat_rock)
	for side in [-1.0, 1.0]:
		var p := Vector3(ax + 9.5 * side, 0.0, 138.0)
		p.y = ground_height(p.x, p.z) + 4.5
		var box := BoxShape3D.new()
		box.size = Vector3(4.0, 10.0, 4.0)
		_collider(box, Transform3D(Basis(), p))
		_rock(Vector3(ax + 15.0 * side, 0.0, 138.0))
	print("[sector51] dry wash: %d rocks" % count)


## One wash rock: mostly squat cylinders, sometimes a half-buried boulder.
func _rock(pos: Vector3) -> void:
	if _rng.randf() < 0.3:
		var r := _rng.randf_range(7.5, 9.0)
		var mesh := SphereMesh.new()
		mesh.radius = r
		mesh.height = r * 2.0
		mesh.radial_segments = 16
		mesh.rings = 8
		var shape := SphereShape3D.new()
		shape.radius = r
		var p := pos
		p.y = ground_height(pos.x, pos.z) + r * 0.4
		_obstacle(mesh, shape, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p),
				_mat_rock)
	else:
		_cyl_obstacle(pos, _rng.randf_range(4.5, 7.0), _rng.randf_range(14.0, 18.0),
				_mat_rock, 2.5, 10)


# ------------------------------------------ connectors + horizon dressing ----

func _build_outskirts() -> void:
	# lone boulders in the four diagonal connector gaps — cover is never more
	# than a few seconds away, even on the outer loop
	var placed := 0
	var tries := 0
	while placed < 8 and tries < 60:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(140.0, 205.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if p.z < -60.0:                                   # mesa country
			continue
		if p.x > 75.0 and absf(p.z) < 95.0:               # test range
			continue
		if p.x < -72.0 and absf(p.z) < 80.0:              # facility
			continue
		if p.z > 70.0 and absf(p.x) < 115.0:              # dry wash has its own rocks
			continue
		var radius := _rng.randf_range(8.0, 11.0)
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = 16
		mesh.rings = 8
		var shape := SphereShape3D.new()
		shape.radius = radius
		p.y = ground_height(p.x, p.z) + radius * 0.45
		_obstacle(mesh, shape, Transform3D(Basis(), p), _mat_rock)
		placed += 1

	# distant mountain ring — pure horizon dressing far outside the boundary
	for i in 14:
		var a := (i + _rng.randf() * 0.7) * TAU / 14.0
		var r := _rng.randf_range(295.0, 330.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = _rng.randf_range(45.0, 75.0)
		mesh.height = _rng.randf_range(80.0, 140.0)
		mesh.radial_segments = 8
		p.y = ground_height(p.x, p.z) + mesh.height * 0.5 - 10.0
		_decor(mesh, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p), _mat_mountain)


# ------------------- abductable population (3.3 yields → 3.5 regen slots) ----

## ABUNDANCE ECONOMY (2026-07-24 user playtest ruling — supersedes ECONOMY_V2
## §8/§9's scarcity geography, amended in the spec): pickups are spread over
## the WHOLE arena and kept plentiful — use one and another should already be
## in sight. Rings of paired slots (a human at every point + a cycled
## jeep/van/cow beside it) cover every district and connector; the killbox
## lane stocks mesa country (arc territory itself is rejected — walls and
## unreachable tops); building footprints are rejected so nothing spawns
## inside a hangar. Regen slots (district_regen.gd) are unchanged: eaten →
## short interval → the replacement walks/drives in from ~30u out, never pops.
func _populate_abductables() -> void:
	var slots: Array[Dictionary] = []
	# per-district cycle cursors + a tally for the build log (4.5, §5)
	var mil_idx := {}
	var civ_idx := {}
	var tally := {}
	var pts: Array[Vector2] = []
	for ring in [[45.0, 8], [90.0, 12], [135.0, 16], [180.0, 18]]:
		var r: float = ring[0]
		var n: int = ring[1]
		for i in n:
			var a := TAU * float(i) / float(n) + _rng.randf_range(-0.08, 0.08)
			var p := Vector2(sin(a) * r, -cos(a) * r)
			if p.y < -60.0 and absf(p.x) > 6.0:
				continue  # mesa arc country
			if _inside_building(p):
				continue
			pts.append(p)
	for z in [-80.0, -110.0, -140.0, -170.0]:
		pts.append(Vector2(_rng.randf_range(-3.0, 3.0), z))  # the killbox lane

	var k := 0
	for p in pts:
		# a human at every point — health is the everywhere-resource...
		slots.append(_slot(HUMAN_SCENE, p, _entry_for(p),
				Tuning.regen_human_s, Tuning.human_walk_speed))
		# ...plus a cycled partner a few strides away: jeep / van / cow
		var off := Vector2(_rng.randf_range(4.0, 8.0), 0).rotated(_rng.randf() * TAU)
		var d := district_at(p)
		match k % 3:
			0:
				var mil: Array = DISTRICT_MIL[d]
				var mi: int = mil_idx.get(d, 0)
				mil_idx[d] = mi + 1
				var mitem: String = mil[mi % mil.size()]
				slots.append(_slot(MILITARY_SCENE, p + off, _entry_for(p),
						Tuning.regen_military_s, Tuning.vehicle_drive_speed, mitem))
				_tally(tally, d, mitem)
			1:
				var civ: Array = DISTRICT_CIV[d]
				var ci: int = civ_idx.get(d, 0)
				civ_idx[d] = ci + 1
				var citem: String = civ[ci % civ.size()]
				slots.append(_slot(CIVILIAN_SCENE, p + off, _entry_for(p),
						Tuning.regen_civilian_s, Tuning.vehicle_drive_speed, citem))
				_tally(tally, d, citem)
			2:
				slots.append(_slot(LIVESTOCK_SCENE, p + off, _entry_for(p),
						Tuning.regen_livestock_s, Tuning.livestock_walk_speed))
		k += 1

	var regen: Node = REGEN_SCRIPT.new()
	regen.name = "DistrictRegen"
	regen.slots = slots
	add_child(regen)
	print("[sector51] abundance economy: %d slots at %d points" % [slots.size(), pts.size()])
	print("[sector51] §5 distribution: %s" % str(tally))


## Which district a ground point belongs to (4.5 — the §5 table's key).
## STATIC so the population probe can audit the same geography. The crater is
## the inner bowl; outside it the compass quadrant decides: -Z north maze,
## +X east range, +Z south wash, -X west facility.
static func district_at(p: Vector2) -> String:
	if p.length() < 65.0:
		return "crater"
	if absf(p.x) >= absf(p.y):
		return "test_range" if p.x > 0.0 else "facility"
	return "mesa_maze" if p.y < 0.0 else "dry_wash"


static func _tally(tally: Dictionary, district: String, item: String) -> void:
	if not tally.has(district):
		tally[district] = {}
	tally[district][item] = tally[district].get(item, 0) + 1


## Entry route for a regen walk-in: ~30u further out along the radial (or down
## the killbox lane in mesa country) — diegetic everywhere without per-district
## door authoring.
func _entry_for(p: Vector2) -> Vector2:
	if p.y < -60.0:
		return Vector2(0.0, p.y + 30.0)
	var out := p.normalized() if p.length() > 1.0 else Vector2(0, 1)
	var src := p + out * 30.0
	if src.length() > 210.0:
		src = src.normalized() * 210.0
	return src


## Known building footprints (generous margins) — a pickup inside a hangar
## wall is invisible loot, reject the point. Seeded rocks/debris are NOT
## checked (props have no collision; a rare visual clip is accepted).
func _inside_building(p: Vector2) -> bool:
	if p.x > -145.0 and p.x < -115.0 and p.y > -75.0 and p.y < 40.0:
		return true  # facility hangar row + the open hangar
	if p.x > -164.0 and p.x < -142.0 and p.y > -14.0 and p.y < 42.0:
		return true  # barracks pair
	for b in [Vector2(96, -45), Vector2(138, -18), Vector2(108, 42), Vector2(172, 58)]:
		if absf(p.x - b.x) < 11.0 and absf(p.y - b.y) < 9.0:
			return true  # test-range bunkers
	if p.distance_to(Vector2(185, 0)) < 8.0:
		return true  # control tower trunk
	if p.distance_to(Vector2(24, -16)) < 24.0:
		return true  # half-buried wreck dome
	if p.distance_to(Vector2(-14, 10)) < 16.0:
		return true  # engine ring stands
	return false


## Respawn points (3.4 deathmatch): one per district edge, open ground, at
## hover height. A respawning saucer takes the one farthest from living
## enemies (GameState.respawn_point_for) — dying moves you across the map,
## which is itself the death cost in a scarcity economy.
func _place_respawn_points() -> void:
	for at in [Vector2(0, 95), Vector2(120, -5), Vector2(-95, 5),
			Vector2(20, 150), Vector2(0, -130), Vector2(75, -85)]:
		var p := Node3D.new()
		p.position = Vector3(at.x, ground_height(at.x, at.y) + Tuning.hover_height, at.y)
		p.add_to_group("respawn_point", true)
		add_child(p)


## One regen slot (3.5): spot jittered by the seeded rng (same discipline as
## the 3.3 props), both ends snapped to the terrain.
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

func _mat(color: Color, rough := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


## Hard obstruction: solid body, visual routed through the merge. Tagged
## "arena_obstacle" so scatter spawners can reject points that land on TOP of
## cover (unreachable at hover).
func _obstacle(mesh: Mesh, shape: Shape3D, xform: Transform3D, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.transform = xform
	body.add_to_group("arena_obstacle", true)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	_merge.add(mesh, xform, mat)


## Invisible collision only (ring/arch side supports under visual-only spans).
## The meta is how probes tell "deliberately invisible" from "lost its mesh"
## now that merged obstacles carry no MeshInstance of their own.
func _collider(shape: Shape3D, xform: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.transform = xform
	body.add_to_group("arena_obstacle", true)
	body.set_meta("invisible_collider", true)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


## Visual only — everything a saucer can fly under, plus horizon dressing.
func _decor(mesh: Mesh, xform: Transform3D, mat: Material) -> void:
	_merge.add(mesh, xform, mat)


func _cyl_obstacle(pos: Vector3, radius: float, hgt: float, mat: Material,
		sink := 1.5, segments := 16) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.82   # slight taper reads "rock", not "pipe"
	mesh.bottom_radius = radius * 1.08
	mesh.height = hgt
	mesh.radial_segments = segments
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = hgt
	var p := pos
	p.y = ground_height(pos.x, pos.z) + hgt * 0.5 - sink
	_obstacle(mesh, shape, Transform3D(Basis(), p), mat)


func _box_obstacle(pos: Vector3, size: Vector3, yaw: float, mat: Material,
		sink := 1.5) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape := BoxShape3D.new()
	shape.size = size
	var p := pos
	p.y = ground_height(pos.x, pos.z) + size.y * 0.5 - sink
	_obstacle(mesh, shape, Transform3D(Basis(Vector3.UP, yaw), p), mat)
