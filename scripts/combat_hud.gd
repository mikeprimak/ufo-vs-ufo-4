extends Control
## The combat readout: a central band (never wider than half the screen) with a
## slim health bar at the top and the two item panels at the bottom — LB
## defensive bottom-left, RB offensive bottom-right, matching the bumpers.
##
## Each panel's AMMO COUNTER is drawn as repeated item icons, so "what does my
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

## 2026-07-31 HUD BUILDOUT (user spec: "slick, stylish, shippable — clarity,
## ease of readability, visual accessibility are the key parameters; imagine
## you are designing for an old person who's hard of seeing"). The top of the
## screen is one full-width readout strip now: the DEFENSIVE panel on the
## left, the health bar across the centre (tucked under the clock), the
## OFFENSIVE panel on the right. Each meter owns ONE key colour, and they are
## the §4.3 world semantics the pickups already wear: RED offensive (the
## jeep's running light), AMBER defensive (the van's beacon), GREEN-CYAN
## health. Every panel is labelled with its ROLE and bumper key permanently —
## you never have to remember which side is which — and carries the item's
## FULL name, the drawn icon, and a big ammo count.
##
## YOUR CARGO HOLD is a big bottom-left block (H1, HARVEST_SPEC §2.1 — Mike:
## "for now, add a HUD counting your cargo"; it inherits the kill count's
## slanted-number treatment and ladder, since kills stopped being the score).
## It PUNCHES and climbs the colour ladder as the hold fills; a FULL hold
## throbs — the "go bank" pressure. The kill callout at the crosshair
## (target_hud.gd) survives as a callout, not a score.
##
## 2026-08-01 ROUND 2 (playtest verdicts): the item icons are DOUBLED and ride
## each panel's INNER edge (off panel sits screen-right, so its icon is left —
## both icons face the centre). Ammo went VISUAL: every count also draws a pip
## row — the machine gun's 150 rounds are fifty small bars at three rounds each,
## a missile grant is three large bars, single-use items one full bar. The
## health bar matches the panels' full height and wears a traditional green
## (the cyan-green read as a style choice, not "health"), with the clock moved
## BELOW it. The kill count lost its container box: a doubled, italic number
## straight on the glass, "KILLS" tucked under its right end.
##
## 2026-08-01 ROUND 3 (user spec): the HUD pulls CENTRAL — everything lives in
## a middle band capped at HALF the screen width. Health bar top-centre and
## SMALLER; the item panels drop to the BOTTOM of the screen (def bottom-left
## of the band, off bottom-right) so item type sits near where you're looking.
## The big item icon and the pip row are BOTH gone, merged: the ammo counter
## IS the item's shape — one large drawn icon per charge (three missiles are
## three missiles), and a spent charge stays as a hollow ghost of the same
## shape. Deep magazines (the machine gun) read as little vertical laser bars
## instead — ONE per round, stacked into BAR_ROWS half-height rows (2026-08-01
## follow-ups: "100 little vertical laser bars", then "no make it 150 bars each
## half ish height so its two rows") — plus a small numeric count by the name.
const ArtPipeline := preload("res://scripts/art_pipeline.gd")

const TIMER_PX := 54
const TIMER_PANEL := Vector2(178.0, 58.0)
const LOW_TIME := 30.0      # clock turns red and pulses under this

const MARGIN := 18.0        # HUD inset from the screen edges
const STRIP_TOP := 12.0     # health bar's top edge
const HUD_FRAC := 0.5       # the whole HUD lives inside this central band (hard cap)
const BAR_FRAC := 0.62      # health bar width inside the band — the "smaller" bar
const BAR_H := 46.0         # health bar height — slimmed from the old 164 strip
const PANEL_H := 150.0      # item panels — role band + name line + icon-ammo row
const HEADER_H := 24.0      # the role band across a panel's top
const GAP := 18.0           # gap between the two bottom panels
const FLASH_TIME := 0.5     # new-item highlight on a slot
const GHOST_HOLD := 0.35    # damage trail: pause, then drain
const GHOST_DRAIN := 70.0

# ---- icon-ammo (2026-08-01 round 3: the counter is the item's shape)
const CELL_GAP := 10.0      # breathing room between ammo icons
const BAR_MAG_MIN := 20     # magazines this deep read as laser bars, not shapes:
const BAR_ROWS := 2         # ONE bar per round, stacked into this many rows

