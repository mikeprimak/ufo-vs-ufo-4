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
## 2026-07-31 round 4 (user: "make it fade in over 0.3 sec"). The copy used to
## exist outright on the deploy frame, which sold it as a spawn — and a spawn is
## the one thing the fiction can't afford, because the whole item is "is that
## him or a projection?" and a hard pop answers the question for free.
## HOW, in the Compatibility renderer: GeometryInstance3D.transparency is a
## no-op there (the same trap the 2026-07-27 cloak rebuild fell into), and the
## real hull materials are SHARED out of ArtPipeline's caches — fading one would
## fade every saucer wearing that colour. So the fade runs on a per-decoy GHOST
## material pushed through material_override, and the real paint is restored
## through the pipeline when it lands. Reads as a projection resolving.
const FADE_S := 0.3
## 2026-07-31 round 5 (user: "can the decoy emerge from beneath my UFO, not
## beside it — it should come down from beneath, then fly to the side and away").
## Beside was already the fix for behind (off screen); underneath is better than
## both, and for a reason the side never had: a saucer that DROPS OUT OF YOU is
## the launch a mothership-shaped craft is supposed to have, and for the half
## second it takes, the two hulls are stacked — the enemy sees one saucer become
## two and genuinely cannot tell which one kept flying. That is the whole item.
##
## Three phases, and only the first is new: EMERGE (sink out from under the hull,
## collision off so it can't ram the owner it is standing inside — the same
## 2026-07-31 report the side-offset was papering over), then a straight RUN OUT
## to one side, then the ordinary patrol. Terrain-follow is suppressed while it
## emerges, or the hover lift would fight the drop on the very first frame.
const EMERGE_S := 0.45        # s spent sinking out from under the owner
const EMERGE_SPEED := 6.0     # u/s of that sink — slow enough to watch, quick enough not to be a stall
const RUN_OUT := 26.0         # u to the side the first goal sits — "and away"

var active := false
var owner_body: CharacterBody3D = null

var _hp := 0.0
var _emerge_t := 0.0
var _fade_t := 0.0
var _ghost_mat: StandardMaterial3D = null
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


## `at` is the OWNER'S position — the copy starts inside the hull and sinks out
## of it. `side` is the horizontal direction it runs once it's clear.
func activate(at: Vector3, side: Vector3) -> void:
	if _visual == null:
		_build_visual()
	global_position = at + Vector3.DOWN * 0.6   # just under the hull, already touching daylight
	if owner_body != null and is_instance_valid(owner_body):
		rotation.y = owner_body.rotation.y      # same facing = genuinely indistinguishable on separation
	# it patrols where it RAN TO, not where it was born — a decoy that loiters
	# under its owner is a second saucer in the same place, which fools nobody
	_home = at + side * RUN_OUT
	_goal = _home
	_hp = Tuning.decoy_health
	_life = Tuning.decoy_lifetime
	_emerge_t = EMERGE_S
	_flat = Vector3.ZERO
	_knockback = Vector3.ZERO
	active = true
	visible = true
	_begin_fade()
	# collision stays OFF until it is clear of the owner — it spawns INSIDE that
	# collider, and the ram rules would read that as a full-speed hit
	_shape.set_deferred("disabled", true)
	add_to_group("targets")
	# baiting a torpedo IS the item — it must stay acquirable (health.gd header)
	add_to_group("ufo_targets")
	set_physics_process(true)


## The 0.3s materialise. The ghost is the owner's identity colour washed toward
## white — bright enough to be a shape arriving rather than a stain, and named,
## because everything a saucer emits wears its colour (2026-07-27 ruling).
func _begin_fade() -> void:
	if _visual == null:
		return
	if _ghost_mat == null:
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var c := ArtPipeline.body_color(owner_body)
		var g := c.lerp(Color(1, 1, 1), 0.3)
		_ghost_mat.albedo_color = Color(g.r, g.g, g.b, 0.0)
	_fade_t = FADE_S
	_set_override(_visual, _ghost_mat)


func _process(delta: float) -> void:
	if _fade_t <= 0.0:
		return
	_fade_t = maxf(_fade_t - delta, 0.0)
	if _fade_t <= 0.0:
		_end_fade()
		return
	_ghost_mat.albedo_color.a = 1.0 - _fade_t / FADE_S


## Hand the hull back to the pipeline — the ghost was only ever an override on
## top of the real paint, so clearing it and repainting restores whichever
## palette this arena declared.
func _end_fade() -> void:
	_fade_t = 0.0
	if _visual != null:
		_repaint()


func _set_override(node: Node, mat: Material) -> void:
	if node is GeometryInstance3D:
		node.material_override = mat
	for child in node.get_children():
		_set_override(child, mat)


func _repaint() -> void:
	_clear_overrides(_visual)
	ArtPipeline.paint_saucer(owner_body, _visual, ArtPipeline.body_color(owner_body))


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
	if _fade_t > 0.0:
		_end_fade()   # shot down mid-materialise: hand the hull back before hiding it
	active = false
	visible = false
	_emerge_t = 0.0     # a recycled decoy must not resume someone else's emerge
	_shape.set_deferred("disabled", true)
	remove_from_group("targets")
	remove_from_group("ufo_targets")
	set_physics_process(false)


func take_hit(damage: float, _attacker: Node = null, _weapon := "") -> void:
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

	# EMERGE: straight down out from under the owner, no steering, no hover lift
	# — the one moment the decoy is allowed to ignore terrain-follow. It keeps the
	# owner's facing throughout, which is what makes the two hulls indistinguishable
	# the instant they separate.
	if _emerge_t > 0.0:
		_emerge_t = maxf(_emerge_t - delta, 0.0)
		velocity = Vector3.DOWN * EMERGE_SPEED
		move_and_slide()
		if _emerge_t <= 0.0:
			_shape.set_deferred("disabled", false)   # clear of the owner — solid now
		return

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
	_strip_ghost(copy)
	_repaint()   # copy IS _visual — assigned before this runs


## A cloaked owner's Visual is a hidden hull plus a visible GhostShell
## (cloak_item.gd, 2026-07-31). Copying that verbatim gives a decoy made of one
## transparent silhouette; the copy is the owner's hull on a good day, so drop
## the shell and switch the real parts back on. Shared shape with drone.gd's.
func _strip_ghost(copy: Node3D) -> void:
	var shell := copy.get_node_or_null("GhostShell")
	if shell != null:
		copy.remove_child(shell)
		shell.free()
	for n in copy.get_children():
		if n is Node3D:
			n.visible = true


func _clear_overrides(node: Node) -> void:
	if node is GeometryInstance3D:
		node.material_override = null
	for child in node.get_children():
		_clear_overrides(child)
