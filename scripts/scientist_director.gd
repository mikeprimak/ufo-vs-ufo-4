extends Node3D
## THE SCIENTIST DIRECTOR (H7 — HARVEST_SPEC §8): runs the match's three
## escalating contests. At `scientist_spawn_fracs` of the match a scientist
## worth `scientist_values[n]` cargo appears at one of the arena's candidate
## sites — the site LIGHTS UP (a warm beacon column: the harvest's rule of
## light is that warmth sits on what you are there to take), a banner names
## the district, and a couple of shotgunners guard the grab so whoever commits
## arrives into the fight weaker.
##
## Location is announced ONLY at spawn and varied per spawn — telegraphed in
## advance, everyone parks there early and normal play stops (§8). The spawn
## roll is deliberately UNSEEDED: the arena build is deterministic, the
## contest must not be.
##
## The director also owns the CARRIER TELL: whoever's hold contains the
## scientist wears a bright warm marker over the hull, so the whole lobby
## knows who has it all the way home — that visibility is what converts the
## spawn from a coinflip into an escort drama. Instanced per arena (like the
## bank), fed `sites` by the arena builder.

const SCIENTIST_SCENE := preload("res://scenes/ground/scientist.tscn")
const SHOTGUNNER_SCENE := preload("res://scenes/ground/shotgunner.tscn")
const WARM := Color(1.0, 0.9, 0.6)     # the pickup-warm family — nobody's identity
const BEACON_RADIUS := 6.0
const BEACON_HEIGHT := 70.0
const BEACON_LINGER := 30.0            # u — beacon dies once the scientist is this far gone

var sites: Array[Dictionary] = []      # {at: Vector2, label: String} — set by the arena
## H9: arenas that author no sites get them DERIVED from their respawn pads —
## open ground by construction, one per district edge, already placed in every
## arena. `label_fn` (the arena's static district_at) names the banner.
var label_fn := Callable()

var _next := 0                         # which of the scientist_spawns fires next
var _last_site := -1                   # never the same site twice running
var _live: Node3D = null               # the scientist currently on the ground
var _site_at := Vector3.ZERO
var _beacon: Node3D = null
var _beacon_mats: Array[StandardMaterial3D] = []
var _tells := {}                       # saucer instance id → marker Node3D
var _t := 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	if GameState.match_running and _next < Tuning.scientist_spawns:
		_ensure_sites()
		if not sites.is_empty():
			var frac := 1.0 - GameState.match_time_left / maxf(Tuning.match_time, 0.001)
			if frac >= float(Tuning.scientist_spawn_fracs[_next]):
				_spawn(_next)
				_next += 1
	_update_beacon()
	_update_tells()


## The H9 fallback: no authored sites → the arena's respawn pads, labelled by
## its district_at when provided. Run lazily so the pads exist first.
func _ensure_sites() -> void:
	if not sites.is_empty():
		return
	for m in get_tree().get_nodes_in_group("respawn_point"):
		var m3 := m as Node3D
		if m3 == null:
			continue
		var at := Vector2(m3.global_position.x, m3.global_position.z)
		var label := "THE FIELD"
		if label_fn.is_valid():
			label = String(label_fn.call(at)).to_upper().replace("_", " ")
		sites.append({"at": at, "label": label})


func _spawn(n: int) -> void:
	var i := randi() % sites.size()
	if sites.size() > 1 and i == _last_site:
		i = (i + 1) % sites.size()
	_last_site = i
	var site: Dictionary = sites[i]
	var at2: Vector2 = site["at"]
	_site_at = _snap(Vector3(at2.x, 0.0, at2.y))

	var sci: Node3D = SCIENTIST_SCENE.instantiate()
	sci.worth = int(Tuning.scientist_values[mini(n, Tuning.scientist_values.size() - 1)])
	get_tree().current_scene.add_child(sci)
	sci.global_position = _site_at
	_live = sci

	# the guard detail (§8): a careless grab costs health — existing machinery,
	# ringed around the specimen so any approach vector meets one
	for g in Tuning.scientist_guards:
		var guard: Node3D = SHOTGUNNER_SCENE.instantiate()
		get_tree().current_scene.add_child(guard)
		var a := TAU * (float(g) / maxf(float(Tuning.scientist_guards), 1.0)) \
				+ randf_range(-0.4, 0.4)
		guard.global_position = _snap(_site_at
				+ Vector3(cos(a), 0.0, sin(a)) * randf_range(5.0, 8.0))

	_light_site()
	var label: String = site.get("label", "THE FIELD")
	_announce("SCIENTIST SPOTTED  ·  %s  ·  WORTH %d" % [label, sci.worth])


