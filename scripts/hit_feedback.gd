extends Node
## Victim-side hit feedback (2026-07-27 user call: "make it much more obvious
## when your shot connects with someone — this is a reward moment").
##
## When this saucer takes damage its hull FLASHES — in the WEAPON'S colour
## since H6 (HARVEST_SPEC §10.3, superseding the attacker-identity read):
## position says where it came from, colour says WHAT hit you, which is the
## dodge-or-eat information an objective game wants. A killing blow flashes
## longer and blows out to white.
##
## Implementation is one unshaded ADDITIVE shell sized to the hull — a single
## extra draw call, and only while a flash is actually running (PERFORMANCE.md).
## It is deliberately NOT parented under Visual: the death wipeout spins that
## node, the cloak swaps material_override across everything under it, and both
## the decoy and the drones DUPLICATE it (they'd each inherit a flash shell).
## So it rides top_level and is moved to the body each frame it's visible.
##
## Wired through GameState.damage_dealt — the one signal every damage source in
## the game passes through (Health.take_hit) — so no weapon needs to know FX
## exist, including ones added later.

## ⚑ IT IS A SPIKE BURST, NOT A SHELL (2026-07-31 user ruling: "the shield item
## that protects me and the effect when an enemy UFO is hit by my fire are too
## similar — they both look like a shield. I'm thinking make the weapon impact
## less of an oval and more spiky and irregular"). Exactly right, and the fix
## belongs on this side rather than the shield's: a smooth ellipsoid wrapped
## around a hull is the SHIELD's sentence — closed, even, continuous, and it
## means "nothing gets through". Reusing that shape for damage said the opposite
## of what happened. So the flash is now a ragged star of shards blown outward
## from the hit — open, uneven, radiating. Same one extra draw call, same one
## material, same colour rule (the ATTACKER's identity hue): only the silhouette
## changed, and the silhouette was the whole confusion.
##
## The shards are built ONCE into a single ArrayMesh (one draw call, ~14 spikes)
## with random directions and lengths, so the burst is irregular by construction.
## Each hit also spins the whole node to a fresh random orientation, so the same
## mesh never plays the same way twice — irregular in time as well as in shape,
## for the price of setting a rotation.
const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const BASE_RADIUS := 1.75   # hull radius the burst is drawn at profile size 1.0
const SPIKES := 14
const SPIKE_MIN := 0.62     # shard length, as a fraction of BASE_RADIUS...
const SPIKE_MAX := 1.25     # ...and the long ones, which is where "ragged" comes from.
                            # Sized so the burst's FOOTPRINT matches the shell it
                            # replaced — the read had to change, not the loudness
const SPIKE_WIDTH := 0.20   # half-width of a shard's base
const FLATTEN := 0.45       # y squash on the shard directions — a saucer is a disc, and
                            # the spray off one should be a disc too, not a hedgehog

## ⚑ AND IT IS SIZED BY THE HIT (2026-07-31 user ruling — this is now the ONLY
## "you are being attacked" feedback the player gets, because the red screen
## border is deleted with it): "use the existing colour splatches over my ufo to
## indicate damage; scale the size of the coloured splatch to the amount of
## damage took. So if a purple drone shoots me, it's a small purple localized
## splatch, but if purple daddy ufo hits me with a homing missile it's a full
## ufo sized splatch."
##
## Two reasons this is strictly better than the border wash it replaces. It is IN
## THE WORLD — a full-screen vignette says "something happened somewhere", a
## splatch on a hull says who hit whom and where they are — and it already
## carried the attacker's colour, so scaling it by damage turns one effect into a
## complete sentence: WHO hit you, HOW hard, and (because rivals wear it too) how
## hard you are hitting THEM. Removing the border also honours the potato
## doctrine: a full-screen pass over every pixel was the one thing PERFORMANCE.md
## bans outright, and this costs the same one draw call it always did.
var _t := 0.0
var _span := 0.0            # this flash's full duration (kills last longer)
var _size_k := 1.0          # this flash's damage-scaled size, hit_flash_min_scale..hit_flash_scale
var _shell: MeshInstance3D
var _mat: StandardMaterial3D

@onready var body: Node3D = get_parent()


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = Color(1, 1, 1, 0.0)
	var mesh := _build_shards()
	mesh.surface_set_material(0, _mat)
	_shell = MeshInstance3D.new()
	_shell.mesh = mesh
	_shell.top_level = true
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.visible = false
	add_child(_shell)
	GameState.damage_dealt.connect(_on_damage)


