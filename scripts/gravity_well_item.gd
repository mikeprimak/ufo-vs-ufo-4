extends Node
## Gravity Well — defensive slot item (2026-07-31 user spec): lobbed out in
## front about 20 saucer-lengths (gravity_well_range), where it STOPS and hangs,
## and for gravity_well_s drags everything nearby — other saucers, humans, cows,
## vehicles, tanks — toward its point like a black hole, so they aggregate in a
## ball. THE OWNER IS CAUGHT TOO if they fly too close (2026-07-31 round 3 user
## ruling — supersedes the owner exemption): gravity doesn't check who paid for
## it. Throw it and leave.
##
##   · SAUCERS are pulled through the shove channel (apply_shove per tick), so
##     the drag fights their stick without ever taking it away — the same
##     no-control-loss contract every knockback in the game honours. Strong
##     enough to drag a fight off you; a full-speed run can still climb out.
##   · PROPS (the "abductable" group) have no physics to fight with — they are
##     drawn straight in and hang clustered around the point until the well
##     dies, then FALL back to the terrain (never a teleport).
##
## THE LOOK IS THE PHYSICS DEMO (2026-07-31 user spec: "a horizontal grid mesh,
## floating at ufo height, with a well in the center like is commonly depicted
## in physics demonstrations"): a wireframe SHEET at hover height, its lines
## sagging into a funnel at the centre — spacetime with a mass in it — plus a
## dark ball sitting at the bottom of the dip. Built once as ONE line-primitive
## ArrayMesh (a single draw call), unshaded additive in the owner's identity
## colour, no lights (PERFORMANCE.md). During the lob only the ball flies; the
## sheet unrolls when it parks.
## One well per owner: a re-deploy recycles it.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const GRID_LINES := 15         # lines each way across the sheet
const GRID_SAMPLES := 28       # segments per line — enough for the funnel to curve
const DIP_DEPTH := 6.0         # how far the centre of the sheet sags
const CORE_RADIUS := 0.9       # the mass at the bottom of the funnel
const SETTLE_DIST := 1.4       # props stop this far from the point — a ball, not a singularity
const FALL_GRAVITY := 26.0     # matches wreck_gravity: released props drop believably

var _lob_t := 0.0              # > 0 = ball in flight
var _pull_t := 0.0             # > 0 = the well is open
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _tinted := false
var _falling := {}             # prop -> fall speed; released props dropping back to earth

var _root: Node3D
var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _grid: MeshInstance3D
var _grid_mat: StandardMaterial3D

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	_root = Node3D.new()
	_root.top_level = true
	_root.visible = false
	# the mass: the OWNER'S identity colour (2026-07-31 round 3 — "the
	# projectile is black, hard to see"; also the one-colour ruling anyway:
	# everything a saucer emits wears its colour). Tinted on first deploy.
	var core_mesh := SphereMesh.new()
	core_mesh.radius = CORE_RADIUS
	core_mesh.height = CORE_RADIUS * 2.0
	core_mesh.radial_segments = 12
	core_mesh.rings = 6
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color(0.9, 0.9, 1.0)
	core_mesh.material = _core_mat
	_core = MeshInstance3D.new()
	_core.mesh = core_mesh
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_core)

	_grid_mat = StandardMaterial3D.new()
	_grid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_grid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grid_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_grid_mat.albedo_color = Color(1, 1, 1, 0.4)
	_grid = MeshInstance3D.new()
	_grid.mesh = _build_sheet()
	_grid.material_override = _grid_mat
	_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grid.visible = false
	_root.add_child(_grid)
	add_child(_root)


