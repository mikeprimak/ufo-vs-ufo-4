extends Node
## Match-level state — THE HARVEST since H3 (2026-08-10 pivot, HARVEST_SPEC §6
## — supersedes the 3.4 timed deathmatch): the score is BANKED CARGO, uploaded
## at the roving mothership, and banking is also the game's ONLY heal (§4).
## Kills stay tracked and keep their callouts, but they stopped being the win —
## they are the best MEANS (a falter dumps the victim's hold, H4/H5).
##
## - Score: `record_bank` — one point per specimen the mothership takes.
## - Kills: `record_kill` still fires `kill_scored` (shared credit, callouts,
##   the feed) and tallies `_kills`, but no longer moves the board.
## - End, three doors: QUOTA (first to Tuning.harvest_quota) · TIME UP (most
##   banked) · LAST SAUCER (H4 elimination — wreck the whole field).
##
## Three phases, driven by two flags:
##   no match  (running=false, over=false): legacy test scenes — banking still
##             tallies on the board, but there's no timer/end.
##   in match  (running=true):  timer ticks, end can fire.
##   over      (over=true):     frozen — scores locked, results showing.

const ArtPipeline := preload("res://scripts/art_pipeline.gd")

signal changed                              # score/timer moved — HUD repaints
signal match_ended(winner: String, reason: String)
## Every point of damage in the game passes through Health.take_hit, so this is
## the ONE place hit feedback (2026-07-27) has to hang off: the victim's flash,
## the attacker's hitmarker, and the floating enemy health tag all listen here
## instead of each weapon learning about FX. `attacker` may be null (terrain).
## `weapon` (H6, HARVEST_SPEC §10.3) names WHAT dealt it — the id every weapon
## passes to take_hit ("" = anonymous: terrain, walls) — so the splatch can
## wear the weapon's colour. Colour answers what, not who, since the Harvest.
signal damage_dealt(attacker: Node, victim: Node, amount: float, lethal: bool, weapon: String)
## A kill was CREDITED (2026-07-28). Separate from damage_dealt's `lethal` flag
## on purpose: since credit follows damage rather than the killing blow, the
## saucer that fired the last shot is no longer necessarily the one that scores.
## The KILL callout hangs off this so the HUD can never claim a kill the board
## didn't give you — and the ASSIST callout hangs off it too.
## `finisher` (2026-07-31 user ask: "if you get a kill by contributing to the
## damage, but not the final hit, it should say 'contribution kill'") says WHICH
## of the two ways this credit was earned. The board doesn't care — a kill is a
## kill, that is the whole point of shared credit — but the callout does, because
## "you scored, and here's why" is exactly the thing shared credit has to explain
## to the player who didn't see the hull blow up.
signal kill_scored(killer: Node, victim: Node, finisher: bool)
## The match has begun (2026-08-01). `match_ended` has existed since the pivot
## and had a whole results screen hanging off it; the START had no signal at all,
## because nothing had ever needed to know. The intro card does — and it is the
## one moment a HUD can announce the mode, the clock and the win condition to
## somebody who just arrived (JUICE_SPEC §5's last row).
signal match_started

## Game flow (2026-07-27 user ask — "open to a start menu with an option start
## game; when the game's over, play again or return to menu"). The two scenes
## the shell moves between live here so the menu, the results screen and the
## arena all agree on them.
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const GAME_SCENE := "res://tests/arena_test.tscn"
const ARENA_SELECT_SCENE := "res://scenes/ui/arena_select.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings.tscn"

## Which arena the next start loads (2026-07-31: "once I tap start game, a
## select arena screen comes up"). Set by the arena select screen; lives here
## because this is an autoload, so PLAY AGAIN naturally restarts the SAME arena
## and the choice survives a trip back to the menu.
var selected_arena := GAME_SCENE

var match_time_left := 0.0
var match_running := false
var match_over := false
## Seconds the clock is HELD at full while the start card counts 3·2·1·GO
## (2026-08-01). `match_running` stays true throughout — everything else in the
## game reads that flag and none of it should change — so this holds the DRAIN
## only. Without it the countdown would be counting you in to a round that had
## already been running for three and a half seconds.
var match_clock_hold := 0.0

