extends Control
## The top-of-screen combat readout (replaces the three small bottom-left
## labels): a big health bar flanked by two SQUARE item slots — LB defensive on
## the left, RB offensive on the right, matching the bumpers on the pad.
##
## Each square carries a drawn icon of what you're holding, so "what does my
## trigger do" is a glance and not a read. Icons are IMMEDIATE-MODE VECTOR art
## (no textures, no atlas, no imports): the game is still at primitive stage per
## CLAUDE.md §3, and PERFORMANCE.md wants nothing new streamed on integrated
## graphics. Every icon is a handful of polys in a unit box, scaled into place.
##
## Slot accents follow ART_DIRECTION_SPEC §4.3's world semantics so the HUD and
## the arena agree: RED = offensive weapon (the jeep's running light), AMBER =
## defensive item (the van's beacon), green-cyan = health.
##
## Layout numbers live here, not in Tuning — these are presentation, not
## gameplay. State is POLLED in _process (5 primitives compared per frame) and
## only then redrawn: the alternative, signals, would have to survive the fact
## that this node is ready BEFORE Health/ItemSlots exist in the tree order, and
## before the roster profile has set the real max_health.

## 2026-07-27 additions (user call): the ROUND TIMER and YOUR KILL COUNT are
## now large HUD elements drawn here — a 56px clock centred at the very top and
## a 62px kill count in the top-right corner, both readable without looking
## away from the fight. They used to be two lines of small text in the corner
## scoreboard, which still exists but has handed those two numbers over and
## dropped to listing the rivals. The item/health strip slid down to make room.
const TIMER_TOP := 6.0
const TIMER_PX := 56
const TIMER_PANEL := Vector2(190.0, 62.0)
const KILLS_PX := 62
const KILLS_LABEL_PX := 15
const KILLS_RIGHT := 22.0   # margin from the right edge
const LOW_TIME := 30.0      # clock turns red and pulses under this

const TOP := 78.0        # margin from the top edge — clear of the big timer
const PANEL := 96.0      # the square item slots
const BAR_W := 400.0
const BAR_H := 34.0
const GAP := 16.0        # square ↔ bar
const HP_PER_TICK := 50.0  # bar segment ticks — a 210 hp Mothership reads longer
const FLASH_TIME := 0.5  # new-item highlight on a slot
const GHOST_HOLD := 0.35 # damage trail: pause, then drain
const GHOST_DRAIN := 70.0

const COL_BG := Color(0.05, 0.05, 0.08, 0.78)
const COL_TRACK := Color(0.17, 0.17, 0.23, 0.92)  # the bar's empty half — the
												  # night sky is black, so the
												  # pool's full length needs a
												  # visible floor of its own
const COL_EDGE_OFF := Color("ff3b3b")   # §4.3 military/weapon red
const COL_EDGE_DEF := Color("ffc857")   # §4.3 civilian/defensive amber
const COL_HP_HI := Color("4dffc3")
const COL_HP_MID := Color("ffc857")
const COL_HP_LO := Color("ff3b3b")
const COL_GHOST := Color(1.0, 0.3, 0.3, 0.5)
const COL_TEXT := Color(0.93, 0.95, 1.0)
const COL_DIM := Color(0.55, 0.56, 0.66, 0.6)

## Short names — the square is 112px wide, "MACHINE GUN" is not.
const OFF_NAMES := {
	"machine_gun": "GUN", "missile": "MISSILE", "radial": "BLAST",
	"drone_swarm": "DRONES", "sniper": "SNIPER",
	"scatter": "SCATTER", "mothership": "STRIKE",
}
const DEF_NAMES := {
	"shield": "SHIELD", "boost": "BOOST", "mine": "MINE",
	"cloak": "CLOAK", "decoy": "DECOY",
	"gravity_well": "GRAV", "plasma_trail": "PLASMA", "emp": "EMP",
}

var _hp := 0.0
var _hp_max := 0.0
var _off_id := ""
var _off_ammo := 0
var _def_id := ""
var _drones_out := 0     # drones of yours still in the world — the RB slot reports them
var _clock := -1         # whole seconds shown — repaint only when it ticks
var _kills := -1