# ---- the big bottom-left cargo count (was the kill count until H1)
const CARGO_PX := 192                    # the number's base face — doubled
const CARGO_X := 26.0                    # left inset
const CARGO_SLANT := 0.22                # the italic shear
const CARGO_POP_S := 0.6                 # the specimen-in celebration length
## The colour ladder the hold climbs — one rung per specimen, and a FULL hold
## throbs (the "go bank" pressure). A heat ramp (silver → white → gold →
## orange → red): this number is about how fat you are, not about who.
const CARGO_LADDER: Array[Color] = [
	Color("aeb4c4"), Color("f2f4f8"), Color("ffd94d"),
	Color("ffab3d"), Color("ff7538"), Color("ff3b3b"),
]

const COL_BG := Color(0.05, 0.05, 0.08, 0.82)
const COL_TRACK := Color(0.17, 0.17, 0.23, 0.92)  # the bar's empty half — the
												  # night sky is black, so the
												  # pool's full length needs a
												  # visible floor of its own
const COL_OFF := Color("ff3b3b")   # §4.3 military red — the jeep's running light
const COL_DEF := Color("ffc857")   # §4.3 civilian amber — the van's beacon
# ⚡ energy mode (2026-08-11 experiment): the battery meter's key colour —
# electric cyan, owned by no other meter (health green, off red, def amber)
const COL_ENERGY := Color("3fd2ff")
const ENERGY_PANEL_H := 116.0      # replaces BOTH item panels in energy mode
## The five functions, in trigger order. [keys, name, cost-kind] — cost-kind
## picks which affordability question the legend asks the battery.
const ENERGY_FNS := [
	["LMB/RB", "GUN", "gun"],
	["RMB/RT", "TORPEDO", "torpedo"],
	["E/LB", "SHIELD", "toggle"],
	["Q/X", "CLOAK", "toggle"],
	["SHIFT/LT", "TURBO", "any"],
]
const COL_HP := Color("42d152")    # health TRADITIONAL green (2026-08-01 verdict —
								   # the cyan-green didn't read as "health")
const COL_HP_MID := Color("ffc857")
const COL_HP_LO := Color("ff3b3b")
const COL_GHOST := Color(1.0, 0.3, 0.3, 0.5)
const COL_TEXT := Color(0.93, 0.95, 1.0)
const COL_DIM := Color(0.55, 0.56, 0.66, 0.6)

## FULL names — the panels are wide now, so the HUD says HOMING MISSILE, not
## MISSILE-in-96px. _fit_px steps the face down for the long ones rather than
## keeping every name small for their sake.
const OFF_NAMES := {
	"machine_gun": "MACHINE GUN", "missile": "HOMING MISSILE",
	"radial": "RADIAL BLAST", "drone_swarm": "DRONE SWARM",
	"sniper": "SNIPER LASER", "scatter": "SCATTER BEAM",
}
const DEF_NAMES := {
	"shield": "SHIELD", "boost": "SPEED BOOST", "mine": "MINE",
	"cloak": "CLOAK", "decoy": "DECOY", "gravity_well": "GRAVITY WELL",
	"plasma_trail": "PLASMA TRAIL", "emp": "EMP",
}

var _hp := 0.0
var _hp_max := 0.0
var _off_id := ""
var _off_ammo := 0
var _def_id := ""
var _def_ammo := 0       # the defensive slot is a magazine too since 2026-08-01
var _drones_out := 0     # drones of yours still in the world — the RB slot reports them
var _clock := -1         # whole seconds shown — repaint only when it ticks
var _cargo_n := -1       # specimens in the hold (H1)
var _banked := -1        # specimens banked — THE score (H3)
var _rivals := -1        # rivals remaining — load-bearing once wreck-the-field wins (H4)
var _notches := 0        # broken notches — the bar visibly shortens (H4)

var _energy_i := -1      # ⚡ whole units of battery shown — repaint on change only
var _fn_sig := -1        # ⚡ active-function bitmask (shield/cloak/boost) — ditto

var _ghost := 0.0
var _ghost_hold := 0.0
var _off_flash := 0.0
var _def_flash := 0.0
var _cargo_pop := 0.0    # specimen-in celebration clock on the bottom-left block
var _t := 0.0
var _sb := StyleBoxFlat.new()   # shared rounded-panel painter, mutated per call
var _bold: FontVariation        # embolden over the fallback font — the headline face

