extends Node3D
## THE CRUCIBLE — Arena 02, an OPTIONAL second arena (spec: ARENA_CRUCIBLE.md).
##
## Sector 51 is a desert that saucers happen to fight over. This one is the
## opposite premise: a PURPOSE-BUILT UFO combat arena — a machined deck inside a
## containment wall, laid out by whoever runs these fights. Everything reads
## built: stepped terraces instead of dunes, an orthogonal column lattice
## instead of mesas, blast walls instead of canyons, painted deck markings,
## service hatches the livestock is fed in through, and floodlight masts over a
## spectator bowl.
##
## It is a DROP-IN alternative to sector51_arena.gd — same contract, nothing
## shared, nothing overwritten:
##   - ground_height(x, z)      the one source of truth for elevation
##   - district_at(p) [static]  district key for a ground point
##   - groups "arena_obstacle" / "respawn_point"
##   - a DistrictRegen child fed with the abundance slot table
## so tests/crucible_test.tscn is tests/arena_test.tscn with one node swapped.
##
## The two load-bearing rules are unchanged (ARENA_SECTOR_51 §1):
## - Terrain is a SURFACE (saucers glide over any contour); objects are WALLS
##   (nothing under hover_height 9 is cover — every obstacle here clears 14).
## - Saucers hover on a straight-down ray, so anything you fly UNDER (gate
##   lintels, hoops, hangar roofs, tower cabs, crane arms) is VISUAL ONLY;
##   collision lives on the side supports. A collider overhead reads as
##   "ground" and yanks the saucer onto the roof.
##
## Builds in _enter_tree so the terrain body exists before siblings ray-snap.

const SEED := 2                   # fixed: deterministic, rebuilt identically every load

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const DecorMerge := preload("res://scripts/decor_merge.gd")

const MILITARY_SCENE := preload("res://scenes/ground/military_vehicle.tscn")
const CIVILIAN_SCENE := preload("res://scenes/ground/civilian_vehicle.tscn")
const LIVESTOCK_SCENE := preload("res://scenes/ground/livestock.tscn")
const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const REGEN_SCRIPT := preload("res://scripts/district_regen.gd")

# ---- Deck geometry (north = -Z; world units) ----
const CELL := 4.0                 # heightfield cell — low-detail on purpose (PERFORMANCE.md)
const HALF := 320.0               # mesh half-extent; play area is Tuning.arena_radius (220)
const WALL_R := 228.0             # containment wall centreline (bounds circle sits inside it)
const PIT_R := 40.0               # flat pit floor radius
const PIT_LIP := 68.0             # pit ramp ends here — 28u of ramp: flow, not a wall
const PIT_DEPTH := 10.0           # deck level down to the pit floor — always a descent
const RIM_R := 74.0               # pit rim wall / gate ring — on FLAT deck past the ramp
const LANE_HALF := 9.0            # the killbox lane through the lattice, |x| < this

# 4.5 DISTRIBUTION TABLE (WEAPONS_SPEC §5) mapped onto this arena's districts —
# same bias-on-abundance rule as Sector 51: every district keeps its full slot
# count, only the KIND of loot shifts with the terrain.
#   pit     = crater    (max exposure, best of both slots)
#   gallery = test range (long lanes — the sniper's home)
#   lattice = mesa maze (close/area gear, NO sniper: useless at 20u sightlines)
#   spiral  = dry wash  (chase gear: pursuit weapons, boost, mines)
#   works   = facility  (mixed, everything)
## 2026-07-31: scatter (close cover) + mothership (open ground) join the
## military pools; gravity well / plasma trail / EMP join the civilian ones.
const DISTRICT_MIL := {
	"pit": ["missile", "sniper", "drone_swarm", "radial", "mothership"],
	"gallery": ["sniper", "missile", "machine_gun", "mothership"],
	"lattice": ["radial", "drone_swarm", "machine_gun", "scatter"],
	"spiral": ["machine_gun", "missile", "radial", "drone_swarm", "scatter"],
	"works": ["machine_gun", "missile", "radial", "drone_swarm", "sniper", "scatter"],
}
const DISTRICT_CIV := {
	"pit": ["shield", "cloak", "decoy", "boost", "emp"],
	"gallery": ["shield", "decoy", "boost", "gravity_well"],
	"lattice": ["cloak", "mine", "decoy", "shield", "plasma_trail"],
	"spiral": ["boost", "mine", "decoy", "plasma_trail"],
	"works": ["shield", "boost", "mine", "cloak", "decoy", "gravity_well", "emp"],
}

var _rng := RandomNumberGenerator.new()

# Every obstacle/decor visual accumulates here and is flushed into ONE
# MeshInstance3D per material at the end of the build (audit item 4, 2026-08-01
# — this arena had no batcher; 171 obstacles' visuals collapse to one draw per
# material). Collision bodies and the footprint table are untouched.
var _merge := DecorMerge.new()

