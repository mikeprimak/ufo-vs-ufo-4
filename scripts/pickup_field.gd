extends Node3D
## Crate placer — the arena's weapon crates come from DATA, not hand-placed
## nodes (the donor's "not hand-placed" discipline, CLAUDE.md guardrail). Drop
## one of these in a scene, list the spawn points, and it builds the crates at
## _ready. At 3.1 the arena builder feeds these points instead of the export.
##
## Points are XZ positions in this node's local space; the crate floats at
## `height` above the ground it finds beneath that point, so the same point
## list works on flat ground or a slope.

@export var points: Array[Vector2] = []
@export var kind := "missile"
@export var height := 6.0          # crate hover height above the ground under it

const PROBE_UP := 60.0
const PROBE_DOWN := 200.0


func _ready() -> void:
	for p in points:
		var crate: Area3D = preload("res://scripts/weapon_pickup.gd").new()
		crate.kind = kind
		# placed BEFORE add_child: the crate latches its bob rest height in
		# _ready, which fires the moment it enters the tree
		crate.position = to_local(_ground_point(p)) + Vector3.UP * height
		add_child(crate)

	if points.is_empty():
		push_warning("[pickup_field] no spawn points — the arena has no crates")
	else:
		print("[pickup_field] placed %d %s crates" % [points.size(), kind])


## Ground under an XZ point, so crates sit a readable distance above terrain
## rather than at an authored absolute Y.
func _ground_point(p: Vector2) -> Vector3:
	var from := to_global(Vector3(p.x, PROBE_UP, p.y))
	var to := from + Vector3.DOWN * PROBE_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else to_global(Vector3(p.x, 0.0, p.y))
