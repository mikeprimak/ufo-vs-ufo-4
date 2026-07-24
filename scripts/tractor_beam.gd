extends Node3D
## Auto tractor beam — brawler pivot (ABDUCTION_ECONOMY_SPEC_V2 §1/§4).
## AUTOMATIC, no button, NO DWELL: flying over anything abductable fires the
## beam instantly at ANY speed — capture is immediate, then the object is drawn
## up into the hull over ~beam_transit_time (~1s). That in-transit second is
## LOAD-BEARING: it is the abduction swipe's steal window (WEAPONS_SPEC §4,
## detected + resolved in this script — see _try_swipe). The beam visual is
## transient — lit only while something is in transit, so it reads as an
## event, not a state.
## Abductables opt in via the "abductable" group (most of the world is NOT).

signal human_carried(total: int)

const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const RAY_DOWN := 120.0       # ground probe for beam length (same span as the player's)
const CONE_TOP_FRAC := 0.2    # beam mouth radius as a fraction of the capture radius
const DROP_RING_MIN := 3.0    # dropped humans scatter this far around the wreck...
const DROP_RING_MAX := 7.0    # ...to this far — spread out, grabbable again

var carried := 0

var _transit: Array[Node3D] = []  # objects currently in transit (beam stays lit; the swipe's loot)
var _pulse := 0.0             # flash on capture, on each completed voomp, and on a swipe, decays fast

var _cone: MeshInstance3D
var _cone_mat: StandardMaterial3D

@onready var player: CharacterBody3D = get_parent()
# null on rivals — the beam is shared by every saucer (1.8), only the player has a HUD
@onready var carried_label: Label = get_node_or_null("../AimSystem/UI/CarriedLabel")


func _ready() -> void:
	# unit cone built in code, staged per-frame by scale + alpha — one unshaded
	# transparent mesh, no lights (PERFORMANCE.md)
	_cone_mat = StandardMaterial3D.new()
	_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_mat.albedo_color = Color(0.45, 1.0, 0.8, 0.0)
	var mesh := CylinderMesh.new()
	mesh.top_radius = CONE_TOP_FRAC
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.material = _cone_mat
	_cone = MeshInstance3D.new()
	_cone.mesh = mesh
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.visible = false
	add_child(_cone)
	_update_label()
	get_node("../Health").died.connect(_on_died)
	GameState.register(player)  # show every saucer on the scoreboard from t=0


func _physics_process(delta: float) -> void:
	if player.is_wrecked():  # beam is dead too; risers already in flight finish on their own
		_cone.visible = false
		return
	_pulse = maxf(_pulse - delta * 4.0, 0.0)
	for obj in _find_captures():
		_grab(obj)
	# mid-dive we neither swipe nor GET swiped — below the plane both ways;
	# without this the freshly-robbed victim steals straight back on the very
	# next tick (the thief is still in range) and the loot ping-pongs forever
	if not _transit.is_empty() and not player.is_swipe_diving():
		_try_swipe()
	_update_cone(_probe_ground_y())


## Instant capture — begin_abduct pulls the object out of the "abductable"
## group, so a grab can never double-fire even with several beams overhead.
func _grab(obj: Node3D) -> void:
	obj.begin_abduct(player)
	obj.abducted.connect(_on_abducted.bind(obj))
	_transit.append(obj)
	_pulse = maxf(_pulse, 0.6)  # capture flash — one blink per object, reads on a strafing run


func _on_abducted(obj: Node3D) -> void:
	_transit.erase(obj)
	carried += 1
	_pulse = 1.0
	_update_label()
	GameState.record_abduction(player)  # pool -1, this saucer's score +1
	human_carried.emit(carried)


## THE ABDUCTION SWIPE (WEAPONS_SPEC §4 — the signature mechanic), detected
## victim-side: while our catch is mid-transit, any other saucer in the same
## space takes it, IF it isn't abducting itself (§4.2 — that case stays a
## normal collision) and isn't mid-dive (it's below the plane; also what stops
## the pair ping-ponging the loot within one pass — a third saucer can still
## hit the thief the moment it surfaces, so re-swipes stay live).
func _try_swipe() -> void:
	var p := player.global_position
	for s in GameState.combatants():
		var thief := s as Node3D
		if thief == null or thief == player or not is_instance_valid(thief):
			continue
		if thief.has_method("is_wrecked") and thief.is_wrecked():
			continue
		if thief.has_method("is_swipe_diving") and thief.is_swipe_diving():
			continue
		if absf(thief.global_position.y - p.y) > Tuning.swipe_height_window:
			continue
		var d := Vector2(thief.global_position.x - p.x,
				thief.global_position.z - p.z).length()
		if d > Tuning.swipe_radius:
			continue
		var thief_beam := thief.get_node_or_null("TractorBeam")
		if thief_beam == null or thief_beam.is_engaged():
			continue  # thief mid-abduction → no steal, normal UFO collision (§4.2)
		_robbed_by(thief_beam, thief)
		return


