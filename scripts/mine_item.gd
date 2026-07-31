extends Node
## Mine — defensive slot item (4.4, WEAPONS_SPEC §3.3).
##
## 2026-07-31 USER REWORK — A TIMED BOMB, NOT A PROXIMITY MINE (supersedes both
## the arm-delay/trigger-radius model and the dark-shell-with-beacon look):
##   · dropped in place as a GLOWING BALL in the owner's identity colour;
##   · as the fuse burns it PULSES — swelling in size, throbbing in brightness,
##     faster and faster toward zero (the pulse rate IS the countdown readout);
##   · at mine_fuse_s it EXPLODES with a VISIBLE blast ring out to mine_radius,
##     damaging every saucer inside — the owner included (the 2026-07-27 "no
##     owner immunity" ruling carries over: it is a bomb, not a pet).
## Proximity plays no part: nobody can set it off early and nobody can wait it
## out standing next to it. mine_pool live mines per owner; a further deploy
## recycles the oldest. Code-built, pooled, no lights (PERFORMANCE.md).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const CORE_RADIUS := 0.5      # the glowing ball at rest
const HALO_SCALE := 2.1       # additive halo, as a multiple of the core
const PULSE_GROW := 0.45      # fraction the ball swells at the top of a pulse
const PULSE_HZ_START := 1.5   # pulse rate as the fuse starts...
const PULSE_HZ_END := 7.0     # ...ramping to this just before it blows
const RING_TIME := 0.45       # s the blast ring lives — the visible radius

var _mines: Array[Node3D] = []          # visual roots, pooled
var _fuse: Array[float] = []            # per-mine fuse countdown; INF = inactive
var _phase: Array[float] = []           # per-mine pulse phase accumulator
var _cores: Array[MeshInstance3D] = []
var _halos: Array[MeshInstance3D] = []
var _next := 0                          # recycle cursor
var _burst: CPUParticles3D
var _burst_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D       # shared: all this owner's mines glow alike
var _halo_mat: StandardMaterial3D
var _ring: MeshInstance3D               # the detonation's visible blast radius
var _ring_mat: StandardMaterial3D
var _ring_t := 0.0
var _color := Color(1.0, 0.15, 0.1)     # owner identity, resolved on first deploy
var _tinted := false

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	# THE GLOWING BALL: a hot near-white core inside an additive halo — the same
	# two-mesh language as the photon torpedo, so "ball of light in someone's
	# colour" already means "dangerous" in this game.
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color(1, 1, 1)
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo_mat.albedo_color = Color(1.0, 0.15, 0.1, 0.4)
	for i in Tuning.mine_pool:
		var root := Node3D.new()
		root.top_level = true
		root.visible = false
		var core := MeshInstance3D.new()
		var core_mesh := SphereMesh.new()
		core_mesh.radius = CORE_RADIUS
		core_mesh.height = CORE_RADIUS * 2.0
		core_mesh.radial_segments = 12
		core_mesh.rings = 6
		core_mesh.material = _core_mat
		core.mesh = core_mesh
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(core)
		var halo := MeshInstance3D.new()
		var halo_mesh := SphereMesh.new()
		halo_mesh.radius = CORE_RADIUS * HALO_SCALE
		halo_mesh.height = CORE_RADIUS * HALO_SCALE * 2.0
		halo_mesh.radial_segments = 12
		halo_mesh.rings = 6
		halo_mesh.material = _halo_mat
		halo.mesh = halo_mesh
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(halo)
		add_child(root)
		_mines.append(root)
		_cores.append(core)
		_halos.append(halo)
		_fuse.append(INF)
		_phase.append(0.0)

	# the visible blast radius: one flat torus that snaps out to mine_radius and
	# fades — the radial blast's wave language, sized to the damage it's showing.
	# 2026-07-31 user retune: "deeper in the inward horizontal plane" — the band
	# is a wide flat washer now (inner 0.45 of outer), filling inward toward the
	# bomb instead of a thin hoop at the rim.
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.albedo_color = Color(1.0, 0.55, 0.2, 0.0)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.45
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 6
	ring_mesh.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.3, 0.3, 0.3)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(1.0, 0.55, 0.2)
	burst_mesh.material = _burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 32
	_burst.lifetime = 0.5
	_burst.spread = 180.0
	_burst.initial_velocity_min = 12.0
	_burst.initial_velocity_max = 30.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)


