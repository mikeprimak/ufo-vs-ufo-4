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

## ---- PALETTE MODE (2026-07-28, ART_DIRECTION_SPEC_BLUE_WORLD.md) ------------
## The blue-world spec is explicitly a SECOND scheme, not a replacement: "it
## supersedes that spec's palette section and its dark-saucer-body decision FOR
## THIS TEST WORLD ONLY, so the two can be compared." So it lives here as a mode
## rather than as an edit — every arena declares which palette it is built in,
## and NIGHT behaviour is byte-identical to what it always was.
##
##   NIGHT — ART_DIRECTION_SPEC §4: dark hull + identity strips, banded world.
##   BLUE  — three jobs, three colour classes that never borrow from each other:
##           the world is one desaturated blue hue (value + silhouette only),
##           saucers are WHOLE-BODY vivid saturated, pickups are uniform warm
##           white. Nothing crosses over — that separation IS the readability
##           system, which is why it has to be enforced in one place.
##
## ⚑ THE BLUE WORLD IS NOT FLAT ANY MORE (2026-07-28 user ruling: "the ufo in the
## blue world looks too flat — eliminate the flat art element and make the world
## just low poly 3D"). The colour SYSTEM is untouched; the SHADING under it is
## gone. Three things were making it flat and all three are lifted in BLUE mode:
##   · saucers and pickups were SHADING_MODE_UNSHADED, so they were a solid
##     silhouette of one colour with no light on them at all;
##   · world geometry ran the banded toon shader — two or three hard steps;
##   · the terrain ran the banded terrain shader over its vertex colours.
## All of it is ordinary lit material now: one moon, lambert falloff, specular
## off, roughness 1. A low-poly mesh lit that way shades face by face, which is
## where the form comes from — the geometry does the work, not a shader.
## NIGHT is byte-identical to what it always was: the toon look there is
## approved, and this ruling was about the other world.
const PALETTE_NIGHT := 0
const PALETTE_BLUE := 1
## REAL (2026-07-31 user ask, the third experiment): the imported assets are
## shown AS THEY SHIPPED — realistic colours, no repaint, no toon banding, no
## outlines, no value ladder. "I want to see them with their existing look;
## maybe only the lighting of the arena can impact them." So this mode does as
## close to NOTHING as the identity system allows:
##   · world + pickups keep their MTL materials untouched (paint_pickup is a
##     no-op; the Ember/Beacon accents are emissive already and survive);
##   · saucers still paint whole-body identity colour (metal/glass/lights, the
##     BLUE recipe) — one colour per combatant is load-bearing (2026-07-27
##     ruling) and the saucer is not an imported asset, so nothing is betrayed;
##   · identity pool is the NIGHT set (azure player) — the BLUE pool exists to
##     avoid blue-on-blue camouflage, which a realistic world doesn't have.
const PALETTE_REAL := 2

## Set by the arena builder in _enter_tree, which runs before any saucer or
## abductable _ready (Godot propagates enter_tree across the whole added subtree
## before it propagates ready). It is a static on an autoload-free script, so it
## outlives scene changes — every arena MUST declare its own, or it inherits the
## last one played.
static var palette := PALETTE_NIGHT

## BLUE-world player hues (spec §3). Vivid and saturated, and **none of them is
## blue** — blue is the world, so a blue saucer would camouflage. The spec
## offers six candidates for five players and asks for one to be dropped; this
## project fields SIX combatants (you + five rivals), so all six are used and
## spec open #1 resolves itself. Ordered player-first, like the night set.
const BLUE_IDENTITY_COLORS: Array[Color] = [
	Color("2bff6b"),  # green — the player
	Color("ffe81f"),  # yellow
	Color("ff8a1f"),  # orange
	Color("ff2e4c"),  # red
	Color("ff4fd8"),  # pink
	Color("a64bff"),  # purple
]

## Every pickup in the blue world is the SAME warm white at the SAME brightness
## (spec §4): categories are read by silhouette, never by hue or by how bright
## they are. Warm because it is neither the world's blue nor any player's hue —
## firelight against a cold night, and the only warm light in the world is
## sitting on exactly the things you are there to harvest.
const PICKUP_WARM := Color("ffe6bf")

