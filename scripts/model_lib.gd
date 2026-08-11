extends Object
## Imported low-poly model library — roadmap 6.2, executed 2026-07-31 with the
## user-supplied Quaternius packs (CC0 1.0 public domain; licence files ship
## beside the models in assets/models/*; the Buildings pack's zip carried no
## licence file — see its LICENSE_NOTE.txt).
##
## OBJ meshes import as ArrayMesh with their flat MTL colours. SILHOUETTES ARE
## THE PRODUCT (roadmap 6.2: "silhouettes only, materials rebuilt"): every
## consumer repaints through the palette rules — blue-world pickups get the
## uniform warm-white override, night pickups get toonify (which BANDS the MTL
## colours, so they only matter as toon input), and Kansas scenery maps each
## surface's luminance onto the arena's blue value ladder.
##
## Everything here is static + cached: one Mesh resource per file, shared by
## every instance (PERFORMANCE.md — instances are cheap, resources are not).

const KEEP_ACCENTS := ["Ember", "Beacon", "RunningLight"]  # emissive tells survive the swap

const PEOPLE := [
	"Male_Standing", "Female_Standing", "Male_Walking", "Female_Walking",
	"Male_Running", "Female_Running", "Male_LookingUp", "Female_LookingUp",
	"Male_PickingUp", "Female_PickingUp",
	"Male_Standing_CoveringEyes", "Female_Standing_CoveringEyes",
]

## THE POSE SET (2026-08-10 — the crowd walks and panics). The pack's people are
## POSED STATIC MESHES, not rigged animation, and that is enough: a walking pose
## sliding forward under a step bob reads as walking at every distance this game
## ever shows a person at (human.gd owns the bob). What matters here is that a
## given specimen keeps ONE BODY through every pose — swapping a man's panic for
## a woman's run is the kind of flicker you can't un-see, so the set is keyed by
## figure and a pose change never re-rolls it.
##
## Poses are swapped by assigning a different mesh to the SAME MeshInstance3D
## (set_pose below), which costs a resource-pointer write and nothing else: no
## new nodes, no new draw calls, and the palette's material_override /
## surface-override survives untouched because every merged people mesh is
## one surface carrying the same kind of material.
const PEOPLE_POSES := {
	"Male": {
		"idle": "Male_Standing", "walk": "Male_Walking", "run": "Male_Running",
		"look": "Male_LookingUp", "cover": "Male_Standing_CoveringEyes",
		"pick": "Male_PickingUp",
	},
	"Female": {
		"idle": "Female_Standing", "walk": "Female_Walking", "run": "Female_Running",
		"look": "Female_LookingUp", "cover": "Female_Standing_CoveringEyes",
		"pick": "Female_PickingUp",
	},
}
## What an unbothered person is doing when you find them. Weighted toward
## standing: a field where everyone is looking up has already seen a saucer.
const IDLE_POSES := ["idle", "idle", "idle", "pick", "look"]
const TANKS := ["Tank", "Tank2", "Tank3", "Tank4"]
const CARS := ["NormalCar1", "NormalCar2", "SUV", "Taxi", "Cop", "SportsCar", "SportsCar2"]
## Animals fit by HEIGHT (a pig is not a scaled-down horse).
const ANIMALS := {"Cow": 1.7, "Horse": 2.0, "Pig": 0.9, "Sheep": 1.1, "Llama": 1.9}

const HUMAN_HEIGHT := 1.5      # the primitive person was ~1.45u; keep the read
const TANK_LENGTH := 4.6       # a touch bigger than the old truck — imposing
const CAR_LENGTH := 4.2

static var _cache := {}
static var _merged := {}


static func mesh(path: String) -> Mesh:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func clear_cache() -> void:
	_cache.clear()
	_merged.clear()


