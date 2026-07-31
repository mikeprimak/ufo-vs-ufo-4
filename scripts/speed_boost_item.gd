extends Node
## Speed boost — defensive slot item (4.4, WEAPONS_SPEC §3.2).
##
## 2026-07-27 USER REWORK: this is no longer a Mario Kart MUSHROOM (a short
## shove of raw speed you point in one direction and ride out). It is Mario
## Kart STAR mode — a long window where the whole saucer is simply BETTER:
##   speed  ×boost_speed_mult   (lower peak than the old mushroom...)
##   accel  ×boost_accel_mult   (...but you reach and change it far faster)
##   turn   ×boost_turn_mult    (turn IS aim, §3 — so you out-aim too)
##   contact deals boost_ram_damage instead of the ram chip
## for item_boost_s (8s, was 3). The point of the change: the mushroom was a
## disengage button you pressed once and forgot; star mode is a window you get
## to PLAY inside — chase, duel, ram, and abduct better for eight seconds.
## The body's movement code reads is_boosting() / handling_mult(); the chase
## camera reads cam_sell(). Silent, like everything, until the audio phase.

## ⚑ THE TELL IS A 2026-07-31 ROUND-4 REBUILD (user: "the visuals of boost need
## changing — it looks too similar to a shield. Its mechanic is the star from
## Mario Kart: faster turning and flying"). It WAS a pulsing additive torus
## ringing the hull, and the complaint is exactly right: a bright shape wrapped
## around your saucer is the shield's whole vocabulary (bubble + two rotating
## bands), so the two items — one defensive, one aggressive — said the same
## thing on screen. It also said the wrong thing about the mechanic: an
## enclosing ring reads as PROTECTION, and star mode protects nothing.
##
## What replaces it is motion instead of enclosure, because that IS the buff:
##   · AFTERIMAGES — a trail of flat saucer discs dropped in WORLD space and
##     left behind, fading and shrinking. Nothing that hangs on the hull can
##     read as speed; something the hull is outrunning can only read as speed.
##     Dropped on DISTANCE as well as time, so parking doesn't smear you into
##     a blob — the trail exists exactly when you're moving.
##   · SPARKLE — chips of light shed off the craft into world space (the star's
##     own language, and the half that still reads while you sit still and out-
##     turn someone, which is the other half of the buff).
## Both additive, unshaded, in the owner's identity colour; one particle node
## and five discs, built on first deploy. No shell, no bands, no shield.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const GHOSTS := 5                      # afterimage discs in the pool
const GHOST_LIFE := 0.34               # s one afterimage lingers
const GHOST_EVERY := 0.07              # s between drops...
const GHOST_MIN_MOVE := 1.6            # ...and the ground that must have passed under you
const GHOST_ALPHA := 0.40

var _t := 0.0
var _size := 1.0                       # the owner's profile scale — a Mothership sheds a bigger trail
var _built := false
var _ghosts: Array[MeshInstance3D] = []
var _ghost_mats: Array[StandardMaterial3D] = []
var _ghost_t: Array[float] = []
var _gi := 0
var _drop_cd := 0.0
var _last_drop := Vector3.ZERO
var _sparkle: CPUParticles3D = null

@onready var body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	_t = maxf(_t - delta, 0.0)
	if body.is_wrecked():
		_t = 0.0


func _process(delta: float) -> void:
	if not _built:
		return
	var on: bool = _t > 0.0 and not body.is_wrecked()
	if _sparkle.emitting != on:
		_sparkle.emitting = on
	if on:
		_drop_cd -= delta
		var here := body.global_position
		if _drop_cd <= 0.0 and here.distance_to(_last_drop) >= GHOST_MIN_MOVE:
			_drop_cd = GHOST_EVERY
			_last_drop = here
			_drop_ghost(here)
	for i in _ghosts.size():
		if _ghost_t[i] <= 0.0:
			continue
		_ghost_t[i] = maxf(_ghost_t[i] - delta, 0.0)
		if _ghost_t[i] <= 0.0:
			_ghosts[i].visible = false
			continue
		# fade out fast and shrink — an image of where you WERE, dying
		var u := 1.0 - _ghost_t[i] / GHOST_LIFE
		_ghost_mats[i].albedo_color.a = GHOST_ALPHA * (1.0 - u) * (1.0 - u)
		var s: float = _size * (1.0 - 0.45 * u)
		_ghosts[i].scale = Vector3(s, s, s)


