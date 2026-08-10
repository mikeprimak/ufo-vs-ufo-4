extends Control
## THE RESULTS SCREEN (2026-07-27 user ask: "when the game's over, two options
## come on screen — play again or return to menu"). Hidden through the match; on
## `match_ended` it FREEZES the arena (pauses the tree, so the end reads as an
## end), gives the mouse back, and puts the verdict, the final standings, and the
## two choices on screen.
##
## Everything here runs while the tree is paused (process_mode ALWAYS, inherited
## by the children) — that is the whole trick, and why the buttons still click
## on a frozen arena. Both choices route through GameState, which wipes the
## match books before changing scene: the scoreboard is keyed on saucer nodes
## that will not exist a frame later.
##
## Gamepad: PLAY AGAIN takes focus the moment the screen appears, and
## scripts/menu_nav.gd backstops the pad — left stick as well as D-pad, EVERY
## face button presses the selection, and any nav press re-grabs focus if a stray
## click dropped it. ESC still backs out.
##
## ⚑ IT ANIMATES IN (2026-08-01 — JUICE_SPEC §5's last row). It used to appear
## whole, in one frame, which is the flattest possible ending to a fight. Now the
## wash fades up, the headline drops in, the VERDICT punches in oversized and
## cools from white-hot to its colour, the standings rise and the buttons land
## last — staggered, so the eye is led to the choice. It never blocks: focus is
## grabbed on frame one and both buttons are live throughout. Everything reads
## ONE clock (`_anim`) counted in REAL milliseconds — the tree is paused AND a
## hit-stop from a kill in the final second can still be in flight, either of
## which makes `delta` untrustworthy exactly when the ending is most dramatic.
##
## ⚑ THE PODIUM LAYOUT (2026-08-01 user spec: *"make end screen much nicer. in the
## left half show a large 3d rendering of my ufo, facing semi forward, so u can
## see it's 'face'. on the right half, show the rankings of the finished battle.
## make the visuals larger and more polished"*). Three changes:
##   · LEFT — a real 3D portrait of YOUR saucer in a SubViewport with its own
##     world, turned three-quarters on so the forward tell (the back-quarter
##     flair, CLAUDE.md) reads as a front. It is a COPY of the live hull, so it
##     wears your identity colour and your profile's size in whatever palette the
##     arena declared, with no second art path to keep in sync.
##   · RIGHT — the standings as drawn ROWS (rank, identity tab, name, kills), not
##     a joined one-line string. YOUR row is framed and lit.
##   · THE HEADLINE IS ABOUT YOU (*"'You Came 2nd!' not 'rival 2 wins'"*). Who won
##     is on the board a line below; the big type answers the only question the
##     player actually has. `GameState.match_ended` still carries the winner's
##     name and is untouched — this screen just stopped leading with it.
const MenuNav := preload("res://scripts/menu_nav.gd")
const ArtPipeline := preload("res://scripts/art_pipeline.gd")

const INK := Color(0.90, 0.95, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0)
const WIN := Color(0.45, 1.0, 0.62)
const MID := Color(1.0, 0.78, 0.35)
const LOSE := Color(1.0, 0.42, 0.38)

## Beat starts, as fractions of Tuning.match_end_anim_s.
const B_HEADLINE := 0.06
const B_VERDICT := 0.16
const B_BOARD := 0.44
const B_BEST := 0.54        # the record line, between the board and the choice
const B_BUTTONS := 0.62

## Resting layout, so the slide-in can be expressed as an OFFSET from it.
## ⚑ Do NOT animate `position` on these — they are anchored Controls, and writing
## `position` overrides the anchor/offset layout outright instead of nudging it.
## The first version did, and both the headline and the button box snapped to the
## top-left corner of the screen the moment their beat completed (caught in a
## render, not by reasoning). Offsets are the layout's own language.
const HEAD_TOP := 44.0
const HEAD_H := 44.0
const VERDICT_TOP := 76.0
const VERDICT_H := 96.0
## The buttons sit under the PORTRAIT, not across the whole screen: the standings
## are a tall column and centring the choice at the bottom put it straight
## through the last two rows (caught in a render). Anchored from the bottom edge,
## and the box must be tall enough for both plates plus the separator — a short
## box does not clip, it overflows DOWNWARD, which is how RETURN TO MENU ended up
## half off the screen.
const BOX_TOP := -152.0     # from the BOTTOM edge
const BOX_BOTTOM := -20.0
const HEAD_DROP := 26.0     # px the headline falls in from
const BOX_RISE := 30.0      # px the buttons rise in from