# Every obstacle registers its XZ footprint here as it is built, so pickups and
# respawn points can be rejected off solid geometry without a hand-kept table
# (Sector 51 maintains one by hand — this is the cheaper discipline).
var _foot: Array[Dictionary] = []       # {c: Vector2 centre, e: Vector2 half-extents, yaw}

# Service hatches: the diegetic entry points regen walkers come out of. Painted
# on the deck AND lit, so "things arrive from there" is readable, not magic.
var _hatches: Array[Vector2] = []

# NIGHT PALETTE (6.1, ART_DIRECTION_SPEC §4.1) in built-world materials: cold
# alloy and deck grey-violet instead of rock. Structure is DARKER than the deck
# so cover reads as mass against the floor at speed.
var _mat_deck := _mat(Color("46425a"))                    # cast deck panels
var _mat_alloy := _mat(Color("3b4250"), 0.7, 0.35)        # plating — slight sheen
var _mat_mass := _mat(Color("332f46"))                    # heavy structure: walls, columns
var _mat_trim := _mat(Color("6a6682"))                    # light lattice, frames, rails
var _mat_dark := _mat(Color("272438"))                    # the pit's scorched furniture
var _mat_glow := _emit(Color("9fd8ff"), 2.0)              # arena lighting — cold, not an item color
var _mat_glow_dim := _emit(Color("6fa6c8"), 1.1)


func _enter_tree() -> void:
	var t0 := Time.get_ticks_msec()
	# every arena declares its palette before anything paints itself (2026-07-28,
	# the blue-world scheme) — this one is the §4 night look, unchanged
	ArtPipeline.declare_palette(ArtPipeline.PALETTE_NIGHT)
	_rng.seed = SEED
	_place_hatches()
	_build_terrain()
	_build_core()
	_build_lattice()
	_build_gallery()
	_build_spiral()
	_build_works()
	_build_perimeter()
	_build_hatch_pads()
	_merge.flush(self, "crucible")
	_populate_abductables()
	_place_respawn_points()
	_add_harvest()
	# 6.1 toon pipeline: banded moonlight, NO outlines (§3.2 — scenery never
	# outlines; abductables/saucers toonify themselves). Emissives pass through.
	ArtPipeline.toonify(self, false)
	_build_night.call_deferred()
	print("[crucible] arena built in %d ms (%d obstacles)" % [
			Time.get_ticks_msec() - t0, _foot.size()])


## Night under the arena floods (6.1, §4.2). Unlike Sector 51 this OWNS the
## host's environment: if the host scene already has a WorldEnvironment its
## environment resource is replaced in memory (never on disk), because an arena
## that renders in someone else's daylight is the 6.1 bug all over again.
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
	env.ambient_light_color = Color(0.10, 0.09, 0.16)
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
	moon.light_color = ArtPipeline.MOON_LIGHT_COLOR
	moon.light_energy = 1.0
	moon.shadow_enabled = false
	moon.global_transform = Transform3D(
			Basis.looking_at(-ArtPipeline.MOON_DIR), Vector3(0.0, 80.0, 0.0))


# ------------------------------------------------------------------ deck ----

## Elevation — the mesh, the collision and every placement read this.
## Three machined terraces stepping DOWN to the pit, so approaching the centre
## is always a descent (the crater rule, kept) and the outer ring always looks
## into the arena. Ramps are wide smoothsteps: terrain is flow, never a wall.
func ground_height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := 0.0
	h += 9.0 * smoothstep(142.0, 172.0, r)         # outer terrace (the loop road)
	h += 4.0 * smoothstep(78.0, 104.0, r)          # mid terrace
	h -= PIT_DEPTH * (1.0 - smoothstep(PIT_R, PIT_LIP, r))   # the pit
	# south lanes get a shallow engineered roll — banked chase terrain, the one
	# place the deck is allowed to breathe (terrain-following showcase)
	var south := smoothstep(70.0, 120.0, z) * (1.0 - smoothstep(190.0, 215.0, r))
	h += 2.2 * sin(z * 0.11) * cos(x * 0.05) * south
	# cast-panel relief: barely there, but the flats aren't mathematically dead
	h += 0.18 * sin(x * 0.3) * sin(z * 0.3)
	# spectator bowl outside the wall: stepped stands that STOP climbing, so the
	# skyline stays a stadium ring instead of growing into a mountain at the
	# corners of the square mesh
	if r > WALL_R + 6.0:
		var rise := minf(r - WALL_R - 6.0, 118.0)
		h = 9.0 + 0.22 * rise + 3.5 * floor(rise / 17.0)
	return h


