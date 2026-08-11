extends Node
## Rival item slots (3.6) — the same two-slot economy the player lives under
## (ECONOMY_V2 §7), minus input and HUD: rivals arm themselves ONLY by
## abducting vehicles. Named "ItemSlots" in the scene so the shared
## TractorBeam's yield routing (../ItemSlots) lands here unchanged — the 3.3
## "rivals eat weapons without gaining them" interim dies at 3.6. The brain
## reads the slots to decide what to hunt; RivalGun/MissileLauncher pay ammo
## per shot exactly like the player's engines.

var offensive_id := ""       # "" = empty; "machine_gun" / "missile"
var offensive_ammo := 0
var defensive_id := ""       # "" = empty; "shield"
var defensive_ammo := 0      # deploys left — mirrors item_slots (2026-08-01)


## Occupied slot = locked slot (2026-08-10, HARVEST_SPEC §11.4 — refill
## removed; same economy the player lives under, item_slots.gd): the beam only
## lifts a vehicle whose category slot is EMPTY, and grants a random roll into
## it. Rivals get no exception.
func grant_offensive(id: String, ammo: int) -> bool:
	if offensive_id != "" and not Tuning.dev_infinite_items:
		return false  # sandbox mirror of the player's slots: grants replace
	offensive_id = id
	offensive_ammo = ammo
	return true


func grant_defensive(id: String) -> bool:
	if defensive_id != "" and not Tuning.dev_infinite_items:
		return false
	defensive_id = id
	defensive_ammo = Tuning.item_full_ammo(id)   # per-item since 2026-08-10
	return true


## Empty check — also the beam's pickup gate since the refill died (2026-08-10).
func slot_free(kind: String) -> bool:
	if Tuning.dev_infinite_items:
		return true
	match kind:
		"offensive":
			return offensive_id == ""
		"defensive":
			return defensive_id == ""
	return true


func offensive_is(id: String) -> bool:
	return offensive_id == id and offensive_ammo > 0


func has_offensive() -> bool:
	return offensive_ammo > 0


## Pay one shot. At zero the slot EMPTIES — no fallback, same as the player.
## Same cloak fire-reveal chokepoint as the player's slots (4.4).
func consume_offensive() -> void:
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
func take_defensive() -> String:
	var d := defensive_id
	if not Tuning.dev_infinite_items:
		defensive_ammo -= 1
		if defensive_ammo <= 0:
			defensive_id = ""
			defensive_ammo = 0
	return d
