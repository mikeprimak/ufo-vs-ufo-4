extends Node
## Mine — defensive slot item (4.4, WEAPONS_SPEC §3.3).
##
## 2026-07-31 USER REWORK — A TIMED BOMB, NOT A PROXIMITY MINE (supersedes both
## the arm-delay/trigger-radius model and the dark-shell-with-beacon look):
##   · dropped in place as a dark casing under a pulsing RED halo (H6,
##     HARVEST_SPEC §10.1 "black with red" — was the owner's identity colour);
##   · as the fuse burns it PULSES — swelling in size, throbbing in brightness,
##     faster and faster toward zero (the pulse rate IS the countdown readout);
##   · at mine_fuse_s it EXPLODES with a VISIBLE blast ring out to mine_radius,
##     damaging every saucer inside — the owner included (the 2026-07-27 "no
##     owner immunity" ruling carries over: it is a bomb, not a pet).
## Proximity plays no part: nobody can set it off early and nobody can wait it
## out standing next to it. mine_pool live mines per owner; a further deploy
## recycles the oldest. Code-built, pooled, no lights (PERFORMANCE.md).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
## 2026-07-31 PUNCH-UP (user: "while staying low spec, punch up the visuals and
## sound of the timed mine a bit; also make its explosion radius twice as big;
## also, further from it should hurt less"). Three separate things, and only the
## first costs anything on screen:
##   · the DETONATION grew a FIREBALL — one unshaded additive sphere that snaps
##     out ahead of the ring and dies in a fifth of a second. A ring alone drew
##     the blast's edge and left its middle empty, which is why a 40-unit
##     explosion was reading smaller than it hits;
##   · the FUSE now TICKS. The pulse was already the countdown; giving it a
##     sound means you can read the clock on a bomb you can't see, which is what
##     makes running from one a decision;
##   · the BANG is layered — a boom pitched an octave down for the weight, a
##     blast on top for the crack. Same two-WAV grammar as the 6.4 event SFX.
## Cost: one extra mesh and one extra one-shot voice, both only while a bomb is
## actually going off.
const CORE_RADIUS := 0.5      # the glowing ball at rest
const HALO_SCALE := 2.1       # additive halo, as a multiple of the core
const PULSE_GROW := 0.6       # fraction the ball swells at the top of a pulse (was 0.45 — punch-up)
const PULSE_HZ_START := 1.5   # pulse rate as the fuse starts...
const PULSE_HZ_END := 7.0     # ...ramping to this just before it blows
const RING_TIME := 0.6        # s the blast ring lives — the visible radius (was 0.45: a 2x-wider ring needs longer to read)
const FIRE_TIME := 0.22       # s the fireball lives — always shorter than the ring, so the ring outruns it
const FIRE_FRAC := 0.55       # fireball radius as a fraction of mine_radius — the killing middle, not the whole reach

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
var _fire: MeshInstance3D               # the fireball inside the ring
var _fire_mat: StandardMaterial3D
var _fire_t := 0.0
var _tick: Array[int] = []              # per-mine pulse count last seen — the fuse tick fires on the change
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
		_tick.append(0)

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

	# THE FIREBALL: one additive sphere that snaps out and dies inside a fifth of
	# a second, so the middle of the blast is bright rather than empty. Front-face
	# rendering is fine — it is gone before you can look at it.
	_fire_mat = StandardMaterial3D.new()
	_fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fire_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_fire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fire_mat.albedo_color = Color(1.0, 0.8, 0.5, 0.0)
	var fire_mesh := SphereMesh.new()
	fire_mesh.radius = 1.0
	fire_mesh.height = 2.0
	fire_mesh.radial_segments = 12
	fire_mesh.rings = 6
	fire_mesh.material = _fire_mat
	_fire = MeshInstance3D.new()
	_fire.mesh = fire_mesh
	_fire.top_level = true
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire.visible = false
	add_child(_fire)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.45, 0.45, 0.45)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(1.0, 0.55, 0.2)
	burst_mesh.material = _burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	# the debris scales with the reach: twice the radius wants chunks that
	# actually travel it, and a little gravity so they ARC instead of drifting
	_burst.amount = 56
	_burst.lifetime = 0.8
	_burst.spread = 180.0
	_burst.initial_velocity_min = 20.0
	_burst.initial_velocity_max = 55.0
	_burst.gravity = Vector3(0.0, -14.0, 0.0)
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)


