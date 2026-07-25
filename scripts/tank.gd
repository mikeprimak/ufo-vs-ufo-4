extends StaticBody3D
## Tank (1.9 — GAME_SPEC §9): stationary below-you threat. Turret slews toward
## the player at a capped rate (orbiting outruns its aim) and lobs slow,
## visible shells at where you ARE — moving is the dodge. Tough on purpose:
## rewards a missile over gun chip. Dead = scorched wreck left in place, so a
## cleared area READS cleared. Doesn't score, doesn't regen. Silent (4.2).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const SHELL_SCRIPT := preload("res://scripts/tank_shell.gd")
const SHELL_POOL := 3
const FLASH_TIME := 0.08

var health := 0.0
var dead := false

var _fire_cd := 0.0
var _flash_left := 0.0
var _shells: Array[Node3D] = []
var _burst: CPUParticles3D
var _base_mats: Array[Material] = []
var _flash_mat := StandardMaterial3D.new()
var _wreck_mat := StandardMaterial3D.new()

@onready var _turret: Node3D = $Turret
@onready var _barrel: Node3D = $Turret/Barrel
@onready var _muzzle: Node3D = $Turret/Barrel/Muzzle
@onready var _meshes: Array[MeshInstance3D] = [$Base, $Turret/TurretMesh, $Turret/Barrel/BarrelMesh]


func _ready() -> void:
	add_to_group("targets")
	health = Tuning.tank_health
	# 6.1: banded lighting, NO outline (not abductable — §3.2). Must run before
	# the base-material cache so the hit-flash restores the TOON material.
	ArtPipeline.toonify(self, false)
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1, 1, 1)
	_wreck_mat.albedo_color = Color(0.12, 0.11, 0.1)
	for m in _meshes:
		_base_mats.append(m.get_surface_override_material(0))
	for i in SHELL_POOL:
		var s: Node3D = SHELL_SCRIPT.new()
		s.top_level = true
		s.hit.connect(_on_shell_hit)
		add_child(s)
		_shells.append(s)
	_burst = _make_burst()
	add_child(_burst)
	# stagger first shots so a tank line doesn't volley in sync
	_fire_cd = randf() * Tuning.tank_fire_interval


func take_hit(damage: float, _attacker: Node = null) -> void:
	if dead:
		return
	health -= damage
	_flash_left = FLASH_TIME
	for m in _meshes:
		m.set_surface_override_material(0, _flash_mat)
	if health <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			for i in _meshes.size():
				_meshes[i].set_surface_override_material(0,
						_wreck_mat if dead else _base_mats[i])
	if dead:
		return

	_fire_cd = maxf(_fire_cd - delta, 0.0)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or (player.has_method("is_wrecked") and player.is_wrecked()):
		return
	if player.has_method("is_cloaked") and player.is_cloaked():
		return  # the cloak (4.4) blinds ground forces too
	var to_p: Vector3 = player.global_position - _turret.global_position
	if to_p.length() > Tuning.tank_range:
		return

	# turret slew: yaw the turret, pitch the barrel — both rate-capped
	var max_step := deg_to_rad(Tuning.tank_turret_deg) * delta
	# global aim yaw minus the hull's placement yaw (turret rotation is local)
	var target_yaw := atan2(-to_p.x, -to_p.z) - global_rotation.y
	_turret.rotation.y = rotate_toward(_turret.rotation.y, target_yaw, max_step)
	var flat_d := Vector2(to_p.x, to_p.z).length()
	var target_pitch := clampf(atan2(to_p.y, maxf(flat_d, 0.01)),
			0.0, deg_to_rad(80.0))  # fires UP — never digs into its own hull
	_barrel.rotation.x = move_toward(_barrel.rotation.x, target_pitch, max_step)

	# fire only once the barrel is actually on target, with clear air
	var aim_dir: Vector3 = -_muzzle.global_transform.basis.z
	if _fire_cd == 0.0 \
			and aim_dir.angle_to(to_p.normalized()) < deg_to_rad(Tuning.tank_fire_cone_deg) \
			and _has_los(player):
		_fire_cd = Tuning.tank_fire_interval
		_next_shell().activate(_muzzle.global_position, to_p.normalized(), self)


func _has_los(player: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			_muzzle.global_position, player.global_position, 0xFFFFFFFF, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == player


func _next_shell() -> Node3D:
	for s in _shells:
		if not s.visible:
			return s
	return _shells[0]


func _on_shell_hit(hit_position: Vector3, collider: Object) -> void:
	var node := collider as Node
	# shell = missile weight class: the shield bubble eats it whole (2.1)
	if node and node.has_method("missile_blocked") and node.missile_blocked():
		return
	if node and node.is_in_group("targets") and node.has_method("take_hit"):
		# attacker = the tank: overwrites any saucer's stale kill credit, and
		# GameState ignores unregistered killers — a shell kill credits nobody
		node.take_hit(Tuning.tank_shell_damage, self)
		if node is Node3D and node.has_method("apply_shove"):
			# half a missile's stagger — a shell landing should be FELT
			var away: Vector3 = node.global_position - hit_position
			if away.length() > 0.01:
				node.apply_shove(away.normalized() * Tuning.missile_stagger * 0.5)


## Dead tank = scorched wreck, not despawn: a cleared area stays visibly
## cleared (GAME_SPEC §9 — clearing makes it safe to farm).
func _die() -> void:
	dead = true
	remove_from_group("targets")
	_burst.global_position = _turret.global_position
	_burst.restart()
	_barrel.rotation.x = deg_to_rad(-12.0)  # barrel droops — reads dead at a glance


func _make_burst() -> CPUParticles3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.4, 0.4, 0.4)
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
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector3.ZERO
	p.mesh = mesh
	p.top_level = true
	return p
