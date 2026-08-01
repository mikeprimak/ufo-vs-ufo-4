extends Control
## THE LIVE LEADERBOARD (2026-07-31 HUD buildout — supersedes the corner text
## ledger). Left edge of the screen: every combatant as a row, sorted MOST
## KILLS FIRST, each row wearing its saucer's IDENTITY colour as a marker —
## so "who is winning, who do we gang up on" is a glance at colour + position,
## no reading required. The leader's row is taller, wider, and framed in its
## own colour, with a crown over its marker.
##
## Ties keep registration order (stable), so rows don't reshuffle between two
## saucers on the same score. Repaints only when GameState reports a change —
## rows are read live from GameState in _draw, nothing cached to go stale.
## Same immediate-mode discipline as the rest of the HUD: no child nodes, no
## textures, one Control.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

const LEFT := 18.0          # inset from the screen's left edge
const ROW_W := 198.0
const ROW_H := 36.0
const ROW_GAP := 6.0
const LEAD_H := 46.0        # the leader's row is taller...
const LEAD_EXTRA_W := 24.0  # ...and wider — the podium step
const COL_BG := Color(0.05, 0.05, 0.08, 0.72)
const COL_TEXT := Color(0.93, 0.95, 1.0)
const COL_DIM := Color(0.55, 0.56, 0.66, 0.75)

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
		rows.append({"kills": GameState.score_of(c), "name": GameState.name_of(c),
				"color": ArtPipeline.body_color(c), "order": idx})
		idx += 1
	if rows.size() < 2:
		return   # test scenes with a lone saucer have no race to report
	rows.sort_custom(func(a, b):
		return a.kills > b.kills if a.kills != b.kills else a.order < b.order)
	var top: int = rows[0].kills

	# vertically centred block on the left edge — clear of the top strip and the
	# bottom-left kill counter
	var total := 0.0
	for r in rows:
		total += (LEAD_H if top > 0 and r.kills == top else ROW_H) + ROW_GAP
	var y := size.y * 0.5 - (total - ROW_GAP) * 0.5
	for r in rows:
		var lead: bool = top > 0 and r.kills == top
		var h := LEAD_H if lead else ROW_H
		var w := ROW_W + (LEAD_EXTRA_W if lead else 0.0)
		_row(Rect2(LEFT, y, w, h), r, lead)
		y += h + ROW_GAP


func _row(r: Rect2, row: Dictionary, lead: bool) -> void:
	var id_col: Color = row.color
	_sb.bg_color = Color(COL_BG.r, COL_BG.g, COL_BG.b, 0.8 if lead else COL_BG.a)
	_sb.set_corner_radius_all(8)
	_sb.set_border_width_all(2 if lead else 0)
	_sb.border_color = id_col
	_sb.anti_aliasing = true
	draw_style_box(_sb, r)
	# the identity marker: a little saucer glyph in the combatant's colour —
	# the same silhouette the HUD icons use, so colour AND shape both say "ship"
	var mc := Vector2(r.position.x + 24.0, r.get_center().y + 1.0)
	var mw := 15.0 if lead else 12.0
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(mc + Vector2(cos(a) * mw, sin(a) * mw * 0.36))
	draw_polygon(pts, PackedColorArray([id_col]))
	draw_arc(mc + Vector2(0.0, -mw * 0.12), mw * 0.42, PI, TAU, 10, id_col, mw * 0.22, true)
	if lead:
		# the crown: three spikes over the marker — the "gang up on this one" flag
		var cy := mc.y - mw * 0.75
		for k in 3:
			var cx := mc.x + (k - 1) * mw * 0.5
			draw_polygon(PackedVector2Array([
				Vector2(cx - mw * 0.22, cy), Vector2(cx, cy - mw * 0.55),
				Vector2(cx + mw * 0.22, cy)]), PackedColorArray([COL_TEXT]))
	var npx := 19 if lead else 16
	var kpx := 27 if lead else 21
	var name_col := COL_TEXT if row.name == "YOU" else Color(0.82, 0.84, 0.92)
	_text(String(row.name), Vector2(r.position.x + 46.0, r.get_center().y + npx * 0.36),
			npx, name_col, lead)
	var ktext := str(row.kills)
	var kw := _bold.get_string_size(ktext, HORIZONTAL_ALIGNMENT_LEFT, -1, kpx).x
	_text(ktext, Vector2(r.end.x - 12.0 - kw, r.get_center().y + kpx * 0.36),
			kpx, COL_TEXT, true)


func _text(s: String, baseline: Vector2, px: int, col: Color, bold := false) -> void:
	var f: Font = _bold if bold else _font
	draw_string(f, baseline + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(0, 0, 0, 0.7))
	draw_string(f, baseline, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