## Deploy (from the defensive slot): drop the bomb right here, fuse lit. There
## is no grace and no trigger — three seconds later it goes, whoever is around.
func activate() -> void:
	if not _tinted:
		# H6 (HARVEST_SPEC §10.1): the mine is BLACK WITH RED, whoever drops
		# it — a near-black casing under a red halo, so the pulsing throb is a
		# red warning light on a dark bomb instead of a glowing identity ball.
		# "Whose bomb" no longer matters (no owner immunity anyway); "that is a
		# MINE" is the read the colour buys.
		_tinted = true
		_color = ArtPipeline.weapon_color("mine")
		_core_mat.albedo_color = Color(0.10, 0.08, 0.09)          # the black half
		_halo_mat.albedo_color = Color(_color.r, _color.g, _color.b, 0.5)
		_ring_mat.albedo_color = Color(_color.r, _color.g, _color.b, 0.0)
		_burst_mat.albedo_color = _color.lerp(Color(1, 1, 1), 0.4)
		# the fireball is the hottest part of the detonation — red pushed toward
		# white, the §10.4 core of a weapon whose glow is the red ring
		var hot := _color.lerp(Color(1, 1, 1), 0.6)
		_fire_mat.albedo_color = Color(hot.r, hot.g, hot.b, 0.0)
	var i := _next
	_next = (_next + 1) % _mines.size()
	_mines[i].global_position = body.global_position
	_mines[i].visible = true
	_fuse[i] = Tuning.mine_fuse_s
	_phase[i] = 0.0
	_tick[i] = 0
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
		# THE FUSE TICKS. One click per pulse, so the accelerating rhythm is
		# audible as well as visible — a bomb behind a barn still tells you how
		# long you have. It is the deploy click pitched up and way down in level:
		# a smaller relative of a sound you already know, which is the cheapest
		# way to say "same object, later state".
		var pulses := int(_phase[i])
		if pulses != _tick[i]:
			_tick[i] = pulses
			Sfx.play("mine_drop", _mines[i].global_position,
					1.7 + 0.5 * burn, 0.18 + 0.32 * burn)
	if _ring_t > 0.0:
		_ring_t = maxf(_ring_t - delta, 0.0)
		var x := 1.0 - _ring_t / RING_TIME
		var grown := 1.0 - (1.0 - x) * (1.0 - x)            # ease-out snap
		var r: float = maxf(Tuning.mine_radius * grown, 0.5)
		_ring.scale = Vector3(r, 2.5, r)
		_ring_mat.albedo_color.a = 0.5 * (_ring_t / RING_TIME)
		_ring.visible = _ring_t > 0.0
	if _fire_t > 0.0:
		_fire_t = maxf(_fire_t - delta, 0.0)
		var f := 1.0 - _fire_t / FIRE_TIME
		# out FAST and gone: the ring overtakes it, which is what sells the ring
		# as the shockwave rather than as a decal
		var fr: float = Tuning.mine_radius * FIRE_FRAC * (1.0 - (1.0 - f) * (1.0 - f))
		_fire.scale = Vector3.ONE * maxf(fr, 0.5)
		_fire_mat.albedo_color.a = 0.85 * (_fire_t / FIRE_TIME)
		_fire.visible = _fire_t > 0.0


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
	_fire.global_position = at
	_fire_t = FIRE_TIME
	# LAYERED, not louder: a boom pitched an octave down carries the weight of a
	# 40-unit blast, and the blast crack on top is the transient that makes it
	# read as an explosion rather than as a thud.
	Sfx.play("boom", at, 0.62, 1.3)
	Sfx.play("blast", at, 1.2, 0.85)
	# same reason as the radial's: the near miss is the read. Getting out of a
	# 40-unit ring in time should still be felt.
	Juice.boom(at, Tuning.shake_boom_trauma)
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
		# DISTANCE FALLOFF (2026-07-31 user: "further from it should hurt less").
		# It matters far more now the radius is twice what it was: a flat 40 across
		# 40 units meant a bomb dropped anywhere near a fight killed everyone in it
		# equally, so there was no reward for reading the blast and backing off.
		# Linear from full at the centre down to mine_falloff_min at the rim —
		# linear on purpose, because the player has to be able to eyeball it.
		var falloff: float = lerpf(1.0, Tuning.mine_falloff_min,
				clampf(d / maxf(Tuning.mine_radius, 0.001), 0.0, 1.0))
		# missile-class hit: a shield absorbs it and pops (3.3 rule)
		if not (e.has_method("missile_blocked") and e.missile_blocked()) \
				and e.has_method("take_hit"):
			e.take_hit(Tuning.mine_damage * falloff, body, "mine")  # kill credit → the owner
		if e.has_method("apply_shove"):
			e.apply_shove(out * Tuning.mine_knockback * falloff)
