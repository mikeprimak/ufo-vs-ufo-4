extends Node
## Rival item slots (3.6) — the same two-slot economy the player lives under
## (ECONOMY_V2 §7), minus input and HUD: rivals arm themselves ONLY by
## abducting vehicles. Named "ItemSlots" in the scene so the shared
## TractorBeam's yield routing (../ItemSlots) lands here unchanged — the 3.3
## "rivals eat weapons without gaining them" interim dies at 3.6. The brain
## reads the slots to decide what to hunt; RivalGun/MissileLauncher pay ammo
## per shot exactly like the player's engines.
##
## ⚡ ENERGY MODE (2026-08-11 experiment, Tuning.items_energy_based — see
## ENERGY_ITEMS_SPEC.md): the adapter pattern from item_slots.gd, rival side.
## The battery (EnergySystem sibling) answers the ammo questions, so the BRAIN
## RUNS UNMODIFIED: offensive_is says the gun and the torpedo are both always
## loaded (when affordable), has_offensive keeps the rival off the vehicle
## hunt, and defensive_id is pinned to "shield" so the flinch response and the
## bank-run defence reach for the one defensive function this mode gives
## rivals. take_defensive hands out "shield" without ever emptying — the
## battery is the ammo, and the EnergySystem meters the bubble while it's up.

var offensive_id := ""       # "" = empty; "machine_gun" / "missile"
var offensive_ammo := 0
var defensive_id := ""       # "" = empty; "shield"
var defensive_ammo := 0      # deploys left — mirrors item_slots (2026-08-01)

@onready var _energy: Node = get_node_or_null("../EnergySystem")


func _ready() -> void:
	if Tuning.items_energy_based:
		offensive_id = "machine_gun"  # pinned, like the player's (mode dressing)
		defensive_id = "shield"       # the brain's defensive reads route to the bubble


## Occupied slot = locked slot (2026-08-10, HARVEST_SPEC §11.4 — refill
## removed; same economy the player lives under, item_slots.gd): the beam only
## lifts a vehicle whose category slot is EMPTY, and grants a random roll into
## it. Rivals get no exception.
func grant_offensive(id: String, ammo: int) -> bool:
	if Tuning.items_energy_based:
		return false  # ⚡ no item pickups in energy mode
	if offensive_id != "" and not Tuning.dev_infinite_items:
		return false  # sandbox mirror of the player's slots: grants replace
	offensive_id = id
	offensive_ammo = ammo
	return true


func grant_defensive(id: String) -> bool:
	if Tuning.items_energy_based:
		return false  # ⚡ ditto
	if defensive_id != "" and not Tuning.dev_infinite_items:
		return false
	defensive_id = id
	defensive_ammo = Tuning.item_full_ammo(id)   # per-item since 2026-08-10
	return true


## Empty check — also the beam's pickup gate since the refill died (2026-08-10).
func slot_free(kind: String) -> bool:
	if Tuning.items_energy_based:
		return false  # ⚡ vehicles stay parked — rivals harvest cargo only
	if Tuning.dev_infinite_items:
		return true
	match kind:
		"offensive":
			return offensive_id == ""
		"defensive":
			return defensive_id == ""
	return true


## ⚡ Energy mode: BOTH weapon engines are always loaded when the battery can
## pay — the brain's existing gun/missile cadence does the rest. Everything
## else (radial/sniper/scatter/drones/strike) answers no and stays dormant.
func offensive_is(id: String) -> bool:
	if Tuning.items_energy_based:
		if _energy == null:
			return false
		match id:
			"machine_gun":
				return _energy.can_pay(Tuning.energy_gun_shot)
			"missile":
				return _energy.can_pay(Tuning.energy_torpedo_cost)
		return false
	return offensive_id == id and offensive_ammo > 0


func has_offensive() -> bool:
	if Tuning.items_energy_based:
		# armed as long as the battery can put a round out — which keeps the
		# brain hunting specimens and fights instead of parked jeeps
		return _energy != null and _energy.can_pay(Tuning.energy_gun_shot)
	return offensive_ammo > 0


## Pay one shot. At zero the slot EMPTIES — no fallback, same as the player.
## Same cloak fire-reveal chokepoint as the player's slots (4.4).
## ⚡ Energy mode: this is the GUN's till (rival_gun is its only caller there —
## the missile launcher pays its own, bigger price directly).
func consume_offensive() -> void:
	if Tuning.items_energy_based:
		if _energy != null:
			_energy.pay_fire(Tuning.energy_gun_shot)  # also notifies the cloak
		return
	if not Tuning.dev_infinite_items:
		offensive_ammo -= 1
		if offensive_ammo <= 0:
			offensive_id = ""
			offensive_ammo = 0
	var cloak := get_node_or_null("../CloakItem")
	if cloak:
		cloak.notify_fire()


## Deploy pays ONE charge (2026-08-01 — supersedes §3.1's empty-on-deploy);
## the slot empties on the last one. Returns what was held.
## Sandbox: the slot stays loaded, same as the player's.
## ⚡ Energy mode: hands out "shield" whenever the battery can start one, and
## never empties — the EnergySystem meters the bubble from here on.
func take_defensive() -> String:
	if Tuning.items_energy_based:
		return "shield" if _energy != null \
				and _energy.can_pay(Tuning.energy_min_activate) else ""
	var d := defensive_id
	if not Tuning.dev_infinite_items:
		defensive_ammo -= 1
		if defensive_ammo <= 0:
			defensive_id = ""
			defensive_ammo = 0
	return d