var _combatants: Array[Node] = []           # registration order (YOU first) — stable scoreboard
var _scores := {}                           # saucer Node -> BANKED cargo (the score since H3)
var _kills := {}                            # saucer Node -> kills — tracked, no longer the score
var _names := {}                            # saucer Node -> display name
var _last_shown_sec := -1                   # only repaint the HUD when the clock's whole second changes


## Called by whoever owns the match setup (the arena's spawner).
## Order-independent vs saucer registration: it zeroes any scores already
## registered and resets the timer; saucers registering later start at zero.
func start_match() -> void:
	match_time_left = Tuning.match_time
	match_running = true
	match_over = false
	match_clock_hold = Tuning.match_clock_hold_s
	_last_shown_sec = -1
	for c in _scores:
		_scores[c] = 0
	for c in _kills:
		_kills[c] = 0
	changed.emit()
	# DEFERRED: start_match is called from the arena populator's _ready, which
	# runs while the scene is still being built — the player's HUD nodes may not
	# have reached _ready yet, so a direct emit would announce the match to a
	# card that has not subscribed. One idle frame costs nothing and guarantees a
	# settled tree, the same reason every menu press in this project is deferred.
	match_started.emit.call_deferred()


## ---- Game flow ----------------------------------------------------------
## This is an AUTOLOAD, so it outlives every scene change: the scoreboard it
## holds is keyed on saucer nodes that the next match will not contain. Every
## transition therefore wipes it. Without this a second match starts with five
## freed rivals still on the board.

func start_game() -> void:
	_leave_match()
	get_tree().change_scene_to_file(selected_arena)


## The stop between the menu and the arena. A UI scene, so no loading beat is
## needed on the way IN — the beat lives on the select screen's own choice.
func go_to_arena_select() -> void:
	_leave_match()
	get_tree().change_scene_to_file(ARENA_SELECT_SCENE)


## Settings (7.3). Goes through _leave_match like every other transition even
## though you can only reach it from the menu: the day it becomes reachable from
## a pause screen, the one thing that must not happen is a settings trip leaving
## a half-torn match behind.
func go_to_settings() -> void:
	_leave_match()
	get_tree().change_scene_to_file(SETTINGS_SCENE)


func play_again() -> void:
	_leave_match()
	get_tree().reload_current_scene()


func go_to_menu() -> void:
	_leave_match()
	get_tree().change_scene_to_file(MENU_SCENE)


## Unfreeze, give the mouse back, and forget the match. Safe to call from a
## paused results screen — that is its main caller.
##
## It also drops ArtPipeline's material caches, for the same reason it wipes the
## scoreboard: those are statics that outlive the scene, and every entry in them
## belongs to a world that is about to be freed. Holding them across a transition
## is what made a second-loaded arena able to render with the wrong (usually far
## darker) materials — see the cache header in art_pipeline.gd.
func _leave_match() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ArtPipeline.clear_caches()
	# and the juice bus, for the third version of the same reason: it holds a
	# listener pointing at a camera about to be freed, and — worse — a hit-stop
	# in flight means Engine.time_scale is 0.05 right now. A scene change during
	# the freeze would otherwise hand the next scene a world running at 5%.
	Juice.reset()
	reset()


func reset() -> void:
	_combatants.clear()
	_scores.clear()
	_kills.clear()
	_names.clear()
	match_running = false
	match_over = false
	match_time_left = 0.0
	match_clock_hold = 0.0
	_last_shown_sec = -1


func _process(delta: float) -> void:
	if not match_running:
		return
	if match_clock_hold > 0.0:
		match_clock_hold = maxf(match_clock_hold - delta, 0.0)
		return          # the countdown is running; the round has not started draining
	match_time_left = maxf(match_time_left - delta, 0.0)
	if match_time_left <= 0.0:
		_end_match("TIME UP")
		return
	var sec := int(ceil(match_time_left))
	if sec != _last_shown_sec:
		_last_shown_sec = sec
		changed.emit()


## Each saucer registers once (via its shared TractorBeam) so it shows on the
## board from t=0, before it has killed anything.
func register(saucer: Node) -> void:
	_prune()
	_ensure(saucer)
	changed.emit()