## The spacetime sheet, built once: GRID_LINES lines each way, every vertex
## sagged by a gaussian funnel toward the centre — CLIPPED TO A CIRCLE
## (2026-07-31 round 3: "a circular outer perimeter"), with an explicit rim
## ring so the boundary reads as a deliberate edge, not torn cloth.
## PRIMITIVE_LINES in one ArrayMesh = one draw call for the whole demo.
func _build_sheet() -> ArrayMesh:
	var span: float = Tuning.gravity_well_radius            # sheet radius
	var sigma: float = span * 0.32                          # funnel width
	var verts := PackedVector3Array()
	for i in GRID_LINES:
		var offset: float = lerpf(-span, span, float(i) / float(GRID_LINES - 1))
		for j in GRID_SAMPLES:
			var a: float = lerpf(-span, span, float(j) / float(GRID_SAMPLES))
			var b: float = lerpf(-span, span, float(j + 1) / float(GRID_SAMPLES))
			# one line along X, one along Z, at this offset — clipped to the disc
			_add_clipped(verts, Vector2(a, offset), Vector2(b, offset), span, sigma)
			_add_clipped(verts, Vector2(offset, a), Vector2(offset, b), span, sigma)
	# the rim: the circular perimeter itself
	for k in 64:
		var a1 := TAU * float(k) / 64.0
		var a2 := TAU * float(k + 1) / 64.0
		verts.append(Vector3(cos(a1) * span, _sag(cos(a1) * span, sin(a1) * span, sigma), sin(a1) * span))
		verts.append(Vector3(cos(a2) * span, _sag(cos(a2) * span, sin(a2) * span, sigma), sin(a2) * span))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return mesh


static func _add_clipped(verts: PackedVector3Array, p: Vector2, q: Vector2,
		span: float, sigma: float) -> void:
	var pin := p.length() <= span
	var qin := q.length() <= span
	if not pin and not qin:
		return
	if not pin:
		p = _to_rim(q, p, span)
	elif not qin:
		q = _to_rim(p, q, span)
	verts.append(Vector3(p.x, _sag(p.x, p.y, sigma), p.y))
	verts.append(Vector3(q.x, _sag(q.x, q.y, sigma), q.y))


## Where the segment from `inside` toward `outside` crosses the disc's rim.
static func _to_rim(inside: Vector2, outside: Vector2, span: float) -> Vector2:
	var d := outside - inside
	var a := d.dot(d)
	var b := 2.0 * inside.dot(d)
	var c := inside.dot(inside) - span * span
	var disc := b * b - 4.0 * a * c
	if a < 0.000001 or disc < 0.0:
		return outside
	var t := (-b + sqrt(disc)) / (2.0 * a)
	return inside + d * clampf(t, 0.0, 1.0)


static func _sag(x: float, z: float, sigma: float) -> float:
	var r2 := x * x + z * z
	return -DIP_DEPTH * exp(-r2 / (2.0 * sigma * sigma))


## Deploy (from the defensive slot): lob the ball out along the facing. The
## landing point rides the terrain — probed now, so a well thrown at a mesa
## parks on top of the aim line's world, not inside it.
func activate() -> void:
	if not _tinted:
		_tinted = true
		var c := ArtPipeline.body_color(body)
		_grid_mat.albedo_color = Color(c.r, c.g, c.b, 0.4)
		_core_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.25)  # bright and named — visible in flight
	var fwd := -body.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	_from = body.global_position
	_to = _from + fwd * Tuning.gravity_well_range
	_to.y = _park_height(_to)
	_release_props()          # a recycled well lets its old catch go first
	_lob_t = Tuning.gravity_well_lob_s
	_pull_t = 0.0
	_grid.visible = false     # only the ball flies; the sheet unrolls on park
	_core.position = Vector3.ZERO
	_root.global_position = _from
	_root.visible = true
	Sfx.play("special", _from, 0.7)


func _physics_process(delta: float) -> void:
	_run_falls(delta)
	if _lob_t > 0.0:
		# the visible lob: a flat throw with a shallow arc, easing to a stop
		_lob_t = maxf(_lob_t - delta, 0.0)
		var x := 1.0 - _lob_t / maxf(Tuning.gravity_well_lob_s, 0.001)
		var eased := 1.0 - (1.0 - x) * (1.0 - x)
		var at := _from.lerp(_to, eased)
		at.y += sin(PI * eased) * 3.0
		_root.global_position = at
		if _lob_t <= 0.0:
			# park: the sheet unrolls at UFO height, the mass drops into the dip
			_root.global_position = _to
			_grid.visible = true
			_core.position = Vector3(0.0, -DIP_DEPTH, 0.0)
			_pull_t = Tuning.gravity_well_s
			Sfx.play("special", _to, 0.55)   # the well OPENS — pitched under the throw
		return
	if _pull_t <= 0.0:
		return
	_pull_t = maxf(_pull_t - delta, 0.0)
	if _pull_t <= 0.0:
		_root.visible = false
		_release_props()
		return
	var centre := _root.global_position
	_pull_saucers(centre, delta)
	_pull_props(centre, delta)