## The site beacon: a warm additive column + ground ring — the mini cousin of
## the bank's neutral pillar, warm so the two can never be confused. Costs two
## unshaded meshes while a contest is live, nothing otherwise.
func _light_site() -> void:
	_kill_beacon()
	_beacon = Node3D.new()
	_beacon.top_level = true
	add_child(_beacon)
	_beacon.global_position = _site_at
	_beacon_mats.clear()

	var col_mat := StandardMaterial3D.new()
	col_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	col_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	col_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	col_mat.albedo_color = Color(WARM.r, WARM.g, WARM.b, 0.16)
	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = BEACON_RADIUS * 0.55
	col_mesh.bottom_radius = BEACON_RADIUS
	col_mesh.height = BEACON_HEIGHT
	col_mesh.radial_segments = 12
	col_mesh.rings = 1
	col_mesh.material = col_mat
	var col := MeshInstance3D.new()
	col.mesh = col_mesh
	col.position = Vector3(0.0, BEACON_HEIGHT * 0.5, 0.0)
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.add_child(col)
	_beacon_mats.append(col_mat)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = Color(WARM.r, WARM.g, WARM.b, 0.35)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.8
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	ring_mesh.material = ring_mat
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.scale = Vector3(BEACON_RADIUS, 1.5, BEACON_RADIUS)
	ring.position = Vector3(0.0, 0.5, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.add_child(ring)
	_beacon_mats.append(ring_mat)


## The beacon lives while the scientist is still AT the site — grabbed, spilled
## far away, or gone, the light goes out (announced only at spawn, §8: the site
## must not keep advertising a contest that has moved).
func _update_beacon() -> void:
	if _beacon == null:
		return
	var live := is_instance_valid(_live) \
			and _live.global_position.distance_to(_site_at) < BEACON_LINGER
	if not live:
		_kill_beacon()
		return
	var k := 0.5 + 0.5 * sin(_t * 2.4)
	_beacon_mats[0].albedo_color.a = 0.12 + 0.08 * k
	_beacon_mats[1].albedo_color.a = 0.28 + 0.14 * k


func _kill_beacon() -> void:
	if _beacon != null:
		_beacon.queue_free()
		_beacon = null
	_beacon_mats.clear()


## THE CARRIER TELL (§8): a warm beacon orb over whoever's hold contains the
## scientist. Polled — six saucers, one group walk, nothing per-frame beyond a
## scale write. The marker sits on the BODY, not the Visual, so wobble/damage
## repaints never touch it, and it dies with the prize (banked or spilled).
func _update_tells() -> void:
	var seen := {}
	for c in GameState.combatants():
		var s := c as Node3D
		if s == null or not is_instance_valid(s):
			continue
		var hold: Node = s.get_node_or_null("CargoHold")
		if hold == null or not hold.has_prize():
			continue
		var id := s.get_instance_id()
		seen[id] = true
		if not _tells.has(id):
			_tells[id] = _make_tell(s)
		var tell: Node3D = _tells[id]
		var k := 0.5 + 0.5 * sin(_t * 5.0)
		tell.scale = Vector3.ONE * (0.8 + 0.4 * k)
	for id in _tells.keys():
		if not seen.has(id):
			var tell: Node3D = _tells[id]
			if is_instance_valid(tell):
				tell.queue_free()
			_tells.erase(id)


func _make_tell(s: Node3D) -> Node3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(WARM.r, WARM.g, WARM.b, 0.75)
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.6
	orb_mesh.height = 1.2
	orb_mesh.radial_segments = 10
	orb_mesh.rings = 5
	orb_mesh.material = mat
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.12, 2.2, 0.12)
	shaft_mesh.material = mat
	var tell := Node3D.new()
	tell.name = "PrizeTell"
	var orb := MeshInstance3D.new()
	orb.mesh = orb_mesh
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tell.add_child(orb)
	var shaft := MeshInstance3D.new()
	shaft.mesh = shaft_mesh
	shaft.position = Vector3(0.0, -1.4, 0.0)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tell.add_child(shaft)
	s.add_child(tell)
	tell.position = Vector3(0.0, 3.6, 0.0)
	return tell


func _announce(text: String) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p == null:
		return
	var intro: Node = p.get_node_or_null("AimSystem/UI/MatchIntro")
	if intro != null and intro.has_method("announce"):
		intro.announce(text, WARM)


func _snap(pos: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
			Vector3(pos.x, 90.0, pos.z), Vector3(pos.x, -120.0, pos.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(pos.x, hit.position.y + 0.05, pos.z) if hit else pos
