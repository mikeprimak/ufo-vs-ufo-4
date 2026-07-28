extends Node
## Sniper laser (4.3 — WEAPONS_SPEC §2.5): the long-range execution weapon —
## an aim test converted into a COMMITMENT test. Tap RB to start: the target
## under the nose (the assist mark) is captured, a thin telegraph beam paints
## it for the full 3-2-1 (visible to everyone — that warning is what makes the
## weapon fair), movement drops to ~40%, and the player's camera goes to the
## zoomed forward view (the game's ONE approved camera exception — the chase
## cam reads is_charging()). Tap again to cancel, weapon retained. At zero it
## fires AUTOMATICALLY: if the target stayed inside sniper_hold_cone and kept
## LOS it is obliterated; otherwise the shot fires along the facing and
## MISSES — more honest and more dramatic than fizzling (§2.5). A shield
## absorbs the hit and pops (missile-class rule). One script serves player
## and rival: the rival brain calls try_fire(enemy) instead of tapping.
## Silent until the audio phase, like everything.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const FLASH_TIME := 0.25      # s the fired-beam flash lives
const TELEGRAPH_ALPHA := 0.6
const MUZZLE_OFFSET := 2.0

var _charge_t := 0.0          # > 0 = charging, counts down to the shot
var _target: Node3D = null    # captured at charge start — the painted victim
var _toggle_queued := false
var _flash_t := 0.0
var _tinted := false          # identity paint (2026-07-27) — applied on first charge

var _telegraph: MeshInstance3D
var _telegraph_mat: StandardMaterial3D
var _flash: MeshInstance3D
var _flash_mat: StandardMaterial3D
var _burst: CPUParticles3D
var _burst_mat: StandardMaterial3D
var _count_label: Label = null   # player only — the on-screen 3-2-1

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")
@onready var _aim: Node = get_parent().get_node_or_null("AimSystem")


func _ready() -> void:
	# telegraph: one thin unshaded beam, retinted for the fire flash — both
	# code-built like every FX (PERFORMANCE.md, zero lights)
	_telegraph_mat = StandardMaterial3D.new()
	_telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_mat.albedo_color = Color(1.0, 0.15, 0.15, TELEGRAPH_ALPHA)
	_telegraph = _make_beam(_telegraph_mat, 0.06)
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_mat.albedo_color = Color(1.0, 0.4, 0.3, 0.0)
	_flash = _make_beam(_flash_mat, 0.3)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.35, 0.35, 0.35)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(1.0, 0.35, 0.25)
	burst_mesh.material = _burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 40
	_burst.lifetime = 0.5
	_burst.spread = 180.0
	_burst.initial_velocity_min = 14.0
	_burst.initial_velocity_max = 34.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)

	if body.is_in_group("player"):
		_count_label = Label.new()
		_count_label.add_theme_font_size_override("font_size", 72)
		_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_count_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_count_label.offset_top = 120.0
		_count_label.offset_left = -60.0
		_count_label.offset_right = 60.0
		_count_label.visible = false
		var ui := body.get_node_or_null("AimSystem/UI")
		if ui:
			ui.add_child.call_deferred(_count_label)


func _make_beam(mat: StandardMaterial3D, width: float) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, width, 1.0)
	mesh.material = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.top_level = true
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


func _process(delta: float) -> void:
	if _flash_t > 0.0:
		_flash_t = maxf(_flash_t - delta, 0.0)
		_flash_mat.albedo_color.a = 0.9 * (_flash_t / FLASH_TIME)
		_flash.visible = _flash_t > 0.0
	if _count_label:
		_count_label.visible = _charge_t > 0.0
		if _charge_t > 0.0:
			_count_label.text = str(int(ceilf(_charge_t)))
	# tap-to-start / tap-to-cancel (§2.5): one button, toggled
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun") \
			and (_charge_t > 0.0 or _slots.offensive_is("sniper")):
		_toggle_queued = true


func _physics_process(delta: float) -> void:
	var toggle := _toggle_queued
	_toggle_queued = false

	if _charge_t <= 0.0:
		if toggle and _slots.offensive_is("sniper") and not body.is_wrecked():
			_start(_aim.highlighted_target if _aim else null)
		return

	# charging — the commitment window
	if toggle:
		_cancel()  # weapon retained (§2.5)
		return
	if body.is_wrecked() or not _slots.offensive_is("sniper"):
		_cancel()  # died, or the slot was replaced by a fresh abduction mid-charge
		return
	_charge_t -= delta
	_update_telegraph()
	if _charge_t <= 0.0:
		_fire()