## The two columns, as fractions of the viewport.
const COL_SPLIT := 0.48     # portrait owns everything left of this
const COL_MID := 0.24       # ...and the buttons centre on it
const BOARD_L := 0.53
const BOARD_R := 0.96
## ⚑ THE BOARD IS BIGGER (2026-08-01 user ask: "make the standings a bit
## bigger"). Row height, both faces and the kill number all step up together —
## scaling only the type inside the old row just made the rows look cramped.
## Six rows at 62+6 still land well clear of the bottom of a 720p screen.
const BOARD_TOP := 200.0
const ROW_H := 62.0
const ROW_GAP := 6.0
const ROW_PX := 34            # rank + name face
const KILLS_PX := 42          # the number itself — the thing being compared

## THE PORTRAIT'S FRAMING. The camera direction is fixed (a low three-quarter —
## see _build_portrait); the DISTANCE is computed per match from the hull's own
## bounding sphere, because "how big is the saucer" is not a constant: the roster
## scales the Visual per profile, so a Mothership was overflowing a frame that a
## baseline hull merely filled. 2026-08-01 user report: "make the ufo smaller, so
## it fits in the side left of screen without clipping" — MARGIN is that "smaller"
## (1.0 would touch the frame edge exactly; this leaves air all round).
const PORTRAIT_DIR := Vector3(0.5470, 0.2454, 0.8404)   # the old (2.05, 0.92, 3.15), normalised
const PORTRAIT_MARGIN := 1.35
const PLINTH_RINGS := 24      # stacked discs behind the craft — see _draw_plinth

var _verdict: Label
var _headline: Label
var _again: Button
var _box: VBoxContainer
var _tint := Color(INK)        # the VERDICT's colour — green/amber/red by finishing position
var _me := Color(ACCENT)       # ...and the player's own identity colour, which is a different thing
var _chosen := false      # one PLAY AGAIN / RETURN TO MENU per results screen
var _anim := -1.0         # <0 = not showing; seconds since the screen appeared
var _shown_ms := 0        # real-time origin — the tree is PAUSED, delta is not to be trusted
var _rows: Array = []     # [{name, kills, color, is_player}] — frozen at match end
var _rank := 0            # the player's finishing position, 1-based (0 = not a combatant)
var _tied := false        # shared that position with somebody
var _new_best := false    # this match beat the arena's stored record (7.4)
var _bold: FontVariation
var _port: SubViewport    # the 3D portrait's own little world
var _port_pivot: Node3D
var _port_cam: Camera3D   # kept: the distance is re-fitted to the hull at match end

# (the plain face went with the per-row "KILLS" label — everything drawn here is
# the bold face now, so there is nothing left to hold a regular Font for)


func _ready() -> void:
	visible = false
	# render + tick while the arena is frozen, so the screen survives the pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.7
	_build()
	GameState.match_ended.connect(_on_match_ended)


func _build() -> void:
	_headline = _label("MATCH OVER", 28, HEAD_TOP, HEAD_H)
	_headline.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.6))
	_verdict = _label("", 76, VERDICT_TOP, VERDICT_H)

	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_box.anchor_left = COL_MID
	_box.anchor_right = COL_MID
	_box.offset_left = -180.0
	_box.offset_right = 180.0
	_box.offset_top = BOX_TOP
	_box.offset_bottom = BOX_BOTTOM
	_box.add_theme_constant_override("separation", 12)
	add_child(_box)

	_again = _button("PLAY AGAIN")
	_again.pressed.connect(_choose.bind(GameState.play_again))
	_box.add_child(_again)
	var menu := _button("RETURN TO MENU")
	menu.pressed.connect(_choose.bind(GameState.go_to_menu))
	_box.add_child(menu)

	var nav := MenuNav.new()
	nav.name = "MenuNav"
	add_child(nav)
	nav.setup([_again, menu], _choose.bind(GameState.go_to_menu))
	_build_portrait()


