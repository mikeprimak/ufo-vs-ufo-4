extends Node
## THE COACH (ROADMAP 7.6 — ONBOARDING_SPEC.md). The game's entire teaching
## surface, and it is six lines: FIVE one-shot lessons and ONE recurring status
## alert (the full hold — see RECURRING).
##
## `PROJECT_BRIEF` pillar 1 is "no tutorial required". The deathmatch honoured
## that for free — shoot the saucer, get a point — but THE HARVEST is a bigger
## machine (a capped hold, a roving bank, banking as the only heal, notch
## falters that spill everything, and an item economy whose central rule is a
## REFUSAL), and none of it got a teaching pass when it was built, because it
## was built for the person who designed it.
##
## ⚑ ONE-SHOT, IN-CONTEXT, NEVER AGAIN. Each line is posted the first time its
## situation arises and then never shown to that player again, persisted in the
## save. That shape is the whole design and not a compromise:
##   · it costs a player who already knows the game NOTHING — a skippable
##     tutorial still asks a question, this never does;
##   · the moment IS the lesson. "Banking is the only heal" on a menu is trivia;
##     the same words arriving the first time you are hurt and hunting for a
##     health pickup that does not exist answer a question you are asking;
##   · and it is one script with NO new UI — `match_intro.announce()`, the H7
##     event banner the scientist already posts through, is the exact grammar in
##     the exact place.
##
## ⚑ IT MAY NAME THE PILLAR, IT MAY NOT POINT AT IT. HARVEST_SPEC §3.2 rules
## that the beam IS the compass — no waypoint marker, no off-screen arrow. This
## node adds words, never a marker, and it never pauses, gates, slows or spawns
## anything. The world does not change shape because you are new.
##
## Lives at AimSystem/UI/Coach, a plain Node beside the banner it posts through.

## THE SIX GAPS (§2) — ranked by how badly the game reads without each. Every
## one of them is something a first-time player CANNOT learn by playing.
##
## ⚑ THE WORDS ARE MIKE'S, 2026-08-10, AND THREE OF THEM ARE RULINGS, NOT TASTE:
##   · **"BANK IT" IS NOT TO BE USED ANYWHERE.** The action is *send it to the
##     mothership* — one verb for one act, in every line that names it.
##   · **The item line does not say LOCKED.** It says what you picked up.
##   · **"NOTCH" IS NOT A PLAYER-FACING WORD.** The falter line says what it
##     actually costs: permanent damage, and the cargo.
const LINES := {
	# the absence of a thing cannot announce itself, and every instinct from every
	# other game sends a hurt player hunting for a health pickup
	"hurt_no_heal": "SEND ABDUCTED ITEMS TO THE MOTHERSHIP TO HEAL YOUR UFO",
	# the hold counter climbing reads as a score. It is not one
	"first_cargo":  "SPECIMEN ABOARD  ·  SEND IT TO THE MOTHERSHIP",
	# the load-bearing consequence of the whole design, and the green bar moves at
	# the same moment five other things do
	"first_bank":   "SENT TO THE MOTHERSHIP  ·  THE ONLY HEAL IN THE GAME",
	# ⚑ NOT A LESSON — a recurring status alert (see RECURRING): every time the
	# hold fills, for as long as the player owns the game
	"hold_full":    "CARGO HOLD FULL  ·  RETURN TO MOTHERSHIP BEAM",
	# the most dramatic and least explained event in the game — it happens fast,
	# during a tumble, while you are not reading the HUD
	"first_falter": "PERMANENT DAMAGE TAKEN  ·  YOUR CARGO IS LOST",
	# the text is chosen by WHICH slot filled — see _text()
	"item_taken":   "",
}

## `item_taken` names what you caught rather than the rule behind it (Mike's
## ruling). Which of the two depends on the slot that filled, so it is picked at
## post time instead of living in LINES.
const ITEM_LINES := {
	"offensive": "WEAPON PICKED UP",
	"defensive": "DEFENSIVE ITEM PICKED UP",
}

