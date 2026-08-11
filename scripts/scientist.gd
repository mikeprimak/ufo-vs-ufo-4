extends "res://scripts/human.gd"
## THE SCIENTIST (H7 — HARVEST_SPEC §8): the high-value specimen. Spawned by
## scientist_director.gd three times a match at a lit site, worth
## `scientist_values[n]` cargo — the ONE exception to all-cargo-is-1 (§2).
##
## It is CARGO, NOT SCORE — the load-bearing balance decision: grabbing it
## banks nothing; you still have to fly it home, visibly, while everyone knows
## you have it (the director puts the carrier tell on whoever holds it). That
## converts "who was nearest when it spawned" (a coinflip) into "who survives
## the run home" (a skill test with a minute of drama).
##
## Inherits everything that makes a human work — the beam, the rise, the
## voomp, the falter-spill drop with its 25s clock (a spilled scientist is a
## contested pile like any other, just a much richer one). What this adds is
## the WORTH and a glow you can read at range: a hot warm beacon over the
## head, because the harvest's rule of light is that warmth sits on exactly
## the things you are there to take.

var worth := 3   # set by the director per spawn (Tuning.scientist_values[n])

var _glow_t := 0.0
var _halo: MeshInstance3D
var _halo_mat: StandardMaterial3D


func _ready() -> void:
	super()
	# the beacon: one additive orb floating over the head — unshaded, no light
	# (PERFORMANCE.md). The pulse is handled in _process; paint_pickup leaves
	# additive/transparent materials alone, so this survives any palette.
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo_mat.albedo_color = Color(1.0, 0.9, 0.6, 0.55)
	var mesh := SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 1.1
	mesh.radial_segments = 10
	mesh.rings = 5
	mesh.material = _halo_mat
	_halo = MeshInstance3D.new()
	_halo.mesh = mesh
	_halo.position = Vector3(0.0, 2.4, 0.0)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(_halo)
	# a little bigger than the crowd — silhouette backs the glow up
	_body.scale = Vector3.ONE * 1.15
	# THE PRIZE STAYS PUT (2026-08-10). The director spawns it at a LIT SITE and
	# the light is the whole announcement (§8) — a scientist who strolls off it
	# turns a landmark everyone raced toward into a search. It does not panic
	# either, which is the better joke: the entire field runs and this one
	# stands in the beam holding a clipboard.
	wanders = false
	panics = false


func cargo_worth() -> int:
	return worth


func _process(delta: float) -> void:
	super(delta)
	# the beacon breathes — a slow warm pulse, not an alarm
	_glow_t += delta
	if _halo != null:
		var k := 0.5 + 0.5 * sin(_glow_t * 3.2)
		_halo.scale = Vector3.ONE * (0.85 + 0.35 * k)
		_halo_mat.albedo_color.a = 0.35 + 0.35 * k