## THE 3D PORTRAIT. A SubViewport with `own_world_3d`, so it renders ONLY what is
## put inside it — the frozen arena behind this screen is a different world and
## never leaks in. Nothing is in it at build time; the hull copy arrives at match
## end (see `_fill_portrait`), because until then there is no telling which
## profile or palette the player finished in.
##
## ⚑ It carries its own DirectionalLight and that is deliberate: NIGHT's saucer
## materials are unshaded and need none, but BLUE and REAL paint a lit metal hull
## with a glass dome, and an unlit portrait of those is a silhouette. A light in
## here cannot touch the arena — different World3D. (shell_probe's
## "exactly one sun in the arena" count skips SubViewports for exactly this
## reason; see its `_count`.)
func _build_portrait() -> void:
	var holder := SubViewportContainer.new()
	holder.name = "PortraitHolder"
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.anchor_right = COL_SPLIT
	holder.offset_top = 178.0
	holder.offset_bottom = -168.0    # clear of the buttons below it
	holder.offset_left = 20.0
	add_child(holder)

	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED  # off until it is shown
	_port.msaa_3d = Viewport.MSAA_DISABLED   # potato doctrine: it is a 2-second still
	holder.add_child(_port)

	_port_pivot = Node3D.new()
	_port.add_child(_port_pivot)

	_port_cam = Camera3D.new()
	# THREE-QUARTERS AND SLIGHTLY ABOVE ("facing semi forward, so u can see it's
	# 'face'"). A saucer has no face, so what the angle has to sell is its FORWARD
	# TELL — the back-quarter flair reading as a cluttered back against a smooth
	# front (CLAUDE.md). Straight-on hides it; side-on makes it ambiguous; this
	# turn shows both quarters at once.
	# A LOW three-quarter, not a high one. The identity colour lives on the rim
	# lamp belt, the four landing lenses and the dome — all of which are on the
	# saucer's lower half and its canopy, none of which a top-down angle shows.
	# From here the craft reads as a dark hull wearing your colour, which is what
	# it looks like coming at you in the arena.
	# The DIRECTION is this constant; the distance is fitted at match end
	# (_frame_portrait) so no profile can overflow the frame.
	_port_cam.position = PORTRAIT_DIR * 3.9
	_port_cam.look_at_from_position(_port_cam.position, Vector3(0.0, 0.02, 0.0), Vector3.UP)
	_port_cam.fov = 33.0
	_port.add_child(_port_cam)

	# ⚑ BRIGHTER (2026-08-01 user report: "make it brighter, it is dark and dim").
	# Three lamps rather than two, and all of them hotter — key, back-fill and a
	# low bounce, so the underside of a disc lit from above is not a black band.
	# This is the fix for BLUE and REAL, whose hulls are lit metal.
	# It does NOTHING for NIGHT, whose saucer materials are unshaded by design
	# (CLAUDE.md: night's toon look is approved and byte-identical) — a light
	# cannot brighten a material that ignores lights. Night's half of "brighter"
	# is the plinth behind the craft instead; see _draw_plinth.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 34.0, 0.0)
	sun.light_energy = 2.1
	_port.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8.0, -150.0, 0.0)
	fill.light_energy = 0.85
	_port.add_child(fill)
	var bounce := DirectionalLight3D.new()
	bounce.rotation_degrees = Vector3(52.0, 10.0, 0.0)   # up into the belly
	bounce.light_energy = 0.55
	_port.add_child(bounce)


## Copy the player's own hull in. Same trick the decoy and the drones use: the
## live `Visual` node is already painted for whatever palette the arena declared
## and already scaled by the roster profile, so duplicating it is strictly more
## correct than rebuilding one — there is no second art path to keep in sync.
## It must be SANITISED the same way, though: a player who finished the match
## cloaked is a hidden hull plus a ghost shell, and a player who finished it
## wrecked has a tumbled, part-hidden one.
func _fill_portrait(player: Node3D) -> void:
	for c in _port_pivot.get_children():
		c.queue_free()
	var live: Node3D = player.get_node_or_null("Visual") if player != null else null
	if live == null:
		return
	var copy: Node3D = live.duplicate()
	copy.transform = Transform3D.IDENTITY      # never inherit a wipeout's tumble
	copy.visible = true
	for n in ["ShieldBubble", "GhostShell"]:   # neither belongs in a portrait
		var extra := copy.get_node_or_null(n)
		if extra != null:
			copy.remove_child(extra)
			extra.free()
	_show_all(copy)
	# ...and one thing _show_all must NOT have switched on: the antenna beacon is
	# a lit lamp and a dark ball sharing one spot, exactly one of which is ever
	# visible (saucer_hulls._flair). A blanket "show everything" puts both there,
	# co-located and z-fighting. The trophy shot wants the lamp lit.
	var off := copy.get_node_or_null("Flair/TipOff") as Node3D
	if off != null:
		off.visible = false
		var tip := copy.get_node_or_null("Flair/Tip") as Node3D
		if tip != null:
			tip.visible = true
	_port_pivot.add_child(copy)
	_frame_portrait(copy)


