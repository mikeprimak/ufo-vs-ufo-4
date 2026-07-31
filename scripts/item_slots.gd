extends Node
## The two-slot item system (3.3 — ECONOMY_V2 §7 / WEAPONS_SPEC §1): ONE
## offensive item fired on RB ("fire_gun") and ONE defensive item deployed on
## LB ("defensive"). Slots fill ONLY by abduction — military vehicle →
## offensive, civilian vehicle → defensive. Empty slot = nothing.
##
## A FULL SLOT IS LOCKED (2026-07-27 user ruling, SUPERSEDES §7's
## replace-on-abduct): abducting the matching type while you already hold one
## does NOT swap it — you must SPEND what you have before the slot can refill.
## The beam enforces the other half of that ruling: it will not even pick a
## vehicle up while the matching slot is full, so the jeep stays parked and
## grabbable instead of being eaten for nothing (tractor_beam._find_captures).
## There is no default weapon anymore: the machine gun is a regular ammo item
## like everything else. The firing engines (MachineGun/MissileLauncher) stay
## separate components — they ask this node who owns the trigger and pay ammo
## per shot. Input buffered in _process; consumed in _physics_process.

signal changed

var offensive_id := ""       # "" = empty; placeholder set: "machine_gun" / "missile"
var offensive_ammo := 0
var defensive_id := ""       # "" = empty; placeholder set: "shield"

var _deploy_queued := false

@onready var player: CharacterBody3D = get_parent()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("defensive"):
		_deploy_queued = true


func _physics_process(_delta: float) -> void:
	if _deploy_queued:
		_deploy_queued = false
		_deploy_defensive()


## USE IT BEFORE YOU REFILL IT (2026-07-27 ruling): a full slot rejects the
## grant outright. Returns whether the item actually landed — the caller (the
## beam) uses that to decide whether the pickup was legal in the first place.
func grant_offensive(id: String, ammo: int) -> bool:
	# dev_infinite_items (2026-07-31 sandbox): grants REPLACE — fly over any
	# jeep to swap weapons; the full-slot lock is a live-economy rule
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
	changed.emit()
	return true


## The beam's pre-check: is this kind of loot worth stopping for? (Also what
## keeps a full-slot player from vacuuming a jeep into nothing.)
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
	# the slot empties on DEPLOY (WEAPONS_SPEC §3.1) — you can pick up another
	# defensive item while the deployed one is still working. In the sandbox the
	# slot stays loaded: LB again re-deploys the same item forever.
	if not Tuning.dev_infinite_items:
		defensive_id = ""
	changed.emit()
