extends Node
## Shield — the placeholder DEFENSIVE slot item (3.3; WEAPONS_SPEC §3.1).
## Deployed from the defensive slot on LB (the slot empties on activation —
## §3.1); no gauge, no drain, no hold. Once up it PERSISTS: bullets ricochet
## forever — shield_reflect_chance of snapping straight back at the shooter, so
## emptying a machine gun into a shielded saucer feeds it all back — and a
## missile-class hit (missile / sniper / blast / mine) is absorbed but POPS the bubble
## ("persistent until it takes damage"; bullets never got through, so they
## never count). Rams and swipes still land — the shield stops projectiles,
## not mass (ADDENDUM §5.4). Silent until the audio phase, like everything.

## 2026-07-28 LOOK PASS (user ask: "punch up the shield visuals while staying
## well within low-spec — one easy one is make it not a perfect circle but an
## OVAL more reflective of the ufo shape"). The bubble was one smooth alpha
## sphere: a soap bubble sitting on a saucer. It is now four unshaded meshes and
## nothing else — no shader, no texture, no light, no particle:
##   · SHELL — the sphere squashed to shield_height_scale, so the silhouette is
##     a saucer's silhouette rather than a ball;
##   · GLOW — the same shell again at 98%, ADDITIVE and FRONT-face culled, so
##     you are seeing its far inner wall. Depth through the bubble is longest at
##     the rim, which is exactly where a real force field would light up: a
##     free fresnel, out of geometry rather than a fragment program;
##   · TWO BANDS — thin additive tori, one on the equator (the saucer's own
##     line) and one tilted, counter-rotating. Motion is what separates
##     "energy" from "decal", and rotating a torus costs nothing.
## Everything is tinted with the OWNER'S identity colour (2026-07-27 ruling)
## resolved lazily on first deploy — at _ready the owner isn't registered yet.
const ArtPipeline := preload("res://scripts/art_pipeline.gd")

const BUBBLE_ALPHA := 0.17      # resting shell opacity (the glow adds on top of it now)
const GLOW_ALPHA := 0.13        # the front-culled inner wall — the rim brightening
const BAND_ALPHA := 0.34        # the rotating tori
const FLASH_ALPHA_ADD := 0.35   # extra opacity at full deflect-flash
const FLASH_DECAY := 5.0        # /s flash fade
const FLASH_SWELL := 0.07       # fraction the whole bubble swells on a deflect
const BAND_TILT_DEG := 34.0

var active := false

var _flash := 0.0
var _spin := 0.0
var _breath := 0.0
var _tinted := false
var _bubble: Node3D                 # holds all four meshes — one visibility toggle
var _band_a: MeshInstance3D
var _band_b: MeshInstance3D
var _mat: StandardMaterial3D        # shell
var _glow_mat: StandardMaterial3D
var _band_mat: StandardMaterial3D

@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	# code-built (matches the FX-pool style), parented to the Visual child so it
	# bobs and wobbles with the saucer and hides on wreck
	var r: float = Tuning.shield_radius
	var h: float = r * 2.0 * Tuning.shield_height_scale
	_bubble = Node3D.new()
	# named because it is a stranger in someone else's subtree: it hangs off the
	# saucer's Visual node, so anything walking that tree (the palette painter,
	# the cloak's material swap, a hull rebuild) needs to be able to tell the
	# bubble apart from the hull
	_bubble.name = "ShieldBubble"
	_bubble.visible = false

	_mat = _unshaded(Color(0.4, 0.9, 1.0, BUBBLE_ALPHA), false)
	_bubble.add_child(_shell(r, h, _mat))

	_glow_mat = _unshaded(Color(0.55, 0.95, 1.0, GLOW_ALPHA), true)
	# CULL_FRONT: we render the FAR wall of the bubble, which the near wall then
	# adds over. Longest path through the shell is at the rim — the fresnel look
	_glow_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	_bubble.add_child(_shell(r * 0.98, h * 0.98, _glow_mat))

	_band_mat = _unshaded(Color(0.6, 0.95, 1.0, BAND_ALPHA), true)
	_band_a = _torus(r, _band_mat)
	_bubble.add_child(_band_a)
	_band_b = _torus(r * 0.93, _band_mat)
	_band_b.rotation.z = deg_to_rad(BAND_TILT_DEG)
	_bubble.add_child(_band_b)

	player.get_node("Visual").add_child.call_deferred(_bubble)


