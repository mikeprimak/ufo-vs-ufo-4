extends Node3D
## One pooled PHOTON TORPEDO (2026-07-27 user call; was a boxy homing missile,
## LIFTED, GAME_SPEC §10). Star Trek TNG: no fins, no fuselage — a glowing ball
## of light. It is still the anticipation weapon underneath — slow enough to
## watch, lazy enough to miss — and it still pursues the target it was fired
## with (the assist mark at launch), dumbfiring straight otherwise. Cover is
## real: pursuit AND retargeting drop any target without LOS (§6). Painted
## TORPEDO RED since H6 (HARVEST_SPEC §10 — weapon colour, not the shooter's
## identity) — see set_look().
##
## ⚑ H6 (HARVEST_SPEC §11.1): the TNG PAIR IS RETIRED — one torpedo per pull,
## 3 rounds per grant, and the WILD flight below is the "lesser missile" of the
## magazine shuffle now (exactly one per grant, random position, decided by the
## launcher). The wild flight itself is unchanged: it is precisely the
## worse-torpedo behaviour the shuffle wants to gamble with.
##
## 2026-07-28 USER REWORK OF THE WILD ONE — "the second missile fires on too much
## of an angle; it looks like a faulty gun." It did: 40° off the nose reads as a
## weapon that can't shoot straight, because both torpedoes leave the same tube
## at the same instant. So the second one is a SECOND TUBE now, and everything
## about it says "launched separately":
##   · it leaves 200 ms LATER (missile_wild_delay_s, held in the launcher);
##   · barely off the aim line — 5-20°, rolled per shot (was a flat 40°);
##   · SLOWLY, at missile_wild_speed_start of full speed, winding up to full over
##     missile_wild_speed_up_s as it corrects onto the target.
## The read is a heavy torpedo dropping out of the tube and lighting its drive as
## it swings onto line — the acceleration IS the course correction, so the two
## arrival angles still differ without either one looking like a miss.
##
## The chaff counter was CUT with the item itself (2026-07-27 user call):
## cover and the cloak are what beat a torpedo now.
## Owned/recycled by missile_launcher.gd.

signal exploded(position: Vector3, collider: Object)

var _dir := Vector3.FORWARD
var _target: Node3D = null
var _life := 0.0
var _excludes: Array[RID] = []
var _shooter: Node3D = null   # never retargets onto whoever fired it
var _retarget_cd := 0.0
var _swoop_t := 0.0           # > 0 = the WILD twin's blind run, no homing yet
var _turn_mult := 1.0         # the wild one turns LAZIER (2026-07-31 — deliberately the worse torpedo)
var _speed_mult := 1.0        # the wild one LEAVES slow and winds up toward its cap
var _speed_cap := 1.0         # the ceiling the wind-up reaches — below 1.0 for the wild one
var _speed_rate := 0.0        # /s the mult climbs; 0 = already at full speed

var _looked := false
var _glow: MeshInstance3D = null
var _whoosh: AudioStreamPlayer3D = null  # flight loop; doppler rides the physics step

@onready var trail: CPUParticles3D = $Trail


## Weapon paint + the orb itself (H6: torpedo red for every shooter). The
## scene's baked mesh is a shared sub-resource across every saucer's pool, so
## the torpedo is REBUILT here per pool rather than tinted in place. A
## near-white core inside an additive halo in the weapon's colour — §10.4's
## white-hot-core rule, which this orb had from birth.
func set_look(color: Color) -> void:
	if _looked:
		return
	_looked = true
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = color.lerp(Color(1, 1, 1), 0.8)  # the hot centre
	var core := SphereMesh.new()
	core.radius = Tuning.torpedo_radius
	core.height = Tuning.torpedo_radius * 2.0
	core.radial_segments = 10
	core.rings = 6
	core.material = core_mat
	var mesh: MeshInstance3D = $Mesh
	mesh.mesh = core
	mesh.material_override = null
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	var halo := SphereMesh.new()
	halo.radius = Tuning.torpedo_radius * Tuning.torpedo_glow_scale
	halo.height = halo.radius * 2.0
	halo.radial_segments = 10
	halo.rings = 6
	halo.material = glow_mat
	_glow = MeshInstance3D.new()
	_glow.mesh = halo
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)

	var trail_mesh: Mesh = trail.mesh.duplicate()
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.albedo_color = color
	trail_mesh.material = trail_mat
	trail.mesh = trail_mesh


