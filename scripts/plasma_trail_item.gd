extends Node
## Plasma Trail — defensive slot item (2026-07-31 user spec): a crop-duster.
## Deploy and a cloud of plasma pours out of the BACK of the saucer as it flies
## for plasma_emit_s; any OTHER saucer that flies through the cloud takes tick
## damage. Each puff lives plasma_puff_s and fades over its last second — the
## whole trail is gone ~10s after the button, nothing lingers.
##
## The trail is laid where you FLEW, so the item is a manoeuvre: dragged across
## a pursuit lane it is a wall, dumped in a duel orbit it is a fence.
## THE OWNER BURNS TOO (2026-07-31 user ruling: "even the user should take
## damage if they fly through plasma cloud" — supersedes the same-day immunity
## call): the cloud is terrain once it exists, like the mine. The one mercy is
## geometric — puffs are born just past their own damage radius behind the
## hull, so laying the trail is safe and only FLYING BACK INTO IT costs you.
##
## PERFORMANCE.md: pooled unshaded additive spheres in the owner's identity
## colour, no lights, no shaders; damage is distance checks against the
## combatant roster at plasma_tick_interval, not physics areas.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const PUFF_POOL := 32          # emit_s / emit_interval ≈ 28 live puffs, plus headroom
const REAR_OFFSET := 4.0       # u behind the hull the puff is born — deliberately PAST
                               # plasma_puff_radius, so the emitter isn't inside its own
                               # newest puff (the owner burns in the cloud since 2026-07-31)
const FADE_S := 1.0            # a puff's alpha ramp-out at the end of its life
const PUFF_ALPHA := 0.34

var _emit_t := 0.0             # > 0 = still pouring
var _emit_cd := 0.0
var _tick_cd := 0.0
var _tinted := false

var _puffs: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _life: Array[float] = []   # per-puff seconds left; <= 0 = free
var _next := 0

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	for i in PUFF_POOL:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(0.4, 1.0, 0.5, 0.0)
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 10
		mesh.rings = 5
		mesh.material = mat
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_puffs.append(m)
		_mats.append(mat)
		_life.append(0.0)


## Deploy (from the defensive slot): open the sprayer. Re-deploying mid-spray
## just tops the clock back up.
func activate() -> void:
	if not _tinted:
		_tinted = true      # identity paint: whose cloud is chasing you?
		var c := ArtPipeline.body_color(body)
		for mat in _mats:
			mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
	_emit_t = Tuning.plasma_emit_s
	_emit_cd = 0.0
	Sfx.play("special", body.global_position, 1.15)


func _physics_process(delta: float) -> void:
	# pour, while flying and alive
	if _emit_t > 0.0:
		if body.is_wrecked():
			_emit_t = 0.0    # the sprayer died with the hull
		else:
			_emit_t = maxf(_emit_t - delta, 0.0)
			_emit_cd -= delta
			if _emit_cd <= 0.0:
				_emit_cd = Tuning.plasma_emit_interval
				_drop_puff()

	# age the cloud
	var any_live := false
	for i in PUFF_POOL:
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		if _life[i] <= 0.0:
			_puffs[i].visible = false
			continue
		any_live = true
		_mats[i].albedo_color.a = PUFF_ALPHA * clampf(_life[i] / FADE_S, 0.0, 1.0)

	# the burn: distance checks at a slow cadence, one shared clock — flying
	# through the cloud costs plasma_tick_damage every plasma_tick_interval
	if not any_live:
		return
	_tick_cd -= delta
	if _tick_cd > 0.0:
		return
	_tick_cd = Tuning.plasma_tick_interval
	for c in GameState.combatants():
		var e := c as Node3D
		if e == null or not is_instance_valid(e):
			continue  # NO owner skip (2026-07-31): your own cloud burns you too
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		if _in_cloud(e.global_position) and e.has_method("take_hit"):
			e.take_hit(Tuning.plasma_tick_damage, body, "plasma_trail")  # kill credit → the duster (self-kill credits nobody)


func _drop_puff() -> void:
	var back := body.global_transform.basis.z   # +Z IS behind (facing is -Z)
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var i := _next
	_next = (_next + 1) % PUFF_POOL
	_puffs[i].global_position = body.global_position + back * REAR_OFFSET \
			+ Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.2), randf_range(-0.5, 0.5))
	# the cloud reads organic because no two puffs match, not because of any shader
	_puffs[i].scale = Vector3.ONE * Tuning.plasma_puff_radius * randf_range(0.75, 1.05)
	_puffs[i].visible = true
	_life[i] = Tuning.plasma_puff_s
	_mats[i].albedo_color.a = PUFF_ALPHA


func _in_cloud(at: Vector3) -> bool:
	for i in PUFF_POOL:
		if _life[i] <= 0.0:
			continue
		if _puffs[i].global_position.distance_to(at) <= Tuning.plasma_puff_radius:
			return true
	return false