## ---- SURFACE MERGE (PERFORMANCE_AUDIT.md item 1, 2026-07-31) ----------------
## THE AUDIT'S HEADLINE FIX, and it is free rather than a trade.
##
## Godot's OBJ importer makes ONE SURFACE PER MATERIAL, and every surface is its
## own draw call no matter what material_override is stacked on top. The packs
## are chunky that way — a car is body/roof/glass/tyres/hubcaps/bumper listed
## separately because each is a different colour. Cars average 12 surfaces,
## tanks 10, people 4. At 80-108 abductables per arena that measured out at
## ~650 draw calls from pickups alone, against 5 for ALL the batched decor.
##
## So: concatenate every surface into one, and carry each surface's flat colour
## on its own vertices instead of in its own material. One draw call per model.
##
## WHY THIS COSTS NOTHING VISUALLY (checked before it was written, not assumed):
##   · no MTL in any pack declares emission — `Ke` is 0,0,0 in all 72 files;
##   · none declares transparency — `d` is 1.0 everywhere;
##   · every material is IDENTICAL apart from `Kd`: Ns 96.078431, Ks 0.5,
##     Ni 1.0, illum 2, across every pack.
## Flat opaque colour and nothing else, in other words — exactly what a vertex
## colour expresses losslessly. The merged material is a DUPLICATE of surface
## 0's, so whatever roughness/metallic Godot derived from those uniform MTLs
## comes along unchanged; only the albedo moves from the material to the verts.
##
## ⚑ COLOURS ARE BAKED sRGB, NOT LINEAR — and that is not a detail, it is the
## whole thing (caught by screenshot + tests/_tmp_probe_merge, 2026-07-31).
## `ARRAY_COLOR` is 8-BIT PER CHANNEL. These packs are DARK: a tank surface is
## albedo 0.0953, whose linear value is 0.0093. Bake linear into 8 bits and that
## lands on 2/255 — the whole model quantises into the 1..7 range and renders
## BLACK. sRGB encoding exists exactly to spend 8-bit precision perceptually, so
## the bake stores what Godot's OBJ importer gave us (already sRGB) untouched,
## and each consumer converts on read:
##   · StandardMaterial3D — vertex_color_is_srgb = true, Godot converts;
##   · toon_world.gdshader — converts in-shader with the same piecewise curve,
##     because its ALBEDO must end up linear. A mesh with NO vertex colours
##     feeds it (1,1,1,1), which survives the conversion unchanged, so every
##     existing toon user stays byte-identical.
##
## Opt-in per call site. `dress_pickup` merges (that is where the 650 lives);
## arena `_model_decor` deliberately does NOT, because kansas_arena's
## `_ladder_dress` reads each surface's material luminance to place it on the
## blue value ladder — merging a barn would flatten that to one value, and
## decor is only ~10 models per arena anyway.
static func merged_mesh(path: String) -> Mesh:
	if not _merged.has(path):
		_merged[path] = _merge(mesh(path), path)
	return _merged[path]