@onready var _slots: Node = get_node_or_null("../../../ItemSlots")
@onready var _cargo: Node = get_node_or_null("../../../CargoHold")
@onready var _health: Node = get_node_or_null("../../../Health")
@onready var _player: Node = get_node_or_null("../../..")
@onready var _swarm: Node = get_node_or_null("../../../DroneSwarm")
@onready var _energy: Node = get_node_or_null("../../../EnergySystem")  # ⚡ energy mode
@onready var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.65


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
	_cargo_pop = maxf(_cargo_pop - delta, 0.0)

	# animated states have to keep repainting: the low-health pulse, the slot
	# flash, the clock's final-30s throb, the cargo pop and the full-hold burn
	if _off_flash > 0.0 or _def_flash > 0.0 or _cargo_pop > 0.0 \
			or (_cargo != null and _cargo_n >= _cargo.cap()) \
			or (_hp_max > 0.0 and _hp / _hp_max < 0.25) \
			or (GameState.match_running and GameState.match_time_left < LOW_TIME) \
			or (Tuning.items_energy_based and _energy != null and _energy.frac() < 0.2):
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
			else:
				_ghost = maxf(_ghost, _health.health)
			_hp = _health.health
			dirty = true
		var notches: int = _health.notches_broken if "notches_broken" in _health else 0
		if notches != _notches:
			_notches = notches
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
		if _slots.defensive_ammo != _def_ammo:
			_def_ammo = _slots.defensive_ammo
			dirty = true
	var out: int = _swarm.live_count() if _swarm else 0
	if out != _drones_out:
		_drones_out = out
		dirty = true
	var sec := int(ceil(GameState.match_time_left))
	if sec != _clock:
		_clock = sec
		dirty = true
	var c: int = _cargo.count if _cargo else 0
	if c != _cargo_n:
		if _cargo_n >= 0 and c > _cargo_n:
			_cargo_pop = CARGO_POP_S   # a specimen came aboard — celebrate
		_cargo_n = c
		dirty = true
	var b: int = GameState.score_of(_player) if _player else 0
	if b != _banked:
		_banked = b
		dirty = true
	var rr := GameState.rivals_remaining()
	if rr != _rivals:
		_rivals = rr
		dirty = true
	# ⚡ energy mode: repaint when the battery crosses a whole unit or a
	# function switches on/off — never per frame (regen would otherwise make
	# the HUD a 60Hz repaint, which PERFORMANCE.md exists to prevent)
	if Tuning.items_energy_based and _energy != null:
		var e := int(_energy.energy)
		var sig := (1 if _energy.shield_up() else 0) \
				| (2 if _energy.cloak_up() else 0) \
				| (4 if _energy.boost_up() else 0)
		if e != _energy_i or sig != _fn_sig:
			_energy_i = e
			_fn_sig = sig
			dirty = true
	return dirty


func _draw() -> void:
	# the central band — nothing here reaches outside it
	var bw := size.x * HUD_FRAC
	var bx := (size.x - bw) * 0.5
	_draw_cargo_block()
	# health bar top-centre, slimmed; clock stays below it (2026-08-01 ruling)
	var hw := bw * BAR_FRAC
	var bar := Rect2(bx + (bw - hw) * 0.5, STRIP_TOP, hw, BAR_H)
	_draw_bar(bar)
	_draw_timer(size.x * 0.5, bar.end.y + 8.0)
	# ⚡ energy mode: ONE battery panel where the two item panels were — the
	# five functions are permanent, so the panel teaches the keys instead of
	# naming a held item
	if Tuning.items_energy_based:
		_draw_energy_panel(bx, bw)
		return
	# item panels at the band's bottom corners — LB left, RB right
	var pw := (bw - GAP) * 0.5
	var py := size.y - MARGIN - PANEL_H
	var left := Rect2(bx, py, pw, PANEL_H)
	var right := Rect2(bx + bw - pw, py, pw, PANEL_H)
	# defensive carries charges since 2026-08-01 — same icon-ammo row as RB
	_draw_slot(left, "LB", COL_DEF, "DEFENSIVE", _def_id,
			DEF_NAMES.get(_def_id, ""), _def_ammo,
			_ammo_max(_def_id), _def_flash)
	# The slot empties the instant you deploy drones, and until 2026-07-29 that
	# was the last the HUD ever said about them — so the four seconds of hull
	# release + muster before the swarm engages read as the press doing nothing.
	# While your drones are alive the panel keeps reporting them, dimmed and
	# counting DOWN, so "what did that button do" and "are they still out there"
	# both have an answer on screen. It is a readout, not a loaded slot: the
	# trigger is genuinely empty and the dim edge says so.
	if _off_id == "" and _drones_out > 0:
		_draw_slot(right, "RB", COL_OFF.lerp(COL_BG, 0.45), "OFFENSIVE",
				"drone_swarm", "DRONES OUT", _drones_out, Tuning.drone_count, 0.0)
	else:
		_draw_slot(right, "RB", COL_OFF, "OFFENSIVE", _off_id,
				OFF_NAMES.get(_off_id, ""), _off_ammo, _ammo_max(_off_id), _off_flash)