## The ragged star: SPIKES three-sided shards fanned out from the origin, each a
## random direction (squashed toward the saucer's own plane) and a random length.
## One PRIMITIVE_TRIANGLES surface — a single draw call for the whole burst, so
## this costs the same as the sphere it replaces (PERFORMANCE.md).
func _build_shards() -> ArrayMesh:
	var verts := PackedVector3Array()
	for i in SPIKES:
		# spread the base angles evenly and jitter them: evenly-spaced shards
		# read as a gear, purely random ones clump and leave bald patches
		var yaw: float = TAU * (float(i) + randf_range(-0.35, 0.35)) / float(SPIKES)
		var pitch := randf_range(-1.0, 1.0) * FLATTEN
		var dir := Vector3(sin(yaw), pitch, cos(yaw)).normalized()
		var tip: Vector3 = dir * BASE_RADIUS * randf_range(SPIKE_MIN, SPIKE_MAX)
		var base: Vector3 = dir * BASE_RADIUS * 0.22
		var side := dir.cross(Vector3.UP)
		if side.length() < 0.01:
			side = dir.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(dir).normalized()
		var w: float = BASE_RADIUS * SPIKE_WIDTH * randf_range(0.6, 1.3)
		# a squashed three-sided pyramid: three base corners, one tip
		var b: Array[Vector3] = []
		for k in 3:
			var a := TAU * float(k) / 3.0 + randf_range(-0.2, 0.2)
			b.append(base + (side * cos(a) + up * sin(a)) * w)
		for k in 3:
			verts.append(b[k])
			verts.append(b[(k + 1) % 3])
			verts.append(tip)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## H6 (HARVEST_SPEC §10.3 — "the hull splatch changes owner"): the burst wears
## the WEAPON'S colour now, not the attacker's identity. Position still says
## where it came from; colour says what hit you — dodge or eat it. The scatter
## is the one multicoloured weapon (§10.1), so its splatches cycle the rainbow —
## a speckle of mixed hues IS the shotgun read. Anything without a table entry
## (a ram, a legacy item) falls back to the old attacker-colour read, and
## terrain stays plain hot red.
func _on_damage(attacker: Node, victim: Node, amount: float, lethal: bool,
		weapon := "") -> void:
	if victim != body:
		return
	var c: Color
	if weapon == "scatter":
		c = ArtPipeline.scatter_color(randi())
	elif ArtPipeline.has_weapon_color(weapon):
		c = ArtPipeline.weapon_color(weapon)
	elif attacker != null:
		c = ArtPipeline.body_color(attacker)
	else:
		c = Color(1.0, 0.35, 0.3)      # terrain/anonymous damage: plain hot red
	if lethal:
		c = c.lerp(Color(1, 1, 1), 0.5)     # the kill blows out toward white
	_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
	_span = Tuning.hit_flash_kill_s if lethal else Tuning.hit_flash_s
	# LINEAR in damage, and clamped at full: a 2-damage drone laser draws a third
	# of the burst a 25-damage torpedo does, which is the ratio the user described.
	# Everything at or above hit_flash_full_damage (mine 40, sniper 50) shares the
	# top size — past "full ufo sized" there is nothing louder for it to say.
	var k := clampf(amount / maxf(Tuning.hit_flash_full_damage, 0.001), 0.0, 1.0)
	_size_k = lerpf(Tuning.hit_flash_min_scale, Tuning.hit_flash_scale, k)
	_t = _span
	# fresh orientation per hit — the same fourteen shards, never the same picture
	_shell.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))


func _process(delta: float) -> void:
	if _t <= 0.0:
		return
	_t = maxf(_t - delta, 0.0)
	var k := _t / _span
	_shell.global_position = body.global_position
	# scale is per-profile: a Mothership's flash has to cover a Mothership
	var size := 1.0
	var visual: Node3D = body.get_node_or_null("Visual")
	if visual != null:
		size = visual.scale.x
	# shards THROW outward: a much bigger growth range than the old shell's 1.35,
	# and eased so they snap out on the first frames and coast — the difference
	# between shrapnel leaving and a bubble inflating
	var grow: float = 0.5 + 0.7 * (1.0 - k * k)
	_shell.scale = Vector3.ONE * size * _size_k * grow
	_mat.albedo_color.a = 0.9 * k
	_shell.visible = _t > 0.0
