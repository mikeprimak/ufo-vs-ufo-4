extends Control
## Attacker-side hit feedback (2026-07-27 user call — the reward moment, and
## "enemy life indicator should appear over their UFO when you are dealing
## damage to them"). Two things, both driven off GameState.damage_dealt:
##
## 1. HITMARKER — four ticks snap in around the crosshair the instant one of
##    YOUR shots connects, and a KILL callout takes over when it finishes them.
##    Confirmation belongs on the crosshair because that's where your eyes are
##    while shooting; the victim's own flash (hit_feedback.gd) confirms it out
##    in the world, and the two together are what make a hit read.
##
## 2. ENEMY HEALTH TAGS — a small bar floats over any saucer you have damaged
##    recently (enemy_tag_s), then fades out. Deliberately NOT a permanent
##    overhead bar on everyone: that would be a target UI, and AIMING_SPEC §4
##    keeps the assist layer invisible. It appears BECAUSE you hurt them, so it
##    reads as feedback on your own damage rather than as a targeting aid, and
##    it disappears the moment you stop shooting them.
##
## Immediate-mode 2D like the rest of the HUD — no textures, no nodes per
## enemy. World positions are unprojected through the active camera, so tags
## hide behind the camera, out of range, and on cloaked/dead saucers.
## Lives at AimSystem/UI/TargetHUD.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

const TAG_W := 86.0
const TAG_H := 9.0
const TAG_LIFT := 3.4        # world units above the hull the tag floats
const MARK_INNER := 9.0      # hitmarker tick span, inner...
const MARK_OUTER := 19.0     # ...to outer
const COL_HP_HI := Color("4dffc3")
const COL_HP_MID := Color("ffc857")
const COL_HP_LO := Color("ff3b3b")

var _mark_t := 0.0
var _kill_t := 0.0
var _kill_text := "KILL"     # "CONTRIBUTION KILL" when you scored without finishing (2026-07-31)
var _assist_t := 0.0         # you hurt them, someone else was credited (2026-07-28)
var _tags := {}              # victim Node -> seconds of tag life left
var _drawn := false          # something was on the canvas last frame — needs one clearing repaint
var _bold: FontVariation     # the callout's headline face (2026-07-31 buildout)

@onready var _aim: Node = get_node("../..")            # AimSystem
@onready var _player: Node3D = get_node("../../..")    # the saucer we belong to
@onready var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.7
	GameState.damage_dealt.connect(_on_damage)
	GameState.kill_scored.connect(_on_kill)


func _on_damage(attacker: Node, victim: Node, _amount: float, _lethal: bool,
		_weapon := "") -> void:
	if attacker != _player or victim == _player:
		return
	_mark_t = Tuning.hitmarker_s
	# the tag stays booked even on a lethal hit: _draw_tags skips wrecked bodies
	# anyway, and the entry is what tells us an ASSIST is owed a moment later
	_tags[victim] = Tuning.enemy_tag_s


## KILL is credit-driven since 2026-07-28, not killing-blow-driven — the board
## and the callout can never disagree. If you were working on someone and
## somebody ELSE was credited, you get ASSIST instead: without it, damage-based
## credit would look like the game quietly eating your kills.
## 2026-07-31 user ask: "if you get a kill by contributing to the damage, but not
## the final hit, it should say 'contribution kill'". Shared credit hands you a
## kill for a wreck you may not even have been looking at, so the callout now
## names which kind you got. Same score, same weight on the board — the word is
## the explanation, not a lesser prize, which is why it is still KILL and still
## in the KILL colour rather than being demoted toward the ASSIST treatment.
func _on_kill(killer: Node, victim: Node, finisher: bool) -> void:
	if victim == _player:
		return
	if killer == _player:
		_kill_t = Tuning.hitmarker_kill_s
		_kill_text = "KILL" if finisher else "CONTRIBUTION KILL"
	elif _tags.has(victim):
		_assist_t = Tuning.hitmarker_kill_s
	_tags.erase(victim)   # nothing to report on a corpse (and it respawns soon)


func _process(delta: float) -> void:
	_mark_t = maxf(_mark_t - delta, 0.0)
	_kill_t = maxf(_kill_t - delta, 0.0)
	_assist_t = maxf(_assist_t - delta, 0.0)
	var stale: Array = []
	for v in _tags:
		_tags[v] -= delta
		if _tags[v] <= 0.0 or not is_instance_valid(v):
			stale.append(v)
	for v in stale:
		_tags.erase(v)
	if _busy():
		queue_redraw()
	elif _drawn:
		_drawn = false
		queue_redraw()   # one last repaint to clear the canvas


func _busy() -> bool:
	return _mark_t > 0.0 or _kill_t > 0.0 or _assist_t > 0.0 or not _tags.is_empty()


func _draw() -> void:
	_drawn = _busy()
	_draw_tags()
	_draw_hitmarker()


# ------------------------------------------------------------------ hitmarker

