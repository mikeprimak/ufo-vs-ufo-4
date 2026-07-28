## Phase 6.1 toon pipeline (ART_DIRECTION_SPEC §3/§4). One static toolbox —
## consumers `const ArtPipeline := preload(...)` it (NO class_name: the global
## class cache doesn't survive fresh headless runs, and this project's smoke
## discipline depends on them). One static toolbox:
## - toonify(): swaps a subtree's StandardMaterial3Ds for banded-light toon
##   materials (cached per source material, so 87 humans share ONE — draw-call
##   discipline, PERFORMANCE.md). Emissive/unshaded/transparent materials are
##   left alone — those ARE the accents the night look is built around.
## - Outlines ride toonify(outline = true) as a shared next_pass inverted
##   hull: ONLY saucers + abductables ask for it (§3.2 — outlined = matters).
## - apply_identity(): recolors a saucer's emissive strips to its per-player
##   identity color (§4.6 — the only place identity color exists).
## COLORS ARE NOT graded here: scenes and the arena builder are repainted to
## night values at source; this class only changes how they're LIT.

const TOON_SHADER := preload("res://assets/shaders/toon_world.gdshader")
const TERRAIN_SHADER := preload("res://assets/shaders/toon_terrain.gdshader")
const OUTLINE_SHADER := preload("res://assets/shaders/outline_hull.gdshader")
const SKY_SHADER := preload("res://assets/shaders/night_sky.gdshader")

## Shadow band = lit color pulled by this ratio — the §4.1 sand pair's shape
## (#4A4258 -> #2A2438: darker AND cooler, never plain black).
const SHADOW_RATIO := Vector3(0.55, 0.52, 0.64)

## The moon: one direction shared by the sky disc and the directional light so
## the banding provably comes FROM the moon. Slightly warm, cool-white light.
const MOON_DIR := Vector3(0.45, 0.55, -0.55)     # from the scene toward the moon
const MOON_LIGHT_COLOR := Color(0.82, 0.85, 0.96)

## Per-combatant identity colors (§4.6). 2026-07-27 USER RULING — these are no
## longer just the hull strips: a combatant's identity colour now paints
## EVERYTHING it emits. Its lights, its tractor beam, and every weapon it fires
## (machine gun, sniper, missile, radial blast, drone lasers, mines) are the one
## colour, so "who is shooting at me" is answerable from the projectile alone.
## Weapons no longer have colours of their own; §4.5's reserved acid-green beam
## and magenta fire are SUPERSEDED by this (logged in DECISIONS).
## Must read against each other and stay clear of the yield tells (red/amber).
## The player registers first, so index 0 is the player's azure.
const IDENTITY_COLORS: Array[Color] = [
	Color("4da6ff"),  # azure — the player
	Color("ffe44d"),  # yellow
	Color("b84dff"),  # violet
	Color("ff9e4d"),  # orange
	Color("e8e8f5"),  # silver
	Color("7cff4d"),  # lime
]

static var _cache := {}                    # source material rid + outline -> toon material
static var _outline_mat: ShaderMaterial = null


static func identity_color(index: int) -> Color:
	return IDENTITY_COLORS[index % IDENTITY_COLORS.size()]


## The colour of whatever a weapon/beam/mine belongs to. Every FX builder calls
## this instead of hard-coding a hue. Guarded for bodies with no roster (bare
## harness dummies, drones whose owner died mid-frame) — they fall back to the
## player's azure rather than erroring.
static func body_color(body: Node) -> Color:
	if body != null and is_instance_valid(body) and body.has_method("identity_color"):
		return body.identity_color()
	return IDENTITY_COLORS[0]


## Registration-order colour for a combatant. Bodies call this in _ready (their
## TractorBeam has already registered them, being a child) and cache the result.
static func color_for_combatant(body: Node) -> Color:
	return identity_color(maxi(GameState.combatants().find(body), 0))


## Convert every mesh under `root` to banded lighting; `outline` adds the
## shared inverted-hull pass. Safe to call on already-converted trees
## (ShaderMaterials pass through untouched).
static func toonify(root: Node, outline: bool) -> void:
	for mi in _mesh_instances(root):
		if mi.material_override != null:
			mi.material_override = _convert(mi.material_override, outline)
			continue
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.get_surface_override_material(i)
			if src == null:
				src = mi.mesh.surface_get_material(i)
			var out := _convert(src, outline)
			if out != src:
				mi.set_surface_override_material(i, out)


## §4.6: recolor the subtree's EMISSIVE materials (the strips/nose/lights) to
## the saucer's identity color. Per-instance duplicates — five rivals, five
## colors, one shared scene.
static func apply_identity(root: Node, color: Color) -> void:
	for mi in _mesh_instances(root):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.get_surface_override_material(i)
			if src == null:
				src = mi.mesh.surface_get_material(i)
			var std := src as StandardMaterial3D
			if std == null or not std.emission_enabled:
				continue
			var dup: StandardMaterial3D = std.duplicate()
			dup.albedo_color = Color(color.r * 0.25, color.g * 0.25, color.b * 0.25)
			dup.emission = color
			mi.set_surface_override_material(i, dup)


static func terrain_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TERRAIN_SHADER
	return m


static func sky_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SKY_SHADER
	m.set_shader_parameter("moon_dir", MOON_DIR)
	return m


static func _convert(src: Material, outline: bool) -> Material:
	var std := src as StandardMaterial3D
	if std == null:
		return src   # ShaderMaterial (already toon) or null — pass through
	if std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
			or std.emission_enabled \
			or std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return src   # accents (lights, beam cones, shadows) keep their look
	var key := str(std.get_rid()) + ("+o" if outline else "")
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	# The band pair is authored in sRGB (the §4.1 hex palette) and the shadow
	# ratio is an sRGB relationship, so derive the shadow FIRST and convert both
	# to linear afterwards — the shader writes DIFFUSE_LIGHT, which is linear.
	# Skipping this washes the whole world out to pale grey (found by screenshot).
	var c := std.albedo_color
	var shadow := Color(c.r * SHADOW_RATIO.x, c.g * SHADOW_RATIO.y, c.b * SHADOW_RATIO.z)
	m.set_shader_parameter("lit_color", _linear(c))
	m.set_shader_parameter("shadow_color", _linear(shadow))
	if outline:
		m.next_pass = _shared_outline()
	_cache[key] = m
	return m


static func _linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func _shared_outline() -> ShaderMaterial:
	if _outline_mat == null:
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = OUTLINE_SHADER
	return _outline_mat


static func _mesh_instances(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var mi := n as MeshInstance3D
		if mi != null:
			out.append(mi)
		for child in n.get_children():
			stack.append(child)
	return out