func _unshaded(color: Color, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	return m


func _shell(radius: float, height: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 20   # a bubble this size never needs the 64-segment default
	mesh.rings = 10
	mesh.material = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _torus(radius: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.955
	mesh.outer_radius = radius * 1.02
	mesh.rings = 28
	mesh.ring_segments = 5
	mesh.material = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _process(delta: float) -> void:
	_flash = maxf(_flash - FLASH_DECAY * delta, 0.0)
	var on: bool = active and not player.is_wrecked()
	_bubble.visible = on
	if not on:
		return
	# slow opacity breath so a resting bubble is never a dead decal
	_breath = fmod(_breath + delta * Tuning.shield_breath_hz, 1.0)
	var pulse := 0.82 + 0.18 * sin(_breath * TAU)
	_mat.albedo_color.a = BUBBLE_ALPHA * pulse + FLASH_ALPHA_ADD * _flash
	_glow_mat.albedo_color.a = GLOW_ALPHA * pulse + FLASH_ALPHA_ADD * 0.6 * _flash
	_band_mat.albedo_color.a = BAND_ALPHA * pulse + FLASH_ALPHA_ADD * _flash
	# counter-rotating bands, and the whole bubble swells on a deflect
	_spin += delta * deg_to_rad(Tuning.shield_spin_deg)
	_band_a.rotation.y = _spin
	_band_b.rotation.y = -_spin * 1.4
	_bubble.scale = Vector3.ONE * (1.0 + FLASH_SWELL * _flash)


## Deploy (from the defensive slot). Re-deploying while already up just
## refreshes — harmless.
func activate() -> void:
	active = true
	_flash = 1.0
	_apply_identity()
	# the glass whirr — reserved by user ruling for special states (shield/cloak/
	# boost), spent on exactly those three; the pitch names which one
	Sfx.play("special", player.global_position)


## ⚡ The quiet off-switch (energy mode, 2026-08-11): drop the bubble without
## the missile-pop flash — the player toggled it off, or the battery died.
## Harmless in pickup mode (nothing calls it there).
func deactivate() -> void:
	active = false


## The bubble is SHIELD BLUE since H6 (HARVEST_SPEC §10.1 — weapon colour, not
## the owner's identity): blue bubble = "my shots will bounce, don't waste
## them", whoever is wearing it. Washed toward white so it still reads as GLASS
## rather than as a coloured blob.
func _apply_identity() -> void:
	if _tinted:
		return
	_tinted = true
	# white-lerps kept LOW (render-tuned): the glow and the bands are additive, so
	# over anything pale they wash toward white on their own
	var c := ArtPipeline.weapon_color("shield")
	var shell := c.lerp(Color(1, 1, 1), 0.35)
	_mat.albedo_color = Color(shell.r, shell.g, shell.b, _mat.albedo_color.a)
	var glow := c.lerp(Color(1, 1, 1), 0.18)
	_glow_mat.albedo_color = Color(glow.r, glow.g, glow.b, _glow_mat.albedo_color.a)
	_band_mat.albedo_color = Color(c.r, c.g, c.b, _band_mat.albedo_color.a)


## Called (via player bullet_deflect) when a tracer hits us while shielded.
## Returns the ricochet direction, or ZERO when the shield is down.
func deflect_dir(hit_pos: Vector3, shooter_pos: Vector3) -> Vector3:
	if not active:
		return Vector3.ZERO
	_flash = 1.0
	Sfx.play("deflect", hit_pos, randf_range(0.95, 1.05))

	# the revenge roll: straight back at the shooter, smeared in a narrow cone
	var to_shooter := shooter_pos - hit_pos
	if randf() < Tuning.shield_reflect_chance and to_shooter.length() > 0.5:
		return _smear(to_shooter.normalized(), Tuning.shield_reflect_cone_deg)

	# otherwise: any random direction that flies AWAY from the bubble
	var out := hit_pos - player.global_position
	out = out.normalized() if out.length() > 0.01 else Vector3.UP
	var rnd := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	rnd = rnd.normalized() if rnd.length() > 0.01 else out
	if rnd.dot(out) < 0.0:  # keep it in the outward hemisphere
		rnd = -rnd
	return rnd


## Called (via player missile_blocked) when a missile-class hit lands on
## us. True while the shield is up: the boom plays, nothing gets through — and
## the hit is what finally breaks the bubble.
func absorb_missile() -> bool:
	if not active:
		return false
	_flash = 1.0
	active = false
	return true


static func _smear(dir: Vector3, cone_deg: float) -> Vector3:
	var perp := dir.cross(Vector3.UP)
	if perp.length() < 0.01:
		perp = dir.cross(Vector3.RIGHT)
	perp = perp.normalized().rotated(dir, randf() * TAU)
	return dir.rotated(perp, randf() * deg_to_rad(cone_deg)).normalized()
