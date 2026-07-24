extends Node3D
## Auto tractor beam — brawler pivot (ABDUCTION_ECONOMY_SPEC_V2 §1/§4).
## AUTOMATIC, no button, NO DWELL: flying over anything abductable fires the
## beam instantly at ANY speed — capture is immediate, then the object is drawn
## up into the hull over ~beam_transit_time (~1s). That in-transit second is
## LOAD-BEARING: it is the abduction swipe's steal window (WEAPONS_SPEC §4,
## built at 3.2). The beam visual is transient — lit only while something is
## in transit, so it reads as an event, not a state.
## Abductables opt in via the "abductable" group (most of the world is NOT).

signal human_carried(total: int)

const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const RAY_DOWN := 120.0       # ground probe for beam length (same span as the player's)
const CONE_TOP_FRAC := 0.2    # beam mouth radius as a fraction of the capture radius
const DROP_RING_MIN := 3.0    # dropped humans scatter this far around the wreck...
const DROP_RING_MAX := 7.0    # ...to this far — spread out, grabbable again

var carried := 0

var _rising := 0              # objects currently in transit (beam stays lit for them)
var _pulse := 0.0             # flash on capture and on each completed voomp, decays fast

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
	_update_cone(_probe_ground_y())


## Instant capture — begin_abduct pulls the object out of the "abductable"
## group, so a grab can never double-fire even with several beams overhead.
func _grab(obj: Node3D) -> void:
	obj.begin_abduct(player)
	obj.abducted.connect(_on_abducted)
	_rising += 1
	_pulse = maxf(_pulse, 0.6)  # capture flash — one blink per object, reads on a strafing run


func _on_abducted() -> void:
	_rising -= 1
	carried += 1
	_pulse = 1.0
	_update_label()
	GameState.record_abduction(player)  # pool -1, this saucer's score +1
	human_carried.emit(carried)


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
func is_engaged() -> bool:
	return _rising > 0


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
	var active := _rising > 0 or _pulse > 0.0
	if not active or is_nan(ground_y):
		_cone.visible = false
		return
	var length := maxf(global_position.y - ground_y, 0.1)
	var radius := Tuning.beam_capture_radius
	_cone.visible = true
	_cone.scale = Vector3(radius, length, radius)
	_cone.position = Vector3(0.0, -length * 0.5, 0.0)
	_cone_mat.albedo_color.a = (0.26 if _rising > 0 else 0.10) + 0.30 * _pulse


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