## ⚑ RECURRING, NOT ONE-SHOT (Mike, 2026-08-10: the full-hold line should fire
## *"every time your hold is full, not just the very first time"*). It is the
## only one — it is not teaching you a rule you might not know, it is telling you
## the state of your ship, and a state alert that fires once is a broken gauge.
## Consequences, both deliberate: it is never written to the save, and it does
## NOT spend the per-match lesson cap, or one greedy run would eat a first-time
## player's whole budget of actual teaching.
const RECURRING := {"hold_full": true}

## Cargo and mothership lines wear the bank column's own neutral pale, so the
## words and the pillar are visibly one subject. The two bad-news lines take the
## clock's warning red. `item_taken` is plain silver on purpose: the item panels
## own red (offensive) and amber (defensive), and either would imply the line
## belongs to one slot rather than both.
const TINT_BANK := Color(0.78, 0.86, 1.0)
const TINT_WARN := Color(1.0, 0.34, 0.30)
const TINT_ITEM := Color(0.86, 0.88, 0.94)
const TINTS := {
	"item_taken": TINT_ITEM, "hurt_no_heal": TINT_WARN,
	"first_cargo": TINT_BANK, "first_bank": TINT_BANK,
	"hold_full": TINT_BANK, "first_falter": TINT_WARN,
}

var _intro: Node = null           # the banner we post through (AimSystem/UI/MatchIntro)
var _cargo: Node = null
var _health: Node = null
var _slots: Node = null

var _queue: Array[String] = []    # posted one at a time, only when the banner is free
var _seen := {}                   # id → true for this MATCH (the once_ever=false path)
var _posted := 0                  # lessons this match has spent against the cap
var _last_cargo := 0              # to read the hold's DELTA: +n = caught, -1 = uploaded
var _had_off := false             # the offensive slot held something last we looked
var _had_def := false             # ...and the defensive one
var _item_kind := "offensive"     # which slot filled — picks `item_taken`'s wording


func _ready() -> void:
	_intro = get_node_or_null("../MatchIntro")
	var player := get_node_or_null("../../..")
	if player != null:
		_cargo = player.get_node_or_null("CargoHold")
		_health = player.get_node_or_null("Health")
		_slots = player.get_node_or_null("ItemSlots")
	if _cargo != null:
		_cargo.changed.connect(_on_cargo_changed)
	if _health != null:
		_health.health_changed.connect(_on_health_changed)
		_health.faltered.connect(_on_faltered)
	if _slots != null:
		_slots.changed.connect(_on_slots_changed)
	GameState.match_started.connect(_on_match_started)


## A fresh match forgets the per-match bookkeeping only. The SAVED flags are the
## point of the feature and outlive everything.
func _on_match_started() -> void:
	_queue.clear()
	_seen.clear()
	_posted = 0
	_last_cargo = _cargo.count if _cargo != null else 0
	_had_off = _slots != null and _slots.offensive_id != ""
	_had_def = _slots != null and _slots.defensive_id != ""


func _process(_delta: float) -> void:
	if _queue.is_empty():
		return
	# the banner is shared with the scientist director: whoever got there first
	# keeps the line, and the count-in outranks both (match_intro.note_free)
	if _intro == null or not _intro.has_method("note_free") or not _intro.note_free():
		return
	if not _live():
		_queue.clear()
		return
	_post(_queue.pop_front())


# ------------------------------------------------------------- triggers ---
## The hold's delta says which of three things happened. An upload is exactly
## -1; a falter spill is a dump of the WHOLE hold, which is only ambiguous with
## an upload when a single specimen was aboard — so `wrecked` breaks the tie
## (Health sets it before the beam dumps).
func _on_cargo_changed() -> void:
	if _cargo == null:
		return
	var now: int = _cargo.count
	var was := _last_cargo
	_last_cargo = now
	if not _live():
		return
	if now > was:
		_teach("first_cargo")
		if now >= _cargo.cap():
			_teach("hold_full")
	elif now == was - 1 and not _wrecked():
		_teach("first_bank")


