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
##
## ⚡ ENERGY MODE (2026-08-11 experiment, Tuning.items_energy_based — see
## ENERGY_ITEMS_SPEC.md): this node becomes the ADAPTER between the old slot
## questions and the new battery. offensive_is/consume_offensive answer from
## the EnergySystem sibling instead of ammo, slot_free answers "no" so the
## beam leaves every vehicle parked, and the "defensive" button belongs to the
## EnergySystem (shield toggle) instead of the deploy queue. offensive_id is
## pinned to "machine_gun" so the reticle and the coach read the mode
## correctly. Every engine and HUD consumer runs unmodified.

signal changed

var offensive_id := ""       # "" = empty; placeholder set: "machine_gun" / "missile"
var offensive_ammo := 0
var defensive_id := ""       # "" = empty; placeholder set: "shield"
var defensive_ammo := 0      # deploys left — the defensive slot is a magazine too since 2026-08-01

var _deploy_queued := false

@onready var player: CharacterBody3D = get_parent()
@onready var _energy: Node = get_node_or_null("../EnergySystem")


func _ready() -> void:
	if Tuning.items_energy_based:
		offensive_id = "machine_gun"  # pinned: the MG reticle IS the mode's crosshair


func _process(_delta: float) -> void:
	if Tuning.items_energy_based:
		return  # ⚡ "defensive" is the EnergySystem's shield toggle in this mode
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
	if Tuning.items_energy_based:
		return false  # ⚡ no item pickups in energy mode (stolen-transit edge case)
	if offensive_id != "" and not Tuning.dev_infinite_items:
		return false
	offensive_id = id
	offensive_ammo = ammo
	changed.emit()
	return true


func grant_defensive(id: String) -> bool:
	if Tuning.items_energy_based:
		return false  # ⚡ ditto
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
	if Tuning.items_energy_based:
		return false  # ⚡ the beam leaves every vehicle parked — cargo only
	if Tuning.dev_infinite_items:
		return true  # sandbox: the beam grabs everything, grants replace
	match kind:
		"offensive":
			return offensive_id == ""
		"defensive":
			return defensive_id == ""
	return true  # health always fits — heal() clamps at the pool


## Trigger arbitration: does `id` own RB right now?
## ⚡ Energy mode: the machine gun ALWAYS owns RB and the battery is the ammo —
## every other engine's claim is refused (the torpedo has its own trigger and
## pays the battery directly; sniper/radial/scatter/drones don't exist here).
func offensive_is(id: String) -> bool:
	if Tuning.items_energy_based:
		return id == "machine_gun" and _energy != null \
				and _energy.can_pay(Tuning.energy_gun_shot)
	return offensive_id == id and offensive_ammo > 0


## Pay one shot. At zero the slot EMPTIES — empty = nothing, no fallback.
## Also the cloak's fire-reveal chokepoint (4.4): every weapon pays here, so
## firing-while-cloaked shows the saucer without any weapon knowing cloaks.
func consume_offensive() -> void:
	if Tuning.items_energy_based:
		# ⚡ the round is priced in energy. pay_fire is ALSO the cloak's
		# fire-reveal chokepoint in this mode — don't notify twice below. No
		# changed.emit(): the slot ids never move here, and the HUD polls the
		# battery itself — a per-shot signal would just spam the coach.
		if _energy != null:
			_energy.pay_fire(Tuning.energy_gun_shot)
		return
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