## Deck markings ride the terrain verts — painted geometry does most of the
## "purpose-built" work for free: panel grid, zone wedges, boundary rings,
## approach chevrons, hatch pads and the scorched pit.
func _terrain_color(x: float, z: float) -> Color:
	var r := Vector2(x, z).length()
	var c := Color("413d54")                        # cast deck
	# district wedges — you read WHERE you are from the floor tint alone
	match district_at(Vector2(x, z)):
		"lattice": c = c.lerp(Color("3a3a56"), 0.5)
		"gallery": c = c.lerp(Color("4a4054"), 0.5)
		"spiral": c = c.lerp(Color("3c4658"), 0.5)
		"works": c = c.lerp(Color("484254"), 0.5)
	# panel grid — the single strongest "this was manufactured" cue
	if fmod(absf(x) + 2.0, 24.0) < 4.0 or fmod(absf(z) + 2.0, 24.0) < 4.0:
		c = c.lerp(Color("585472"), 0.5)
	# concentric arena rings: pit lip, mid terrace edge, the boundary line
	for ring in [PIT_LIP, 104.0, 172.0, 214.0]:
		if absf(r - ring) < 3.0:
			c = c.lerp(Color("8a86a8"), 0.85)
	# approach chevrons down the four cardinal spokes
	if r > PIT_LIP and r < 210.0:
		var perp: float = minf(absf(x), absf(z))
		if perp < 10.0 and fmod(r, 30.0) < 13.0:
			c = c.lerp(Color("6e6a88"), 0.7)
	# the pit: scorched, with a bullseye at dead centre
	if r < PIT_LIP:
		c = c.lerp(Color("241f34"), 1.0 - smoothstep(PIT_R, PIT_LIP, r))
		if absf(r - 13.0) < 3.0:
			c = c.lerp(Color("9fd8ff"), 0.5)
	# hatch pads glow faintly on the floor
	for hp in _hatches:
		if Vector2(x, z).distance_to(hp) < 6.0:
			c = c.lerp(Color("7fb0cc"), 0.55)
	if r > WALL_R:                                  # spectator bowl reads dead and cold
		c = Color("2b2840")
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


# ------------------------------------------- centre: THE PIT (the crucible) ----

## Lowest point, cover-dense, entered through four lit gates. The Core spire is
## the arena's landmark — visible from every district, so you always know which
## way the middle is.
func _build_core() -> void:
	var floor_y := ground_height(0.0, 0.0)

	# the Core — a six-sided monolith with a glowing collar
	_cyl_obstacle(Vector3.ZERO, 7.0, 54.0, _mat_mass, 6.0, 6)
	var collar := CylinderMesh.new()
	collar.top_radius = 8.4
	collar.bottom_radius = 8.4
	collar.height = 2.4
	collar.radial_segments = 6
	_decor(collar, Transform3D(Basis(), Vector3(0.0, floor_y + 30.0, 0.0)), _mat_glow)

	# three buttresses off the Core — hard cover you can hug at the centre
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.4
		var p := Vector3(cos(a) * 12.0, 0.0, sin(a) * 12.0)
		_box_obstacle(p, Vector3(14.0, 20.0, 4.5), -a, _mat_mass, 3.0)

	# six blast pylons on the inner ring — the weave-through furniture
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.52
		var p := Vector3(cos(a) * 26.0, 0.0, sin(a) * 26.0)
		_cyl_obstacle(p, 3.2, 22.0, _mat_dark, 2.0, 8)
		var cap := CylinderMesh.new()
		cap.top_radius = 3.8
		cap.bottom_radius = 3.8
		cap.height = 1.0
		cap.radial_segments = 8
		_decor(cap, Transform3D(Basis(),
				Vector3(p.x, ground_height(p.x, p.z) + 19.4, p.z)), _mat_glow_dim)

	# rim wall arcs — the pit is a room you enter, not a dip you drift into.
	# Four 66° arcs, four cardinal gaps: the gates.
	for q in 4:
		var base := TAU * float(q) / 4.0
		var a0 := base + deg_to_rad(13.0)
		var a1 := base + deg_to_rad(77.0)
		for i in 3:
			var t: float = a0 + (a1 - a0) * (float(i) + 0.5) / 3.0
			_arc_box(RIM_R, t, (a1 - a0) * RIM_R / 3.0 - 1.5, 15.0, 3.5, _mat_mass)

	# four gates: two pillars carry the collision, the lintel is fly-under decor
	for q in 4:
		var a := TAU * float(q) / 4.0
		var tangent := Vector2(-sin(a), cos(a))
		var centre := Vector2(cos(a), sin(a)) * RIM_R
		for side: float in [-1.0, 1.0]:
			var p := centre + tangent * 10.0 * side
			_box_obstacle(Vector3(p.x, 0.0, p.y), Vector3(5.0, 21.0, 6.0),
					-a, _mat_alloy, 2.0)
		var top := ground_height(centre.x, centre.y) + 20.0
		var lintel := BoxMesh.new()
		lintel.size = Vector3(26.0, 3.0, 6.0)
		_decor(lintel, Transform3D(Basis(Vector3.UP, -a),
				Vector3(centre.x, top, centre.y)), _mat_alloy)
		var strip := BoxMesh.new()
		strip.size = Vector3(24.0, 0.7, 1.0)
		_decor(strip, Transform3D(Basis(Vector3.UP, -a),
				Vector3(centre.x, top - 1.9, centre.y)), _mat_glow)