var _ghost := 0.0
var _ghost_hold := 0.0
var _off_flash := 0.0
var _def_flash := 0.0
var _dmg_flash := 0.0    # red screen wash when YOU take a hit (2026-07-27)
var _t := 0.0

@onready var _slots: Node = get_node_or_null("../../../ItemSlots")
@onready var _health: Node = get_node_or_null("../../../Health")
@onready var _player: Node = get_node_or_null("../../..")
@onready var _swarm: Node = get_node_or_null("../../../DroneSwarm")
@onready var _font: Font = ThemeDB.fallback_font


func _process(delta: float) -> void:
	_t += delta
	var dirty := _poll()

	# damage trail: the ghost bar hangs where the hit landed, then drains
	if _ghost_hold > 0.0:
		_ghost_hold = maxf(_ghost_hold - delta, 0.0)
	elif _ghost > _hp:
		_ghost = maxf(_ghost - GHOST_DRAIN * delta, _hp)
		dirty = true
	_off_flash = maxf(_off_flash - delta, 0.0)
	_def_flash = maxf(_def_flash - delta, 0.0)
	_dmg_flash = maxf(_dmg_flash - delta, 0.0)

	# animated states have to keep repainting: the low-health pulse, the slot
	# flash, the damage wash, and the clock's final-30s throb
	if _off_flash > 0.0 or _def_flash > 0.0 or _dmg_flash > 0.0 \
			or (_hp_max > 0.0 and _hp / _hp_max < 0.25) \
			or (GameState.match_running and GameState.match_time_left < LOW_TIME):
		dirty = true
	if dirty:
		queue_redraw()


## Read the live state; true if anything the HUD shows actually moved.
func _poll() -> bool:
	var dirty := false
	if _health:
		if _health.max_health != _hp_max:
			_hp_max = _health.max_health
			_ghost = _health.health
			dirty = true
		if _health.health != _hp:
			if _health.health < _hp:
				_ghost_hold = GHOST_HOLD  # took a hit — hold the trail
				_dmg_flash = Tuning.damage_screen_flash_s  # ...and wash the screen
			else:
				_ghost = maxf(_ghost, _health.health)
			_hp = _health.health
			dirty = true
	if _slots:
		if _slots.offensive_id != _off_id:
			_off_id = _slots.offensive_id
			if _off_id != "":
				_off_flash = FLASH_TIME
			dirty = true
		if _slots.offensive_ammo != _off_ammo:
			_off_ammo = _slots.offensive_ammo
			dirty = true
		if _slots.defensive_id != _def_id:
			_def_id = _slots.defensive_id
			if _def_id != "":
				_def_flash = FLASH_TIME
			dirty = true
	var out: int = _swarm.live_count() if _swarm else 0
	if out != _drones_out:
		_drones_out = out
		dirty = true
	var sec := int(ceil(GameState.match_time_left))
	if sec != _clock:
		_clock = sec
		dirty = true
	var k: int = GameState.score_of(_player) if _player else 0
	if k != _kills:
		_kills = k
		dirty = true
	return dirty


func _draw() -> void:
	var cx := size.x * 0.5
	var bar := Rect2(cx - BAR_W * 0.5, TOP + (PANEL - BAR_H) * 0.5, BAR_W, BAR_H)
	var left := Rect2(bar.position.x - GAP - PANEL, TOP, PANEL, PANEL)
	var right := Rect2(bar.end.x + GAP, TOP, PANEL, PANEL)
	_draw_damage_wash()
	_draw_timer(cx)
	_draw_kills()
	_draw_slot(left, "LB", COL_EDGE_DEF, _def_id, DEF_NAMES.get(_def_id, ""), -1, _def_flash)
	_draw_bar(bar)
	# The slot empties the instant you deploy drones, and until 2026-07-29 that
	# was the last the HUD ever said about them — so the four seconds of hull
	# release + muster before the swarm engages read as the press doing nothing.
	# While your drones are alive the square keeps reporting them, dimmed and
	# counting DOWN, so "what did that button do" and "are they still out there"
	# both have an answer on screen. It is a readout, not a loaded slot: the
	# trigger is genuinely empty and the dim edge says so.
	if _off_id == "" and _drones_out > 0:
		_draw_slot(right, "RB", COL_EDGE_OFF.lerp(COL_BG, 0.45), "drone_swarm",
				"OUT", _drones_out, 0.0)
	else:
		_draw_slot(right, "RB", COL_EDGE_OFF, _off_id, OFF_NAMES.get(_off_id, ""),
				_off_ammo, _off_flash)