## One afterimage, left in the world at the hull's current spot and facing. It
## is top_level on purpose: the whole point is that it does NOT come with you.
func _drop_ghost(at: Vector3) -> void:
	var g := _ghosts[_gi]
	_ghost_t[_gi] = GHOST_LIFE
	_gi = (_gi + 1) % GHOSTS
	g.global_position = at
	g.global_rotation = Vector3(0.0, body.global_rotation.y, 0.0)
	g.visible = true


## Deploy (from the defensive slot). Re-deploying mid-boost just restarts it.
func activate() -> void:
	_t = Tuning.item_boost_s
	if not _built:
		_build_fx()
	_last_drop = body.global_position
	_drop_cd = 0.0
	# the glass whirr (reserved for special states), pitched UP — surging
	Sfx.play("special", (get_parent() as Node3D).global_position, 1.15)


func is_boosting() -> bool:
	return _t > 0.0


## Handling multiplier for accel and turn — 1.0 when idle, so callers can
## multiply unconditionally. Speed uses boost_speed_mult directly (it's a
## different, gentler number: star mode is more about control than top end).
func accel_mult() -> float:
	return Tuning.boost_accel_mult if _t > 0.0 else 1.0


func turn_mult() -> float:
	return Tuning.boost_turn_mult if _t > 0.0 else 1.0


## Camera contract (chase_camera's boost sell — donor dials, kept pre-wired
## since the 3.3 gauge cull exactly for this item).
func cam_sell() -> float:
	return 1.0 if _t > 0.0 else 0.0


func _build_fx() -> void:
	var visual: Node3D = body.get_node_or_null("Visual")
	if visual == null:
		return
	_built = true
	_size = visual.scale.x
	var c := ArtPipeline.body_color(body)

	# the afterimages: flat saucer discs, one material each (they fade on their
	# own clocks). top_level so they stay where they were dropped.
	for i in GHOSTS:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.0
		mesh.bottom_radius = 1.9
		mesh.height = 0.7
		mesh.radial_segments = 12
		mesh.rings = 1
		mesh.material = mat
		var g := MeshInstance3D.new()
		g.mesh = mesh
		g.top_level = true
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visible = false
		# parented to the BODY, not the Visual: the wipeout tumble spins the
		# Visual, and a cloak swaps material_override across everything under it
		body.add_child(g)
		_ghosts.append(g)
		_ghost_mats.append(mat)
		_ghost_t.append(0.0)

	# the sparkle: chips shed into WORLD space (local_coords off is the default,
	# and load-bearing here) so they hang in the air behind a moving saucer
	var chip_mat := StandardMaterial3D.new()
	chip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chip_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var chip := c.lerp(Color(1, 1, 1), 0.5)
	chip_mat.albedo_color = Color(chip.r, chip.g, chip.b, 0.9)
	var chip_mesh := BoxMesh.new()
	# 2026-07-31 user retune: "make the particle behind the boost effect tiny,
	# smaller". Chips this size read as SPARKS shed off a fast craft; at the old
	# 0.22 they read as debris coming off a damaged one — the wrong verb for a
	# buff. The count is unchanged: it is the same shower, finer.
	chip_mesh.size = Vector3(0.09, 0.09, 0.09)
	chip_mesh.material = chip_mat
	_sparkle = CPUParticles3D.new()
	_sparkle.emitting = false
	_sparkle.amount = 20
	_sparkle.lifetime = 0.6
	_sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	_sparkle.emission_sphere_radius = 1.9 * _size
	_sparkle.spread = 180.0
	_sparkle.initial_velocity_min = 1.0
	_sparkle.initial_velocity_max = 4.5
	_sparkle.gravity = Vector3(0.0, -3.0, 0.0)
	_sparkle.scale_amount_min = 0.4
	_sparkle.scale_amount_max = 1.1   # the spread stays, the top end comes down with the mesh
	_sparkle.mesh = chip_mesh
	body.add_child(_sparkle)