## The hull's base metal (2026-07-31). Neutral, slightly cool, mid-value: it has
## to take a tint of ANY of the six identity hues without turning muddy, and it
## has to stay lighter than the world so a saucer never sinks into it.
const SAUCER_METAL := Color(0.60, 0.62, 0.67)

## ---- CACHES ----------------------------------------------------------------
## ⚑ KEYED ON THE SOURCE MATERIAL OBJECT, NEVER ON ITS RID (fixed 2026-07-29).
## These are statics on a script that outlives every scene change, and the old
## key was `str(material.get_rid())`. RIDs are INDICES INTO A FREE LIST: free the
## old arena's materials and the next arena's materials are handed the same
## numbers back. So the second world you loaded in a session could look up a
## mesa and be given the toon material built for something else entirely —
## typically much darker, which is what a world rendering nearly black looks
## like. It only ever bit on the SECOND load, which is exactly the shape of the
## "loads to a black screen, works if I try again" report.
## Keying on the Material itself also fixes it structurally rather than by luck:
## a Dictionary key holds a reference, so a cached source material cannot be
## freed, so its RID cannot be recycled underneath us. clear_caches() below is
## what stops that from becoming a leak.
static var _toon_cache := {}               # source Material -> banded toon material
static var _toon_outline_cache := {}       # ...same, with the outline pass hung off it
static var _blue_outline_cache := {}       # source Material -> a duplicate carrying the outline pass
static var _outline_mat: ShaderMaterial = null
static var _saucer_mats := {}              # identity colour -> one flat hull material
static var _pickup_mat: StandardMaterial3D = null


## Drop everything. Called on every scene transition (GameState._leave_match):
## the caches key on materials belonging to a world that is about to be freed,
## and a handful of materials is cheap to rebuild against never being wrong.
static func clear_caches() -> void:
	_toon_cache.clear()
	_toon_outline_cache.clear()
	_blue_outline_cache.clear()
	_saucer_mats.clear()
	_pickup_mat = null


static func identity_color(index: int) -> Color:
	var pool := BLUE_IDENTITY_COLORS if palette == PALETTE_BLUE else IDENTITY_COLORS
	return pool[index % pool.size()]


## ---- WEAPON COLOURS (H6, HARVEST_SPEC §10 — 2026-08-10 user ruling: "we're
## abandoning the idea of each UFO having its own color. I'd rather use color to
## signify specific items — each weapon will have its own color").
## In a deathmatch colour answered WHO; in an objective game it answers WHAT —
## incoming fire is more useful telling you whether to dodge or eat it than who
## sent it. ONE table, THREE consumers: the projectile FX, the HUD item icon,
## and the hull splatch (hit_feedback). Never re-declared per weapon.
## Saucer identity is PARKED, not resolved (§10) — body_color below still
## exists for the things a saucer IS (hull, beam, scoreboard), just no longer
## for the things it FIRES.
const WEAPON_COLORS := {
	# offensive (§10.1)
	"missile":     Color("ff3b3b"),   # torpedo — red
	"machine_gun": Color("3dff74"),   # laser — green
	"sniper":      Color("b84dff"),   # purple
	"radial":      Color("ffe14d"),   # area blast — yellow
	"scatter":     Color("f2f4f8"),   # marker only — the shotgun is a RAINBOW (SCATTER_COLORS)
	# defensive (§10.1 — turbo/cloak/EMP hues ASSUMED, form is the secondary read)
	"shield":      Color("3d8bff"),   # blue
	"boost":       Color("ffd98f"),   # star mode — gold/white
	"cloak":       Color("f2f2f8"),   # white
	"mine":        Color("ff2e2e"),   # black WITH red — this is the red half; the casing is dark
	"emp":         Color("4df2ff"),   # cyan/white-hot (never shield blue — they'd collide)
}

## The shotgun's pellets are multicoloured BY RULE (§10.1: "reads as a category,
## not a hue") — bolts, icon strokes and splatches index into this.
const SCATTER_COLORS: Array[Color] = [
	Color("ff3b3b"), Color("ff9e3d"), Color("ffe14d"),
	Color("3dff74"), Color("3d8bff"), Color("b84dff"),
]