# ------------------------------------------------- big timer + big kill count

## The round clock, centre-top and unmissable (2026-07-27 user call). Hidden in
## scenes that never started a match — the sandbox tests have no round.
func _draw_timer(cx: float) -> void:
	if not (GameState.match_running or GameState.match_over):
		return
	var t: float = GameState.match_time_left
	var s := int(ceil(t))
	var text := "%d:%02d" % [s / 60, s % 60]
	var col := COL_TEXT
	if GameState.match_over:
		col = COL_HP_LO
	elif t < LOW_TIME:
		# the last thirty seconds throb — the clock IS the pressure
		col = COL_HP_LO.lerp(Color(1, 1, 1), 0.3 + 0.3 * sin(_t * 10.0))
	var r := Rect2(cx - TIMER_PANEL.x * 0.5, TIMER_TOP, TIMER_PANEL.x, TIMER_PANEL.y)
	draw_rect(r, COL_BG)
	draw_rect(r, col.lerp(COL_BG, 0.45), false, 2.0)
	_text_centered(text, r, TIMER_PX, col, true)


## Your kills, top-right and just as big — the number the whole match is scored
## on. The corner scoreboard below it lists the rivals.
func _draw_kills() -> void:
	if _player == null:
		return
	var text := str(_kills)
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, KILLS_PX).x
	var right := size.x - KILLS_RIGHT
	_text("KILLS", Vector2(right - w - 62.0, TIMER_TOP + 34.0), KILLS_LABEL_PX, COL_DIM)
	_text(text, Vector2(right - w, TIMER_TOP + TIMER_PANEL.y - 6.0), KILLS_PX, COL_TEXT, true)


## Taking damage washes the screen edges red (2026-07-27) — the health bar's
## drain trail says how much, this says WHEN, without stealing the centre.
func _draw_damage_wash() -> void:
	if _dmg_flash <= 0.0:
		return
	var k := _dmg_flash / Tuning.damage_screen_flash_s
	var col := Color(1.0, 0.15, 0.15, 0.30 * k)
	var band: float = minf(size.x, size.y) * 0.09
	draw_rect(Rect2(0.0, 0.0, size.x, band), col)
	draw_rect(Rect2(0.0, size.y - band, size.x, band), col)
	draw_rect(Rect2(0.0, 0.0, band, size.y), col)
	draw_rect(Rect2(size.x - band, 0.0, band, size.y), col)


# ---------------------------------------------------------------- health bar

