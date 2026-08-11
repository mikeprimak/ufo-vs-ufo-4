extends Node
## The two-slot item system (3.3 — ECONOMY_V2 §7 / WEAPONS_SPEC §1): ONE
## offensive item fired on RB ("fire_gun") and ONE defensive item deployed on
## LB ("defensive"). Slots fill ONLY by abduction — military vehicle →
## offensive, civilian vehicle → defensive. Empty slot = nothing.
##
## AN OCCUPIED SLOT IS A LOCKED SLOT (2026-08-10 user ruling, HARVEST_SPEC
## §11.4 — the REFILL half of the 2026-08-01 economy is REMOVED): the beam
## does not pick up a vehicle of a category you hold an item of, at any ammo
## level — the vehicle stays parked (never destroy loot for nothing, the
## 2026-07-27 lock's rationale, back intact). An EMPTY slot still takes a
## RANDOM item of the category — spend to empty, then take what the roll
## gives. The roll lives in tractor_beam._on_abducted (the one grant site,
## shared with rivals); this node only banks what it's told.
## The DEFENSIVE slot carries ammo too — it empties when the last charge is
## spent, not on the first deploy. Since 2026-08-10 the count is PER ITEM and
## comes from the same `Tuning.item_full_ammo(id)` map the offensive slot uses
## (shield/turbo/mine/EMP 1, cloak 2) — the flat "every item carries ≥2" floor
## is retired.
## There is no default weapon: the machine gun is a regular ammo item like
## everything else. The firing engines (MachineGun/MissileLauncher) stay
## separate components — they ask this node who owns the trigger and pay ammo
## per shot. Input buffered in _process; consumed in _physics_process.

signal changed

var offensive_id := ""       # "" = empty; placeholder set: "machine_gun" / "missile"
var offensive_ammo := 0
var defensive_id := ""       # "" = empty; placeholder set: "shield"
var defensive_ammo := 0      # deploys left — the defensive slot is a magazine too since 2026-08-01

var _deploy_queued := false

@onready var player: CharacterBody3D = get_parent()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("defensive"):
		_deploy_queued = true


func _physics_process(_delta: float) -> void:
	if _deploy_queued:
		_deploy_queued = false
		_deploy_defensive()


## Bank a fresh (rolled) item into an EMPTY slot. An occupied slot rejects the
## grant — and the beam never even lifts the vehicle in that case (_wants).
## (dev_infinite_items sandbox: grants REPLACE, and the beam grants the
## vehicle's own item_id there, so parked jeeps stay a weapon picker.)
func grant_offensive(id: String, ammo: int) -> bool:
	if offensive_id != "" and not Tuning.dev_infinite_items:
		return false
	offensive_id = id
	offensive_ammo = ammo
	changed.emit()
	return true


func grant_defensive(id: String) -> bool:
	if defensive_id != "" and not Tuning.dev_infinite_items:
		return false
	defensive_id = id
	defensive_ammo = Tuning.item_full_ammo(id)
	changed.emit()
	return true


## Empty check — also the beam's pickup gate since the refill died (2026-08-10):
## an occupied slot is locked, so "would grant" and "worth lifting" are the
## same question again.
func slot_free(kind: String) -> bool:
	if Tuning.dev_infinite_items:
		return true  # sandbox: the beam grabs everything, grants replace
	match kind:
		"offensive":
			return offensive_id == ""
		"defensive":
			return defensive_id == ""
	return true  # health always fits — heal() clamps at the pool


## Trigger arbitration: does `id` own RB right now?
func offensive_is(id: String) -> bool:
	return offensive_id == id and offensive_ammo > 0


## Pay one shot. At zero the slot EMPTIES — empty = nothing, no fallback.
## Also the cloak's fire-reveal chokepoint (4.4): every weapon pays here, so
## firing-while-cloaked shows the saucer without any weapon knowing cloaks.
func consume_offensive() -> void:
	if not Tuning.dev_infinite_items:  # sandbox: the magazine is bottomless
		offensive_ammo -= 1
		if offensive_ammo <= 0:
			offensive_id = ""
			offensive_ammo = 0
	var cloak := get_node_or_null("../CloakItem")
	if cloak:
		cloak.notify_fire()  # firing still breaks a cloak, sandbox or not
	changed.emit()


## Defensive id → the component node that implements it (all share the
## one-method activate() contract).
## (Chaff was CUT 2026-07-27 — user call. Missiles are beaten by cover and the
## cloak now; there is no dedicated anti-missile item.)
## 2026-07-31: Gravity Well, Plasma Trail and EMP join the set (user spec).
const DEFENSIVE_NODES := {
	"shield": "ShieldItem", "boost": "SpeedBoostItem", "mine": "MineItem",
	"cloak": "CloakItem", "decoy": "DecoyItem",
	"gravity_well": "GravityWellItem", "plasma_trail": "PlasmaTrailItem",
	"emp": "EMPItem",
}


func _deploy_defensive() -> void:
	if defensive_id == "" or player.is_wrecked():
		return  # empty slot = nothing (no error, no fallback)
	if player.has_method("is_stunned") and player.is_stunned():
		return  # EMP'd (2026-07-31): LB is electronics too — the item stays banked
	if DEFENSIVE_NODES.has(defensive_id):
		var item := get_node_or_null("../" + DEFENSIVE_NODES[defensive_id])
		if item:
			item.activate()
	# deploy pays ONE charge (2026-08-01 — supersedes §3.1's empty-on-deploy):
	# the slot empties when the LAST charge goes. In the sandbox the slot stays
	# loaded: LB again re-deploys the same item forever.
	if not Tuning.dev_infinite_items:
		defensive_ammo -= 1
		if defensive_ammo <= 0:
			defensive_id = ""
			defensive_ammo = 0
	changed.emit()