# --------------------------------------------- north: THE LATTICE (ambush) ----

## An orthogonal column grid, rows offset half a step so there are no free
## sightlines except the one the designers left: the killbox lane straight down
## x = 0 from the north wall into the pit gate. Shortest sightlines in the arena.
func _build_lattice() -> void:
	var count := 0
	var row := 0
	var z := -78.0
	while z >= -206.0:
		var offset := 13.0 if row % 2 == 1 else 0.0
		var x := -104.0 + offset
		while x <= 104.0:
			# the lane stays open through every row — the deliberate risk route
			if absf(x) - 4.5 > LANE_HALF and Vector2(x, z).length() < 208.0:
				# a designed dropout pattern (not noise) opens plazas and loops
				if (row * 3 + int(x / 26.0) * 5) % 7 != 0:
					_box_obstacle(Vector3(x, 0.0, z), Vector3(9.0, 26.0, 9.0),
							0.0, _mat_mass, 2.0)
					count += 1
			x += 26.0
		row += 1
		z -= 26.0

	# lane gantries: you fly UNDER these, and they frame the killbox
	for lz in [-96.0, -148.0, -196.0]:
		for side: float in [-1.0, 1.0]:
			_box_obstacle(Vector3(13.0 * side, 0.0, lz), Vector3(3.0, 22.0, 3.0),
					0.0, _mat_trim, 1.0)
		var bar := BoxMesh.new()
		bar.size = Vector3(29.0, 1.6, 3.0)
		_decor(bar, Transform3D(Basis(), Vector3(0.0, ground_height(0.0, lz) + 21.0, lz)),
				_mat_trim)
		var lamp := BoxMesh.new()
		lamp.size = Vector3(26.0, 0.6, 1.2)
		_decor(lamp, Transform3D(Basis(),
				Vector3(0.0, ground_height(0.0, lz) + 19.9, lz)), _mat_glow_dim)
	print("[crucible] lattice: %d columns" % count)


# ------------------------------------------ east: THE GALLERY (long range) ----

## Straight blast walls running radially, so the lanes between them are the
## longest sightlines in the arena. Staggered gaps let you cross lanes without
## the walls ever becoming a corridor you can't leave.
func _build_gallery() -> void:
	var walls := 0
	var lanes := [-74.0, -36.0, 36.0, 74.0]
	for li in lanes.size():
		var lane_z: float = lanes[li]
		# long walls, not dashes: two 62u runs per lane with ONE crossing gap,
		# staggered lane to lane so the crossings never line up into a corridor
		var shift := 20.0 if li % 2 == 1 else 0.0
		# the outer run stops AT the boundary circle, so its length falls out of
		# the geometry — walls end where the arena ends, never poking through
		var max_x := sqrt(206.0 * 206.0 - lane_z * lane_z)
		var runs := [[60.0 + shift, 122.0 + shift], [138.0 + shift, max_x - 4.0]]
		for run in runs:
			var x0: float = run[0]
			var x1: float = run[1]
			if x1 - x0 < 22.0:
				continue
			_box_obstacle(Vector3((x0 + x1) * 0.5, 0.0, lane_z),
					Vector3(x1 - x0, 17.0, 4.0), 0.0, _mat_mass, 2.0)
			walls += 1

	# isolated bunkers between the lanes — the spec's "moving between cover is a
	# visible commitment" rule: single blocks, wide apart, nothing to chain
	for at in [Vector2(124.0, 14.0), Vector2(150.0, -56.0), Vector2(160.0, 58.0)]:
		_box_obstacle(Vector3(at.x, 0.0, at.y), Vector3(15.0, 14.0, 13.0),
				0.35, _mat_alloy, 1.5)

	# the Range Tower — second landmark, the far end of every east sightline
	_cyl_obstacle(Vector3(198.0, 0.0, 0.0), 4.2, 52.0, _mat_alloy, 2.0, 10)
	var cab := BoxMesh.new()
	cab.size = Vector3(13.0, 5.0, 13.0)
	var cab_y := ground_height(198.0, 0.0) + 51.0
	_decor(cab, Transform3D(Basis(Vector3.UP, 0.4), Vector3(198.0, cab_y, 0.0)), _mat_trim)
	var band := BoxMesh.new()
	band.size = Vector3(13.4, 1.0, 13.4)
	_decor(band, Transform3D(Basis(Vector3.UP, 0.4), Vector3(198.0, cab_y - 2.2, 0.0)),
			_mat_glow)

	# target gates on the open ground between lanes — fly-through, scores the
	# emptiness so the long lanes still have landmarks to range against
	for x in [104.0, 146.0, 188.0]:
		for side: float in [-7.0, 7.0]:
			_box_obstacle(Vector3(x, 0.0, side), Vector3(1.6, 15.0, 1.6), 0.0,
					_mat_trim, 0.6)
		var bar := BoxMesh.new()
		bar.size = Vector3(16.0, 1.2, 1.4)
		_decor(bar, Transform3D(Basis(), Vector3(x, ground_height(x, 0.0) + 14.2, 0.0)),
				_mat_trim)
	print("[crucible] gallery: %d blast walls" % walls)


