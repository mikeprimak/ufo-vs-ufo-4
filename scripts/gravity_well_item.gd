extends Node
## Gravity Well — defensive slot item (2026-07-31 user spec): lobbed out in
## front about 20 saucer-lengths (gravity_well_range), where it STOPS and hangs,
## and for gravity_well_s drags everything nearby — other saucers, humans, cows,
## vehicles, tanks — toward its point like a black hole, so they aggregate in a
## ball. THE OWNER IS CAUGHT TOO if they fly too close (2026-07-31 round 3 user
## ruling — supersedes the owner exemption): gravity doesn't check who paid for
## it. Throw it and leave.
##
##   · SAUCERS are YANKED (2026-07-31 round 5, supersedes the shove-channel
##     version): a positional drag above max speed, so nobody climbs out until
##     the well dies. Yaw is never written — you keep your facing, and facing IS
##     the aim. See _pull_saucers for why this one gets the exception.
##   · PROPS (the "abductable" group) have no physics to fight with — they
##     SPIRAL in, orbiting the point as they close, hang clustered around it
##     until the well dies, then FALL back to the terrain (never a teleport).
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
const SAUCER_SETTLE := 4.0     # ...and saucers this far: close enough that the fight is forced,
                               # far enough that six hulls at the centre aren't inside each other
const FALL_GRAVITY := 26.0     # matches wreck_gravity: released props drop believably
## 2026-07-31 round 4 (user: "deploy from the centre — the visual starts in the
## centre of the bomb then grows outwards over say 0.2 sec; right now it just
## 'appears', it's a bit out of world"). The sheet used to switch on at full
## 25u the instant the ball parked, which is the one thing a mass warping
## spacetime cannot do: it has to PROPAGATE. Scaling the whole grid node from a
## seed at the centre gets that for free and keeps the one-draw-call ArrayMesh —
## and because the funnel's depth is baked into the vertices, the dip deepens as
## the sheet widens, which is exactly how the mass should look settling in.
const BLOOM_S := 0.2           # s the sheet takes to unroll from the core outward
const BLOOM_SEED := 0.05       # scale it starts at — a point, not a plate

var _lob_t := 0.0              # > 0 = ball in flight
var _bloom_t := 0.0            # > 0 = the sheet is still unrolling
var _pull_t := 0.0             # > 0 = the well is open
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _tinted := false
var _spin_dir := 1.0           # which way this well's whirlpool turns — rolled per deploy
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
	_spin_dir = 1.0 if randf() < 0.5 else -1.0
	_lob_t = Tuning.gravity_well_lob_s
	_pull_t = 0.0
	_bloom_t = 0.0            # a recycled well re-unrolls from scratch on its next park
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
			# park: the sheet unrolls from the ball outward, at UFO height
			_root.global_position = _to
			_grid.visible = true
			_bloom_t = BLOOM_S
			_apply_bloom(BLOOM_SEED)
			_pull_t = Tuning.gravity_well_s
			Sfx.play("special", _to, 0.55)   # the well OPENS — pitched under the throw
		return
	if _pull_t <= 0.0:
		return
	if _bloom_t > 0.0:
		_bloom_t = maxf(_bloom_t - delta, 0.0)
		# ease-out: the warp races out of the core and settles at the rim
		var x := 1.0 - _bloom_t / BLOOM_S
		_apply_bloom(lerpf(BLOOM_SEED, 1.0, 1.0 - (1.0 - x) * (1.0 - x)))
	_pull_t = maxf(_pull_t - delta, 0.0)
	if _pull_t <= 0.0:
		# ⚑ RELEASE BEFORE HIDING (fixed 2026-07-31 — user: "cars that get sucked
		# into the gravity well are not falling back to earth when it wears off").
		# _release_props() guards on `_root.visible` (it means "was a well ever
		# open here"), and this used to clear that flag first — so the natural
		# expiry path released NOTHING and the whole catch hung in mid-air until
		# something else touched it. Only the recycle path (activate()) worked,
		# because there the flag is still set from the previous well.
		_release_props()
		_root.visible = false
		return
	var centre := _root.global_position
	_pull_saucers(centre, delta)
	_pull_props(centre, delta)


## The sheet at bloom fraction `s`: the grid scales out of the centre and the
## mass rides the bottom of the funnel the whole way down, because the sag is
## baked into the vertices and scales with them.
func _apply_bloom(s: float) -> void:
	_grid.scale = Vector3.ONE * s
	_core.position = Vector3(0.0, -DIP_DEPTH * s, 0.0)