## Pull the camera back until the whole hull fits, with air around it. The
## direction is fixed; only the distance moves. Fitting to a BOUNDING SPHERE
## rather than to the projected silhouette is deliberate — the pivot turns a few
## degrees across the reveal, and a sphere is the one bound that cannot be
## invalidated by rotating the thing inside it.
func _frame_portrait(copy: Node3D) -> void:
	if _port_cam == null or _port == null:
		return
	var r: float = maxf(_hull_radius(copy), 0.5)
	var half_v: float = deg_to_rad(_port_cam.fov) * 0.5   # fov is VERTICAL (KEEP_HEIGHT)
	var vp := Vector2(_port.size)
	var aspect: float = (vp.x / vp.y) if vp.y > 1.0 else 1.6
	var half: float = minf(half_v, atan(tan(half_v) * aspect))
	_port_cam.position = PORTRAIT_DIR * (r * PORTRAIT_MARGIN / maxf(sin(half), 0.01))
	_port_cam.look_at_from_position(_port_cam.position, Vector3(0.0, 0.02, 0.0), Vector3.UP)


## Radius of the smallest sphere about the hull's own origin that contains every
## visible mesh in it. Walked once, on a frozen screen, over ~20 tiny meshes.
func _hull_radius(root: Node3D) -> float:
	var inv := root.global_transform.affine_inverse()
	var best := 0.0
	for n in _all_meshes(root):
		if n.mesh == null or not n.visible:
			continue
		var box: AABB = n.mesh.get_aabb()
		var xf: Transform3D = inv * n.global_transform
		for i in 8:
			best = maxf(best, (xf * box.get_endpoint(i)).length())
	return best


func _all_meshes(node: Node, out: Array[MeshInstance3D] = []) -> Array[MeshInstance3D]:
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_all_meshes(c, out)
	return out


## A cloak hides the real parts and an EMP greys them; both are states the hull
## can legitimately be in when the clock runs out, and neither is what the
## player's trophy shot should show.
func _show_all(node: Node) -> void:
	if node is GeometryInstance3D:
		node.visible = true
		node.material_override = null
	for c in node.get_children():
		if c is Node3D:
			c.visible = true
		_show_all(c)


## Both choices change scene, so both go through here (2026-07-29): ONE choice
## per results screen no matter how many buttons get mashed, and the change
## itself happens on the next idle rather than inside whatever dispatch emitted
## the press — a menu that frees its own tree mid-event was erroring on every pad
## select. menu_nav.gd defers the pad path for the same reason; this covers mouse
## and keyboard too.
func _choose(action: Callable) -> void:
	if _chosen:
		return
	_chosen = true
	if _port != null:
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	action.call_deferred()


func _label(text: String, px: int, top: float, height: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = top
	l.offset_bottom = top + height
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 54)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", ACCENT)
	b.add_theme_color_override("font_focus_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", ACCENT)
	# the default flat button vanished into the frozen arena behind it (caught in
	# a render) — give it a real plate so it reads as a thing you press
	b.add_theme_stylebox_override("normal", _plate(Color(0.06, 0.07, 0.11, 0.92), 0.22))
	b.add_theme_stylebox_override("hover", _plate(Color(0.10, 0.14, 0.20, 0.96), 0.75))
	b.add_theme_stylebox_override("pressed", _plate(Color(0.04, 0.05, 0.08, 0.98), 0.9))
	b.add_theme_stylebox_override("focus", _plate(Color(0.10, 0.14, 0.20, 0.0), 0.9))
	return b


func _plate(bg: Color, edge_a: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_border_width_all(2)
	s.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, edge_a)
	s.set_corner_radius_all(4)
	s.content_margin_top = 12.0
	s.content_margin_bottom = 12.0
	return s


