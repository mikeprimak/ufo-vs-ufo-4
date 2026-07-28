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


## USE IT BEFORE YOU REFILL IT (2026-07-27 ruling — same rule the player lives
## under, item_slots.gd): a full slot rejects the grant. Rivals get no exception,
## so "spend it or you can't restock" is a pressure they feel too.
func grant_offensive(id: String, ammo: int) -> bool:
	if offensive_id != "":
		return false
	offensive_id = id
	offensive_ammo = ammo
	return true


func grant_defensive(id: String) -> bool:
	if defensive_id != "":
		return false
	defensive_id = id
	return true


func slot_free(kind: String) -> bool:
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
	offensive_ammo -= 1
	if offensive_ammo <= 0:
		offensive_id = ""
		offensive_ammo = 0
	var cloak := get_node_or_null("../CloakItem")
	if cloak:
		cloak.notify_fire()


## Deploy consumes the slot (WEAPONS_SPEC §3.1) — returns what was held.
func take_defensive() -> String:
	var d := defensive_id
	defensive_id = ""
	return d