func _draw_hitmarker() -> void:
	if _mark_t <= 0.0 and _kill_t <= 0.0 and _assist_t <= 0.0:
		return
	var c: Vector2 = _aim.reticle_pos
	if _mark_t > 0.0:
		# four diagonal ticks that snap OUT and fade — reads instantly at the
		# centre of the screen without ever obscuring what you're shooting
		var k := _mark_t / Tuning.hitmarker_s
		var spread: float = MARK_INNER + (MARK_OUTER - MARK_INNER) * (1.0 - k)
		var col := Color(1, 1, 1, 0.35 + 0.65 * k)
		const DIAGONALS: Array[Vector2] = [
			Vector2(0.7071, 0.7071), Vector2(0.7071, -0.7071),
			Vector2(-0.7071, 0.7071), Vector2(-0.7071, -0.7071)]
		for n in DIAGONALS:
			draw_line(c + n * spread, c + n * (spread + 8.0), col, 2.5, true)
	if _kill_t > 0.0:
		# MUCH larger since 2026-08-01 (user verdict) — the long form still gets
		# a smaller face so it fits across the screen
		var px := 56 if _kill_text == "KILL" else 36
		_draw_callout(c, _kill_text, _kill_t, px, Color(1.0, 0.35, 0.3))
	elif _assist_t > 0.0:
		# quieter than KILL in every dimension — smaller, cooler, dimmer. It is
		# an explanation ("your damage counted, someone else finished them"),
		# not a reward, and it must never be mistaken for one. Deliberately NOT
		# given the polished celebration treatment below.
		_draw_quiet(c, "ASSIST", _assist_t, 19, Color(0.62, 0.82, 0.95, 0.75))


## THE KILL CALLOUT, POLISHED (2026-07-31 buildout: "when I get a kill, the hud
## should celebrate — the 'KILL' that shows on screen should be polished").
## Three beats in one draw: a PUNCH-IN (oversized on the first frames, settling
## fast), a white-hot flash cooling to the kill red, and a pair of rules
## sliding out from the word's ends — then it holds and fades. The big count
## celebration lives in combat_hud's bottom-left block; this is the confirming
## word at the point your eyes already are. Set well clear of the crosshair:
## the dead saucer's health tag can still be on screen at that height.
func _draw_callout(c: Vector2, text: String, life: float, base_px: int, tint: Color) -> void:
	var k := life / Tuning.hitmarker_kill_s          # 1 → 0 across the callout
	var age := 1.0 - k
	var punch := exp(-age * 9.0)                     # 1 at birth, gone a third in
	var px := int(base_px * (1.0 + 0.55 * punch))
	var col := tint.lerp(Color(1, 1, 1), punch * 0.8)
	col.a = minf(1.0, k * 1.6)                       # hold, then fade out
	var w := _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# BELOW the crosshair since 2026-08-01: the big face collided with the
	# full-height health bar above the reticle's resting height, and the space
	# under the reticle is where the wreck you just made is — the word lands on
	# the deed. (The corpse's health tag is erased on kill, so nothing is there.)
	var at := c + Vector2(-w * 0.5, 96.0)
	# four-direction outline + drop under a bright core — the round-7 reticle
	# rule (shadow under core) applied to type
	for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 2)]:
		draw_string(_bold, at + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(0, 0, 0, 0.8 * col.a))
	draw_string(_bold, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	# the rules slide OUT from the word's ends and fade — the motion is the beat
	var mid := at.y - px * 0.32
	var slide := 14.0 + 46.0 * (1.0 - punch)
	var ra := col.a * (0.35 + 0.65 * k)
	for sgn in [-1.0, 1.0]:
		var x0: float = c.x + sgn * (w * 0.5 + 12.0)
		draw_line(Vector2(x0, mid), Vector2(x0 + sgn * slide, mid),
				Color(col.r, col.g, col.b, ra), 3.0, true)


## The unceremonious form — ASSIST keeps the old plain treatment on purpose.
func _draw_quiet(c: Vector2, text: String, life: float, base_px: int, tint: Color) -> void:
	var k := life / Tuning.hitmarker_kill_s
	var col := Color(tint.r, tint.g, tint.b, minf(tint.a, k * 1.6 * tint.a))
	var px := int(base_px + (base_px * 0.38) * (1.0 - k))
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := c + Vector2(-w * 0.5, -62.0)
	draw_string(_font, at + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		Color(0, 0, 0, 0.7 * col.a))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


# ----------------------------------------------------------- enemy health tags

func _draw_tags() -> void:
	if _tags.is_empty():
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	for v in _tags:
		var body := v as Node3D
		if body == null or not is_instance_valid(body):
			continue
		if body.has_method("is_wrecked") and body.is_wrecked():
			continue
		if body.has_method("is_cloaked") and body.is_cloaked():
			continue  # the cloak holds even against your own damage tag (4.4)
		var health: Node = body.get_node_or_null("Health")
		if health == null or health.max_health <= 0.0:
			continue
		var world: Vector3 = body.global_position + Vector3.UP * TAG_LIFT
		if cam.is_position_behind(world):
			continue
		if cam.global_position.distance_to(world) > Tuning.enemy_tag_range:
			continue
		_draw_tag(cam.unproject_position(world),
				clampf(health.health / health.max_health, 0.0, 1.0),
				ArtPipeline.body_color(body),
				clampf(_tags[v] / 0.6, 0.0, 1.0))   # fades over its last 0.6s


func _draw_tag(at: Vector2, frac: float, identity: Color, alpha: float) -> void:
	var r := Rect2(at.x - TAG_W * 0.5, at.y - TAG_H * 0.5, TAG_W, TAG_H)
	var fill := COL_HP_LO if frac < 0.25 else (COL_HP_MID if frac < 0.55 else COL_HP_HI)
	draw_rect(r.grow(2.0), Color(0.03, 0.03, 0.06, 0.72 * alpha))
	if frac > 0.0:
		draw_rect(Rect2(r.position, Vector2(r.size.x * frac, r.size.y)),
			Color(fill.r, fill.g, fill.b, alpha))
	# the border is the OWNER'S identity colour — the bar tells you how hurt
	# they are, the frame tells you which of the six saucers it belongs to
	draw_rect(r.grow(2.0), Color(identity.r, identity.g, identity.b, 0.9 * alpha), false, 2.0)
