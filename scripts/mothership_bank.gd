extends Node3D
## THE ROVING MOTHERSHIP BANK (H2 — HARVEST_SPEC §3). The one shared bank:
## a beam column drifting slowly over the arena that every saucer must fly
## into to convert its cargo hold into score (and, from H3, health). The
## mothership itself is ABOVE THE TOP OF THE SCREEN (user ruling) — there is
## no body, nothing to collide with; what you fly into is the column, at any
## altitude, and the shaft of light visible over terrain from anywhere IS the
## navigation. No waypoint marker, no off-screen arrow.
##
## The column FX are lifted from mothership_strike.gd — the strike item is
## CANCELLED (§3.1, user ruling: "cancel the weapon and use the visuals") and
## that reuse is what keeps a beam-from-above unambiguous: it can only mean
## the bank now. Colour is NEUTRAL (§3.4) — the bank belongs to everyone.
##
## Uploading (§3.3, user ruling): a saucer inside bank_radius with cargo loses
## one specimen per bank_upload_interval, each riding the beam up and off the
## screen as a visible riser. Six cargo takes three times as long as two — the
## greedy player's exposure scales itself. Leaving the column keeps the
## remainder; cargo can never be swiped AT the bank, only interrupted.
## Code-built FX, unshaded, no lights (PERFORMANCE.md).

const CORE_FRAC := 0.45        # hot core radius as a fraction of the sheath
const NEUTRAL := Color(0.78, 0.86, 1.0)   # pale cool white — nobody's identity
const DRIFT_FRAC := 0.62       # lissajous extent as a fraction of arena_radius
const DRIFT_A := 0.61          # the two incommensurate axis rates — the path
const DRIFT_B := 0.83          # never repeats, reads organic, needs no pathing
const RISER_TIME := 1.4        # s a specimen takes to ride the column up
const RISER_TOP := 60.0        # u a riser climbs before it has fully faded

var _t := 0.0                  # drift clock
var _timers := {}              # saucer instance id → countdown to next upload
var _risers: Array = []        # live risers: { "mesh": MeshInstance3D, "t": float }

## The arena's elevation function — the column stands on the LAND, never on
## whatever the drift happens to be passing over (see _ground_y).
var _terrain: Node = null
var _terrain_looked_up := false

var _sheath: MeshInstance3D
var _sheath_mat: StandardMaterial3D
var _core: MeshInstance3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _riser_mesh: SphereMesh    # shared mesh; each riser gets its own material
var _hum: AudioStreamPlayer3D = null
var _hum_anchor: Node3D


func _ready() -> void:
	# sheath + core + ground ring — the strike's column, in neutral dress
	_sheath_mat = StandardMaterial3D.new()
	_sheath_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sheath_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sheath_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_sheath_mat.albedo_color = Color(NEUTRAL.r, NEUTRAL.g, NEUTRAL.b, 0.22)
	var sheath_mesh := CylinderMesh.new()
	sheath_mesh.top_radius = 1.0
	sheath_mesh.bottom_radius = 1.0
	sheath_mesh.height = 1.0
	sheath_mesh.radial_segments = 16
	sheath_mesh.rings = 1
	sheath_mesh.material = _sheath_mat
	_sheath = MeshInstance3D.new()
	_sheath.mesh = sheath_mesh
	_sheath.top_level = true
	_sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheath)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.4)
	var core_mesh := CylinderMesh.new()
	core_mesh.top_radius = CORE_FRAC
	core_mesh.bottom_radius = CORE_FRAC
	core_mesh.height = 1.0
	core_mesh.radial_segments = 12
	core_mesh.rings = 1
	core_mesh.material = core_mat
	_core = MeshInstance3D.new()
	_core.mesh = core_mesh
	_core.top_level = true
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(NEUTRAL.r, NEUTRAL.g, NEUTRAL.b, 0.35)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.8
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	ring_mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	_riser_mesh = SphereMesh.new()
	_riser_mesh.radius = 0.55
	_riser_mesh.height = 1.1

	# the big-beam hum, permanent — the column never turns off. Same voice as
	# the abduction hum an octave down (the strike's trick), positional, so the
	# bank SOUNDS like the bank long before you can read it.
	_hum_anchor = Node3D.new()
	_hum_anchor.top_level = true
	add_child(_hum_anchor)
	_hum = Sfx.attach_loop(_hum_anchor, "beam_loop")
	_hum.pitch_scale = 0.6
	_hum.play()