## Drop entries for saucers that no longer exist. Registration is the natural
## place: it happens a handful of times per match, and it is the moment the
## registry is about to be indexed.
##
## This is not housekeeping — the roster's ORDER picks identity colours
## (`color_for_combatant` is `combatants().find(body)`), and `Array.find()`
## across freed entries throws "Trying to cast a freed object" and returns -1,
## which hands EVERY saucer the player's colour. Normally hidden because
## `reset()` runs on every scene transition; anything that frees a saucer
## mid-session (a test harness, a swapped arena) walks straight into it.
## UNTYPED locals throughout, and that is the whole trick: `_combatants` is an
## `Array[Node]`, so `for c in _combatants` types the loop variable — and reading
## a freed element into a typed variable THROWS ("Trying to cast a freed object")
## before any `is_instance_valid` guard can run, leaving the loop variable null
## and `erase(null)` removing nothing. Same trap as the assist-mark fix in the
## fifteenth sitting; the array has to be rebuilt through untyped reads instead.
func _prune() -> void:
	var kept: Array[Node] = []
	var dropped := false
	for i in _combatants.size():
		var c = _combatants[i]
		if is_instance_valid(c):
			kept.append(c)
		else:
			dropped = true
	if not dropped:
		return
	_combatants = kept
	for key in _scores.keys():      # Dictionary keys are Variants — safe to read
		if not is_instance_valid(key):
			_scores.erase(key)
			_kills.erase(key)
			_names.erase(key)


## A specimen was uploaded at the mothership (H3) — THE score. One call per
## specimen (the bank uploads one at a time, §3.3), so the board climbs while
## you stand in the beam, and the quota door can close mid-upload.
func record_bank(saucer: Node, n := 1) -> void:
	if match_over or not _scores.has(saucer):
		return
	_scores[saucer] += n
	changed.emit()
	if match_running and _scores[saucer] >= Tuning.harvest_quota:
		_end_match("QUOTA")


## A registered combatant is credited with wrecking another saucer. Called ONCE
## PER CREDITED KILLER (2026-07-28): credit is SHARED between the finisher and
## everyone who did real damage on that life (Health._credited), because ordering
## one winner always robbed somebody who had genuinely earned it. Unregistered
## killers (shotgunners, the arena itself) are ignored — no credit, by design.
## SINCE H3 this no longer moves the board — kills are tracked (`kills_of`) and
## the callout/feed still hang off `kill_scored`, but banking is the score.
func record_kill(killer: Node, victim: Node = null, finisher := true) -> void:
	if match_over or not _kills.has(killer):
		return
	_kills[killer] += 1
	kill_scored.emit(killer, victim, finisher)
	changed.emit()


## BANKED cargo — the score (H3). Name kept from the deathmatch so every
## consumer (board, results, HUD) followed the pivot without rewiring.
func score_of(saucer: Node) -> int:
	return _scores.get(saucer, 0)


func kills_of(saucer: Node) -> int:
	return _kills.get(saucer, 0)


## A saucer's fourth segment hit zero (H4) — it is out of the match. Two doors
## can close here: the PLAYER eliminated ends it (reason WRECKED — most banked
## still decides the podium), and the LAST RIVAL eliminated is the
## wreck-the-field flex win (§6 — rare by design; four knockdowns each is a
## lot inside one match, and rarity is what makes a flex a flex).
## The end is HELD until the wipeout has played: match_ended pauses the tree,
## and freezing the final crash mid-air would rob the one beat the whole door
## is for. Fire-and-forget coroutine; _end_match's guard covers a race with
## the clock or the quota during the hold.
func notify_elimination(saucer: Node) -> void:
	changed.emit()   # rivals-remaining just moved
	if not match_running:
		return
	var reason := ""
	if saucer.is_in_group("player"):
		reason = "WRECKED"
	elif rivals_remaining() <= 0:
		reason = "LAST SAUCER"
	if reason == "":
		return
	await get_tree().create_timer(Tuning.wreck_tumble_s + 1.0).timeout
	if match_running:   # not already ended by another door, or torn down by a quit
		_end_match(reason)


