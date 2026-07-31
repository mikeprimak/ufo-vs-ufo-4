extends Node
## Gravity Well — defensive slot item (2026-07-31 user spec): lobbed out in
## front about 20 saucer-lengths (gravity_well_range), where it STOPS and hangs,
## and for gravity_well_s drags everything nearby — other saucers, humans, cows,
## vehicles, tanks — toward its point like a black hole, so they aggregate in a
## ball. The OWNER is exempt: it is an escape/disruption tool, you fly away from
## the knot you just tied.
##
##   · SAUCERS are pulled through the shove channel (apply_shove per tick), so
##     the drag fights their stick without ever taking it away — the same
##     no-control-loss contract every knockback in the game honours. Strong
##     enough to drag a fight off you; a full-speed run can still climb out.
##   · PROPS (the "abductable" group) have no physics to fight with — they are
##     drawn straight in and hang clustered around the point until the well
##     dies, then FALL back to the terrain (never a teleport).
## One well per owner: a re-deploy recycles it. Code-built, pooled, no lights
## (PERFORMANCE.md): a dark core, an additive halo in the owner's identity
## colour, and a spinning accretion ring.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const CORE_RADIUS := 1.1
const HALO_SCALE := 2.6
const RING_RADIUS := 3.2
const RING_SPIN_DEG := 220.0   # °/s — the swirl that says "things fall in here"
const SETTLE_DIST := 1.4       # props stop this far from the point — a ball, not a singularity
const FALL_GRAVITY := 26.0     # matches wreck_gravity: released props drop believably

var _lob_t := 0.0              # > 0 = ball in flight
var _pull_t := 0.0             # > 0 = the well is open
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _tinted := false
var _falling := {}             # prop -> fall speed; released props dropping back to earth

var _root: Node3D
var _halo_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	_root = Node3D.new()
	_root.top_level = true
	_root.visible = false
	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = CORE_RADIUS
	core_mesh.height = CORE_RADIUS * 2.0
	core_mesh.radial_segments = 12
	core_mesh.rings = 6
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(0.02, 0.02, 0.04)   # the hole itself: near-black in any palette
	core_mesh.material = core_mat
	core.mesh = core_mesh
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(core)
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo_mat.albedo_color = Color(1, 1, 1, 0.22)
	var halo := MeshInstance3D.new()
	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = CORE_RADIUS * HALO_SCALE
	halo_mesh.height = CORE_RADIUS * HALO_SCALE * 2.0
	halo_mesh.radial_segments = 12
	halo_mesh.rings = 6
	halo_mesh.material = _halo_mat
	halo.mesh = halo_mesh
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(halo)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(1, 1, 1, 0.35)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.72
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	ring_mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.scale = Vector3(RING_RADIUS, 1.0, RING_RADIUS)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_ring)
	add_child(_root)


## Deploy (from the defensive slot): lob the ball out along the facing. The
## landing point rides the terrain — probed now, so a well thrown at a mesa
## parks on top of the aim line's world, not inside it.
func activate() -> void:
	if not _tinted:
		_tinted = true
		var c := ArtPipeline.body_color(body)
		_halo_mat.albedo_color = Color(c.r, c.g, c.b, 0.22)
		_ring_mat.albedo_color = Color(c.r, c.g, c.b, 0.35)
	var fwd := -body.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	_from = body.global_position
	_to = _from + fwd * Tuning.gravity_well_range
	_to.y = _park_height(_to)
	_release_props()          # a recycled well lets its old catch go first
	_lob_t = Tuning.gravity_well_lob_s
	_pull_t = 0.0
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
			_root.global_position = _to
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


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_ring.rotate_y(deg_to_rad(RING_SPIN_DEG) * delta)
	# the well breathes while open; the halo dims out over the last half-second
	var a := 0.22
	if _pull_t > 0.0:
		a = (0.22 + 0.10 * sin(Time.get_ticks_msec() * 0.012)) \
				* clampf(_pull_t / 0.5, 0.0, 1.0)
	_halo_mat.albedo_color.a = a


## Saucers: dragged through the shove channel — the same no-control-loss rule
## as every knockback. The owner is exempt; a wrecked hull is already cargo.
func _pull_saucers(centre: Vector3, delta: float) -> void:
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or e == body or not is_instance_valid(e):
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
## to the terrain — a real drop, never a snap.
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