# ---------------------------------------------- south: THE SPIRAL (chases) ----

## Concentric arc walls with staggered gaps — curving lanes that split and
## reconnect, the pursuit district. Two hoops on the middle lane are the
## risk-reward shortcuts.
func _build_spiral() -> void:
	var segs := 0
	var rings := [[96.0, 0.0], [136.0, 0.16], [176.0, 0.33]]
	for ring in rings:
		var rad: float = ring[0]
		var phase: float = ring[1]
		var seg_len := 34.0
		var step := (seg_len + 20.0) / rad
		var t := deg_to_rad(28.0) + phase
		while t < deg_to_rad(152.0):
			var p := Vector2(cos(t), sin(t)) * rad
			if p.length() < 206.0:
				_arc_box(rad, t, seg_len, 16.0, 4.0, _mat_mass)
				segs += 1
			t += step

	# two hoops — pillars collide, the ring itself is open air
	for spec in [[Vector2(-34.0, 118.0), 0.5], [Vector2(46.0, 156.0), -0.4]]:
		var at: Vector2 = spec[0]
		var yaw: float = spec[1]
		var pos := Vector3(at.x, ground_height(at.x, at.y) + 5.0, at.y)
		var torus := TorusMesh.new()
		torus.inner_radius = 7.5
		torus.outer_radius = 11.0
		torus.rings = 12
		torus.ring_segments = 8
		_decor(torus, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2.0),
				pos), _mat_alloy)
		var side_dir := Vector2(cos(yaw), -sin(yaw))
		for side: float in [-1.0, 1.0]:
			var p := at + side_dir * 9.0 * side
			var box := BoxShape3D.new()
			box.size = Vector3(4.0, 12.0, 4.0)
			_collider(box, Transform3D(Basis(),
					Vector3(p.x, ground_height(p.x, p.y) + 5.0, p.y)))
		var mast := BoxMesh.new()
		mast.size = Vector3(1.0, 0.8, 22.0)
		_decor(mast, Transform3D(Basis(Vector3.UP, yaw),
				Vector3(at.x, ground_height(at.x, at.y) + 15.5, at.y)), _mat_glow_dim)
	print("[crucible] spiral: %d arc walls" % segs)


# ------------------------------------------ west: THE WORKS (stacks + duct) ----

## Service side of the arena: stacked modules with narrow slots, tanks, cranes,
## and the arena's ONE enclosed pocket — a duct you can fly through end to end.
func _build_works() -> void:
	# four module stacks, each a tight cluster with ~10u slots between blocks
	for cluster in [Vector2(-96.0, -60.0), Vector2(-104.0, 46.0),
			Vector2(-160.0, -34.0), Vector2(-168.0, 72.0)]:
		var blocks := 0
		for i in 5:
			var a := TAU * float(i) / 5.0 + _rng.randf_range(-0.2, 0.2)
			var d := _rng.randf_range(13.0, 20.0)
			var p := Vector3(cluster.x + cos(a) * d, 0.0, cluster.y + sin(a) * d)
			if Vector2(p.x, p.z).length() > 206.0:
				continue
			var size := Vector3(_rng.randf_range(11.0, 17.0), _rng.randf_range(15.0, 24.0),
					_rng.randf_range(11.0, 17.0))
			_box_obstacle(p, size, _rng.randf_range(-0.25, 0.25), _mat_alloy, 2.0)
			blocks += 1

	# the DUCT — two long walls, open at both ends, roof is visual only so the
	# hover probe still finds the floor. Ambush pocket and shortcut; few exits.
	var duct := Vector3(-146.0, 0.0, 6.0)
	for side: float in [-1.0, 1.0]:
		_box_obstacle(duct + Vector3(11.0 * side, 0.0, 0.0),
				Vector3(2.0, 16.0, 40.0), 0.0, _mat_mass, 1.0)
	var roof := BoxMesh.new()
	roof.size = Vector3(24.0, 1.4, 40.0)
	_decor(roof, Transform3D(Basis(),
			Vector3(duct.x, ground_height(duct.x, duct.z) + 15.6, duct.z)), _mat_mass)
	for end_z in [-19.0, 19.0]:
		var lamp := BoxMesh.new()
		lamp.size = Vector3(20.0, 0.6, 1.0)
		_decor(lamp, Transform3D(Basis(), Vector3(duct.x,
				ground_height(duct.x, duct.z) + 14.4, duct.z + end_z)), _mat_glow_dim)

	# coolant tanks — fat round cover, a different silhouette from the boxes
	for at in [Vector2(-124.0, -104.0), Vector2(-142.0, -92.0), Vector2(-186.0, 20.0)]:
		_cyl_obstacle(Vector3(at.x, 0.0, at.y), 8.0, 24.0, _mat_alloy, 2.0, 12)
		var ring := CylinderMesh.new()
		ring.top_radius = 8.6
		ring.bottom_radius = 8.6
		ring.height = 0.8
		ring.radial_segments = 12
		_decor(ring, Transform3D(Basis(),
				Vector3(at.x, ground_height(at.x, at.y) + 16.0, at.y)), _mat_glow_dim)

	# gantry cranes — thin masts with fly-under arms, the weaving texture
	for at in [Vector2(-118.0, 96.0), Vector2(-150.0, 118.0), Vector2(-92.0, 130.0)]:
		_cyl_obstacle(Vector3(at.x, 0.0, at.y), 1.6, 30.0, _mat_trim, 1.0, 8)
		var arm := BoxMesh.new()
		arm.size = Vector3(26.0, 1.4, 2.0)
		_decor(arm, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU),
				Vector3(at.x, ground_height(at.x, at.y) + 27.0, at.y)), _mat_trim)