## Full magazine size for a grant of `id` — the pip row's denominator, for
## EITHER slot since 2026-08-10 (defensive counts are per item now). Reads the
## SAME map the beam grants from (Tuning.item_full_ammo), at draw time, so a
## retune never desyncs the bar.
func _ammo_max(id: String) -> int:
	return Tuning.item_full_ammo(id)


## Rounded panel painter — one shared StyleBoxFlat, mutated per call (StyleBox
## draw commands are recorded immediately, so reuse is safe and allocation-free).
func _panel(r: Rect2, bg: Color, border: Color, border_w: int, radius: int) -> void:
	_sb.bg_color = bg
	_sb.set_corner_radius_all(radius)
	_sb.set_border_width_all(border_w)
	_sb.border_color = border
	_sb.anti_aliasing = true
	draw_style_box(_sb, r)


## Step a face size down until the string fits — the two long item names pay,
## everything else keeps the big face.
func _fit_px(s: String, max_w: float, px: int, floor_px: int) -> int:
	while px > floor_px and _bold.get_string_size(
			s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > max_w:
		px -= 1
	return px


# ------------------------------------------------- big timer + big kill count

## The round clock — centre, BELOW the health bar since 2026-08-01 ("move the
## match timer to below it"): the bar owns the strip's full height now. Hidden
## in scenes that never started a match — the sandbox tests have no round.
func _draw_timer(cx: float, top: float) -> void:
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
	# ⚑ AND THE LAST TEN GROW IT (2026-08-01 user ask: "game end should have a
	# warning… or a timer starts getting bigger"). Continuous, not stepped: the
	# panel and its face swell together from normal at match_warn_s to
	# +match_warn_clock_swell at 0:00, so the clock is visibly bigger every time
	# you glance back at it rather than only at the instant it changes. The
	# banner and the big centred numerals are the loud half of the same beat
	# (match_intro.gd); this is the half that is always on screen.
	var swell := 1.0
	if GameState.match_running and t < Tuning.match_warn_s:
		var k: float = 1.0 - clampf(t / maxf(Tuning.match_warn_s, 0.001), 0.0, 1.0)
		swell += Tuning.match_warn_clock_swell * k * k   # squared: it runs away at the end
	var panel := TIMER_PANEL * swell
	var r := Rect2(cx - panel.x * 0.5, top, panel.x, panel.y)
	_panel(r, COL_BG, col.lerp(COL_BG, 0.45), 2, 10)
	_text_centered(text, r, int(TIMER_PX * swell), col, true, _bold)
	# THE HARVEST line (H3, HUD spec §9): banked/quota is THE score, and rivals
	# remaining is load-bearing the moment wreck-the-field is a win door. One
	# outlined line under the clock — the two facts you glance up for.
	var line := "BANKED %d/%d   ·   RIVALS %d" % [maxi(_banked, 0),
			Tuning.harvest_quota, maxi(_rivals, 0)]
	var lr := Rect2(r.position.x - 60.0, r.end.y + 2.0, r.size.x + 120.0, 26.0)
	_text_centered(line, lr, 19, COL_TEXT, true, _bold)


## Your cargo hold, HUGE in the bottom-left (H1 — inherits the kill count's
## whole treatment: no container box, the number straight on the glass,
## DOUBLED, ITALIC via a baseline shear, outlined so it survives any arena).
## The count wears its LADDER rung's colour and "/cap CARGO" is tucked under
## its right end; a specimen coming aboard PUNCHES it oversized, flashes it
## toward white and throws a ring + spokes as it settles. A FULL hold throbs —
## the hold is the greed decision, and full means GO BANK.
func _draw_cargo_block() -> void:
	if _player == null or _cargo == null:
		return
	var hold_cap: int = _cargo.cap()
	var full := _cargo_n >= hold_cap
	var rung := clampi(_cargo_n, 0, CARGO_LADDER.size() - 1)
	var col := CARGO_LADDER[rung]
	if full:
		col = col.lerp(Color(1, 1, 1), 0.2 + 0.2 * sin(_t * 6.0))
	var pop := 0.0
	if _cargo_pop > 0.0:
		var u := 1.0 - _cargo_pop / CARGO_POP_S     # 0 → 1 across the pop
		pop = pow(1.0 - u, 2.0)                     # hits big, lands soft
		col = col.lerp(Color(1, 1, 1), pop * 0.7)
	var text := str(maxi(_cargo_n, 0))
	var px := int(CARGO_PX * (1.0 + 0.35 * pop))
	var w := _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var nb := Vector2(CARGO_X, size.y - 46.0)       # the number's baseline
	draw_set_transform_matrix(Transform2D(
			Vector2(1.0, 0.0), Vector2(-CARGO_SLANT, 1.0), nb))
	_text(text, Vector2.ZERO, px, col, true, _bold)
	draw_set_transform_matrix(Transform2D())
	var tag := "CARGO FULL" if full else "/%d CARGO" % hold_cap
	_text(tag, Vector2(nb.x + w + 14.0, size.y - 16.0), 24,
			Color(col.r, col.g, col.b, 0.9), true, _bold)
	if _cargo_pop > 0.0:
		# the celebration burst: an expanding ring and eight spokes, fading out
		var u := 1.0 - _cargo_pop / CARGO_POP_S
		var c := Vector2(nb.x + w * 0.5, nb.y - px * 0.34)
		var radius := 60.0 + 170.0 * u
		var a := (1.0 - u) * 0.9
		draw_arc(c, radius, 0.0, TAU, 48, Color(col.r, col.g, col.b, a), 4.0, true)
		for i in 8:
			var d := Vector2.RIGHT.rotated(TAU * i / 8.0 + 0.4)
			draw_line(c + d * (radius * 0.72), c + d * (radius * 0.72 + 24.0 + 40.0 * u),
					Color(col.r, col.g, col.b, a * 0.8), 3.5, true)


## ⚑ THE RED SCREEN-EDGE WASH IS DELETED (2026-07-31 user ruling: "the red around
## the borders of the screen should be removed — instead, use the existing colour
## splatches over my ufo to indicate damage, scaled to the amount of damage
## took"). It was added on 2026-07-27 to answer "WHEN did I get hit", and the
## damage-scaled hull splatch (hit_feedback.gd) answers that plus who and how
## hard, in the world instead of over it. The health bar's drain trail below is
## still the "how much" readout. Nothing replaces the wash here — deliberately:
## a full-screen pass is the one effect the potato doctrine bans outright.


# ---------------------------------------------------------------- health bar

func _draw_bar(r: Rect2) -> void:
	var frac := 0.0 if _hp_max <= 0.0 else clampf(_hp / _hp_max, 0.0, 1.0)
	var fill := COL_HP_LO if frac < 0.25 else (COL_HP_MID if frac < 0.55 else COL_HP)
	if frac < 0.25:
		# low-health pulse — the bar itself is the warning, no extra UI
		fill = fill.lerp(Color(1, 1, 1), 0.25 + 0.25 * sin(_t * 9.0))

	# the frame is ALWAYS the health key colour — the fill says how you're
	# doing, the frame says which meter this is
	_panel(r, COL_BG, COL_HP.lerp(COL_BG, 0.3), 2, 10)
	var inner := r.grow(-5.0)
	draw_rect(inner, COL_TRACK)
	if _ghost > _hp and _hp_max > 0.0:
		var g := clampf(_ghost / _hp_max, 0.0, 1.0)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * g, inner.size.y)), COL_GHOST)
	if frac > 0.0:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * frac, inner.size.y)), fill)

	# THE NOTCHES (H4, HARVEST_SPEC §5): the bar is divided into notch_count+1
	# segments, and every broken notch BURNS a segment off the top end — the
	# bar visibly shortens for the rest of the match (§5.2: the ship never
	# repairs; the shrinking bar is the lives counter). Replaces the old
	# per-50hp pool ticks: the segments are the units that matter now.
	if _hp_max > 0.0:
		var seg := 1.0 / float(Tuning.notch_count + 1)
		var top_frac := 1.0 - seg * _notches
		if _notches > 0:
			# the lost quarters: dead char over the track, unmistakably not health
			draw_rect(Rect2(inner.position.x + inner.size.x * top_frac,
					inner.position.y,
					inner.size.x * (1.0 - top_frac), inner.size.y),
					Color(0.30, 0.07, 0.09, 0.92))
		for i in range(1, Tuning.notch_count + 1):
			var x := inner.position.x + inner.size.x * (i * seg)
			draw_line(Vector2(x, inner.position.y - 2.0), Vector2(x, inner.end.y + 2.0),
					Color(0.0, 0.0, 0.0, 0.9), 3.0)

	# meter label left, number centred — both outlined, they sit on the fill
	# edge and must survive crossing it; faces sized for the slim bar. The
	# denominator is the CURRENT segment top, so the readable maximum shrinks
	# with the bar (H4).
	_text("HEALTH", Vector2(inner.position.x + 10.0, inner.get_center().y + 6.0), 15,
			COL_TEXT, true, _bold)
	var top_hp := _hp_max * (1.0 - float(_notches) / float(Tuning.notch_count + 1))
	var label := "DOWN" if _hp <= 0.0 else "%d / %d" % [int(ceilf(_hp)), int(top_hp)]
	_text_centered(label, r, 26, COL_TEXT, true, _bold)


