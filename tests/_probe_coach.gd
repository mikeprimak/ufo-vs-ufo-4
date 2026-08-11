extends Node
## Headless probe for the COACH (ROADMAP 7.6 — run: --headless tests/_probe_coach.tscn).
## The teaching is one-shot and PERSISTED, which makes it the one system whose
## bug you cannot see by playing: a line that fires twice, or one that never
## fires at all, both look identical to a developer whose save already has every
## flag set. So it is exercised here on a scratch save instead.
##
## The banner is STUBBED. The subject is the coach's trigger logic; the real
## `match_intro.announce()` grammar is already proven in play by the scientist's
## SCIENTIST SPOTTED, and instancing the real card would drag in the 4.2s
## count-in that deliberately blocks posting. The contract between them is
## checked directly at the end instead, so the stub cannot quietly drift.

const COACH := preload("res://scripts/coach.gd")
const HEALTH := preload("res://scripts/health.gd")
const SLOTS := preload("res://scripts/item_slots.gd")
const HOLD := preload("res://scripts/cargo_hold.gd")

var _fails := 0
var _posts: Array[String] = []     # teach ids the stub was asked to show, in order
var _texts: Array[String] = []     # ...and their raw lines, for the two-wording item lesson
var last_texts: Array[String] = []  # the raw lines the LAST _took() consumed

var _player: CharacterBody3D
var _coach: Node
var _hold: Node
var _health: Node
var _slots: Node

# saved so the probe leaves the dials exactly as it found them
var _keep := {}


func _ready() -> void:
	_keep = {
		"enabled": Tuning.coach_enabled,
		"once": Tuning.coach_once_ever,
		"cap": Tuning.coach_max_per_match,
	}
	Tuning.coach_enabled = true
	Tuning.coach_once_ever = true
	Tuning.coach_max_per_match = 6      # the cap gets its own scenario below
	SaveData.forget_teaching()
	_build()

	# ---- nothing is taught before GO
	_hold.add()
	await _settle()
	_check(_posts.is_empty(), "silent before the match starts")

	# ---- the cargo lines
	await _start_match()
	_hold.add()
	await _settle()
	_check(_took("first_cargo"), "first specimen aboard sends you to the mothership")
	_hold.add()
	await _settle()
	_check(_posts.is_empty(), "the second specimen teaches nothing")

	while _hold.count < _hold.cap():
		_hold.add()
	await _settle()
	_check(_took("hold_full"), "a full hold calls you back to the beam")

	_hold.take_one()
	await _settle()
	_check(_took("first_bank"), "the first upload names the only heal")

	# ---- ⚑ THE FULL-HOLD ALERT REPEATS (Mike's ruling): it is the ship's state,
	# ---- not a rule, and a state alert that fires once is a broken gauge
	_hold.add()
	await _settle()
	_check(_took("hold_full"), "the full-hold alert fires EVERY time it fills")
	_check(not SaveData.has_taught("hold_full"),
			"...and never enters the save, so it can never be used up")

	# ---- the item line names WHAT you caught, not the rule behind it
	_slots.grant_offensive("machine_gun", 10)
	await _settle()
	_check(_took("item_taken") and last_texts == ["WEAPON PICKED UP"],
			"an offensive grant says WEAPON PICKED UP")
	_slots.consume_offensive()
	_slots.grant_defensive("shield")
	await _settle()
	_check(_posts.is_empty(), "the second item says nothing")

	# ---- the falter, in costs rather than in the word "notch"
	_health.faltered.emit()
	await _settle()
	_check(_took("first_falter"), "the first knockdown is explained as damage + cargo")

	# ---- a fresh match repeats NO LESSON (one-shot is per save, not per match)
	_set_hold(_hold.cap() - 1)
	await _start_match()
	_hold.add()                          # fills: the ALERT is allowed to repeat
	_hold.take_one()
	_health.faltered.emit()
	await _settle()
	_check(_took("hold_full"), "a second match repeats the alert and nothing else")

	# ---- and the flags survive the file
	SaveData.save_data()
	SaveData.taught = {}
	SaveData.load_data()
	_check(SaveData.has_taught("first_cargo") and SaveData.has_taught("first_falter"),
			"taught flags survive a save/load round trip")

	# ---- "send them up to heal": only for a player who has never banked
	SaveData.forget_teaching()
	_set_hold(1)
	await _start_match()
	var top: float = _health.segment_top()
	var bottom: float = _health.segment_bottom()
	_health.health = bottom + (top - bottom) * 0.9
	_health.health_changed.emit(_health.health)
	await _settle()
	_check(_posts.is_empty(), "a scratch does not trigger the heal lesson")
	_health.health = bottom + (top - bottom) * 0.2
	_health.health_changed.emit(_health.health)
	await _settle()
	_check(_took("hurt_no_heal"), "hurt with no delivery behind you teaches the heal")

	SaveData.forget_teaching()
	_set_hold(1)
	await _start_match()
	_hold.take_one()                     # deliver first...
	await _settle()
	_posts.clear()
	_health.health = bottom + (top - bottom) * 0.2
	_health.health_changed.emit(_health.health)
	await _settle()
	_check(_posts.is_empty(), "...and the heal lesson is suppressed for good")

	# ---- the per-match cap holds, and an unshown lesson is NOT marked taught
	SaveData.forget_teaching()
	Tuning.coach_max_per_match = 1
	_set_hold(1)
	await _start_match()
	_hold.add()                          # first_cargo
	_health.faltered.emit()              # first_falter — over the cap
	await _settle()
	_check(_posts.size() == 1, "the cap holds a match to one lesson")
	_check(not SaveData.has_taught("first_falter"),
			"a lesson the cap withheld is not marked as taught")
	_posts.clear()
	Tuning.coach_max_per_match = 6

	# ---- and nothing is taught once the whistle has gone
	GameState.match_over = true
	_hold.take_one()
	await _settle()
	_check(_posts.is_empty(), "silent after the match ends")
	GameState.match_over = false
	GameState.match_running = false

	# ---- the stub's contract with the real banner
	var intro: GDScript = load("res://scripts/match_intro.gd")
	var methods := []
	for m in intro.get_script_method_list():
		methods.append(m["name"])
	_check(methods.has("announce") and methods.has("note_free"),
			"match_intro still offers announce() + note_free()")
	_check(COACH.LINES.size() == 6 and COACH.TINTS.size() == 6
			and COACH.ITEM_LINES.size() == 2,
			"six lines, six tints, two item wordings")
	_check(COACH.RECURRING.size() == 1 and COACH.RECURRING.has("hold_full"),
			"the full-hold alert is the ONLY recurring line")
	var banned := 0
	for id in COACH.LINES:
		if String(COACH.LINES[id]).to_lower().contains("bank"):
			banned += 1
	_check(banned == 0, "no line says BANK — the action is SEND IT TO THE MOTHERSHIP")

	Tuning.coach_enabled = _keep["enabled"]
	Tuning.coach_once_ever = _keep["once"]
	Tuning.coach_max_per_match = _keep["cap"]
	SaveData.forget_teaching()

	if _fails == 0:
		print("PROBE PASS (0 failures)")
	else:
		print("PROBE FAIL (%d failures)" % _fails)
	get_tree().quit(_fails)