## Deploy (from the defensive slot): drop the bomb right here, fuse lit. There
## is no grace and no trigger — three seconds later it goes, whoever is around.
func activate() -> void:
	if not _tinted:
		_tinted = true      # identity paint (2026-07-27): whose bomb is this?
		_color = ArtPipeline.body_color(body)
		var hot := _color.lerp(Color(1, 1, 1), 0.75)
		_core_mat.albedo_color = hot
		_halo_mat.albedo_color = Color(_color.r, _color.g, _color.b, 0.4)
		_ring_mat.albedo_color = Color(_color.r, _color.g, _color.b, 0.0)
		_burst_mat.albedo_color = _color.lerp(Color(1, 1, 1), 0.4)
	var i := _next
	_next = (_next + 1) % _mines.size()
	_mines[i].global_position = body.global_position
	_mines[i].visible = true
	_fuse[i] = Tuning.mine_fuse_s
	_phase[i] = 0.0
	Sfx.play("mine_drop", _mines[i].global_position)


func _process(delta: float) -> void:
	# THE PULSE IS THE FUSE (2026-07-31): each live bomb throbs in size, on a
	# clock that accelerates as the fuse shortens — you can read "how long do I
	# have" off the rhythm from across the arena, no HUD needed.
	for i in _mines.size():
		if not _mines[i].visible or _fuse[i] == INF:
			continue
		var burn := 1.0 - clampf(_fuse[i] / maxf(Tuning.mine_fuse_s, 0.001), 0.0, 1.0)
		_phase[i] += delta * lerpf(PULSE_HZ_START, PULSE_HZ_END, burn)
		var throb := 0.5 - 0.5 * cos(TAU * _phase[i])       # 0..1, smooth
		var swell := 1.0 + PULSE_GROW * throb * (0.6 + 0.8 * burn)
		_cores[i].scale = Vector3.ONE * swell
		_halos[i].scale = Vector3.ONE * (swell * (1.0 + 0.25 * throb))
	if _ring_t > 0.0:
		_ring_t = maxf(_ring_t - delta, 0.0)
		var x := 1.0 - _ring_t / RING_TIME
		var grown := 1.0 - (1.0 - x) * (1.0 - x)            # ease-out snap
		var r: float = maxf(Tuning.mine_radius * grown, 0.5)
		_ring.scale = Vector3(r, 2.5, r)
		_ring_mat.albedo_color.a = 0.5 * (_ring_t / RING_TIME)
		_ring.visible = _ring_t > 0.0


func _physics_process(delta: float) -> void:
	for i in _mines.size():
		if not _mines[i].visible or _fuse[i] == INF:
			continue
		_fuse[i] -= delta
		if _fuse[i] <= 0.0:
			_detonate(i)


func _detonate(i: int) -> void:
	var at: Vector3 = _mines[i].global_position
	_mines[i].visible = false
	_fuse[i] = INF
	_burst.global_position = at
	_burst.restart()
	_ring.global_position = at
	_ring_t = RING_TIME
	Sfx.play("boom", at, 1.1, 0.85)
	for c in GameState.combatants():
		var e := c as Node3D
		# no owner exemption in the blast — your own bomb hurts you (2026-07-27
		# ruling, carried into the timed rework)
		if e == null or not is_instance_valid(e):
			continue
		if e.has_method("is_wrecked") and e.is_wrecked():
			continue
		var out := e.global_position - at
		var d := out.length()
		if d > Tuning.mine_radius:
			continue
		out.y = 0.0
		out = out.normalized() if out.length() > 0.01 else Vector3.FORWARD
		# missile-class hit: a shield absorbs it and pops (3.3 rule)
		if not (e.has_method("missile_blocked") and e.missile_blocked()) \
				and e.has_method("take_hit"):
			e.take_hit(Tuning.mine_damage, body)  # kill credit → the owner
		if e.has_method("apply_shove"):
			e.apply_shove(out * Tuning.mine_knockback)
