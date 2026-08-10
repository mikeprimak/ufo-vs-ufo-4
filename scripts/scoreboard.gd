extends Control
## THE LIVE LEADERBOARD (2026-07-31 HUD buildout; 2026-08-01 round 2 — user:
## "bigger, and the whole bar should be the color of the ufo it represents, and
## it should be half off screen... little tabs that poke onto the screen from
## off screen"). Left edge: every combatant is a TAB in its saucer's identity
## colour, half of it hanging off screen, sorted MOST BANKED FIRST (H3 — the
## score is banked cargo now) — so "who is winning, who do we gang up on" is a
## glance at colour + position, no reading required. The leader's tab is taller
## AND pokes further onto the screen (the podium step), crowned in white.
##
## Ties keep registration order (stable), so tabs don't reshuffle between two
## saucers on the same score. Repaints only when GameState reports a change —
## rows are read live from GameState in _draw, nothing cached to go stale.
## Same immediate-mode discipline as the rest of the HUD: no child nodes, no
## textures, one Control.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

const ROW_W := 244.0        # full tab width — half of it lives off screen
const ROW_H := 46.0
const ROW_GAP := 7.0
const LEAD_H := 58.0        # the leader's tab is taller...
const LEAD_POKE := 30.0     # ...and slides this much further onto the screen
const TOP := 188.0          # first tab's top — pinned just under the top strip
							# (12 + 164 + pad) so six tabs grow DOWN from there
							# and still clear the big kill number's corner
const COL_TEXT := Color(0.97, 0.98, 1.0)

var _sb := StyleBoxFlat.new()
var _bold: FontVariation

@onready var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	_bold = FontVariation.new()
	_bold.base_font = _font
	_bold.variation_embolden = 0.65
	GameState.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var rows := []
	var idx := 0
	for c in GameState.combatants():
		if not is_instance_valid(c):
			continue
		rows.append({"banked": GameState.score_of(c), "name": GameState.name_of(c),
				"color": ArtPipeline.body_color(c), "order": idx})
		idx += 1
	if rows.size() < 2:
		return   # test scenes with a lone saucer have no race to report
	rows.sort_custom(func(a, b):
		return a.banked > b.banked if a.banked != b.banked else a.order < b.order)
	var top: int = rows[0].banked

	var y := TOP
	for r in rows:
		var lead: bool = top > 0 and r.banked == top
		var h := LEAD_H if lead else ROW_H
		var x := -ROW_W * 0.5 + (LEAD_POKE if lead else 0.0)
		_row(Rect2(x, y, ROW_W, h), r, lead)
		y += h + ROW_GAP


func _row(r: Rect2, row: Dictionary, lead: bool) -> void:
	var id_col: Color = row.color
	# the whole tab IS the identity colour — colour is the identity channel
	# (CLAUDE.md one-colour rule), so the bar doesn't decorate with it, it IS it
	_sb.bg_color = Color(id_col.r, id_col.g, id_col.b, 0.95)
	_sb.set_corner_radius_all(12)
	_sb.set_border_width_all(3 if lead else 0)
	_sb.border_color = COL_TEXT
	_sb.anti_aliasing = true
	draw_style_box(_sb, r)
	# content lives in the on-screen half, anchored to the tab's right end
	var kpx := 40 if lead else 30
	var ktext := str(row.banked)
	var kw := _bold.get_string_size(ktext, HORIZONTAL_ALIGNMENT_LEFT, -1, kpx).x
	_text(ktext, Vector2(r.end.x - 16.0 - kw, r.get_center().y + kpx * 0.36),
			kpx, COL_TEXT, true)
	# the ship glyph in a dark cut of the tab's own colour — shape says "ship",
	# the tab already says WHOSE
	var mc := Vector2(r.end.x - 42.0 - kw - (18.0 if lead else 14.0),
			r.get_center().y + (4.0 if lead else 3.0))
	var mw := 18.0 if lead else 14.0
	var glyph := Color(0.0, 0.0, 0.0, 0.55)
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(mc + Vector2(cos(a) * mw, sin(a) * mw * 0.36))
	draw_polygon(pts, PackedColorArray([glyph]))
	draw_arc(mc + Vector2(0.0, -mw * 0.12), mw * 0.42, PI, TAU, 10, glyph, mw * 0.22, true)
	if lead:
		# the crown: three spikes over the glyph, in the same dark cut — white
		# vanished on the bright identity tabs. "Gang up on this one."
		var cy := mc.y - mw * 0.62
		for k in 3:
			var cx := mc.x + (k - 1) * mw * 0.5
			draw_polygon(PackedVector2Array([
				Vector2(cx - mw * 0.22, cy), Vector2(cx, cy - mw * 0.55),
				Vector2(cx + mw * 0.22, cy)]), PackedColorArray([glyph]))
	# small name in the tab's top-left corner, clear of the crown — mostly for
	# YOU; the colour carries the rest of the identity
	_text(String(row.name), Vector2(8.0, r.position.y + 13.0), 11,
			Color(0.0, 0.0, 0.0, 0.65))


func _text(s: String, baseline: Vector2, px: int, col: Color, bold := false) -> void:
	var f: Font = _bold if bold else _font
	draw_string(f, baseline + Vector2(1.5, 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(0, 0, 0, 0.7))
	draw_string(f, baseline, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