# ----------------------------------- the shell: containment wall + lighting ----

## The wall is what makes this an arena and not a landscape: a hard edge you can
## see and read position against. It sits OUTSIDE Tuning.arena_radius (220), so
## the invisible boundary still governs — the wall is the visual promise of it.
func _build_perimeter() -> void:
	var segments := 32
	var gate_every := 4                       # 8 sally ports around the ring
	var seg_len := TAU * WALL_R / float(segments) - 1.0
	for i in segments:
		var t := TAU * float(i) / float(segments)
		if i % gate_every == 0:
			# a gate: two frame pillars + a lit lintel you could fly under
			var tangent := Vector2(-sin(t), cos(t))
			var centre := Vector2(cos(t), sin(t)) * WALL_R
			for side: float in [-1.0, 1.0]:
				var p := centre + tangent * (seg_len * 0.5 - 4.0) * side
				_box_obstacle(Vector3(p.x, 0.0, p.y), Vector3(7.0, 30.0, 6.0),
						-t, _mat_mass, 2.0)
			var lint := BoxMesh.new()
			lint.size = Vector3(seg_len, 5.0, 6.0)
			var ly := ground_height(centre.x, centre.y) + 29.0
			_decor(lint, Transform3D(Basis(Vector3.UP, -t),
					Vector3(centre.x, ly, centre.y)), _mat_mass)
			var strip := BoxMesh.new()
			strip.size = Vector3(seg_len - 6.0, 0.8, 1.0)
			_decor(strip, Transform3D(Basis(Vector3.UP, -t),
					Vector3(centre.x, ly - 3.2, centre.y)), _mat_glow)
			continue
		_arc_box(WALL_R, t, seg_len, 32.0, 6.0, _mat_mass)
		if i % 2 == 1:                        # buttress ribs, outside face only
			var p := Vector2(cos(t), sin(t)) * (WALL_R + 5.0)
			var rib := BoxMesh.new()
			rib.size = Vector3(3.0, 30.0, 7.0)
			_decor(rib, Transform3D(Basis(Vector3.UP, -t),
					Vector3(p.x, ground_height(p.x, p.y) + 13.0, p.y)), _mat_mass)

	# floodlight masts over the bowl — the arena is LIT for an audience
	for i in 8:
		var t := TAU * (float(i) + 0.5) / 8.0
		var p := Vector2(cos(t), sin(t)) * (WALL_R + 26.0)
		var mast := CylinderMesh.new()
		mast.top_radius = 1.0
		mast.bottom_radius = 1.6
		mast.height = 56.0
		mast.radial_segments = 6
		var base_y := ground_height(p.x, p.y)
		_decor(mast, Transform3D(Basis(), Vector3(p.x, base_y + 28.0, p.y)), _mat_trim)
		var head := BoxMesh.new()
		head.size = Vector3(11.0, 3.0, 2.0)
		_decor(head, Transform3D(Basis(Vector3.UP, -t) * Basis(Vector3.RIGHT, 0.5),
				Vector3(p.x, base_y + 57.0, p.y)), _mat_glow)


## Service hatch pads — where regen walkers come out. Painted into the deck
## color AND ringed with a lit kerb, so an arriving cow has an explained door.
func _place_hatches() -> void:
	for i in 8:                                    # one just inside each wall gate
		var t := TAU * float(i) / 8.0
		_hatches.append(Vector2(cos(t), sin(t)) * (WALL_R - 14.0))
	for i in 8:                                    # mid-deck service pads
		var t := TAU * (float(i) + 0.5) / 8.0
		_hatches.append(Vector2(cos(t), sin(t)) * 116.0)
	for i in 4:                                    # inside the pit
		var t := TAU * (float(i) + 0.5) / 4.0
		_hatches.append(Vector2(cos(t), sin(t)) * 30.0)


