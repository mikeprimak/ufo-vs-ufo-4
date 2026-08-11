extends Node
## THE LOCAL SAVE (GAME_SPEC §17) — settings today, best results when 7.4 lands.
## No progression, no economy, no cloud: one small ConfigFile in user://.
##
## ⚑ TUNING OWNS THE DEFAULTS, THIS FILE OWNS THE OVERRIDES (7.3, 2026-08-10).
## Every setting's default is read out of `Tuning` at boot, BEFORE anything is
## applied, and the save file only ever holds what the player changed. That
## ordering is the whole design:
##   · NUMBERS.md stays the single source of truth for shipping values — change a
##     default there and every player who never opened the settings screen gets it;
##   · a corrupt, truncated or hand-edited save can't brick the game, because each
##     key falls back to its default independently and is re-validated on read;
##   · and it keeps the project's "never hard-code a number outside Tuning" rule
##     intact for a screen whose entire job is writing numbers.
##
## Settings are applied to three different places and it is worth knowing which:
##   · `Tuning` for the gameplay dials that already existed (aim sensitivity,
##     screen shake, render scale) — they are read live every frame by their
##     owners, so writing them IS applying them;
##   · the AudioServer MASTER BUS for volume — never the mix dials, see Tuning;
##   · the DisplayServer for the window mode.
##
## ⚑ AUTOLOAD ORDER IS LOAD-BEARING: this runs before DebugOverlay, which reads
## `Tuning.render_scale` in its own _ready to size the 3D buffer. Restoring the
## saved scale here means the boot frame is already at the player's setting; if
## this ever moves after DebugOverlay in project.godot, the first arena of a
## session would render at the default instead.

const SAVE_PATH := "user://save.cfg"

## arena_id -> {"kills": int, "rank": int, "date": String} — ROADMAP 7.4.
## The arena_id is its SCENE PATH, deliberately: it is the one identifier that
## exists however the arena was entered, including the test scenes launched
## straight from the editor, so nothing has to remember to set an id.
var best_results := {}
var settings := {}

## ONE-SHOT TEACHING (ROADMAP 7.6, ONBOARDING_SPEC §1) — teach id → true for
## every line the player has already been shown. This is the whole reason the
## coach can be unmissable without ever being a nag: a lesson is posted once, in
## the moment it first matters, and then never again for that player, across
## sessions. It is NOT progression — nothing here unlocks, scores or ranks
## anything, and losing the file costs a returning player six sentences.
var taught := {}

var _defaults := {}
var _loaded := false


func _ready() -> void:
	# captured BEFORE load_data can overwrite the same Tuning fields — after
	# apply() runs, Tuning no longer holds the shipping defaults
	_defaults = {
		"master_volume": Tuning.master_volume,
		"aim_sensitivity": Tuning.aim_sensitivity,
		"render_scale": Tuning.render_scale,
		"screen_shake": Tuning.shake_enabled,
		"fullscreen": false,
		# ⚡ the 2026-08-11 A/B experiment (ENERGY_ITEMS_SPEC.md) — persisted so
		# a playtest session stays in its mode across launches
		"energy_items": Tuning.items_energy_based,
	}
	load_data()
	apply()


func default_of(key: String) -> Variant:
	return _defaults.get(key)


func get_setting(key: String) -> Variant:
	return settings.get(key, _defaults.get(key))


## Set, apply and persist in one call — the settings screen's only write path.
## Saving on every change rather than on the way out is deliberate: the file is
## well under a kilobyte, a menu keypress is nowhere near a hot path, and the
## alternative loses the player's choices to any exit that isn't the BACK button.
func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	apply()
	save_data()


func load_data() -> void:
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		settings = {}            # no save yet (or unreadable) — defaults stand
		return
	for key in _defaults:
		if cfg.has_section_key("settings", key):
			settings[key] = _validate(key, cfg.get_value("settings", key))
	var best = cfg.get_value("results", "best", {})
	if best is Dictionary:
		best_results = best
	var seen = cfg.get_value("coach", "taught", {})
	if seen is Dictionary:
		taught = seen


func save_data() -> void:
	var cfg := ConfigFile.new()
	for key in settings:
		cfg.set_value("settings", key, settings[key])
	cfg.set_value("results", "best", best_results)
	cfg.set_value("coach", "taught", taught)
	cfg.save(SAVE_PATH)