func _physics_process(delta: float) -> void:
	_drift(delta)
	_place_column()
	_serve_depositors(delta)
	_step_risers(delta)


## Slow lissajous over the arena at fixed altitude (§3.2) — deterministic, no
## pathing, no collision (nothing is up there to hit), reads organic because
## the two axis rates never sync. bank_drift_speed scales the whole clock;
## crossable by design — a bank you can never reach is a broken loop.
func _drift(delta: float) -> void:
	_t += delta * Tuning.bank_drift_speed
	var r := Tuning.arena_radius * DRIFT_FRAC
	global_position = Vector3(sin(_t * DRIFT_A) * r, 0.0, sin(_t * DRIFT_B + 1.7) * r)


## THE COLUMN STANDS ON THE GROUND, NOT ON THE ROOFS (2026-08-10 user report:
## "if it hits a building, it goes up on the building… the edges, which would
## naturally go down around the sides of the building, are elevated up off the
## ground"). The old base was ONE downward ray from the centre, so any solid it
## landed on — a hangar, a barn, a container stack — jacked the whole 12u disc
## up to that roof, ring and all, and the light stopped at the rooftop instead
## of pouring down past it.
##
## Two changes, one idea: sample the LAND (`ground_height`, which knows nothing
## about props) rather than raycasting whatever is in the way, and sample the
## RIM as well as the centre, taking the LOWEST. A beam is a shaft of light — it
## should reach the deepest ground it touches and let buildings stand inside it,
## which is also the failure that reads best: sinking a hand's width into a rise
## is invisible, floating a body-length over flat ground is the complaint above.
func _place_column() -> void:
	var gy := _base_y()
	var top := Tuning.bank_altitude
	var centre := Vector3(global_position.x, gy + top * 0.5, global_position.z)
	_sheath.global_position = centre
	_sheath.scale = Vector3(Tuning.bank_radius, top, Tuning.bank_radius)
	_core.global_position = centre
	_core.scale = Vector3(Tuning.bank_radius, top, Tuning.bank_radius)
	_ring.global_position = Vector3(global_position.x, gy + 0.4, global_position.z)
	_ring.scale = Vector3(Tuning.bank_radius, 2.0, Tuning.bank_radius)
	# the ring breathes gently — an invitation, not the strike's warning throb
	_ring_mat.albedo_color.a = 0.28 + 0.10 * sin(Time.get_ticks_msec() * 0.0025)
	_hum_anchor.global_position = _ring.global_position


## Every saucer inside the column with cargo uploads one specimen per
## bank_upload_interval. Per-saucer timers so simultaneous bankers each keep
## their own cadence; leaving the radius drops the timer AND keeps the
## remainder — bail with a partial score, or hold the beam and eat the damage.
func _serve_depositors(delta: float) -> void:
	var seen := {}
	for c in GameState.combatants():
		var s := c as Node3D
		if s == null or not is_instance_valid(s):
			continue
		if s.has_method("is_wrecked") and s.is_wrecked():
			continue
		if s.has_method("is_stunned") and s.is_stunned():
			continue
		var hold: Node = s.get_node_or_null("CargoHold")
		if hold == null or hold.count <= 0:
			continue
		var flat := Vector2(s.global_position.x - global_position.x,
				s.global_position.z - global_position.z)
		if flat.length() > Tuning.bank_radius:
			continue
		var id := s.get_instance_id()
		seen[id] = true
		# first upload comes one full interval after entering — the pause reads
		# as the mothership noticing you, and quick fly-throughs bank nothing
		var left: float = _timers.get(id, Tuning.bank_upload_interval)
		left -= delta
		if left <= 0.0:
			left = Tuning.bank_upload_interval
			var worth: int = hold.take_one()   # the specimen's banked worth (H7)
			if worth > 0:
				_upload_one(s, worth)
		_timers[id] = left
	for id in _timers.keys():
		if not seen.has(id):
			_timers.erase(id)  # stepped out — cadence resets, remainder kept