func _on_match_ended(_winner: String, reason: String) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	_freeze_standings(player)
	_headline.text = reason
	_verdict.text = _verdict_text()
	_tint = _verdict_tint()
	_me = ArtPipeline.body_color(player) if player != null else ACCENT
	_record_best()
	_fill_portrait(player)
	if _port != null:
		_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_hide_combat_hud()
	visible = true
	_shown_ms = Time.get_ticks_msec()
	_anim = 0.0
	_animate()            # frame one must already be the START of the animation,
	queue_redraw()        # not one frame of the finished screen
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # you have buttons to press now
	get_tree().paused = true                     # freeze the arena on the result
	_silence_arena()                             # ...and shut it up (see below)
	Sfx.play_flat("match_end")                   # AFTER the silence, or it is cut too
	_again.grab_focus()   # gamepad users get focus for free; mouse users ignore it


## THE ONLY PLACE A RESULT IS WRITTEN (7.4). Here rather than in GameState
## because this is the one moment that has everything the record needs already
## computed — the player's kills and their finishing position — and because it
## fires on a match that actually ENDED. Quitting to the menu mid-fight leaves no
## record, which is correct: an abandoned match is not a result.
##
## The arena's identity is its scene path, read off the live tree, so an arena
## launched straight from the editor records against the same key as one entered
## through the select screen.
func _record_best() -> void:
	_new_best = false
	if _rows.is_empty() or _rank <= 0:
		return
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path == "":
		return
	var kills := 0
	for r in _rows:
		if r.is_player:
			kills = r.kills
			break
	_new_best = SaveData.record_match(scene.scene_file_path, kills, _rank)


## Snapshot the board ONCE, sorted, at the moment the match ends — everything
## after this reads `_rows`, never GameState. The registry is keyed on saucer
## nodes and `_leave_match` wipes it, so a screen that kept asking would go blank
## the instant somebody pressed a button.
func _freeze_standings(player: Node) -> void:
	_rows.clear()
	_rank = 0
	_tied = false
	var list: Array = []
	for c in GameState.combatants():
		if not is_instance_valid(c):
			continue
		list.append({
			"name": GameState.name_of(c),
			"kills": GameState.score_of(c),
			"color": ArtPipeline.body_color(c),
			"is_player": c == player,
		})
	# most kills first; ties keep registration order, same rule as the live board
	list.sort_custom(func(a, b): return a.kills > b.kills)
	_rows = list
	for i in _rows.size():
		if _rows[i].is_player:
			_rank = i + 1
			for r in _rows:
				if not r.is_player and r.kills == _rows[i].kills:
					_tied = true
			break


## ⚑ THE HEADLINE IS ABOUT THE PLAYER (2026-08-01 user spec). "RIVAL 2 WINS"
## answered a question nobody asked — who won is one line down on the board, in
## that saucer's own colour, at the top of the list. What the big type is for is
## the one thing the player came to find out.
func _verdict_text() -> String:
	if _rank <= 0:
		return "MATCH OVER"            # spectator / test scene with no player
	if _rank == 1:
		return "YOU TIED 1ST!" if _tied else "YOU WIN!"
	return "YOU TIED %s!" % _ordinal(_rank) if _tied else "YOU CAME %s!" % _ordinal(_rank)


func _verdict_tint() -> Color:
	if _rank <= 0:
		return INK
	if _rank == 1:
		return WIN
	# second and third are a podium, not a defeat — only the tail is red
	return MID if _rank <= 3 else LOSE


func _ordinal(n: int) -> String:
	var suffix := "TH"
	if n % 100 < 11 or n % 100 > 13:
		match n % 10:
			1: suffix = "ST"
			2: suffix = "ND"
			3: suffix = "RD"
	return "%d%s" % [n, suffix]


## REAL time, not delta. The tree is paused (delta still flows to a
## PROCESS_MODE_ALWAYS node) but `Engine.time_scale` does not stop for the pause,
## and a hit-stop from a kill scored in the final second can still be in flight
## when the match ends — counting this in delta would play the whole ending in
## slow motion exactly when the ending is most dramatic.
func _process(_delta: float) -> void:
	if _anim < 0.0:
		return
	_anim = float(Time.get_ticks_msec() - _shown_ms) / 1000.0
	# the portrait turns a few degrees across the reveal and stops — a slow
	# perpetual spin on a results screen reads as a menu idle, and this is a
	# trophy shot. It also lets the three-quarter angle arrive rather than just be.
	if _port_pivot != null:
		var s: float = clampf(_anim / maxf(Tuning.match_end_anim_s, 0.001), 0.0, 1.0)
		_port_pivot.rotation.y = deg_to_rad(-26.0 * (1.0 - smoothstep(0.0, 1.0, s)))
	_animate()
	queue_redraw()
	if _anim >= Tuning.match_end_anim_s:
		_anim = -1.0      # settled: stop ticking, the screen is now static