## The one lookup. Unknown ids (a ram, a wall, a legacy item) get white — the
## splatch and icons treat "not in the table" as "no weapon colour" and fall
## back themselves.
static func weapon_color(id: String) -> Color:
	return WEAPON_COLORS.get(id, Color(1, 1, 1))


static func has_weapon_color(id: String) -> bool:
	return WEAPON_COLORS.has(id)


static func scatter_color(i: int) -> Color:
	return SCATTER_COLORS[absi(i) % SCATTER_COLORS.size()]


## The colour of whatever a saucer ITSELF is painted/registered as — hull,
## tractor beam, scoreboard row, kill feed. NO LONGER the weapons' colour
## (H6: weapons own their own, above). Guarded for bodies with no roster (bare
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
##
## In the BLUE world there is no banding — the arena's own lit materials are the
## look (see the palette header). The call still has a job there, because the
## OUTLINE half is unaffected: outlines are silhouette, not shading, and the blue
## spec §5 keeps them on saucers and abductables.
static func toonify(root: Node, outline: bool) -> void:
	if not Tuning.outline_enabled:
		outline = false      # 2026-07-31: the black inverted-hull line is OFF everywhere
	if palette == PALETTE_REAL:
		return   # assets keep their shipped look — no banding, no outlines
	if palette == PALETTE_BLUE:
		if outline:
			_outline_only(root)
		return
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


## Hang the shared inverted-hull outline off whatever material a mesh already
## has, without touching how it is lit. Duplicated per source material and
## cached, because next_pass is a property of the material, not of the instance.
static func _outline_only(root: Node) -> void:
	if not Tuning.outline_enabled:
		return   # don't duplicate a pile of materials just to hang null off them
	for mi in _mesh_instances(root):
		for i in maxi(mi.mesh.get_surface_count() if mi.mesh else 0, 0):
			var src: Material = mi.get_surface_override_material(i)
			if src == null and mi.mesh != null:
				src = mi.mesh.surface_get_material(i)
			if src == null:
				continue
			if src.next_pass != null:
				continue        # already outlined (idempotent — hulls get rebuilt)
			if not _blue_outline_cache.has(src):
				var dup: Material = src.duplicate()
				dup.next_pass = _shared_outline()
				_blue_outline_cache[src] = dup
			mi.set_surface_override_material(i, _blue_outline_cache[src])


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


## ---- The two painting entry points -----------------------------------------
## Everything that is not scenery goes through one of these, so the palette rule
## is enforced in ONE place instead of at every call site. Both are safe to call
## again (a live roster swap rebuilds a hull from scratch).

## A saucer: hero object, always outlined. NIGHT paints a dark hull with identity
## strips; BLUE paints the WHOLE craft in the player's one saturated hue (spec
## §3) — body, dome, lights, all of it. That is not decoration: a fully
## saturated craft against a desaturated one-hue world cannot be lost at any
## distance or angle, and because the whole hull is the colour there is nothing
## to occlude when it banks or spins.
static func paint_saucer(body: Node, visual: Node3D, color: Color) -> void:
	if palette == PALETTE_NIGHT:
		toonify(body, true)
		apply_identity(visual, color)
		return
	# BLUE and REAL both paint the whole craft in the identity colour (metal
	# hull / glass dome / hot lamps) — in REAL the world is realistic, so the
	# vivid one-colour craft is what keeps combatants readable against it.
	# SKIP_IN_HULL is not optional here: shield_item.gd parents its bubble under
	# the saucer's Visual on purpose (so it bobs and wobbles with the hull), and
	# painting a transparent energy shell with the opaque hull material would wrap
	# the saucer in a solid green shell. It never bit before only because both
	# paint calls happen at _ready, before the deferred bubble arrives — repainting
	# a LIVE saucer (repaint_hull, after a cloak) is what makes it reachable.
	for mi in _mesh_instances(visual, SKIP_IN_HULL):
		mi.material_override = _saucer_material(color, _part_class(mi))
	# the body outside Visual (the blob shadow) still wants the normal treatment;
	# it is transparent, so _convert passes it straight through
	toonify(body, false)


