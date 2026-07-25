extends CharacterBody3D
## Plane (1.9 — GAME_SPEC §9): the bridge between ground and air threats.
## Parked until a saucer comes close, then RISES to your height and flies
## strafing passes — runs at you firing (RivalGun component: burst + scatter),
## overshoots, banks around, comes again. Faster than the player: you track
## and shoot it like a rival, not outrun it. Fragile — a short burst or one
## missile. Death = nose-dive to the ground, then the burst. Doesn't score.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const RAY_UP := 60.0
const RAY_DOWN := 120.0
const FLASH_TIME := 0.08
const PASS_CLOSE := 6.0        # inside this the pass is "made" — hold course and overshoot

var _awake := false
var _dead := false
var _overshoot_left := 0.0     # distance still to fly straight past the target
var _knockback := Vector3.ZERO
var _flash_left := 0.0
var _dir := Vector3.FORWARD    # current heading (flat)
var _burst: CPUParticles3D
var _base_mat: Material
var _flash_mat := StandardMaterial3D.new()

var health := 0.0

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _gun: Node = $RivalGun


func _ready() -> void:
	add_to_group("targets")
	health = Tuning.plane_health
	_dir = -transform.basis.z
	# 6.1: banded lighting, no outline; before the flash cache (see tank.gd)
	ArtPipeline.toonify(self, false)
	_base_mat = _mesh.get_surface_override_material(0)
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1, 1, 1)
	_burst = _make_burst()
	add_child(_burst)


func take_hit(damage: float, _attacker: Node = null) -> void:
	if _dead:
		return
	health -= damage
	_flash_left = FLASH_TIME
	_mesh.set_surface_override_material(0, _flash_mat)
	if health <= 0.0:
		_die()


func apply_shove(impulse: Vector3) -> void:
	_knockback += impulse  # a ram knocks the pass off line


func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0 and not _dead:
			_mesh.set_surface_override_material(0, _base_mat)

	if _dead:
		# nose-dive: forward momentum + hard sink until the ground takes it
		velocity = _dir * Tuning.plane_speed * 0.6 + Vector3.DOWN * 18.0
		move_and_slide()
		rotation.x = move_toward(rotation.x, deg_to_rad(-55.0), deg_to_rad(90.0) * delta)
		if get_slide_collision_count() > 0:
			_crash()
		return

	var player := get_tree().get_first_node_in_group("player") as Node3D
	var player_alive: bool = is_instance_valid(player) \
			and player.has_method("is_wrecked") and not player.is_wrecked() \
			and not (player.has_method("is_cloaked") and player.is_cloaked())

	if not _awake:
		if player_alive and global_position.distance_to(player.global_position) \
				< Tuning.plane_wake_range:
			_awake = true
		else:
			return

	_knockback *= exp(-Tuning.knockback_decay * delta)

	# heading: chase the player until the pass is made, then hold course for
	# the overshoot — THAT straight run-out is what makes it a strafing pass
	if player_alive:
		var to_p := player.global_position - global_position
		to_p.y = 0.0
		var flat_dist := to_p.length()
		if _overshoot_left > 0.0:
			_overshoot_left -= Tuning.plane_speed * delta
		elif flat_dist < PASS_CLOSE:
			_overshoot_left = Tuning.plane_overshoot
		else:
			var target_dir := to_p / maxf(flat_dist, 0.01)
			var angle := _dir.signed_angle_to(target_dir, Vector3.UP)
			var max_turn := deg_to_rad(Tuning.plane_turn_deg) * delta
			_dir = _dir.rotated(Vector3.UP, clampf(angle, -max_turn, max_turn)).normalized()
		# guns only on the run-in: in range, roughly nose-on
		var in_cone: bool = flat_dist < Tuning.plane_gun_range and _overshoot_left <= 0.0 \
				and _dir.angle_to(to_p.normalized()) < deg_to_rad(Tuning.plane_fire_cone_deg)
		_gun.set_target(player if in_cone else null)
	else:
		_gun.set_target(null)

	# altitude: fly at saucer height (that's the threat — it's UP HERE with you)
	var ground_y := _probe_ground_y()
	var lift := 0.0
	if not is_nan(ground_y):
		lift = (ground_y + Tuning.hover_height - global_position.y) \
				* Tuning.terrain_follow_lerp

	velocity = _dir * Tuning.plane_speed + Vector3.UP * lift + _knockback
	move_and_slide()
	rotation.y = atan2(-_dir.x, -_dir.z)  # nose along the heading, level
	rotation.x = 0.0


func _die() -> void:
	_dead = true
	remove_from_group("targets")
	_gun.set_target(null)


func _crash() -> void:
	_burst.global_position = global_position
	_burst.restart()
	_mesh.visible = false
	_shape.set_deferred("disabled", true)
	set_physics_process(false)
	# linger until the burst finishes, then despawn for good — planes don't
	# leave wrecks (they'd litter the arena at saucer scale)
	get_tree().create_timer(Tuning.crash_anim_time + 0.2).timeout.connect(queue_free)


func _probe_ground_y() -> float:
	var from := global_position + Vector3.UP * RAY_UP
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN


func _make_burst() -> CPUParticles3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.35, 0.35, 0.35)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.6, 0.2)
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 32
	p.lifetime = Tuning.crash_anim_time
	p.spread = 180.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 24.0
	p.gravity = Vector3.ZERO
	p.mesh = mesh
	p.top_level = true
	return p