## Ease with an overshoot tail — arrives past its mark and settles back (§4.4).
func _pop(u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	var k := 1.0 - u
	return 1.0 + 1.7 * k * k * k - 2.4 * k * k


## Fraction of a beat that has elapsed, given its start point (as a fraction of
## the whole animation) and its length.
func _beat(start: float, length: float) -> float:
	var span: float = maxf(Tuning.match_end_anim_s, 0.001)
	return clampf((_anim - start * span) / (length * span), 0.0, 1.0)


func _animate() -> void:
	# HEADLINE ("TIME UP") drops in from above and fades up
	var h := _beat(B_HEADLINE, 0.22)
	_headline.modulate.a = h
	var hd: float = -HEAD_DROP * (1.0 - _pop(h))
	_headline.offset_top = HEAD_TOP + hd
	_headline.offset_bottom = HEAD_TOP + HEAD_H + hd

	# THE VERDICT is the moment: punch in oversized, white-hot, cooling to its
	# colour as it settles. Same grammar as the KILL callout, at screen scale.
	var v := _beat(B_VERDICT, 0.30)
	_verdict.pivot_offset = Vector2(_verdict.size.x * 0.5, _verdict.size.y * 0.5)
	if v <= 0.0:
		_verdict.modulate.a = 0.0
	else:
		var punch: float = exp(-v * 5.0)
		_verdict.scale = Vector2.ONE * (1.0 + 0.85 * punch)
		_verdict.modulate.a = minf(v * 3.0, 1.0)
		_verdict.add_theme_color_override("font_color",
				_tint.lerp(Color(1, 1, 1), punch * 0.85))

	# the buttons land last — the eye is walked down to the choice it has to make
	var b := _beat(B_BUTTONS, 0.30)
	_box.modulate.a = b
	var bd: float = BOX_RISE * (1.0 - _pop(b))
	_box.offset_top = BOX_TOP + bd
	_box.offset_bottom = BOX_BOTTOM + bd


## ⚑ STOP THE ACTION IN THE BACKGROUND (2026-08-01 user ask). `get_tree().paused`
## already froze every body, every brain and every particle — but pausing a node
## does NOT stop an AudioStreamPlayer that is already running, so the arena went
## silent-still and kept droning: six engine hums, any lit tractor beam, a
## torpedo's whoosh mid-flight. A frozen picture over a live soundtrack is the
## one thing that still reads as "the match is going on behind this screen".
##
## Only players inside the ARENA are stopped. Sfx's own pools live under the
## autoload, outside `current_scene`, which is what lets the match_end sting (and
## every UI click after it) play over the silence.
func _silence_arena() -> void:
	var scene := get_tree().current_scene
	if scene != null:
		_stop_audio(scene)


func _stop_audio(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D \
			or node is AudioStreamPlayer2D:
		node.stop()
	for c in node.get_children():
		_stop_audio(c)


## The fight HUD has no job on a results screen, and it was visibly colliding
## with the verdict (the clock and the health bar sat right under "TIME UP" —
## caught in a render). Everything it was telling you is either over or
## reprinted below. Siblings only, and only by name, so an absent one is fine.
func _hide_combat_hud() -> void:
	var ui := get_parent()
	for n in ["AimHUD", "CombatHUD", "TargetHUD", "Leaderboard", "SniperScope",
			"KillFeed", "MatchIntro"]:
		var c := ui.get_node_or_null(NodePath(n)) as CanvasItem
		if c != null:
			c.visible = false


func _draw() -> void:
	if not visible:
		return
	var vp := get_viewport_rect().size
	# the wash FADES up rather than slamming on: the last frame of the fight is
	# part of the result, and cutting straight to a dim screen throws it away
	var wash: float = 1.0 if _anim < 0.0 else _beat(0.0, 0.30)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.02, 0.05, 0.90 * wash))
	# the rule SWEEPS OUT from the centre under the headline — the horizontal
	# motion is what makes the block feel assembled rather than pasted
	var sweep: float = 1.0 if _anim < 0.0 else _pop(_beat(B_VERDICT, 0.34))
	var w: float = vp.x * sweep
	draw_rect(Rect2((vp.x - w) * 0.5, VERDICT_TOP - 8.0, w, 3.0),
			Color(_tint.r, _tint.g, _tint.b, 0.6))
	_draw_plinth(vp)
	_draw_new_best(vp)
	_draw_standings(vp)