func _process(_delta: float) -> void:
	# the sheet breathes a little while open, and thins out over its last
	# half-second so the cut isn't a pop. No spin: a spinning grid reads as a
	# gadget; a still sheet reads as geometry, which is the joke.
	if not _root.visible or _pull_t <= 0.0:
		return
	var breathe := 0.34 + 0.10 * sin(Time.get_ticks_msec() * 0.004)
	# the unroll fades up as it spreads — a warp arriving, not a decal switching on
	var bloom := 1.0 - _bloom_t / BLOOM_S
	_grid_mat.albedo_color.a = breathe * clampf(_pull_t / 0.5, 0.0, 1.0) \
			* clampf(bloom, 0.0, 1.0)


## Saucers: YANKED, not nudged (2026-07-31 user ruling — "make the gravity well
## much stronger; it should yank objects to its centre, including UFOs, and they
## should not be able to resist, only to change their orientation, but not to
## pull away until it is over"). This is the one deliberate exception to the
## no-control-loss contract every other knockback in the game honours, and it is
## exactly the exception the user named: YAW IS UNTOUCHED, so facing — which IS
## the aim (AIMING_SPEC §3) — is still yours the whole time. You can turn, you can
## shoot, you can pick your fight; you just can't leave. That makes the well the
## only weapon in the set that creates a forced engagement, which is what a black
## hole is for.
##
## Mechanically it is a positional drag at gravity_well_saucer_yank, comfortably
## ABOVE max_move_speed, so full stick away from the centre still loses ground —
## "cannot resist" has to be true, not merely hard. Routed through
## move_and_collide rather than a raw position write so the drag can't post a
## saucer through a mesa. NO owner exemption (round 3): fly too close to your own
## well and it takes you too. A wrecked hull is already cargo.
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
		if d > Tuning.gravity_well_radius or d <= SAUCER_SETTLE:
			continue
		var dir := to_c / d
		var step: float = minf(Tuning.gravity_well_saucer_yank * delta, d - SAUCER_SETTLE)
		var cb := e as CharacterBody3D
		if cb != null:
			cb.move_and_collide(dir * step)
		else:
			e.global_position += dir * step


## Props: they ORBIT IN, they don't fall in a straight line (2026-07-31 user
## spec: "items stuck in a gravity well should gradually orbit the centre; they
## should spiral inwards towards the centre, like a real object would"). Straight
## radial drag was reading as a magnet — every cow on its own private rail,
## arriving and stopping. A spiral is what makes the sheet's physics-demo joke
## land: the mass warps space, and everything that falls in has angular momentum.
##
## Two components per tick, both cheap:
##   · INWARD at gravity_well_prop_pull (deliberately SLOW now — the old 14 u/s
##     covered the whole radius before a prop could complete a quarter turn, so
##     there was nothing to see);
##   · TANGENTIAL as a rotation of the offset about the well's vertical axis, at
##     a fixed linear speed — so angular rate RISES as the radius shrinks, which
##     is the whole visual signature of an orbit decaying. Clamped, or the last
##     units before the ball strobe.
## One direction per well, rolled on deploy: mixed directions read as debris,
## one direction reads as a whirlpool. Objects settle on a small shell so they
## cluster instead of stacking; mid-abduction objects (out of the group) are the
## beam's business, not ours.
func _pull_props(centre: Vector3, delta: float) -> void:
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or not is_instance_valid(a3):
			continue
		var off := a3.global_position - centre
		var d := off.length()
		if d > Tuning.gravity_well_radius:
			continue
		_falling.erase(a3)     # re-caught mid-fall — back into the ball
		if d > SETTLE_DIST:
			var step: float = minf(Tuning.gravity_well_prop_pull * delta, d - SETTLE_DIST)
			off *= (d - step) / d
		var spin: float = clampf(Tuning.gravity_well_orbit / maxf(off.length(), 0.5),
				0.0, Tuning.gravity_well_orbit_max)
		off = off.rotated(Vector3.UP, spin * delta * _spin_dir)
		a3.global_position = centre + off
		# THE CROWD'S CONTRACT (human.gd hold_still, 2026-08-10): abductables
		# walk and ground-snap themselves now, so while the ball owns this one's
		# position it has to be told to stand down — otherwise its own snap
		# yanks it back to the terrain every few frames and the well never
		# manages to lift anything.
		if a3.has_method("hold_still"):
			a3.hold_still()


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
		if a3.has_method("hold_still"):
			a3.hold_still()   # the fall owns it too, right down to the landing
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