## "No repairs out here" is for the player who is losing and does not know why
## there is no way back — so it is suppressed the moment banking has been met,
## in this match or any earlier one, because banking IS the answer.
##
## ⚑ THE THRESHOLD IS A FRACTION OF THE SEGMENT, NOT OF THE BAR, and it has to
## be: damage CLAMPS at the notch (§5.3), so health inside a segment only ever
## travels from its top down to its bottom — a quarter of the pool. "Below half
## your health" is literally unreachable in the first segment and the line would
## never have fired.
func _on_health_changed(hp: float) -> void:
	if _health == null or _wrecked() or not _live():
		return
	if _already("first_bank"):
		return
	var top: float = _health.segment_top()
	var bottom: float = _health.segment_bottom()
	if hp < bottom + (top - bottom) * Tuning.coach_hurt_frac:
		_teach("hurt_no_heal")


func _on_faltered() -> void:
	if _live():
		_teach("first_falter")


## Posted on the GRANT — the moment a slot fills, naming what you caught.
## Whichever slot filled first picks the wording; the flags are kept up to date
## even while the coach is asleep, so a pickup before GO cannot make the line
## fire late against a slot that has been loaded for a minute.
func _on_slots_changed() -> void:
	if _slots == null:
		return
	var off_now: bool = _slots.offensive_id != ""
	var def_now: bool = _slots.defensive_id != ""
	var kind := ""
	if off_now and not _had_off:
		kind = "offensive"
	elif def_now and not _had_def:
		kind = "defensive"
	_had_off = off_now
	_had_def = def_now
	if kind == "" or not _live():
		return
	_item_kind = kind
	_teach("item_taken")


# ------------------------------------------------------------- plumbing ---
## Queue a line. A RECURRING alert skips both gates — it is the ship's state, not
## a rule you might already know. A LESSON is queued only if this player has
## never had it, and the cap is checked here as well as at post time so a lesson
## the cap withholds is never marked as taught: it simply keeps until a later
## match, which one-shot-ever makes free.
func _teach(id: String) -> void:
	if not Tuning.coach_enabled or _queue.has(id):
		return
	if RECURRING.has(id):
		_queue.append(id)
		return
	if _already(id) or _posted + _pending_lessons() >= Tuning.coach_max_per_match:
		return
	_queue.append(id)


func _post(id: String) -> void:
	if not _intro.has_method("announce"):
		return
	_intro.announce(_text(id), TINTS.get(id, TINT_BANK))
	if RECURRING.has(id):
		return                      # never spends the cap, never enters the save
	_posted += 1
	_seen[id] = true
	if Tuning.coach_once_ever:
		SaveData.mark_taught(id)


## `item_taken` names the CATEGORY that filled; everything else is one fixed line.
func _text(id: String) -> String:
	if id == "item_taken":
		return ITEM_LINES.get(_item_kind, ITEM_LINES["offensive"])
	return LINES.get(id, "")


## Queued LESSONS only — a recurring alert waiting its turn must not push a
## first-timer's real teaching over the cap.
func _pending_lessons() -> int:
	var n := 0
	for id in _queue:
		if not RECURRING.has(id):
			n += 1
	return n


## Has this player had this lesson? Once per SAVE by default; `coach_once_ever`
## false narrows it to once per MATCH, which is how the teaching is re-seen for
## a playtest without deleting settings and arena bests along with it.
func _already(id: String) -> bool:
	if _seen.has(id):
		return true
	return Tuning.coach_once_ever and SaveData.has_taught(id)


## Nothing is taught before GO or after the final whistle: a lesson posted at
## the results screen is a lesson for nobody.
func _live() -> bool:
	return Tuning.coach_enabled and GameState.match_running and not GameState.match_over


func _wrecked() -> bool:
	return _health != null and _health.wrecked
