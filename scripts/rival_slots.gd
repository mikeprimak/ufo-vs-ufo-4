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


## Replace-on-abduct (§7): whatever the slot held is simply gone.
func grant_offensive(id: String, ammo: int) -> void:
	offensive_id = id
	offensive_ammo = ammo


func grant_defensive(id: String) -> void:
	defensive_id = id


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