static func _merge(src: Mesh, path: String) -> Mesh:
	if src == null or src.get_surface_count() <= 1:
		return src
	# belt and braces: the packs have no emissive/transparent surfaces today, but
	# a future asset with either would LOSE it in the bake, so leave it alone.
	for s in src.get_surface_count():
		var m := src.surface_get_material(s) as StandardMaterial3D
		if m != null and (m.emission_enabled
				or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			return src

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var sv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if sv.is_empty():
			continue
		var std := src.surface_get_material(s) as StandardMaterial3D
		# stored AS-IS: the importer's albedo_color is already sRGB, and sRGB is
		# what 8-bit vertex colours must hold (see the header — linear goes black)
		var col := std.albedo_color if std != null else Color.WHITE
		col.a = 1.0
		var base := verts.size()
		verts.append_array(sv)
		var sn: Variant = a[Mesh.ARRAY_NORMAL]
		if sn != null and (sn as PackedVector3Array).size() == sv.size():
			norms.append_array(sn)
		else:
			for i in sv.size():
				norms.append(Vector3.UP)   # unlit/degenerate surface; keeps the arrays aligned
		for i in sv.size():
			cols.append(col)
		var si: Variant = a[Mesh.ARRAY_INDEX]
		if si == null or (si as PackedInt32Array).is_empty():
			for i in sv.size():
				idx.append(base + i)       # non-indexed surface: triangles in order
		else:
			for i in (si as PackedInt32Array):
				idx.append(base + i)

	if verts.is_empty():
		return src
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	# inherit surface 0's material so the shipped finish survives verbatim; only
	# the albedo moves onto the verts (see the header — the MTLs are uniform)
	var src_mat := src.surface_get_material(0) as StandardMaterial3D
	var mat: StandardMaterial3D = src_mat.duplicate() if src_mat != null \
			else StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true      # baked sRGB above; Godot converts on read
	out.surface_set_material(0, mat)
	print("[modellib] merged %s: %d surfaces -> 1" % [
			path.get_file(), src.get_surface_count()])
	return out


## A wrapper Node3D whose child MeshInstance3D is scaled so the mesh's AABB
## matches `size` (per-axis stretch), or scaled uniformly to `size.y` height
## when `uniform`, with the base resting at the wrapper's y=0, centred in x/z.
## Callers position/rotate the WRAPPER — the fit offset lives on the child.
## `merge` collapses the model to a single surface (see merged_mesh) — set by
## the pickup dresser, left off for arena decor that reads per-surface colours.
static func fitted(path: String, size: Vector3, uniform := false,
		merge := false) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	apply_fit(mi, path, size, uniform, merge)
	var root := Node3D.new()
	root.add_child(mi)
	return root


## The fit itself, on an EXISTING instance — mesh, scale and the offset that
## puts the model's base at the wrapper's y=0. Split out of `fitted` so a pose
## change can re-fit in place (each pose's AABB differs: a running figure is
## shorter and longer than a standing one, and without the re-fit it would sink
## into the ground or hover).
static func apply_fit(mi: MeshInstance3D, path: String, size: Vector3,
		uniform := false, merge := false) -> void:
	var m := merged_mesh(path) if merge else mesh(path)
	mi.mesh = m
	var aabb := m.get_aabb()
	var s: Vector3
	if uniform:
		var k := size.y / maxf(aabb.size.y, 0.001)
		s = Vector3(k, k, k)
	else:
		s = Vector3(size.x / maxf(aabb.size.x, 0.001),
				size.y / maxf(aabb.size.y, 0.001),
				size.z / maxf(aabb.size.z, 0.001))
	mi.scale = s
	var c := aabb.get_center()
	mi.position = Vector3(-c.x * s.x, -aabb.position.y * s.y, -c.z * s.z)


## Uniform fit by the mesh's LONGEST horizontal axis (vehicle/animal length),
## rotated so that length runs along local Z — where every ground scene points.
static func fitted_length(path: String, length: float, merge := false) -> Node3D:
	var m := merged_mesh(path) if merge else mesh(path)
	var aabb := m.get_aabb()
	var horiz := maxf(aabb.size.x, aabb.size.z)
	var root := fitted(path,
			Vector3.ONE * (length * aabb.size.y / maxf(horiz, 0.001)), true, merge)
	if aabb.size.x > aabb.size.z:
		root.rotation.y = PI * 0.5
	return root


## Swap a ground scene's primitive Body for an imported model, keeping the
## emissive accent nodes (Ember/Beacon/RunningLight — the night-palette tells).
## Called from the scene's _ready BEFORE ArtPipeline.paint_pickup, so the new
## meshes are what the palette paints. Variety is per-instance random — these
## are background props, not identities.
static func dress_pickup(root: Node3D) -> void:
	var body: Node3D = root.get_node_or_null("Body")
	if body == null:
		return
	var kind := "human"
	if "category" in root:
		kind = root.category
	# MERGED (PERFORMANCE_AUDIT item 1): every model below is collapsed to one
	# surface. This is the 80-108-per-arena path — the ~650 draw calls the audit
	# found all live here, and they are the whole reason merged_mesh exists.
	var wrapper: Node3D
	match kind:
		"military":
			# stable per item so a missile carrier always looks like a missile
			# carrier: the item decides the tank, not the dice
			var id: String = root.item_id if "item_id" in root else ""
			wrapper = fitted_length(_tank_path(id), TANK_LENGTH, true)
		"civilian":
			wrapper = fitted_length("res://assets/models/cars/%s.obj"
					% CARS[randi() % CARS.size()], CAR_LENGTH, true)
		"livestock":
			var name_keys: Array = ANIMALS.keys()
			var pick: String = name_keys[randi() % name_keys.size()]
			wrapper = fitted("res://assets/models/animals/%s.obj" % pick,
					Vector3.ONE * float(ANIMALS[pick]), true, true)
		_:
			# ONE FIGURE PER SPECIMEN, and every pose comes from that figure's
			# set (see PEOPLE_POSES) — the pose can change a hundred times; the
			# person may not.
			var keys: Array = PEOPLE_POSES.keys()
			var figure: String = keys[randi() % keys.size()]
			var poses: Dictionary = PEOPLE_POSES[figure]
			var start: String = IDLE_POSES[randi() % IDLE_POSES.size()]
			wrapper = fitted(_person_path(poses[start]),
					Vector3.ONE * HUMAN_HEIGHT, true, true)
			root.set_meta("pose_set", poses)
			root.set_meta("pose_mesh", wrapper.get_child(0))
			root.set_meta("pose_now", start)
	for child in body.get_children():
		if child is MeshInstance3D and not KEEP_ACCENTS.has(String(child.name)):
			body.remove_child(child)
			child.free()
	body.add_child(wrapper)


static func _person_path(name: String) -> String:
	return "res://assets/models/people/%s.obj" % name


## Swap a dressed human to another pose from its own figure's set. Silently
## no-ops for anything with no pose set (livestock, vehicles, the primitive
## fallback) so every caller can ask unconditionally — the crowd code should not
## have to know what a given abductable is wearing.
## Returns true if the pose actually changed.
static func set_pose(root: Node3D, pose: String) -> bool:
	if not root.has_meta("pose_set") or String(root.get_meta("pose_now")) == pose:
		return false
	var poses: Dictionary = root.get_meta("pose_set")
	if not poses.has(pose):
		return false
	var mi := root.get_meta("pose_mesh") as MeshInstance3D
	if mi == null or not is_instance_valid(mi):
		return false
	apply_fit(mi, _person_path(poses[pose]), Vector3.ONE * HUMAN_HEIGHT, true, true)
	root.set_meta("pose_now", pose)
	return true


## Does this specimen have poses at all? (human.gd asks once, at spawn.)
static func has_poses(root: Node3D) -> bool:
	return root.has_meta("pose_set")


static func _tank_path(item_id: String) -> String:
	var i := 0
	match item_id:
		"missile": i = 0
		"machine_gun": i = 1
		"radial": i = 2
		"drone_swarm": i = 3
		"sniper": i = 0      # shares the heavy hull — the sniper is rare enough
		"scatter": i = 1     # 2026-07-31: rides the gun-carrier hull (both are bullet-hoses)
		"mothership": i = 2  # rides the radial's hull — both are one-button ordnance
	return "res://assets/models/tanks/%s.obj" % TANKS[i]