## THE PORTRAIT'S BACKING. Drawn in this Control's own `_draw`, which puts it
## UNDER the SubViewportContainer (children paint over their parent) — so it is a
## backdrop, not an overlay.
##
## It is here because of the night palette specifically: NIGHT's hull is a dark
## unshaded toon material that reads against a lit sky, and the first render put
## it on a near-black results wash where the disc simply vanished and only the
## dome survived. Lights cannot fix that — unshaded materials ignore them. So the
## fix is behind the saucer rather than on it: a soft pool of its own identity
## colour, brightest at the hull, plus a ground ellipse it can sit on. The craft
## stays exactly the colour it flies in.
func _draw_plinth(vp: Vector2) -> void:
	var k: float = 1.0 if _anim < 0.0 else _beat(B_VERDICT, 0.40)
	if k <= 0.0:
		return
	var c := Vector2(vp.x * COL_MID, vp.y * 0.50)
	# the pool is the PLAYER'S identity colour lightened toward white, not the
	# verdict's — the verdict says how you did, this says whose saucer that is.
	# Lightened because the job is contrast: a dark hull needs a light backdrop,
	# and a pool in the same value as the craft would hide it just as well as the
	# black wash did.
	#
	# ⚑ AND IT IS THE WHOLE OF "BRIGHTER" IN THE NIGHT PALETTE (2026-08-01 user
	# report: "make it brighter, it is dark and dim"). The portrait's three lamps
	# were turned up in the same pass, but night's saucer is UNSHADED — it cannot
	# be lit, only backed. So the pool went up on both axes: whiter (0.40 → 0.58,
	# so the backdrop is a genuinely higher value than any hull in front of it)
	# and stronger (0.22 → 0.38 at the core), with a small hot centre added under
	# the craft. It still reads as a pool of the player's own colour rather than
	# as a light source, which is the line this must not cross: the CRAFT keeps
	# exactly the colour it flies in.
	var pool: Color = _me.lerp(Color(1, 1, 1), 0.58)
	# OUTSIDE IN, constant alpha per disc. Both halves of that are the fix for a
	# render that came out flat AND banded: the first version drew the small
	# bright disc FIRST and then painted five progressively larger, dimmer ones
	# straight over the top of it, so the core the gradient was built around was
	# the most washed-out part of it and every ring edge showed. Drawn largest to
	# smallest at one low alpha, the overlaps ACCUMULATE — the centre reaches
	# ~0.7 while each individual step is too faint to see as an edge.
	for i in PLINTH_RINGS:
		var t: float = 1.0 - float(i) / float(PLINTH_RINGS - 1)   # 1 = outer, 0 = core
		_ellipse(c, vp.x * (0.042 + 0.128 * t), vp.y * (0.065 + 0.200 * t),
				Color(pool.r, pool.g, pool.b, 0.052 * k))
	# the shadow it stands on — grounds the craft instead of floating it. Clear of
	# the hull's own lower edge; overlapping it just read as a smudge on the disc.
	_ellipse(c + Vector2(0.0, vp.y * 0.165), vp.x * 0.078, vp.y * 0.016,
			Color(0.0, 0.0, 0.0, 0.32 * k))


## THE RECORD LINE (7.4). Only ever drawn when this match actually beat the
## arena's stored best — a permanent "your best is N" caption belongs on the
## arena select screen, where it informs a choice; here it would just be noise
## under the verdict on every single loss.
##
## Deliberately SMALL, and it sits over the PORTRAIT column rather than centred
## under the verdict: centred put it straight through the "FINAL STANDINGS"
## header (caught in a render — the two are both around y=178, one full-width
## centred and one left-aligned in the right column). The strip above the
## portrait is the only genuinely empty space on this screen, and it reads as a
## rosette pinned near your own saucer, which is whose record it is.
##
## It gets its own late beat so it arrives after the standings have settled,
## which is also what stops it competing with the verdict's punch.
##
## No pulse or loop. The screen stops ticking once the animation settles
## (`_anim = -1`), so anything that moved forever would freeze mid-cycle instead.
func _draw_new_best(vp: Vector2) -> void:
	if not _new_best:
		return
	var k: float = 1.0 if _anim < 0.0 else _beat(B_BEST, 0.26)
	if k <= 0.0:
		return
	var px := 26
	var text := "NEW ARENA BEST"
	var w: float = _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# LEFT-ANCHORED, not centred on the portrait: centred on the column still put
	# its right edge under the verdict's first glyph (a second render), and the
	# verdict is centred on the SCREEN, so how far it reaches depends on the
	# aspect ratio and on how long "YOU TIED 2ND!" happens to be. Anchoring to the
	# column's own left edge is the only placement that cannot collide.
	var x: float = maxf(vp.x * 0.035, 20.0)
	var y: float = 168.0                        # the band above the portrait
	# a plate behind it, because this lands over the portrait's outer glow and
	# bare type on a gradient reads as a mistake
	draw_rect(Rect2(x - 20.0, y - px - 4.0, w + 40.0, px + 18.0),
			Color(0.02, 0.03, 0.05, 0.72 * k))
	draw_rect(Rect2(x - 20.0, y - px - 4.0, w + 40.0, px + 18.0),
			Color(WIN.r, WIN.g, WIN.b, 0.55 * k), false, 2.0)
	draw_string(_bold, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(WIN.r, WIN.g, WIN.b, k))