## Rival brain entry: start the 3-2-1 on this enemy. The brain keeps facing
## it; mesas breaking LOS are the counter — the shot fires anyway and misses.
func try_fire(target: Node3D) -> void:
	if _charge_t <= 0.0 and _slots.offensive_is("sniper") and not body.is_wrecked():
		_start(target)


## Movement/turn hooks (player_ufo + rival_ufo) and the chase camera's zoom
## exception both key off this.
func is_charging() -> bool:
	return _charge_t > 0.0


func _start(target: Node3D) -> void:
	if not _tinted:
		# identity paint (2026-07-27): the telegraph is the SHOOTER'S colour, so
		# the line painting you also tells you who is about to pull the trigger —
		# strictly more information than the old universal red, and the same
		# three-second warning (§2.5's fairness) either way.
		_tinted = true
		var c := ArtPipeline.body_color(body)
		_telegraph_mat.albedo_color = Color(c.r, c.g, c.b, TELEGRAPH_ALPHA)
		_flash_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
		_burst_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.45)
	_charge_t = Tuning.sniper_charge_s
	_target = target
	_update_telegraph()


func _cancel() -> void:
	_charge_t = 0.0
	_target = null
	_telegraph.visible = false


## The mandatory telegraph (§2.5): the thin beam TRACKS the captured target
## (that pointing-at-you line is the victim's warning), stopped by whatever
## geometry it hits — when the victim breaks LOS the beam visibly splashes on
## the cover. With no target it paints along the facing.
func _update_telegraph() -> void:
	var from := _muzzle()
	var dir := _fwd()
	if is_instance_valid(_target) and _target.is_in_group("targets"):
		var to_t := _target.global_position - from
		if to_t.length() > 0.5:
			dir = to_t.normalized()
	var end := from + dir * Tuning.sniper_range
	var query := PhysicsRayQueryParameters3D.create(from, end, 0xFFFFFFFF, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		end = hit.position
	_stretch(_telegraph, from, end)
	_telegraph.visible = true
	# the last second burns brighter — the victim's final warning
	_telegraph_mat.albedo_color.a = TELEGRAPH_ALPHA + 0.3 * (1.0 - _charge_t / Tuning.sniper_charge_s)


## Zero. The judgement (§2.5): target still inside the hold cone AND in LOS →
## obliterated (a shield absorbs it and pops — missile-class rule). Otherwise
## the weapon fires along the FACING and misses — though anything standing in
## that line is honestly hit (a straight laser is a straight laser).
func _fire() -> void:
	_slots.consume_offensive()
	_telegraph.visible = false
	var from := _muzzle()
	var dir := _fwd()
	var end := from + dir * Tuning.sniper_range

	if _target_still_held():
		end = _target.global_position
		_impact(_target, end)
	else:
		var query := PhysicsRayQueryParameters3D.create(from, end, 0xFFFFFFFF, [body.get_rid()])
		var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
		if hit:
			end = hit.position
			var node := hit.collider as Node
			if node and node.is_in_group("targets") and node.has_method("take_hit"):
				_impact(node, end)  # a bystander in the beam line gets the beam

	_stretch(_flash, from, end)
	_flash_t = FLASH_TIME
	_flash.visible = true
	_burst.global_position = end
	_burst.restart()
	_charge_t = 0.0
	_target = null


func _impact(target: Node, at: Vector3) -> void:
	if target.has_method("missile_blocked") and target.missile_blocked():
		return  # the bubble ate the biggest hit in the game — and popped
	target.take_hit(Tuning.sniper_damage, body)  # kill credit (3.4)


func _target_still_held() -> bool:
	if not is_instance_valid(_target) or not _target.is_in_group("targets"):
		return false
	if _target.has_method("is_wrecked") and _target.is_wrecked():
		return false
	var to_t := _target.global_position - body.global_position
	var flat := Vector3(to_t.x, 0.0, to_t.z)
	if flat.length() < 0.5 or to_t.length() > Tuning.sniper_range:
		return false
	if _fwd().angle_to(flat.normalized()) > deg_to_rad(Tuning.sniper_hold_cone_deg):
		return false  # left the reticle — fires and misses
	var query := PhysicsRayQueryParameters3D.create(
			body.global_position, _target.global_position, 0xFFFFFFFF, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == _target  # cover breaks the execution


func _muzzle() -> Vector3:
	return body.global_position + _fwd() * MUZZLE_OFFSET


func _fwd() -> Vector3:
	var f := -body.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _stretch(beam: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var span := to - from
	var length := span.length()
	if length < 0.1:
		beam.visible = false
		return
	beam.global_position = from + span * 0.5
	var up := Vector3.UP if absf(span.normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	beam.look_at(to, up)
	beam.scale = Vector3(1.0, 1.0, length)
