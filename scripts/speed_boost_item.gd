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
##   · SPARKLE — chips of light shed off the craft into world space (the star's
##     own language, and the half that still reads while you sit still and out-
##     turn someone, which is the other half of the buff).
##   · THE LAMP CHASE — every other lamp of the hull's silhouette belt blinks
##     off while its neighbours stay on, flipping at boost_lamp_blink_hz. It
##     lives on the hull (saucer_flair.gd) rather than here, because it is two
##     `visible` flags on geometry that already exists: the loudest possible tell
##     for literally no draw calls, no material and no particles.
##
## ⚑ THE AFTERIMAGES ARE GONE (2026-07-31 user ruling: "remove the shadow light
## effect from boost, keep only the particles"). They were five flat additive
## saucer discs dropped in world space behind you — five extra transparent draw
## calls plus a per-frame fade on five materials, for a trail that read as a
## smear of the craft rather than as speed. The sparkle survives because it is
## ONE particle node, and the chase picks up the job the discs were doing.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

var _t := 0.0
var _size := 1.0                       # the owner's profile scale — a Mothership sheds a bigger shower
var _built := false
var _sparkle: CPUParticles3D = null

@onready var body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	_t = maxf(_t - delta, 0.0)
	if body.is_wrecked():
		_t = 0.0


func _process(_delta: float) -> void:
	if not _built:
		return
	var on: bool = _t > 0.0 and not body.is_wrecked()
	if _sparkle.emitting != on:
		_sparkle.emitting = on


## Deploy (from the defensive slot). Re-deploying mid-boost just restarts it.
func activate() -> void:
	_t = Tuning.item_boost_s
	if not _built:
		_build_fx()
	# the glass whirr (reserved for special states), pitched UP — surging
	Sfx.play("special", (get_parent() as Node3D).global_position, 1.15)


func is_boosting() -> bool:
	return _t > 0.0


## ⚡ Energy mode (2026-08-11): hold-to-boost. Called every physics tick the
## throttle is held; the short top-up means releasing leaves a ~0.3s tail
## rather than a banked 8-second star window. The full star-mode package rides
## along while it lasts — handling, ram curve, lamp chase, AND the swipe-proof
## carry (flagged in ENERGY_ITEMS_SPEC: holding turbo now guards your catch
## for as long as the battery holds).
func hold() -> void:
	if _t <= 0.0:
		if not _built:
			_build_fx()
		Sfx.play("special", (get_parent() as Node3D).global_position, 1.15)
	_t = maxf(_t, 0.3)


## ⚡ Energy mode: the battery emptied mid-hold — the star goes out now, not in
## a third of a second.
func shut_down() -> void:
	_t = 0.0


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
	# H6 (HARVEST_SPEC §10.1): star mode is GOLD/WHITE for everyone — the
	# swipe-proof bank-run tell must mean the same thing on every hull
	var c := ArtPipeline.weapon_color("boost")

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
