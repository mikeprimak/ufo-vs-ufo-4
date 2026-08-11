extends Node3D
## Slots test (step 3.3): the yield categories + two-slot economy, flat and
## undistracted. One of everything within a short flight: military vehicles
## (olive, RB weapon), civilians (white van, LB shield), livestock + humans
## (health). A normal rival contests the field — provoke it and test the
## shield's deflect, or fly through its beam mid-transit to steal a yield.

func _ready() -> void:
	print("[slots_test] ready — you start EMPTY: RB and LB do nothing. ",
			"Hoover an olive MILITARY vehicle -> RB becomes a RANDOM weapon (ammo-",
			"limited, slot empties at zero); while RB is stocked the beam LEAVES ",
			"vehicles parked (occupied slot = locked, no refill). White VAN -> LB ",
			"random defensive (1 deploy, or %d for the cloak); same lock. " %
			Tuning.item_cloak_charges,
			"Humans and cows are CARGO (H1): the hold fills to %d, then the beam " %
			Tuning.cargo_hold_cap, "leaves them parked.")