func _build_hatch_pads() -> void:
	for hp in _hatches:
		var kerb := TorusMesh.new()
		kerb.inner_radius = 4.6
		kerb.outer_radius = 5.4
		kerb.rings = 10
		kerb.ring_segments = 6
		_decor(kerb, Transform3D(Basis(), Vector3(hp.x, ground_height(hp.x, hp.y) + 0.3,
				hp.y)), _mat_glow_dim)


# ------------------- abductable population (3.3 yields → 3.5 regen slots) ----

## ABUNDANCE ECONOMY (2026-07-24 ruling): loot spread over the WHOLE arena and
## kept plentiful — use one and another is already in sight. Rings of paired
## slots (a human at every point + a cycled jeep/van/cow beside it), rejected
## off anything solid via the footprint table, and every slot's regen ENTRY is
## its nearest service hatch, so replacements walk out of a door instead of the
## horizon (the Sector 51 "30u further out" rule doesn't fit a walled arena).
func _populate_abductables() -> void:
	var slots: Array[Dictionary] = []
	var mil_idx := {}
	var civ_idx := {}
	var tally := {}
	var pts: Array[Vector2] = []
	# ring counts held close to Sector 51's density on purpose: this arena is a
	# LEVEL swap, so the economy must not be the variable a playtest measures
	for ring in [[44.0, 6], [88.0, 9], [132.0, 12], [178.0, 14]]:
		var r: float = ring[0]
		var n: int = ring[1]
		for i in n:
			var a := TAU * float(i) / float(n) + _rng.randf_range(-0.1, 0.1)
			var p := _free_point(Vector2(sin(a) * r, -cos(a) * r))
			if p != Vector2.INF:
				pts.append(p)
	for z in [-92.0, -122.0, -152.0, -182.0]:       # the killbox lane stays stocked
		var p := _free_point(Vector2(_rng.randf_range(-4.0, 4.0), z))
		if p != Vector2.INF:
			pts.append(p)
	# the gallery's duel lanes are wide open ground that the polar rings sample
	# thinly — stock them explicitly so "always something in sight" holds east too
	for gx in [104.0, 142.0, 178.0]:
		for gz in [-55.0, 0.0, 55.0]:
			var p := _free_point(Vector2(gx, gz))
			if p != Vector2.INF:
				pts.append(p)

	var k := 0
	for p in pts:
		var src := _nearest_hatch(p)
		slots.append(_slot(HUMAN_SCENE, p, src,
				Tuning.regen_human_s, Tuning.human_walk_speed))
		var off := Vector2(_rng.randf_range(4.0, 8.0), 0).rotated(_rng.randf() * TAU)
		var d := district_at(p)
		match k % 3:
			0:
				var mil: Array = DISTRICT_MIL[d]
				var mi: int = mil_idx.get(d, 0)
				mil_idx[d] = mi + 1
				var mitem: String = mil[mi % mil.size()]
				slots.append(_slot(MILITARY_SCENE, p + off, src,
						Tuning.regen_military_s, Tuning.vehicle_drive_speed, mitem))
				_tally(tally, d, mitem)
			1:
				var civ: Array = DISTRICT_CIV[d]
				var ci: int = civ_idx.get(d, 0)
				civ_idx[d] = ci + 1
				var citem: String = civ[ci % civ.size()]
				slots.append(_slot(CIVILIAN_SCENE, p + off, src,
						Tuning.regen_civilian_s, Tuning.vehicle_drive_speed, citem))
				_tally(tally, d, citem)
			2:
				slots.append(_slot(LIVESTOCK_SCENE, p + off, src,
						Tuning.regen_livestock_s, Tuning.livestock_walk_speed))
		k += 1

	var regen: Node = REGEN_SCRIPT.new()
	regen.name = "DistrictRegen"
	regen.slots = slots
	add_child(regen)
	print("[crucible] abundance economy: %d slots at %d points" % [slots.size(), pts.size()])
	print("[crucible] §5 distribution: %s" % str(tally))


## Which district a ground point belongs to — STATIC so probes can audit the
## same geography without an instance. Pit is the inner bowl; outside it the
## compass quadrant decides.
static func district_at(p: Vector2) -> String:
	if p.length() < 80.0:                     # the bowl out to the rim ring
		return "pit"
	if absf(p.x) >= absf(p.y):
		return "gallery" if p.x > 0.0 else "works"
	return "lattice" if p.y < 0.0 else "spiral"


static func _tally(tally: Dictionary, district: String, item: String) -> void:
	if not tally.has(district):
		tally[district] = {}
	tally[district][item] = tally[district].get(item, 0) + 1


## Public: the nearest clear hover position to a wanted XZ spot. Test scenes
## place saucers with hand-typed coordinates, and in a BUILT arena a wall is
## usually exactly where a round number lands — nobody starts inside one.
func free_spawn(want: Vector2) -> Vector3:
	var p := _free_point(want, 12.0)
	if p == Vector2.INF:
		p = want
	return Vector3(p.x, ground_height(p.x, p.y) + Tuning.hover_height, p.y)