## Hand the whole in-transit catch to the thief. Their transit restarts (the
## re-inflate + re-suck is the transfer tell), our beam flashes as it dies,
## and the thief plays the automatic dive-under (§4.3 — the primary visual
## tell; sound cue lands with all audio at Phase 6, same as the voomp).
func _robbed_by(thief_beam: Node3D, thief: Node3D) -> void:
	for obj in _transit:
		if not is_instance_valid(obj):
			continue
		obj.abducted.disconnect(_on_abducted.bind(obj))
		thief_beam.receive_stolen(obj)
	_transit.clear()
	_pulse = 1.0  # the robbed flash — your beam blinks out as the loot leaves
	if thief.has_method("swipe_dive"):
		thief.swipe_dive()


## Thief side of the hand-off: adopt the object as if freshly grabbed.
func receive_stolen(obj: Node3D) -> void:
	obj.abducted.connect(_on_abducted.bind(obj))
	_transit.append(obj)
	obj.swipe_to(player)
	_pulse = 1.0  # transfer flash on the receiving beam too (§4.4 readability)


## Drop-on-wreck (GAME_SPEC §7 — what ties combat to abduction): a wrecked
## saucer spills a fraction of its catch back onto the battlefield, grabbable
## again. Symmetric by design — rivals get the same treatment at 1.8.
## (Pool accounting retires at 3.4; the spill itself stays a signature moment.)
func _on_died() -> void:
	var dropped := int(floorf(carried * Tuning.drop_on_wreck_fraction))
	if dropped <= 0:
		return
	carried -= dropped
	GameState.record_drop(player, dropped)  # spilled off this saucer's score, back into the pool
	_update_label()
	for i in dropped:
		var human: Node3D = HUMAN_SCENE.instantiate()
		get_tree().current_scene.add_child(human)
		# spawn AT the wreck and tumble down to the ring — the spill must be
		# SEEN to read as theft bait (playtest call)
		human.global_position = player.global_position
		var angle := randf() * TAU
		var ring := randf_range(DROP_RING_MIN, DROP_RING_MAX)
		var pos := player.global_position \
				+ Vector3(cos(angle) * ring, 0.0, sin(angle) * ring)
		human.begin_drop(_snap_to_ground(pos))


## Dropped humans land ON the terrain wherever the scatter ring put them.
func _snap_to_ground(pos: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
			pos + Vector3.UP * 10.0, pos + Vector3.DOWN * RAY_DOWN)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(pos.x, hit.position.y + 0.02, pos.z) if hit else pos


## Camera hook: something in transit = the camera's brief beam zoom-out.
## Also the swipe's thief test (§4.2): engaged = "currently abducting".
func is_engaged() -> bool:
	return not _transit.is_empty()


## Everything abductable inside the horizontal vacuum radius, below the
## saucer — ALL of them, not the nearest: the greedy beam sweeps a swathe
## on a strafing run (ECONOMY §4).
func _find_captures() -> Array[Node3D]:
	var caught: Array[Node3D] = []
	var p := player.global_position
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or a3.global_position.y > p.y - 1.0:
			continue
		var d := Vector2(a3.global_position.x - p.x, a3.global_position.z - p.z).length()
		if d <= Tuning.beam_capture_radius:
			caught.append(a3)
	return caught


## Transient visual (ECONOMY §11): full-width column while anything is in
## transit, flash on capture and on the voomp, gone otherwise. The elaborate
## treatment (reserved acid-green, decal pool) lands at Phase 6.
func _update_cone(ground_y: float) -> void:
	var active := not _transit.is_empty() or _pulse > 0.0
	if not active or is_nan(ground_y):
		_cone.visible = false
		return
	var length := maxf(global_position.y - ground_y, 0.1)
	var radius := Tuning.beam_capture_radius
	_cone.visible = true
	_cone.scale = Vector3(radius, length, radius)
	_cone.position = Vector3(0.0, -length * 0.5, 0.0)
	_cone_mat.albedo_color.a = (0.26 if not _transit.is_empty() else 0.10) + 0.30 * _pulse


func _probe_ground_y() -> float:
	var from := global_position + Vector3.UP * 1.0
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


func _update_label() -> void:
	if carried_label:
		carried_label.text = "CARRIED %d" % carried