## Push the current values at the engine. Safe to call any time; the settings
## screen calls it on every change so the player hears/feels it immediately.
func apply() -> void:
	Tuning.master_volume = get_setting("master_volume")
	Tuning.aim_sensitivity = get_setting("aim_sensitivity")
	Tuning.render_scale = get_setting("render_scale")
	Tuning.shake_enabled = get_setting("screen_shake")
	Tuning.items_energy_based = get_setting("energy_items")

	AudioServer.set_bus_mute(0, Tuning.master_volume <= 0.0)
	if Tuning.master_volume > 0.0:
		AudioServer.set_bus_volume_db(0, linear_to_db(Tuning.master_volume))

	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = Tuning.render_scale

	# Headless has no window to resize, and asking for one logs errors.
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if get_setting("fullscreen") \
				else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)


# ------------------------------------------------------------ best results ---
## ⚑ BANKED IS THE RECORD, BECAUSE BANKED IS THE ONE SCORE (H3 — the Harvest;
## was kills until 2026-08-10). Finishing position is stored ALONGSIDE the best
## run as context, not ranked separately: "1st with 4" and "2nd with 7" would
## otherwise need a tie-break rule nobody asked for, and inventing one here
## would be inventing a progression system in a game that deliberately cut its
## economy.
##
## This is a personal best per arena and nothing more. No totals, no unlocks, no
## career — those are the deferred features PROJECT_BRIEF §5 and the guardrails
## keep out, and a save file is exactly where they would sneak back in.
##
## Old (deathmatch) saves stored "kills"; those entries simply never match the
## new key, so the first Harvest match sets a fresh best — no migration, the
## records genuinely measure different things.
##
## Returns true if the result deserves a CELEBRATION on the results screen, which
## is a narrower question than "did we store it": a first-ever match is stored
## but only announced if you actually banked something, because "NEW BEST: 0"
## on somebody's first game is a joke at their expense.
func record_match(arena_id: String, banked: int, rank: int) -> bool:
	if arena_id == "" or rank <= 0:
		return false            # no player in the match (a spectator/test scene)
	var previous: Variant = best_results.get(arena_id)
	var prev_banked: int = int(previous.get("banked", -1)) if previous is Dictionary else -1
	if banked <= prev_banked:
		return false
	best_results[arena_id] = {
		"banked": banked,
		"rank": rank,
		"date": Time.get_date_string_from_system(),
	}
	save_data()
	return banked > 0


## {} when this arena has never been finished. Callers show "—" rather than a 0.
func best_for(arena_id: String) -> Dictionary:
	var entry: Variant = best_results.get(arena_id)
	return entry if entry is Dictionary else {}


# ------------------------------------------------------------ teaching ---
## Has this player already been shown `id`? (ROADMAP 7.6.)
func has_taught(id: String) -> bool:
	return bool(taught.get(id, false))


## Remember that `id` has been shown. Written straight through, like a setting:
## six writes in a player's lifetime, on a file under a kilobyte, and the
## alternative loses the flag to any exit that isn't the results screen — which
## would show a first-timer the same line twice on their second run.
func mark_taught(id: String) -> void:
	if taught.has(id):
		return
	taught[id] = true
	save_data()


## Forget every lesson — the coach starts over. Used by the probe, and it is the
## non-destructive way to re-see the teaching (deleting the save would also drop
## settings and arena bests). See also `Tuning.coach_once_ever`.
func forget_teaching() -> void:
	taught.clear()
	save_data()


## Back to shipping values, forgetting the save file's settings section.
func reset_settings() -> void:
	settings.clear()
	apply()
	save_data()


## A save file is untrusted input: it is a plain text file in a folder the player
## can open. Every value is clamped to the range its own screen offers, so an
## edited file can only ever pick a legal option — never a 40x sensitivity or a
## render scale of zero.
func _validate(key: String, value: Variant) -> Variant:
	match key:
		"master_volume":
			return clampf(float(value), 0.0, 1.0)
		"aim_sensitivity":
			return clampf(float(value), Tuning.aim_sensitivity_min,
					Tuning.aim_sensitivity_max)
		"render_scale":
			return clampf(float(value), 0.5, 1.0)
		"screen_shake", "fullscreen", "energy_items":
			return bool(value)
	return value