## Which of the three saucer material classes this mesh belongs to. Reads the tag
## saucer_hulls.gd stamps on every part; the emissive test is the fallback for
## meshes built somewhere else (a bare harness dummy, an older duplicated hull),
## and it can only tell "accent" from "hull" — which is what the tag exists to fix.
static func _part_class(mi: MeshInstance3D) -> String:
	var tag := mi.get_meta("part_class", "") as String
	if tag != "":
		return tag
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return "hull"
	var src: Material = mi.get_surface_override_material(0)
	if src == null:
		src = mi.mesh.surface_get_material(0)
	var std := src as StandardMaterial3D
	return "light" if (std != null and std.emission_enabled) else "hull"


## An abductable: the other outlined class (§3.2 — outlined = interactable).
## NIGHT keeps the per-scene night colours; BLUE makes the WHOLE object uniform
## warm-white emissive — the whole cow, the whole tractor, the whole farmer.
static func paint_pickup(root: Node) -> void:
	if palette == PALETTE_REAL:
		return   # the whole point of the mode: the model IS the look
	if palette != PALETTE_BLUE:
		toonify(root, true)
		return
	var mat := _pickup_material()
	for mi in _mesh_instances(root):
		mi.material_override = mat


## LIT, emissive, outlined. It was UNSHADED until 2026-07-28 — one solid colour
## from every angle, which is what "the ufo looks too flat" was: with no light on
## it, a saucer is its own silhouette and nothing more. It takes the moon now,
## so the dome, the rim and the underside separate from each other and the hull
## reads as an object. The emission underneath is what keeps it visible at any
## distance and what feeds the tight bloom (spec §5 — emissive costs nothing
## precisely because it illuminates nothing); the lighting on top is what gives
## it form. Specular off and roughness 1: this is a low-poly matte object, not
## plastic, and a moving highlight would compete with the identity colour.
##
## VALUE VARIETY INSIDE ONE HUE, and it is load-bearing rather than decorative.
## Painting every part identically passed the spec's readability test and failed
## a different one that a render caught immediately: with the nose the same
## colour as the hull **you cannot tell which way a saucer is pointing**, and
## facing IS the aim (AIMING_SPEC §3, saucer_hulls rule 1). So the parts differ
## in BRIGHTNESS and FINISH, never in hue — exactly the technique the blue spec
## prescribes for the world (§2, "hue variety is what kills a minimal palette;
## value variety does not"). One craft, one colour, and you can still read where
## its nose is at fifty units.
##
## ⚑ THREE CLASSES SINCE 2026-07-29 (user: "I want it all green but refined to
## look more material accurate — the body should look like green metal, the dome
## green glass, the lights green lights"). It was two, and the dome was lumped in
## with the rim lights because both were authored emissive. The hue is untouched;
## what changed is that each class now says what it is MADE of:
##   HULL  — green METAL. Metallic with a tight roughness, so the moon puts a
##           narrow hot highlight on whichever facets face it and the disc reads
##           as a machined surface rather than a coloured shape. Its emission is
##           deliberately the LOWEST of the three: emission is what survives at
##           range, but too much of it flattens out the very shading that makes
##           it read as metal in the first place.
##   GLASS — green GLASS. Alpha, near-zero roughness and a rim term: you see the
##           hull through the canopy, it catches a sharp specular, and the edge
##           of the dome lights up where it turns away. Back-face culled, so it
##           is one layer of glass and not two.
##   LIGHT — green LIGHTS. The nose and the rim lamps, and the only class whose
##           emission is loud enough to be the thing you see first. Still LIT
##           rather than unshaded (the 2026-07-28 low-poly ruling) — the emission
##           does the work that SHADING_MODE_UNSHADED used to.
## Three materials per identity colour, so six saucers share eighteen, not sixty.
static func _saucer_material(color: Color, kind: String) -> StandardMaterial3D:
	var key := color.to_html(false) + "+" + kind
	if _saucer_mats.has(key):
		return _saucer_mats[key]
	var m := _lit_material()
	match kind:
		"glass":
			# OPAQUE TINTED GLASS since 2026-07-31 (user: "make the dome not
			# see-through — it should be opaque, but with the look of tinted
			# coloured glass"). See-through was doing real damage: you read the
			# hull's silhouette THROUGH the canopy, so the craft's most readable
			# landmark was the one part with no shape of its own. Tinted glass is
			# a value+finish job, not a transparency job — a DEEP version of the
			# identity hue, near-mirror roughness and a hot rim, so the moon and
			# the sky are what you see in it instead of the disc behind it.
			m.albedo_color = color.lerp(Color(0, 0, 0), Tuning.saucer_glass_tint)
			m.roughness = 0.05
			m.metallic = 0.55             # glass with a coating — it REFLECTS, it doesn't transmit
			m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			m.rim_enabled = true          # the lit edge is most of what says "glass"
			m.rim = 0.9
			m.rim_tint = 0.25
			m.emission_enabled = true
			m.emission = color
			# THE DOME IS A BIT LIT (2026-07-31 user ask: "make the dome look like
			# it is a bit lit as well — without actual light of course"). Emission
			# is exactly how you buy that for nothing: it brightens the canopy and
			# illuminates nothing, so there is no extra light in the scene and no
			# cost on the target machine. Still the second-darkest of the three
			# classes — a canopy with something on inside it, not a lamp.
			m.emission_energy_multiplier = Tuning.blue_saucer_emission \
					* Tuning.saucer_dome_emission
		"light":
			# the white-wash was 0.6 and had to come down on 2026-07-31: with the
			# body now mostly METAL, the lamps and the new rim strip are carrying
			# most of the identity read, and a lamp lerped 60% to white is a white
			# lamp. Emission (×3) still makes them the hottest thing on the craft —
			# they just stay the right colour while doing it.
			m.albedo_color = color.lerp(Color(1, 1, 1), 0.25)
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = Tuning.blue_saucer_emission \
					* Tuning.blue_light_emission_mult
			m.next_pass = _shared_outline()
		_:
			# METAL FIRST, IDENTITY SECOND (2026-07-31 user: "make the body of the
			# ufo more metallic in colour — mostly metal colour with some of the
			# player's theme colour as a tint"). The hull was painted the identity
			# hue outright, which made a saucer a coloured shape rather than a
			# machine. It is brushed metal now, pulled `saucer_body_tint` of the
			# way toward the owner's colour — and identity does NOT suffer for it,
			# because the dome, the rim strip, the landing lights and everything
			# the craft FIRES are still full-strength hue. The body says "machine";
			# the lights say "whose".
			m.albedo_color = SAUCER_METAL.lerp(color, Tuning.saucer_body_tint)
			m.metallic = Tuning.blue_saucer_metallic
			m.roughness = Tuning.blue_saucer_roughness
			m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			m.emission_enabled = true
			m.emission = color
			# emission stays on (it is what survives at range) but is pulled well
			# down: a self-lit hull washes out the very shading that reads as metal
			m.emission_energy_multiplier = Tuning.blue_saucer_emission * 0.25
			m.next_pass = _shared_outline()
	_saucer_mats[key] = m
	return m


