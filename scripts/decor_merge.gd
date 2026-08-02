extends RefCounted
## Arena visual merge (PERFORMANCE_AUDIT item 4): Sector 51 and the Crucible
## build every obstacle/decor mesh with seeded-random dimensions, so almost
## nothing shares a mesh and Kansas's MultiMesh _batch can't apply. Instead
## each (material) group is baked into ONE ArrayMesh — SurfaceTool.append_from
## bakes the rotate+translate transform into the verts and normals exactly, so
## the pixels are identical to the per-node version; only the draw count drops.
## Collision bodies are untouched — this merges MeshInstances, never physics.
## The trade is per-instance frustum culling (a group's AABB spans the arena),
## the same one the Kansas batcher accepted 2026-07-31: a few thousand
## low-poly verts against hundreds of draw calls.

var _groups := {}       # Material -> Array of [Mesh, Transform3D]


func add(mesh: Mesh, xform: Transform3D, mat: Material) -> void:
	if not _groups.has(mat):
		_groups[mat] = []
	_groups[mat].append([mesh, xform])


## One MeshInstance3D per material group, added under `parent` (transforms are
## parent-relative, same space the per-node bodies use).
func flush(parent: Node3D, tag: String) -> void:
	var meshes := 0
	var draws := 0
	for mat in _groups:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for entry in _groups[mat]:
			st.append_from(entry[0], 0, entry[1])
		var mi := MeshInstance3D.new()
		mi.name = "Merged%d" % draws
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		meshes += _groups[mat].size()
		draws += 1
	print("[%s] decor merged: %d meshes in %d draws" % [tag, meshes, draws])
	_groups.clear()
