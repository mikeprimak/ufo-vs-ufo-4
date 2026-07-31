extends CharacterBody3D
## The decoy body (4.4, WEAPONS_SPEC §3.6): a visually identical copy of its
## owner's saucer (Visual duplicated at full scale — identity colour free)
## that flies its OWN patrol: hover + terrain-follow, random goals around
## where it was dropped, one cheap forward whisker so it rounds obstacles
## instead of grinding. It never fires and never abducts (2026-07-24 spec
## amendment — no beam at all), but it IS in "targets": missiles retarget
## onto it, the sniper obliterates it, the aim assist marks it — absorbing
## that attention is its job. decoy_health, dies with the wreck burst;
## expires quietly at decoy_lifetime (a fake death explosion would oversell).
## Owned/recycled by decoy_item.gd — never freed at runtime.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const RAY_UP := 60.0
const RAY_DOWN := 120.0
const AVOID_AHEAD := 10.0
const GOAL_RING := 35.0       # patrol goals roll inside this ring around the drop
const ARRIVE := 3.0

var active := false
var owner_body: CharacterBody3D = null

var _hp := 0.0
var _life := 0.0
var _home := Vector3.ZERO
var _goal := Vector3.ZERO
var _flat := Vector3.ZERO
var _knockback := Vector3.ZERO
var _visual: Node3D = null
var _burst: CPUParticles3D

@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.4, 0.4, 0.4)
	var burst_mat := StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.albedo_color = Color(1.0, 0.6, 0.2)
	burst_mesh.material = burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 48
	_burst.lifetime = 1.0
	_burst.spread = 180.0
	_burst.initial_velocity_min = 10.0
	_burst.initial_velocity_max = 26.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)
	visible = false
	set_physics_process(false)  # the pooled decoy is dead until activate()


func setup(body: CharacterBody3D) -> void:
	owner_body = body


func activate(at: Vector3) -> void:
	if _visual == null:
		_build_visual()
	global_position = at
	_home = at
	_hp = Tuning.decoy_health
	_life = Tuning.decoy_lifetime
	_flat = Vector3.ZERO
	_knockback = Vector3.ZERO
	_roll_goal()
	active = true
	visible = true
	_shape.set_deferred("disabled", false)
	add_to_group("targets")
	set_physics_process(true)


## Shot down — the real-saucer wreck burst IS the payoff: the attacker just
## spent a weapon learning it wasn't you.
func die() -> void:
	_burst.global_position = global_position
	_burst.restart()
	_deactivate()


## Lifetime up — quietly gone (an explosion here would read as a kill).
func expire() -> void:
	_deactivate()


func _deactivate() -> void:
	active = false
	visible = false
	_shape.set_deferred("disabled", true)
	remove_from_group("targets")
	set_physics_process(false)


func take_hit(damage: float, _attacker: Node = null) -> void:
	if not active:
		return
	_hp -= damage
	if _hp <= 0.0:
		die()


func apply_shove(impulse: Vector3) -> void:
	_knockback += impulse


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		expire()
		return
	_knockback *= exp(-Tuning.knockback_decay * delta)

	# patrol: amble between random goals around the drop point
	var to_goal := _goal - global_position
	to_goal.y = 0.0
	if to_goal.length() < ARRIVE:
		_roll_goal()
		to_goal = _goal - global_position
		to_goal.y = 0.0
	var desired := to_goal.normalized() \
			* Tuning.max_move_speed * Tuning.decoy_speed_scale
	# one whisker: blocked ahead → re-roll the goal the other way (imperfect
	# on purpose — a decoy that noses a mesa and turns away still reads alive)
	var query := PhysicsRayQueryParameters3D.create(global_position,
			global_position + desired.normalized() * AVOID_AHEAD)
	query.exclude = _probe_excludes()
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_roll_goal()
	_flat = _flat.move_toward(desired, Tuning.rival_accel * delta)

	var ground_y := _probe_ground_y()
	var lift := 0.0
	if not is_nan(ground_y):
		lift = (ground_y + Tuning.hover_height - global_position.y) \
				* Tuning.terrain_follow_lerp
	velocity = Vector3(_flat.x, lift, _flat.z) + _knockback
	move_and_slide()

	if _flat.length() > 1.0:  # face travel, like any live saucer
		rotation.y = rotate_toward(rotation.y, atan2(-_flat.x, -_flat.z),
				deg_to_rad(Tuning.rival_turn_deg) * delta)


func _roll_goal() -> void:
	var a := randf() * TAU
	_goal = _home + Vector3(cos(a), 0.0, sin(a)) * randf_range(10.0, GOAL_RING)


func _probe_ground_y() -> float:
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = _probe_excludes()
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


func _probe_excludes() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	for s in GameState.combatants():
		var b := s as CollisionObject3D
		if b != null and is_instance_valid(b):
			out.append(b.get_rid())
	return out


## §3.6: identical copy including identity colour — the owner's Visual tree
## duplicated at FULL scale (meshes shared, cheap).
func _build_visual() -> void:
	var src := owner_body.get_node_or_null("Visual") if owner_body else null
	if src != null:
		_visual = src.duplicate()
		_sanitize_copy(_visual)
	else:
		var fallback := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.9
		mesh.bottom_radius = 1.4
		mesh.height = 0.5
		fallback.mesh = mesh
		_visual = fallback
	add_child(_visual)


## ALWAYS A CLEAN SAUCER (2026-07-31 user ruling — mirror of drone.gd's): the
## copy must not ship the owner's shield bubble or cloak ghost.
func _sanitize_copy(copy: Node3D) -> void:
	copy.visible = true
	var bubble := copy.get_node_or_null("ShieldBubble")
	if bubble != null:
		copy.remove_child(bubble)
		bubble.free()
	_clear_overrides(copy)
	ArtPipeline.paint_saucer(owner_body, copy, ArtPipeline.body_color(owner_body))


func _clear_overrides(node: Node) -> void:
	if node is GeometryInstance3D:
		node.material_override = null
	for child in node.get_children():
		_clear_overrides(child)