## One specimen leaves the saucer and rides the beam up off the screen —
## the visible transaction (§3.3). A tiny unshaded mote, code-built, freed at
## the top. The voomp run climbs per saucer, so a full unload is audibly a
## rising scale — the abduction sound played back the other way.
##
## H3: the upload is also the SCORE and the game's ONLY HEAL (§4, user-ruled
## and re-affirmed): `worth` points banked and worth × bank_heal_per_specimen
## hp — worth is 1 for everything but the scientist (H7, §8), who banks and
## heals as the several specimens he is worth. A sip keeps you alive, a feast
## wins the match, and the wounded are pulled toward the most predictable
## place on the map.
func _upload_one(s: Node3D, worth := 1) -> void:
	GameState.record_bank(s, worth)
	if s.has_method("heal"):
		s.heal(Tuning.bank_heal_per_specimen * float(worth))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	var m := MeshInstance3D.new()
	m.mesh = _riser_mesh
	m.material_override = mat
	m.top_level = true
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = s.global_position + Vector3.UP * 0.5
	# the scientist's mote rides up visibly bigger — a rich upload LOOKS rich
	m.scale = Vector3.ONE * (1.0 + 0.3 * float(mini(worth, 7) - 1))
	_risers.append({"mesh": m, "t": 0.0, "from": m.global_position})
	Sfx.voomp(s, s.global_position)


func _step_risers(delta: float) -> void:
	for i in range(_risers.size() - 1, -1, -1):
		var r: Dictionary = _risers[i]
		r["t"] += delta / RISER_TIME
		var t: float = r["t"]
		if t >= 1.0:
			(r["mesh"] as MeshInstance3D).queue_free()
			_risers.remove_at(i)
			continue
		var m := r["mesh"] as MeshInstance3D
		var from: Vector3 = r["from"]
		# accelerate upward while easing toward the column's (drifting) centre
		var rise := t * t
		m.global_position = Vector3(
				lerpf(from.x, global_position.x, minf(t * 2.0, 1.0)),
				from.y + RISER_TOP * rise,
				lerpf(from.z, global_position.z, minf(t * 2.0, 1.0)))
		var mat := m.material_override as StandardMaterial3D
		mat.albedo_color.a = 0.9 * (1.0 - t * t)


## Lowest land under the disc: the centre plus RIM_SAMPLES points around the
## rim. Pure arithmetic when the arena exposes ground_height (every one of ours
## does), so the whole thing costs less than the single ray it replaced.
const RIM_SAMPLES := 8

func _base_y() -> float:
	var lowest := _ground_y(global_position)
	var r := Tuning.bank_radius
	for i in RIM_SAMPLES:
		var a := TAU * float(i) / float(RIM_SAMPLES)
		lowest = minf(lowest, _ground_y(global_position
				+ Vector3(cos(a) * r, 0.0, sin(a) * r)))
	return lowest


## The LAND at a point. The arena's own elevation function is the authority —
## it describes terrain and nothing else, which is exactly the question here.
## The ray is only the fallback for a scene with no arena above us (test beds);
## it can still be fooled by a prop, and that is acceptable there.
func _ground_y(at: Vector3) -> float:
	if not _terrain_looked_up:
		_terrain_looked_up = true
		var n: Node = get_parent()
		while n != null:
			if n.has_method("ground_height"):
				_terrain = n
				break
			n = n.get_parent()
	if _terrain != null:
		return _terrain.ground_height(at.x, at.z)
	var query := PhysicsRayQueryParameters3D.create(
			Vector3(at.x, 90.0, at.z), Vector3(at.x, -120.0, at.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else 0.0