## Rivals still standing — load-bearing on the HUD the moment wreck-the-field
## is a win door (§6). Counts registered non-player saucers that are not
## eliminated. `eliminated` is duck-typed off Health so a legacy scene without
## notches just reports everyone alive.
func rivals_remaining() -> int:
	var n := 0
	for i in _combatants.size():
		var c = _combatants[i]          # untyped read — see _prune
		if not is_instance_valid(c) or c.is_in_group("player"):
			continue
		var health: Node = c.get_node_or_null("Health")
		if health != null and "eliminated" in health and health.eliminated:
			continue
		n += 1
	return n


## Display name for the leaderboard (2026-07-31 HUD buildout) — the board draws
## rows itself now, so it needs the pieces, not scoreboard_lines()' strings.
func name_of(saucer: Node) -> String:
	return _names.get(saucer, "?")


## Every registered saucer — the swipe scan (3.2) walks this instead of
## group-tagging bodies; anything with a beam registered here at _ready.
func combatants() -> Array[Node]:
	return _combatants


## Drone-swarm entity budget (4.2 — WEAPONS_SPEC §2.3): an "owner" is a saucer
## HOLDING the item (unfired counts against the cap — spec's words) or flying
## a live swarm. The beam's grant routing asks this before handing the item
## over; `exclude` is the claimant, so re-granting an existing owner (replace-
## on-abduct) never blocks itself.
func drone_owners(exclude: Node = null) -> int:
	var n := 0
	for c in _combatants:
		if c == exclude or not is_instance_valid(c):
			continue
		var slots: Node = c.get_node_or_null("ItemSlots")
		var swarm: Node = c.get_node_or_null("DroneSwarm")
		if (slots != null and slots.offensive_id == "drone_swarm") \
				or (swarm != null and swarm.has_live()):
			n += 1
	return n


## Respawn placement (3.4): arenas drop "respawn_point" markers; a respawning
## saucer takes the one farthest from the nearest living enemy saucer (cheap
## anti-spawn-camp — a handful of points × a handful of saucers). Returns
## Vector3.INF when the scene has none: legacy scenes respawn in place.
func respawn_point_for(saucer: Node3D) -> Vector3:
	var best := Vector3.INF
	var best_d := -1.0
	for m in get_tree().get_nodes_in_group("respawn_point"):
		var m3 := m as Node3D
		if m3 == null:
			continue
		var nearest := INF
		for c in _combatants:
			if not is_instance_valid(c):
				continue        # same trap as player_ufo._probe_excludes: the cast
			var e := c as Node3D  # below throws on a freed node before any guard
			if e == null or e == saucer:
				continue
			if e.has_method("is_wrecked") and e.is_wrecked():
				continue
			nearest = minf(nearest, m3.global_position.distance_to(e.global_position))
		if nearest > best_d:
			best_d = nearest
			best = m3.global_position
	return best


func scoreboard_lines() -> Array[String]:
	var out: Array[String] = []
	for c in _combatants:
		out.append("%s %d" % [_names[c], _scores[c]])
	return out


func _end_match(reason: String) -> void:
	if match_over:
		return
	match_running = false
	match_over = true
	match_time_left = 0.0
	changed.emit()                      # final TIME repaint before the banner
	match_ended.emit(_winner(), reason)


## Most BANKED wins (H3). A shared top score is a DRAW; nobody scoring is NOBODY.
func _winner() -> String:
	var best := -1
	var name := "NOBODY"
	var tie := false
	for c in _combatants:
		var s: int = _scores[c]
		if s > best:
			best = s
			name = _names[c]
			tie = false
		elif s == best:
			tie = true
	if best <= 0:
		return "NOBODY"
	return "DRAW" if tie else name


func _ensure(saucer: Node) -> void:
	if _scores.has(saucer):
		return
	_scores[saucer] = 0
	_kills[saucer] = 0
	if saucer.is_in_group("player"):
		_names[saucer] = "YOU"
		_combatants.push_front(saucer)  # YOU stays first even if a rival scored first
	else:
		var rivals := 0
		for c in _combatants:
			if not c.is_in_group("player"):
				rivals += 1
		_names[saucer] = "RIVAL %d" % (rivals + 1)
		_combatants.push_back(saucer)
