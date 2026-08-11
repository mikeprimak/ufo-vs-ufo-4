extends Control
## THE KILL FEED (2026-08-01 — user: "implement the kill feed as you see best
## fit"). DEATHS ONLY, one line per wreck: KILLER DESTROYED VICTIM, each name
## in its saucer's identity colour. Deliberately NOT a running event log:
## damage lines would fire constantly under a machine-gun stream and bury the
## kills (damage already owns the hitmarker/splatch/enemy-tag channels), and
## pickups already flash their own panel. Deaths are the one event class worth
## a written record — including YOURS, which is how you learn who to hunt.
##
## One line per death = the FINISHER emission of kill_scored (shared credit
## fires once per credited killer; contribution credits would print the same
## wreck twice). Names and colours are captured AT the kill — the nodes may be
## freed before the line fades. Right edge, under the offensive panel.
## Immediate-mode like the rest of the HUD: no nodes, no textures.
##
## H9 (the Harvest): kills are not the score any more, and most "kills" are
## FALTERS — knockdowns the victim comes back from. The verb tells them apart:
## DOWNED for a falter (came at the cost of their whole hold — real news),
## DESTROYED only for the elimination, which is now the rare word it should be.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

const LIFE := 6.0           # seconds a line lives...
const FADE := 1.0           # ...fading over its last second
const MAX_LINES := 5
const TOP := 196.0          # first line's top — clear of the offensive panel
const RIGHT := 18.0         # inset from the screen's right edge
const ROW_H := 30.0
const PX := 17
const COL_VERB := Color(0.85, 0.87, 0.95)

var _lines: Array[Dictionary] = []
var _sb := StyleBoxFlat.new()
var _bold: FontVariation

@onready var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.65
	GameState.kill_scored.connect(_on_kill)


func _on_kill(killer: Node, victim: Node, finisher: bool) -> void:
	if not finisher or killer == null or victim == null:
		return
	# eliminated is already set by the time the credit fires (health._knockdown
	# orders it so), which is what lets the feed pick the honest verb
	var vh: Node = victim.get_node_or_null("Health")
	var fatal: bool = vh != null and ("eliminated" in vh) and vh.eliminated
	_lines.push_front({
		"k": GameState.name_of(killer), "kc": ArtPipeline.body_color(killer),
		"v": GameState.name_of(victim), "vc": ArtPipeline.body_color(victim),
		"verb": " DESTROYED " if fatal else " DOWNED ",
		"t": LIFE})
	while _lines.size() > MAX_LINES:
		_lines.pop_back()
	queue_redraw()


func _process(delta: float) -> void:
	if _lines.is_empty():
		return
	for l in _lines:
		l.t -= delta
	while not _lines.is_empty() and _lines.back().t <= 0.0:
		_lines.pop_back()
	queue_redraw()   # fades every frame while lines live; last pop clears


func _draw() -> void:
	var y := TOP
	for l in _lines:
		var alpha: float = clampf(l.t / FADE, 0.0, 1.0)
		var verb: String = l.get("verb", " DOWNED ")
		var wk: float = _bold.get_string_size(l.k, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
		var wv: float = _bold.get_string_size(l.v, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
		var wm: float = _font.get_string_size(verb,
				HORIZONTAL_ALIGNMENT_LEFT, -1, PX - 3).x
		var total := wk + wm + wv
		var x := size.x - RIGHT - total
		var base := Vector2(x, y + 20.0)
		# a faint backing bar so the line survives any sky behind it
		_sb.bg_color = Color(0.05, 0.05, 0.08, 0.55 * alpha)
		_sb.set_corner_radius_all(6)
		_sb.set_border_width_all(0)
		_sb.anti_aliasing = true
		draw_style_box(_sb, Rect2(x - 10.0, y, total + 20.0, ROW_H - 4.0))
		_seg(l.k, base, l.kc, alpha, true)
		_seg(verb, base + Vector2(wk, 0.0), COL_VERB, alpha * 0.85, false)
		_seg(l.v, base + Vector2(wk + wm, 0.0), l.vc, alpha, true)
		y += ROW_H


func _seg(s: String, baseline: Vector2, col: Color, alpha: float, bold: bool) -> void:
	var f: Font = _bold if bold else _font
	var px := PX if bold else PX - 3
	draw_string(f, baseline + Vector2(1.5, 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(0, 0, 0, 0.8 * alpha))
	draw_string(f, baseline, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(col.r, col.g, col.b, alpha))
