extends "res://scripts/human.gd"
## Abductable vehicle / livestock — the 3.3 yield props (ECONOMY_V2 §5).
## Reuses the human's entire transit machine (instant capture, ~1s draw-up,
## spin-shrink voomp, swipe hand-off) — only the groups and the yield differ.
## NOT in "humans" (rival hunt AI + the 2.3 pool books stay humans-only until
## 3.5/3.6) and NOT in "human" (the spawner's field count). Category → yield:
##   military → offensive item · civilian → defensive item · livestock → health
## Category legibility is silhouette + color (§5) — the scenes carry that.

@export_enum("military", "civilian", "livestock") var category := "military"
@export var item_id := ""   # what the slot receives: "machine_gun" / "missile" / "radial" / "drone_swarm" / "shield"


func _ready() -> void:
	add_to_group("abductable")  # the explicit ECONOMY §3 opt-in — and nothing else
	idle_sway = category == "livestock"  # a cow shifts its weight; a parked truck doesn't
	# 6.2 (2026-07-31): primitives swapped for imported models by category —
	# tanks (by item), cars (varied), farm animals — before the palette paints
	ModelLib.dress_pickup(self)
	ArtPipeline.paint_pickup(self)  # 6.1: abductables outline (§3.2); palette-routed


func yield_kind() -> String:
	match category:
		"military":
			return "offensive"
		"civilian":
			return "defensive"
	return "health"


func yield_amount() -> float:
	return Tuning.yield_health_livestock


## Ammo the offensive slot is granted with (per WEAPONS item; scarcity is the
## balancing lever — ECONOMY §9).
func item_ammo() -> int:
	match item_id:
		"missile":
			return Tuning.item_missile_rounds
		"radial":
			return Tuning.item_radial_charges
		"drone_swarm":
			return Tuning.item_drone_charges
		"sniper":
			return Tuning.item_sniper_rounds
		"scatter":
			return Tuning.item_scatter_rounds
		"mothership":
			return Tuning.item_strike_rounds
	return Tuning.item_mg_rounds


func pool_tracked() -> bool:
	return false