## ONE material for every pickup in the world — same hue, same brightness, by
## rule (spec §4: brightness tiers are explicitly rejected; silhouette does all
## the categorising). Being literally one material is also the cheapest possible
## answer for ~90 abductables. Lit since 2026-07-28, same reasoning as the
## saucers: silhouette does the categorising, but a cow still has to look like an
## object rather than a cow-shaped hole full of light.
## The outline pass is behind `Tuning.blue_pickup_outline` since 2026-07-31
## (potato doctrine): next_pass means every abductable mesh is DRAWN TWICE, and
## warm-white emissive on a dark blue world already can't be mistaken for
## scenery. Saucers keep their outlines — six heroes, not ninety props.
static func _pickup_material() -> StandardMaterial3D:
	if _pickup_mat == null:
		_pickup_mat = _lit_material()
		_pickup_mat.albedo_color = PICKUP_WARM
		_pickup_mat.emission_enabled = true
		_pickup_mat.emission = PICKUP_WARM
		_pickup_mat.emission_energy_multiplier = Tuning.blue_pickup_emission
		if Tuning.blue_pickup_outline:
			_pickup_mat.next_pass = _shared_outline()
	return _pickup_mat


## The blue world's house style: ordinary lighting, no shine, no banding. Every
## surface in that world is built from this, so "low poly 3D" is one function.
static func _lit_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


