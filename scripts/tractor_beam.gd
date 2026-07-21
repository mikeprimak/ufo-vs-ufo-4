extends Node3D
## Auto tractor beam (GAME_SPEC §6-beam — the signature verb). AUTOMATIC, no
## button: hover over a human and a dwell charge builds — the beam cone fades
## in and widens as it charges — then the pull fires and the figure rises into
## the hull. Analog creep chains grabs down a row (voomp voomp). The dwell is
## the vulnerable moment: you linger, committed. Slipping off a human decays
## the charge rather than hard-resetting it, so a wobbly creep stays forgiving.
## Humans live in the "humans" group — separate from "targets" (never lockable).

signal human_carried(total: int)

const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const RAY_DOWN := 120.0       # ground probe for beam length (same span as the player's)
const CONE_TOP_FRAC := 0.2    # beam mouth radius as a fraction of beam_radius
const DROP_RING_MIN := 3.0    # dropped humans scatter this far around the wreck...
const DROP_RING_MAX := 7.0    # ...to this far — spread out, grabbable again

var carried := 0

var _charge := 0.0            # dwell-seconds built on _charge_target
var _charge_target: Node3D = null
var _rising := 0              # humans currently in the pull (beam stays lit for them)
var _pulse := 0.0             # grab flash on each completed voomp, decays fast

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
		_charge = 0.0
		_charge_target = null
		_cone.visible = false
		return
	_pulse = maxf(_pulse - delta * 4.0, 0.0)
	if _charge_target != null and not is_instance_valid(_charge_target):
		_charge_target = null
		_charge = 0.0

	var candidate := _find_candidate()
	if candidate != null:
		if candidate != _charge_target:
			_charge_target = candidate  # new human under the beam — dwell restarts
			_charge = 0.0
		_charge += delta
		candidate.feed_beam_charge(clampf(_charge / Tuning.beam_dwell, 0.0, 1.0))
		if _charge >= Tuning.beam_dwell:
			_grab(candidate)
	else:
		_charge = maxf(_charge - Tuning.beam_dwell_decay * delta, 0.0)
		if _charge == 0.0:
			_charge_target = null

	_update_cone(_probe_ground_y())


func _grab(human: Node3D) -> void:
	human.begin_abduct(player)
	human.abducted.connect(_on_human_abducted)
	_rising += 1
	_charge = 0.0
	_charge_target = null


func _on_human_abducted() -> void:
	_rising -= 1
	carried += 1
	_pulse = 1.0
	_update_label()
	GameState.record_abduction(player)  # pool -1, this saucer's score +1
	human_carried.emit(carried)


## Drop-on-wreck (GAME_SPEC §7 — what ties combat to abduction): a wrecked
## saucer spills a fraction of its catch back onto the battlefield, grabbable
## again. Symmetric by design — rivals get the same treatment at 1.8.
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


## Camera hook (playtest call): dwelling/pulling = the camera dips to frame
## the human below — otherwise the grab happens off the bottom of the screen.
func is_engaged() -> bool:
	return _charge_target != null or _rising > 0


## Nearest idle human inside the horizontal catch radius, below the saucer.
func _find_candidate() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var p := player.global_position
	for h in get_tree().get_nodes_in_group("humans"):
		var h3 := h as Node3D
		if h3 == null or h3.global_position.y > p.y - 1.0:
			continue
		var d := Vector2(h3.global_position.x - p.x, h3.global_position.z - p.z).length()
		if d <= Tuning.beam_radius and d < best_d:
			best = h3
			best_d = d
	return best


## Staged visual: faint + narrow the instant a human is under you, widening and
## brightening with charge; full while a grab is in flight; flash on the voomp.
func _update_cone(ground_y: float) -> void:
	var active := _charge_target != null or _rising > 0 or _pulse > 0.0
	if not active or is_nan(ground_y):
		_cone.visible = false
		return
	var frac := 1.0 if _rising > 0 else clampf(_charge / Tuning.beam_dwell, 0.0, 1.0)
	var length := maxf(global_position.y - ground_y, 0.1)
	var radius := Tuning.beam_radius * lerpf(0.45, 1.0, frac)
	_cone.visible = true
	_cone.scale = Vector3(radius, length, radius)
	_cone.position = Vector3(0.0, -length * 0.5, 0.0)
	_cone_mat.albedo_color.a = lerpf(0.10, 0.28, frac) + 0.30 * _pulse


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
