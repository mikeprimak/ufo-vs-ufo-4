extends Node
## The two-slot item system (3.3 — ECONOMY_V2 §7 / WEAPONS_SPEC §1): ONE
## offensive item fired on RB ("fire_gun") and ONE defensive item deployed on
## LB ("defensive"). Slots fill ONLY by abduction — military vehicle →
## offensive, civilian vehicle → defensive. Empty slot = nothing.
##
## RANDOM YIELD + REFILL (2026-08-01 user ruling — SUPERSEDES the 2026-07-27
## full-slot lock): a vehicle grants a RANDOM item of its category into an
## EMPTY slot; into an occupied slot it REFILLS the held item to full instead.
## The gamble is the mechanic — spend freely and take what the roll gives, or
## hoard the item you like and every vehicle just keeps it topped up. The roll
## lives in tractor_beam._on_abducted (the one grant site, shared with rivals);
## this node only banks what it's told. The beam still skips a vehicle that
## would do NOTHING (slot full AND ammo already full — slot_wants below), so
## loot is never destroyed for zero gain.
## The DEFENSIVE slot carries ammo too now (Tuning.item_defensive_charges
## deploys per grant) — it empties when the last charge is spent, not on the
## first deploy.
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


## Bank a fresh (rolled) item into an EMPTY slot. An occupied slot still
## rejects the grant — the beam routes that case to refill_offensive instead.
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
	defensive_ammo = Tuning.item_defensive_charges
	changed.emit()
	return true


## The occupied-slot half of the 2026-08-01 economy: the vehicle tops the HELD
## item back up to full instead of granting anything new.
func refill_offensive() -> void:
	if offensive_id == "":
		return
	offensive_ammo = Tuning.item_full_ammo(offensive_id)
	changed.emit()


func refill_defensive() -> void:
	if defensive_id == "":
		return
	defensive_ammo = Tuning.item_defensive_charges
	changed.emit()


## Empty check — the beam uses this to pick grant vs refill.
func slot_free(kind: String) -> bool:
	if Tuning.dev_infinite_items:
		return true  # sandbox: the beam grabs everything, grants replace
	match kind:
		"offensive":
			return offensive_id == ""
		"defensive":
			return defensive_id == ""
	return true  # health always fits — heal() clamps at the pool


## The beam's pre-check: is this kind of loot worth stopping for? Empty slot →
## yes (random grant) · held item below full → yes (refill) · held item at
## full ammo → NO — the vehicle stays parked, because eating it would change
## nothing (the surviving spirit of the 2026-07-27 "never destroy loot for
## nothing" ruling).
func slot_wants(kind: String) -> bool:
	if Tuning.dev_infinite_items:
		return true
	match kind:
		"offensive":
			return offensive_id == "" \
					or offensive_ammo < Tuning.item_full_ammo(offensive_id)
		"defensive":
			return defensive_id == "" \
					or defensive_ammo < Tuning.item_defensive_charges
	return true  # health always fits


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