## The heightfield's material. NIGHT bands it in-shader over the district vertex
## colours; BLUE just lights those same vertex colours normally (2026-07-28).
static func terrain_material() -> Material:
	if palette == PALETTE_NIGHT:
		var m := ShaderMaterial.new()
		m.shader = TERRAIN_SHADER
		return m
	var s := _lit_material()
	s.vertex_color_use_as_albedo = true
	s.vertex_color_is_srgb = true      # the ladder is authored in sRGB, like the shader's pow(2.2)
	s.cull_mode = BaseMaterial3D.CULL_DISABLED  # heightfield winding is authored top-down
	return s


## EVERY arena declares its palette in _enter_tree. This is a static that
## outlives scene changes, so an arena that forgets inherits whatever was played
## last — hence the declaration is the API, not the variable. Switching modes
## drops the blue caches: their contents are keyed on a colour pool and on
## Tuning dials that only mean anything inside one mode.
static func declare_palette(p: int) -> void:
	if p == palette:
		return
	palette = p
	_saucer_mats.clear()
	_pickup_mat = null
	_blue_outline_cache.clear()   # outline duplicates of the OTHER world's materials


## `overrides` are night_sky.gdshader uniforms — the blue world retunes the
## gradient, haze and moon through it rather than through a second shader.
static func sky_material(overrides := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SKY_SHADER
	m.set_shader_parameter("moon_dir", MOON_DIR)
	for k in overrides:
		m.set_shader_parameter(k, overrides[k])
	return m


static func _convert(src: Material, outline: bool) -> Material:
	var std := src as StandardMaterial3D
	if std == null:
		return src   # ShaderMaterial (already toon) or null — pass through
	if std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
			or std.emission_enabled \
			or std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return src   # accents (lights, beam cones, shadows) keep their look
	var cache: Dictionary = _toon_outline_cache if outline else _toon_cache
	if cache.has(std):
		return cache[std]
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
	cache[std] = m
	return m


static func _linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## The inverted-hull black line. RETURNS NULL SINCE 2026-07-31 (user: "remove the
## solid black outline effect I have on my UFOs and other objects in the env — we
## added that to add visual pop, but I want to revert to simple low poly 3D").
## Left as one gate rather than deleted at ~8 call sites: `next_pass = null` is
## exactly "no outline", the whole effect goes off with one dial, and the potato
## doctrine gets the win for free (every outlined mesh was drawn TWICE).
static func _shared_outline() -> ShaderMaterial:
	if not Tuning.outline_enabled:
		return null
	if _outline_mat == null:
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = OUTLINE_SHADER
	return _outline_mat


## Strangers living inside a saucer's Visual subtree that the hull painter must
## leave alone — they have their own look and their own rules.
## GhostShell joined it on 2026-07-31: the cloak's unified silhouette carries its
## own transparent material by design (cloak_item.gd), and painting it with the
## opaque hull material would restore the saucer mid-cloak.
## DamageFX joined on 2026-08-01: the damage states' scorch smears and dome
## cracks are soot, not saucer — painting them the identity colour would erase
## the injury the moment the hull repainted.
const SKIP_IN_HULL := ["ShieldBubble", "GhostShell", "DamageFX"]


## Every MeshInstance3D under `root`, minus any subtree whose node name is in
## `skip` (pruned, not just filtered — the children go too).
static func _mesh_instances(root: Node, skip: Array = []) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if not skip.is_empty() and skip.has(String(n.name)):
			continue
		var mi := n as MeshInstance3D
		if mi != null:
			out.append(mi)
		for child in n.get_children():
			stack.append(child)
	return out