## Nudge a wanted point off solid geometry: spiral outward a little until it is
## clear. Vector2.INF = give this one up (the ring has plenty of others).
func _free_point(want: Vector2, margin := 7.0) -> Vector2:
	for i in 16:
		var p := want if i == 0 else want + Vector2(3.0 + 2.5 * i, 0).rotated(
				float(i) * 2.4)
		if not _blocked(p, margin) and p.length() < 206.0:
			return p
	return Vector2.INF


## True if the XZ point is inside (or within margin of) any obstacle footprint.
## Exact oriented-box distance, not a circumscribed radius: a 60u blast wall is
## 4u thick, and treating it as a 30u circle would sterilise the lane beside it.
func _blocked(p: Vector2, margin: float) -> bool:
	for f in _foot:
		var local: Vector2 = (p - f.c).rotated(f.yaw)
		var d := Vector2(maxf(absf(local.x) - f.e.x, 0.0),
				maxf(absf(local.y) - f.e.y, 0.0))
		if d.length() < margin:
			return true
	return false


func _nearest_hatch(p: Vector2) -> Vector2:
	var best := _hatches[0]
	var bd := INF
	for h in _hatches:
		var d := h.distance_squared_to(p)
		if d < bd:
			bd = d
			best = h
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


## Respawn points (3.4 deathmatch): one per district edge on open deck, at hover
## height. A respawning saucer takes the one farthest from living enemies.
func _place_respawn_points() -> void:
	for want in [Vector2(0, 132), Vector2(150, 8), Vector2(-142, -8),
			Vector2(58, 176), Vector2(0, -168), Vector2(112, -118)]:
		# wider margin than loot: you must not materialise hugging a wall
		var at := _free_point(want, 14.0)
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

func _mat(color: Color, rough := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


## Emissive accent — toonify() passes these through untouched, so they ARE the
## arena's lighting language (§4.3: cold blue-white here, never an item hue).
func _emit(color: Color, energy := 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.65)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


## Hard obstruction: solid body + footprint recorded, visual routed through the
## merge. Tagged "arena_obstacle" so spawners reject points on top of cover.
func _obstacle(mesh: Mesh, shape: Shape3D, xform: Transform3D, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.transform = xform
	body.add_to_group("arena_obstacle", true)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	_foot.append(_footprint(shape, xform))
	_merge.add(mesh, xform, mat)


## XZ footprint of a shape: centre, half-extents and yaw (round shapes are
## square-ish boxes — close enough for keeping loot out of walls).
func _footprint(shape: Shape3D, xform: Transform3D) -> Dictionary:
	var e := Vector2(6.0, 6.0)
	var box := shape as BoxShape3D
	if box != null:
		e = Vector2(box.size.x, box.size.z) * 0.5
	var cyl := shape as CylinderShape3D
	if cyl != null:
		e = Vector2(cyl.radius, cyl.radius)
	var sph := shape as SphereShape3D
	if sph != null:
		e = Vector2(sph.radius, sph.radius)
	# Basis(UP, yaw) maps local +X to (cos yaw, 0, -sin yaw)
	return {
		c = Vector2(xform.origin.x, xform.origin.z),
		e = e,
		yaw = atan2(-xform.basis.x.z, xform.basis.x.x),
	}


## Invisible collision only (hoop/gate side supports under visual-only spans).
## The meta is how crucible_probe tells "deliberately invisible" from "lost its
## mesh" now that merged obstacles carry no MeshInstance of their own.
func _collider(shape: Shape3D, xform: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.transform = xform
	body.add_to_group("arena_obstacle", true)
	body.set_meta("invisible_collider", true)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	_foot.append(_footprint(shape, xform))


## Visual only — everything a saucer can fly under, plus the outside dressing.
func _decor(mesh: Mesh, xform: Transform3D, mat: Material) -> void:
	_merge.add(mesh, xform, mat)


func _cyl_obstacle(pos: Vector3, radius: float, hgt: float, mat: Material,
		sink := 1.5, segments := 12) -> void:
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
		sink := 1.5) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape := BoxShape3D.new()
	shape.size = size
	var p := pos
	p.y = ground_height(pos.x, pos.z) + size.y * 0.5 - sink
	_obstacle(mesh, shape, Transform3D(Basis(Vector3.UP, yaw), p), mat)


## A wall segment laid TANGENT to a circle — the arc walls, the pit rim and the
## containment ring are all this one call.
func _arc_box(radius: float, theta: float, seg_len: float, hgt: float,
		thick: float, mat: Material) -> void:
	var p := Vector2(cos(theta), sin(theta)) * radius
	# Basis(UP, yaw) maps local +X to (cos yaw, 0, -sin yaw); we want the tangent
	var yaw := atan2(-cos(theta), -sin(theta))
	_box_obstacle(Vector3(p.x, 0.0, p.y), Vector3(seg_len, hgt, thick), yaw, mat, 2.0)