func _process(_delta: float) -> void:
	# the sheet breathes a little while open, and thins out over its last
	# half-second so the cut isn't a pop. No spin: a spinning grid reads as a
	# gadget; a still sheet reads as geometry, which is the joke.
	if not _root.visible or _pull_t <= 0.0:
		return
	var breathe := 0.34 + 0.10 * sin(Time.get_ticks_msec() * 0.004)
	_grid_mat.albedo_color.a = breathe * clampf(_pull_t / 0.5, 0.0, 1.0)


## Saucers: dragged through the shove channel — the same no-control-loss rule
## as every knockback. NO owner exemption (2026-07-31 round 3): fly too close
## to your own well and it takes you too. A wrecked hull is already cargo.
func _pull_saucers(centre: Vector3, delta: float) -> void:
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		var to_c := centre - e.global_position
		to_c.y = 0.0     # saucers hold their own hover — the drag is horizontal
		var d := to_c.length()
		if d > Tuning.gravity_well_radius or d < 1.0:
			continue
		if e.has_method("apply_shove"):
			e.apply_shove(to_c / d * Tuning.gravity_well_pull * delta)


## Props: drawn straight in, full 3D — the floating ball of cows and pickups IS
## the spectacle. Objects stop on a small shell around the point so they
## cluster instead of stacking; mid-abduction objects (out of the group) are
## the beam's business, not ours.
func _pull_props(centre: Vector3, delta: float) -> void:
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or not is_instance_valid(a3):
			continue
		var to_c := centre - a3.global_position
		var d := to_c.length()
		if d > Tuning.gravity_well_radius:
			continue
		_falling.erase(a3)     # re-caught mid-fall — back into the ball
		if d <= SETTLE_DIST:
			continue
		var step: float = minf(Tuning.gravity_well_prop_pull * delta, d - SETTLE_DIST)
		a3.global_position += to_c / d * step


## The well died (or was recycled): everything hanging in the ball falls back
## to the terrain — a real drop, never a snap (2026-07-31 user spec: "after it
## wears off, any ground items that have been sucked up should fall").
func _release_props() -> void:
	if not _root.visible:
		return  # fresh deploy / nothing was ever caught
	var centre := _root.global_position
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or not is_instance_valid(a3):
			continue
		if centre.distance_to(a3.global_position) <= Tuning.gravity_well_radius \
				and not _on_ground(a3):
			_falling[a3] = 0.0


func _run_falls(delta: float) -> void:
	if _falling.is_empty():
		return
	var done: Array = []
	for a3 in _falling:
		if not is_instance_valid(a3) or not a3.is_in_group("abductable"):
			done.append(a3)   # freed, or a beam took it mid-fall
			continue
		_falling[a3] += FALL_GRAVITY * delta
		a3.global_position.y -= _falling[a3] * delta
		var ground := _ground_y(a3)
		if not is_nan(ground) and a3.global_position.y <= ground + 0.02:
			a3.global_position.y = ground + 0.02
			done.append(a3)
	for a3 in done:
		_falling.erase(a3)


func _on_ground(a3: Node3D) -> bool:
	var ground := _ground_y(a3)
	return not is_nan(ground) and a3.global_position.y <= ground + 0.5


func _ground_y(a3: Node3D) -> float:
	var query := PhysicsRayQueryParameters3D.create(
			a3.global_position + Vector3.UP * 1.0,
			a3.global_position + Vector3.DOWN * 120.0)
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


## Where the thrown ball parks: hover height above whatever terrain is at the
## landing point (probed from high above, so mesas read as ground, not walls).
func _park_height(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(
			Vector3(at.x, at.y + 60.0, at.z), Vector3(at.x, at.y - 120.0, at.z),
			0xFFFFFFFF, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return (hit.position.y + Tuning.hover_height) if hit else at.y