func _ellipse(at: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * float(i) / 40.0
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


## THE STANDINGS, as rows rather than a joined string. Each is a plate in that
## saucer's identity colour — the same channel the live leaderboard uses, so the
## colour you were hunting all match is the colour you find yourself by here.
## YOUR row is brighter, framed, and carries a YOU flag.
func _draw_standings(vp: Vector2) -> void:
	if _rows.is_empty():
		return
	var x0: float = vp.x * BOARD_L
	var x1: float = vp.x * BOARD_R
	var head_a: float = _beat(B_BOARD, 0.20) if _anim >= 0.0 else 1.0
	if head_a > 0.0:
		var dim := Color(INK.r, INK.g, INK.b, 0.55 * head_a)
		draw_string(_bold, Vector2(x0, BOARD_TOP - 22.0), "FINAL STANDINGS",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 22, dim)
		# ⚑ "KILLS" IS A COLUMN HEADER NOW (2026-08-01 user ask: "put the word
		# 'kill' as a column header, not in every row"). It used to be tucked in
		# beside every row's number, which said the same word up to six times to
		# label one column — and, because it was singularised per row, made the
		# rows differ from each other for a reason that had nothing to do with the
		# result. Once, at the top, over the numbers it names.
		var kw: float = _bold.get_string_size(
				"KILLS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(_bold, Vector2(x1 - 24.0 - kw, BOARD_TOP - 22.0), "KILLS",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 22, dim)
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		# rows arrive one after another, top of the board first — a settling
		# order, so the eye reads the podium before the tail
		var k: float = 1.0
		if _anim >= 0.0:
			k = _beat(B_BOARD + 0.045 * i, 0.22)
		if k <= 0.0:
			continue
		var y: float = BOARD_TOP + i * (ROW_H + ROW_GAP)
		var slide: float = (1.0 - _pop(k)) * 44.0
		var c: Color = r.color
		var mine: bool = r.is_player
		var body := Rect2(x0 + slide, y, x1 - x0, ROW_H)
		draw_rect(body, Color(c.r, c.g, c.b, (0.16 if not mine else 0.30) * k))
		# the identity block on the left edge — full colour, so the row is
		# findable by hue alone from across the room
		draw_rect(Rect2(body.position, Vector2(ROW_H * 0.30, ROW_H)),
				Color(c.r, c.g, c.b, k))
		if mine:
			draw_rect(body, Color(c.r, c.g, c.b, k), false, 3.0)
		var ink := Color(INK.r, INK.g, INK.b, k)
		var pos := Vector2(body.position.x + ROW_H * 0.30 + 18.0, y + ROW_H * 0.66)
		draw_string(_bold, pos, _ordinal(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_PX,
				Color(c.r, c.g, c.b, k) if not mine else ink)
		draw_string(_bold, pos + Vector2(90.0, 0.0), r.name,
				HORIZONTAL_ALIGNMENT_LEFT, -1, ROW_PX, ink)
		# THE NUMBER ALONE. The word that used to sit beside it in every row is the
		# column header now (2026-08-01 — see the head block above).
		var kills := "%d" % r.kills
		var kw: float = _bold.get_string_size(
				kills, HORIZONTAL_ALIGNMENT_LEFT, -1, KILLS_PX).x
		draw_string(_bold, Vector2(body.end.x - 24.0 - kw, y + ROW_H * 0.70), kills,
				HORIZONTAL_ALIGNMENT_LEFT, -1, KILLS_PX, ink)