## The player's real nodes under a stub banner, assembled detached so every
## _ready runs in tree order once the whole thing is added at the end.
func _build() -> void:
	# a CharacterBody3D, not a bare Node3D: ItemSlots types its owner as one
	_player = CharacterBody3D.new()
	_player.name = "PlayerUFO"
	_health = HEALTH.new()
	_health.name = "Health"
	_player.add_child(_health)
	_slots = SLOTS.new()
	_slots.name = "ItemSlots"
	_player.add_child(_slots)
	_hold = HOLD.new()
	_hold.name = "CargoHold"
	_player.add_child(_hold)

	var aim := Node.new()
	aim.name = "AimSystem"
	_player.add_child(aim)
	var ui := Node.new()
	ui.name = "UI"
	aim.add_child(ui)
	var stub := Node.new()
	stub.name = "MatchIntro"
	stub.set_script(preload("res://tests/_probe_coach_banner.gd"))
	ui.add_child(stub)
	_coach = COACH.new()
	_coach.name = "Coach"
	ui.add_child(_coach)

	add_child(_player)
	stub.probe = self


func _start_match() -> void:
	GameState.match_over = false
	GameState.match_running = true
	# the clock has to be wound: GameState._process drains it every frame and
	# ends the match the instant it hits zero, which a probe's own _settle()
	# frames are more than enough to do
	GameState.match_time_left = Tuning.match_time
	GameState.match_clock_hold = 0.0
	GameState.match_started.emit()
	_posts.clear()
	_texts.clear()
	await _settle()
	_posts.clear()     # the count-in beat posts nothing, but be certain
	_texts.clear()


## Put the hold at a known count with the coach ASLEEP, so a scenario's own
## triggers are the only ones that can fire. (The coach tracks the hold's count
## even while it is not teaching, so this cannot desync its delta reading.)
func _set_hold(n: int) -> void:
	var running: bool = GameState.match_running
	GameState.match_running = false
	_hold.dump()
	for i in n:
		_hold.add()
	GameState.match_running = running


## The coach posts ONE line per frame, so a settle has to run until its queue is
## dry rather than for a fixed couple of frames — a trigger that queues three
## lessons would otherwise leave one of them pending into the next check and
## report it as a lesson fired in the wrong scenario.
func _settle() -> void:
	for i in 12:
		await get_tree().process_frame
		if _coach.get("_queue").is_empty():
			await get_tree().process_frame
			return


## Called by the stub banner: record the teach id whose line this is.
func note_posted(text: String) -> void:
	_texts.append(text)
	for kind in COACH.ITEM_LINES:          # the item line has two wordings
		if COACH.ITEM_LINES[kind] == text:
			_posts.append("item_taken")
			return
	for id in COACH.LINES:
		if COACH.LINES[id] == text and text != "":
			_posts.append(id)
			return
	_posts.append("UNKNOWN:" + text)


## Was `id` the one and only thing posted since the last check?
func _took(id: String) -> bool:
	var ok := _posts.size() == 1 and _posts[0] == id
	if not ok:
		print("       (posted: %s)" % str(_posts))
	last_texts = _texts.duplicate()
	_posts.clear()
	_texts.clear()
	return ok


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