func _draw_bar(r: Rect2) -> void:
	var frac := 0.0 if _hp_max <= 0.0 else clampf(_hp / _hp_max, 0.0, 1.0)
	var fill := COL_HP_LO if frac < 0.25 else (COL_HP_MID if frac < 0.55 else COL_HP_HI)
	if frac < 0.25:
		# low-health pulse — the bar itself is the warning, no extra UI
		fill = fill.lerp(Color(1, 1, 1), 0.25 + 0.25 * sin(_t * 9.0))

	draw_rect(r, COL_BG)
	var inner := r.grow(-3.0)
	draw_rect(inner, COL_TRACK)
	if _ghost > _hp and _hp_max > 0.0:
		var g := clampf(_ghost / _hp_max, 0.0, 1.0)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * g, inner.size.y)), COL_GHOST)
	if frac > 0.0:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * frac, inner.size.y)), fill)

	# segment ticks every HP_PER_TICK — pool SIZE reads even though the bar
	# is a fixed width (a Mothership's 210 shows more segments than a Scout's 97)
	if _hp_max > 0.0:
		var ticks := int(_hp_max / HP_PER_TICK)
		for i in range(1, ticks + 1):
			var x := inner.position.x + inner.size.x * (i * HP_PER_TICK / _hp_max)
			if x < inner.end.x - 1.0:
				draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y),
					Color(0, 0, 0, 0.45), 2.0)
	draw_rect(r, fill.lerp(COL_BG, 0.3), false, 2.0)

	# the number sits ON the bar, so it crosses the fill edge — outline it or it
	# half-disappears exactly when you're checking it
	var label := "DOWN" if _hp <= 0.0 else "%d / %d" % [int(ceilf(_hp)), int(_hp_max)]
	_text_centered(label, r, 20, COL_TEXT, true)


# ----------------------------------------------------------------- item slot

## One square: bumper key top-left, drawn icon in the middle, name band along
## the bottom, ammo on the right of the band. `ammo` < 0 = slot has no count.
func _draw_slot(r: Rect2, key: String, accent: Color, id: String, name: String,
		ammo: int, flash: float) -> void:
	var live := id != ""
	var edge := accent if live else COL_DIM
	draw_rect(r, COL_BG)
	if flash > 0.0:
		# new item just landed — a brief wash so the pickup registers
		draw_rect(r.grow(-2.0), Color(accent.r, accent.g, accent.b, 0.30 * flash / FLASH_TIME))
	draw_rect(r, edge, false, 3.0)

	var band := Rect2(r.position.x + 3.0, r.end.y - 23.0, r.size.x - 6.0, 20.0)
	draw_rect(band, Color(accent.r, accent.g, accent.b, 0.18 if live else 0.07))

	_text(key, Vector2(r.position.x + 7.0, r.position.y + 18.0), 14, edge)

	var box := Rect2(r.position.x + 10.0, r.position.y + 20.0, r.size.x - 20.0, r.size.y - 48.0)
	if live:
		_draw_icon(id, box, accent)
	else:
		var c := box.get_center()
		draw_line(Vector2(c.x - 20.0, c.y), Vector2(c.x + 20.0, c.y), COL_DIM, 5.0)

	if not live:
		_text_centered("EMPTY", band, 13, COL_DIM)
	elif ammo >= 0:
		_text(name, Vector2(band.position.x + 4.0, band.end.y - 5.0), 13, COL_TEXT)
		_text_right("%d" % ammo, Vector2(band.end.x - 4.0, band.end.y - 5.0), 15, accent)
	else:
		_text_centered(name, band, 13, COL_TEXT)


# --------------------------------------------------------------------- icons
# All icons are drawn in a unit box (-0.5 … 0.5, +Y down) and scaled into the
# slot by the canvas transform — so line widths are unit-space too.