## `wild` = the second torpedo of the pair (fired 200 ms after its twin by the
## launcher). It leaves slightly off the aim line, slowly, runs blind for a
## fraction of a second so that offset line is legible, then accelerates onto the
## target — see the header. The delay, the shallow angle and the wind-up are the
## three things that stop it reading as a jammed barrel.
func activate(from: Vector3, dir: Vector3, target: Node3D, shooter: CollisionObject3D,
		wild := false) -> void:
	global_position = from
	_dir = dir
	_swoop_t = 0.0
	_turn_mult = 1.0
	_speed_mult = 1.0
	_speed_cap = 1.0
	_speed_rate = 0.0
	if wild:
		# peel off to a random side, with a little vertical bias so the pair
		# don't just mirror each other on the flat
		var side := 1.0 if randf() < 0.5 else -1.0
		var up_bias := randf_range(-0.35, 0.6)
		var axis := (Vector3.UP + dir.cross(Vector3.UP).normalized() * up_bias).normalized()
		var deg := randf_range(Tuning.missile_wild_launch_min_deg,
				Tuning.missile_wild_launch_max_deg)
		_dir = dir.rotated(axis, deg_to_rad(deg) * side).normalized()
		# THE WORSE TORPEDO (2026-07-31 user ruling): lazier turn AND a speed
		# ceiling below its twin's — whoever the first one hit can still
		# outmanoeuvre this one. The delay/angle/wind-up stay: it must still
		# read as a second tube, just a heavier, dumber round out of it.
		_swoop_t = Tuning.missile_wild_swoop_s
		_turn_mult = Tuning.missile_wild_turn_mult
		_speed_mult = clampf(Tuning.missile_wild_speed_start, 0.05, 1.0)
		_speed_cap = clampf(Tuning.missile_wild_speed_max, _speed_mult, 1.0)
		_speed_rate = (_speed_cap - _speed_mult) / maxf(Tuning.missile_wild_speed_up_s, 0.01)
	_target = target
	_life = Tuning.missile_lifetime
	# the shooter's own drones (4.2) hunt the shooter's target — exclude them
	# from the flight ray so the swarm never soaks its owner's missile
	_excludes = [shooter.get_rid()]
	var swarm := shooter.get_node_or_null("DroneSwarm")
	if swarm:
		_excludes.append_array(swarm.drone_rids())
	_shooter = shooter
	_retarget_cd = Tuning.missile_retarget_interval
	var up := Vector3.UP if absf(_dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(from + _dir, up)
	visible = true
	trail.emitting = true
	if _whoosh == null:  # lazily on first flight — the pool builds before Sfx matters
		_whoosh = Sfx.attach_loop(self, "whoosh")
	_whoosh.play()
	set_physics_process(true)


func deactivate() -> void:
	visible = false
	trail.emitting = false
	if _whoosh != null:
		_whoosh.stop()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	# the WILD twin's blind run: it flies its launch line, hunting nothing, so
	# the peel-off is a real arc away before it commits back in
	_swoop_t = maxf(_swoop_t - delta, 0.0)
	_retarget_cd -= delta
	if _retarget_cd <= 0.0:
		_retarget_cd = Tuning.missile_retarget_interval
		# LOS audit (AIMING_SPEC §6): a torpedo that follows a target around a
		# mesa is a bug, not a feature — cover breaks the pursuit. Checked at
		# the scan cadence, not per frame (perf).
		if is_instance_valid(_target) and not _clear_los(_target):
			_target = null
		if _swoop_t <= 0.0:
			_scan_nose_cone()  # mid-swoop the nose points AWAY — no opportunist swaps

	# CLOAKING BREAKS THE LOCK, INSTANTLY (2026-07-31 user ruling: "going cloaked
	# should instantly break homing — a viable way to evade incoming homing
	# missiles"). Checked every frame, not at the scan cadence: the whole point
	# is that the torpedo lets go the moment the lights go out. The target is
	# DROPPED, not skipped — decloaking later doesn't resume the pursuit; the
	# torpedo must re-acquire through the nose cone like anything else.
	if is_instance_valid(_target) and _target.has_method("is_cloaked") \
			and _target.is_cloaked():
		_target = null

	# lazy pursuit: bend toward the target, capped at the (slow) turn rate.
	# Protect this slowness — it's what makes watching the torpedo a moment.
	# Targets contract: a dead target leaves the "targets" group -> fly straight.
	if _swoop_t <= 0.0 and is_instance_valid(_target) and _target.is_in_group("ufo_targets"):
		var to_target := (_target.global_position - global_position).normalized()
		var angle := _dir.angle_to(to_target)
		var axis := _dir.cross(to_target)
		if angle > 0.001 and axis.length() > 0.0001:
			var max_turn := deg_to_rad(Tuning.missile_turn_rate_deg * _turn_mult) * delta
			_dir = _dir.rotated(axis.normalized(), minf(angle, max_turn)).normalized()

	# the wind-up: a wild torpedo drops out of the tube heavy and lights its drive
	# while it corrects, so the acceleration and the course change are one beat
	if _speed_rate > 0.0:
		_speed_mult = minf(_speed_mult + _speed_rate * delta, _speed_cap)
	var step := _dir * Tuning.missile_speed * _speed_mult * delta
	var next := global_position + step
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 0xFFFFFFFF, _excludes)
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		Sfx.play("boom", result.position, 1.3, 0.55)  # smaller, brighter than a wreck
		exploded.emit(result.position, result.collider)
		deactivate()
		return

	global_position = next
	var up := Vector3.UP if absf(_dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	look_at(global_position + _dir, up)

	_life -= delta
	if _life <= 0.0:  # fizzle in the air — the "it missed" beat
		Sfx.play("boom", global_position, 1.5, 0.3)  # a fizzle, not a kill
		exploded.emit(global_position, null)
		deactivate()


## Opportunist homing: anything crossing the nose cone that's a clearly
## better target (or the only one, if we lost/never had one) gets picked up
## mid-flight. The bias hysteresis stops flip-flopping between two marks.
func _scan_nose_cone() -> void:
	var have_current := is_instance_valid(_target) and _target.is_in_group("ufo_targets")
	var current_dist := global_position.distance_to(_target.global_position) \
			if have_current else INF
	var cone_cos := cos(deg_to_rad(Tuning.missile_retarget_cone_deg))
	var best: Node3D = null
	var best_dist := INF
	# "ufo_targets", NOT "targets" (2026-08-01 user ruling: "sometimes homing
	# missiles lock onto ground targets... none of the weapons should be targeting
	# anything other than other ufos"). THIS was the reported bug: a torpedo flying
	# past a shotgunner would opportunistically swap onto it and go kill a man
	# instead of the saucer it was launched at. See health.gd's group header.
	for t in get_tree().get_nodes_in_group("ufo_targets"):
		var t3 := t as Node3D
		if t3 == null or t3 == _target or t3 == _shooter:
			continue
		if t3.get("owner_body") == _shooter:
			continue  # never re-home onto the shooter's own drones (4.2)
		if t3.has_method("is_cloaked") and t3.is_cloaked():
			continue  # cloaked saucers can't be acquired (4.4)
		var to_t := t3.global_position - global_position
		var dist := to_t.length()
		if dist > Tuning.missile_retarget_range or dist < 0.01:
			continue
		if to_t.dot(_dir) / dist < cone_cos:  # outside the nose cone
			continue
		if dist < best_dist and _clear_los(t3):  # never acquire through cover (§6)
			best = t3
			best_dist = dist
	if best == null:
		return
	# switch when meaningfully closer than the current mark — or targetless
	if not have_current or best_dist < current_dist * Tuning.missile_retarget_bias:
		_target = best


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			global_position, target.global_position, 0xFFFFFFFF, _excludes)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target
