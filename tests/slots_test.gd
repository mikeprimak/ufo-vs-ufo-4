extends Node3D
## Slots test (step 3.3): the yield categories + two-slot economy, flat and
## undistracted. One of everything within a short flight: military vehicles
## (olive, RB weapon), civilians (white van, LB shield), livestock + humans
## (health). A normal rival contests the field — provoke it and test the
## shield's deflect, or fly through its beam mid-transit to steal a yield.

func _ready() -> void:
	print("[slots_test] ready — you start EMPTY: RB and LB do nothing. ",
			"Hoover an olive MILITARY vehicle -> RB becomes GUN or MSL (ammo-limited, ",
			"slot empties at zero). Hoover a white VAN -> LB SHIELD; press LB to ",
			"deploy (slot empties; bubble stays until a missile-class hit pops it). ",
			"Humans +%d hp, cows +%d hp. Abduct with a full slot to REPLACE it." %
			[int(Tuning.yield_health_human), int(Tuning.yield_health_livestock)])