func _draw_icon(id: String, box: Rect2, accent: Color) -> void:
	var s: float = minf(box.size.x, box.size.y)
	draw_set_transform(box.get_center(), 0.0, Vector2(s, s))
	match id:
		"machine_gun": _icon_gun(accent)
		"missile": _icon_missile(accent)
		"radial": _icon_blast(accent)
		"drone_swarm": _icon_drones(accent)
		"sniper": _icon_sniper(accent)
		"scatter": _icon_scatter(accent)
		"mothership": _icon_strike(accent)
		"shield": _icon_shield(accent)
		"boost": _icon_boost(accent)
		"mine": _icon_mine(accent)
		"cloak": _icon_cloak(accent)
		"decoy": _icon_decoy(accent)
		"gravity_well": _icon_gravity(accent)
		"plasma_trail": _icon_plasma(accent)
		"emp": _icon_emp(accent)
		_: draw_circle(Vector2.ZERO, 0.2, accent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _icon_gun(c: Color) -> void:
	draw_rect(Rect2(-0.30, -0.08, 0.44, 0.17), c)          # receiver
	draw_rect(Rect2(0.14, -0.04, 0.26, 0.09), c)           # barrel
	draw_rect(Rect2(-0.14, 0.09, 0.11, 0.24), c)           # magazine
	draw_rect(Rect2(-0.30, 0.09, 0.10, 0.15), c)           # grip
	draw_rect(Rect2(-0.06, -0.19, 0.22, 0.11), c.darkened(0.25))  # sight rail
	for a in [-0.16, 0.0, 0.16]:                           # muzzle flash
		draw_line(Vector2(0.42, 0.005), Vector2(0.42, 0.005) + Vector2(0.13, 0.0).rotated(a),
			Color(1.0, 0.95, 0.8, 0.9), 0.045)


func _icon_missile(c: Color) -> void:
	draw_polygon(PackedVector2Array([
		Vector2(0.44, 0.0), Vector2(0.18, -0.12), Vector2(-0.26, -0.12),
		Vector2(-0.26, 0.12), Vector2(0.18, 0.12)]), PackedColorArray([c]))
	for sgn in [-1.0, 1.0]:                                 # fins
		draw_polygon(PackedVector2Array([
			Vector2(-0.26, 0.11 * sgn), Vector2(-0.44, 0.32 * sgn), Vector2(-0.10, 0.11 * sgn)]),
			PackedColorArray([c.darkened(0.2)]))
	draw_rect(Rect2(-0.04, -0.12, 0.10, 0.24), Color(0.05, 0.05, 0.08, 0.9))
	draw_polygon(PackedVector2Array([                       # exhaust
		Vector2(-0.26, -0.08), Vector2(-0.50, 0.0), Vector2(-0.26, 0.08)]),
		PackedColorArray([Color(1.0, 0.85, 0.5, 0.9)]))


func _icon_blast(c: Color) -> void:
	draw_circle(Vector2.ZERO, 0.09, Color(1.0, 0.95, 0.85))
	var i := 0
	for rad in [0.19, 0.30, 0.43]:
		draw_arc(Vector2.ZERO, rad, 0.0, TAU, 28, Color(c.r, c.g, c.b, 0.95 - 0.25 * i), 0.055, true)
		i += 1
	for k in 4:                                             # cardinal spikes
		var d := Vector2.RIGHT.rotated(TAU * k / 4.0 + PI / 4.0)
		draw_line(d * 0.12, d * 0.36, Color(c.r, c.g, c.b, 0.7), 0.04)


func _icon_drones(c: Color) -> void:
	_saucer(Vector2(0.0, -0.24), 0.44, c)
	_saucer(Vector2(-0.30, 0.12), 0.32, c.darkened(0.15))
	_saucer(Vector2(0.30, 0.12), 0.32, c.darkened(0.15))
	_saucer(Vector2(0.0, 0.36), 0.26, c.darkened(0.3))


func _icon_sniper(c: Color) -> void:
	draw_rect(Rect2(-0.46, -0.035, 0.62, 0.07), c)          # barrel
	draw_polygon(PackedVector2Array([                       # stock
		Vector2(-0.46, -0.04), Vector2(-0.46, 0.20), Vector2(-0.26, 0.20),
		Vector2(-0.26, 0.04)]), PackedColorArray([c.darkened(0.2)]))
	draw_rect(Rect2(-0.22, -0.17, 0.26, 0.10), c.darkened(0.15))  # scope
	draw_arc(Vector2(0.28, 0.0), 0.17, 0.0, TAU, 24, c, 0.05, true)
	draw_line(Vector2(0.28, -0.17), Vector2(0.28, 0.17), c, 0.03)
	draw_line(Vector2(0.11, 0.0), Vector2(0.45, 0.0), c, 0.03)


func _icon_scatter(c: Color) -> void:
	# a laser shotgun: distinct bolts fanning out of one point — spray, not wall
	for a in [-0.42, -0.25, -0.08, 0.08, 0.25, 0.42]:
		var d := Vector2.RIGHT.rotated(a)
		var reach: float = 0.46 - 0.10 * absf(a)
		draw_line(Vector2(-0.38, 0.0) + d * 0.10, Vector2(-0.38, 0.0) + d * reach,
			Color(c.r, c.g, c.b, 0.95 - absf(a)), 0.05)
	draw_circle(Vector2(-0.38, 0.0), 0.09, c)


func _icon_strike(c: Color) -> void:
	# the fleet overhead: a big saucer silhouette pouring a wide beam down
	_saucer(Vector2(0.0, -0.30), 0.72, c)
	draw_polygon(PackedVector2Array([
		Vector2(-0.13, -0.22), Vector2(0.13, -0.22),
		Vector2(0.22, 0.44), Vector2(-0.22, 0.44)]),
		PackedColorArray([Color(c.r, c.g, c.b, 0.45)]))
	draw_rect(Rect2(-0.06, -0.22, 0.12, 0.66), Color(1.0, 1.0, 1.0, 0.85))
	draw_line(Vector2(-0.30, 0.44), Vector2(0.30, 0.44), c, 0.06)


func _icon_shield(c: Color) -> void:
	var pts := PackedVector2Array([
		Vector2(0.0, -0.42), Vector2(0.34, -0.28), Vector2(0.30, 0.14),
		Vector2(0.0, 0.42), Vector2(-0.30, 0.14), Vector2(-0.34, -0.28)])
	draw_polygon(pts, PackedColorArray([Color(c.r, c.g, c.b, 0.35)]))
	draw_polyline(pts + PackedVector2Array([pts[0]]), c, 0.055, true)
	draw_line(Vector2(0.0, -0.24), Vector2(0.0, 0.24), c, 0.045)
	draw_line(Vector2(-0.17, -0.02), Vector2(0.17, -0.02), c, 0.045)


func _icon_boost(c: Color) -> void:
	var i := 0
	for x in [-0.34, -0.04, 0.26]:
		var a: float = 1.0 - 0.22 * (2 - i)
		draw_polyline(PackedVector2Array([
			Vector2(x, -0.30), Vector2(x + 0.22, 0.0), Vector2(x, 0.30)]),
			Color(c.r, c.g, c.b, a), 0.085, true)
		i += 1


func _icon_mine(c: Color) -> void:
	# naval-mine read: TAPERED spikes and a dark casing — thin even spikes on a
	# bright disc came out as a cartoon sun
	for k in 8:
		var d := Vector2.RIGHT.rotated(TAU * k / 8.0)
		var n := Vector2(-d.y, d.x)
		draw_polygon(PackedVector2Array([
			d * 0.20 + n * 0.075, d * 0.42, d * 0.20 - n * 0.075]), PackedColorArray([c]))
	draw_circle(Vector2.ZERO, 0.25, Color(0.09, 0.09, 0.12))
	draw_arc(Vector2.ZERO, 0.25, 0.0, TAU, 24, c, 0.06, true)
	# the blinking beacon it drops with (§3.3 — visible on purpose)
	draw_circle(Vector2.ZERO, 0.11, Color(1.0, 0.25, 0.25, 0.55 + 0.45 * sin(_t * 6.0)))


func _icon_gravity(c: Color) -> void:
	# a black hole: dark core, bright accretion arcs spiralling in, infalling dots
	draw_circle(Vector2.ZERO, 0.15, Color(0.05, 0.05, 0.09))
	draw_arc(Vector2.ZERO, 0.15, 0.0, TAU, 20, c, 0.05, true)
	draw_arc(Vector2.ZERO, 0.27, 0.4, 0.4 + PI * 1.3, 20, Color(c.r, c.g, c.b, 0.8), 0.055, true)
	draw_arc(Vector2.ZERO, 0.40, 2.6, 2.6 + PI * 1.2, 24, Color(c.r, c.g, c.b, 0.5), 0.05, true)
	for a in [0.9, 2.8, 4.4]:
		draw_circle(Vector2.RIGHT.rotated(a) * 0.36, 0.045, Color(c.r, c.g, c.b, 0.85))


func _icon_plasma(c: Color) -> void:
	# the crop duster: a small saucer leaving a puff cloud behind it
	_saucer(Vector2(0.26, -0.20), 0.52, c)
	var i := 0
	for p in [Vector2(0.04, 0.10), Vector2(-0.14, 0.20), Vector2(-0.32, 0.28)]:
		draw_circle(p, 0.16 - 0.02 * i, Color(c.r, c.g, c.b, 0.75 - 0.22 * i))
		i += 1


func _icon_emp(c: Color) -> void:
	# a pulse ring with a lightning bolt through the middle
	draw_arc(Vector2.ZERO, 0.30, 0.0, TAU, 28, Color(c.r, c.g, c.b, 0.9), 0.055, true)
	draw_arc(Vector2.ZERO, 0.44, 0.0, TAU, 32, Color(c.r, c.g, c.b, 0.4), 0.05, true)
	draw_polygon(PackedVector2Array([
		Vector2(0.08, -0.34), Vector2(-0.12, 0.04), Vector2(-0.01, 0.04),
		Vector2(-0.08, 0.34), Vector2(0.13, -0.06), Vector2(0.01, -0.06)]),
		PackedColorArray([Color(1.0, 1.0, 0.85)]))


func _icon_cloak(c: Color) -> void:
	# faint FILL under the dashes — dashes alone lost the saucer silhouette,
	# which is the whole read ("that shape, but you can't see it")
	_saucer(Vector2(0.0, 0.02), 0.80, Color(c.r, c.g, c.b, 0.20))
	_saucer_dashed(Vector2(0.0, 0.02), 0.80, Color(c.r, c.g, c.b, 0.9))
	for x in [-0.30, 0.0, 0.30]:                            # shimmer
		draw_line(Vector2(x, 0.26), Vector2(x, 0.42), Color(c.r, c.g, c.b, 0.4), 0.04)


func _icon_decoy(c: Color) -> void:
	_saucer_dashed(Vector2(0.16, -0.14), 0.62, Color(c.r, c.g, c.b, 0.45))
	_saucer(Vector2(-0.08, 0.14), 0.66, c)


## Shared saucer glyph — a lens hull plus a dome, the game's own silhouette.
func _saucer(c: Vector2, w: float, col: Color) -> void:
	draw_polygon(_lens(c, w * 0.5, w * 0.17), PackedColorArray([col]))
	draw_arc(c + Vector2(0.0, -w * 0.05), w * 0.20, PI, TAU, 12, col, w * 0.10, true)


func _saucer_dashed(c: Vector2, w: float, col: Color) -> void:
	var pts := _lens(c, w * 0.5, w * 0.17)
	for i in pts.size():
		if i % 2 == 0:
			draw_line(pts[i], pts[(i + 1) % pts.size()], col, w * 0.075)
	draw_arc(c + Vector2(0.0, -w * 0.05), w * 0.20, PI, PI * 1.35, 4, col, w * 0.075, true)
	draw_arc(c + Vector2(0.0, -w * 0.05), w * 0.20, PI * 1.65, TAU, 4, col, w * 0.075, true)


func _lens(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


# ---------------------------------------------------------------------- text

func _text(s: String, baseline: Vector2, px: int, col: Color, outline := false) -> void:
	if outline:
		for d in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, -1.5), Vector2(0, 1.5)]:
			draw_string(_font, baseline + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
				Color(0, 0, 0, 0.85))
	else:
		draw_string(_font, baseline + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(0, 0, 0, 0.6))
	draw_string(_font, baseline, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _text_right(s: String, baseline: Vector2, px: int, col: Color) -> void:
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_text(s, baseline - Vector2(w, 0.0), px, col)


func _text_centered(s: String, r: Rect2, px: int, col: Color, outline := false) -> void:
	var y := r.position.y + (r.size.y + _font.get_ascent(px) - _font.get_descent(px)) * 0.5
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_text(s, Vector2(r.get_center().x - w * 0.5, y), px, col, outline)