# ---------------------------------------------------------------- ⚡ energy panel

## Energy mode's whole bottom HUD: the battery bar with the five functions'
## legend under it. Same grammar as every other meter — the frame wears the
## meter's key colour, the fill says how you're doing — plus one row of
## key + function labels: LIT in energy cyan while that function is running,
## normal text when the battery can afford it, dimmed when it can't. That row
## is the mode's control teaching AND its "what just switched off" tell.
func _draw_energy_panel(band_x: float, band_w: float) -> void:
	if _energy == null:
		return
	var pw := band_w * 0.72
	var r := Rect2(band_x + (band_w - pw) * 0.5,
			size.y - MARGIN - ENERGY_PANEL_H, pw, ENERGY_PANEL_H)
	_panel(r, COL_BG, COL_ENERGY.lerp(COL_BG, 0.3), 2, 10)

	# role band, like the item panels had — this panel's role is the battery
	var head := Rect2(r.position.x + 3.0, r.position.y + 3.0, r.size.x - 6.0, HEADER_H)
	draw_rect(head, Color(COL_ENERGY.r, COL_ENERGY.g, COL_ENERGY.b, 0.20))
	_text("ENERGY", Vector2(head.position.x + 10.0, head.end.y - 7.0), 14,
			COL_ENERGY, false, _bold)
	var frac: float = clampf(_energy.frac(), 0.0, 1.0)
	_text_right("%d%%" % int(round(frac * 100.0)),
			Vector2(head.end.x - 10.0, head.end.y - 7.0), 14, COL_ENERGY, false, _bold)

	# the bar — low-battery pulse borrows the health bar's warning grammar
	var fill := COL_ENERGY
	if frac < 0.2:
		fill = fill.lerp(Color(1, 1, 1), 0.25 + 0.25 * sin(_t * 9.0))
	var bar := Rect2(r.position.x + 14.0, head.end.y + 8.0, r.size.x - 28.0, 26.0)
	draw_rect(bar, COL_TRACK)
	if frac > 0.0:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), fill)

	# the five functions, each centred in its fifth of the row
	var row_y := bar.end.y + 10.0
	var cell := (r.size.x - 28.0) / float(ENERGY_FNS.size())
	for i in ENERGY_FNS.size():
		var fn: Array = ENERGY_FNS[i]
		var cx: float = r.position.x + 14.0 + cell * (float(i) + 0.5)
		var on := false
		match fn[1]:
			"SHIELD": on = _energy.shield_up()
			"CLOAK": on = _energy.cloak_up()
			"TURBO": on = _energy.boost_up()
		var afford := false
		match fn[2]:
			"gun": afford = _energy.can_pay(Tuning.energy_gun_shot)
			"torpedo": afford = _energy.can_pay(Tuning.energy_torpedo_cost)
			"toggle": afford = _energy.can_pay(Tuning.energy_min_activate)
			"any": afford = _energy.energy > 0.0
		var col := COL_ENERGY if on else (COL_TEXT if afford else COL_DIM)
		if on:
			# a lit plate under a running function — readable from the corner
			# of an eye mid-dogfight, which is where this row lives
			_panel(Rect2(cx - cell * 0.46, row_y - 4.0, cell * 0.92, 44.0),
					Color(COL_ENERGY.r, COL_ENERGY.g, COL_ENERGY.b, 0.14),
					COL_ENERGY, 1, 6)
		var kpx := 12
		var kw := _font.get_string_size(fn[0], HORIZONTAL_ALIGNMENT_LEFT, -1, kpx).x
		_text(fn[0], Vector2(cx - kw * 0.5, row_y + 12.0), kpx,
				Color(col.r, col.g, col.b, 0.75))
		var npx := 15
		var nw := _bold.get_string_size(fn[1], HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x
		_text(fn[1], Vector2(cx - nw * 0.5, row_y + 32.0), npx, col, false, _bold)


# ---------------------------------------------------------------- item panel

## One panel: a permanent ROLE band across the top (bumper key + DEFENSIVE /
## OFFENSIVE in the key colour), the item's FULL name under it, then the
## ICON-AMMO ROW (2026-08-01 round 3): the big icon and the pip bars are merged
## — one drawn item icon PER CHARGE, spent charges left as hollow ghosts of the
## same shape, so what you're holding and how many are one glance. Deep
## magazines (the machine gun) draw one little vertical laser bar per round in
## BAR_ROWS rows, with the exact count on the name line. `ammo` < 0 =
## single-use, drawn as one full icon.
func _draw_slot(r: Rect2, key: String, accent: Color, role: String, id: String,
		label: String, ammo: int, ammo_max: int, flash: float) -> void:
	var live := id != ""
	var edge := accent if live else accent.lerp(COL_DIM, 0.65)
	_panel(r, COL_BG, edge, 2, 10)

	# the role band — you never have to remember which side is which
	var head := Rect2(r.position.x + 3.0, r.position.y + 3.0, r.size.x - 6.0, HEADER_H)
	draw_rect(head, Color(accent.r, accent.g, accent.b, 0.20 if live else 0.08))
	_text(key, Vector2(head.position.x + 10.0, head.end.y - 7.0), 14, edge, false, _bold)
	_text(role, Vector2(head.position.x + 44.0, head.end.y - 7.0), 13,
			Color(accent.r, accent.g, accent.b, 0.9 if live else 0.55))

	if flash > 0.0:
		# new item just landed — a brief wash so the pickup registers
		_panel(r.grow(-3.0), Color(accent.r, accent.g, accent.b, 0.28 * flash / FLASH_TIME),
				Color(0, 0, 0, 0), 0, 8)

	var body := Rect2(r.position.x + 14.0, head.end.y + 4.0,
			r.size.x - 28.0, r.end.y - head.end.y - 14.0)
	if not live:
		var c := body.get_center()
		draw_line(Vector2(c.x - 22.0, c.y - 8.0), Vector2(c.x + 22.0, c.y - 8.0), COL_DIM, 6.0)
		var epx := 20
		var ew := _bold.get_string_size("EMPTY", HORIZONTAL_ALIGNMENT_LEFT, -1, epx).x
		_text("EMPTY", Vector2(c.x - ew * 0.5, c.y + 24.0), epx, COL_DIM, false, _bold)
		return

	# deep magazines: the exact count rides the name line's right end
	var deep := ammo_max >= BAR_MAG_MIN
	var name_w := body.size.x
	if deep and ammo >= 0:
		_text_right(str(ammo), Vector2(body.end.x, body.position.y + 22.0), 26,
				accent, true, _bold)
		name_w -= 70.0

	# name line, fitted
	var npx := _fit_px(label, name_w, 24, 14)
	_text(label, Vector2(body.position.x, body.position.y + 22.0), npx, COL_TEXT, true, _bold)

	# the ammo row — item shapes, except deep magazines' wall of laser bars.
	# H6 (HARVEST_SPEC §10.2): the icons and bars wear the WEAPON'S colour —
	# filled = solid weapon colour, spent = hollow outline in the same colour.
	# The panel's frame and role band keep the §4.3 role colours (red/amber):
	# the frame says WHICH SLOT, the icon says WHAT'S IN IT. Ids without a
	# table entry (legacy items, the drones-out readout) keep the role colour.
	var icon_col := ArtPipeline.weapon_color(id) \
			if ArtPipeline.has_weapon_color(id) else accent
	var row := Rect2(body.position.x, body.position.y + 30.0,
			body.size.x, body.end.y - body.position.y - 30.0)
	if deep:
		var lit := ammo_max if ammo < 0 else clampi(ammo, 0, ammo_max)
		_draw_laser_bars(row, lit, ammo_max, icon_col)
	else:
		var total := maxi(ammo_max, 1)
		var filled := total if ammo < 0 else clampi(ammo, 0, total)
		_draw_ammo_icons(row, id, filled, total, icon_col)


## The machine gun's counter: ONE thin bright bar per round, stacked into
## BAR_ROWS half-height rows (150 rounds = two rows of 75) and thinning out as
## the magazine drains — top row spends last, bottom-right round goes first.
## Spent bars stay as faint traces so the magazine's full extent keeps reading.
func _draw_laser_bars(r: Rect2, lit: int, total: int, accent: Color) -> void:
	if total <= 0:
		return
	var per_row := int(ceil(float(total) / BAR_ROWS))
	var gap := 1.0
	var vgap := 5.0
	var w := (r.size.x - gap * (per_row - 1)) / per_row
	var h := (r.size.y - vgap * (BAR_ROWS - 1)) / BAR_ROWS
	for i in total:
		var col := accent if i < lit else Color(accent.r, accent.g, accent.b, 0.15)
		var row := i / per_row
		var column := i % per_row
		draw_rect(Rect2(r.position.x + column * (w + gap),
				r.position.y + row * (h + vgap), w, h), col)


## The ammo counter as item shapes: `total` icon cells across the row, centred,
## `filled` of them drawn live in the panel's key colour. A SPENT cell keeps the
## shape but goes hollow — the icon is painted, then covered with panel-dark
## glass, and a thin accent frame marks the slot it used to fill ("just border,
## no bg"). Fewer charges = bigger icons: three missiles come out three LARGE
## missiles; cells never outgrow the row height.
func _draw_ammo_icons(r: Rect2, id: String, filled: int, total: int, accent: Color) -> void:
	if total <= 0:
		return
	var cell := minf(r.size.y, (r.size.x - CELL_GAP * (total - 1)) / total)
	var w := cell * total + CELL_GAP * (total - 1)
	var x := r.position.x + (r.size.x - w) * 0.5
	var y := r.position.y + (r.size.y - cell) * 0.5
	for i in total:
		var box := Rect2(x, y, cell, cell)
		_draw_icon(id, box, accent)
		if i >= filled:
			draw_rect(box.grow(2.0), Color(COL_BG.r, COL_BG.g, COL_BG.b, 0.84))
			draw_rect(box, Color(accent.r, accent.g, accent.b, 0.4), false, 1.5)
		x += cell + CELL_GAP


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


func _icon_scatter(_c: Color) -> void:
	# a laser shotgun: distinct bolts fanning out of one point — spray, not
	# wall. H6 (§10.1): every bolt its own hue — the RAINBOW is the shotgun's
	# whole colour identity, so the icon teaches it.
	var i := 0
	for a in [-0.42, -0.25, -0.08, 0.08, 0.25, 0.42]:
		var c := ArtPipeline.scatter_color(i)
		i += 1
		var d := Vector2.RIGHT.rotated(a)
		var reach: float = 0.46 - 0.10 * absf(a)
		draw_line(Vector2(-0.38, 0.0) + d * 0.10, Vector2(-0.38, 0.0) + d * reach,
			Color(c.r, c.g, c.b, 0.95 - absf(a)), 0.05)
	draw_circle(Vector2(-0.38, 0.0), 0.09, Color(0.95, 0.96, 1.0))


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

func _text(s: String, baseline: Vector2, px: int, col: Color, outline := false,
		f: Font = null) -> void:
	var use: Font = f if f != null else _font
	if outline:
		for d in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, -1.5), Vector2(0, 1.5)]:
			draw_string(use, baseline + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
				Color(0, 0, 0, 0.85))
	else:
		draw_string(use, baseline + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(0, 0, 0, 0.6))
	draw_string(use, baseline, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _text_right(s: String, baseline: Vector2, px: int, col: Color, outline := false,
		f: Font = null) -> void:
	var use: Font = f if f != null else _font
	var w := use.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_text(s, baseline - Vector2(w, 0.0), px, col, outline, f)


func _text_centered(s: String, r: Rect2, px: int, col: Color, outline := false,
		f: Font = null) -> void:
	var use: Font = f if f != null else _font
	var y := r.position.y + (r.size.y + use.get_ascent(px) - use.get_descent(px)) * 0.5
	var w := use.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_text(s, Vector2(r.get_center().x - w * 0.5, y), px, col, outline, f)
