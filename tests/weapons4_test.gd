extends Node3D
## Phase 4 weapon sandbox (4.2 radial blast + drone swarm, 4.3 sniper laser),
## flat and undistracted. Olive military vehicles carry the new offensive
## items — labelled by position: WEST pair = RB BLAST, EAST trio = RB DRONES,
## the SOUTH pair by your spawn = RB SNIPE. Two rivals contest the field (and
## the drone cap: with three drone vehicles but a GLOBAL cap of two owners,
## the third grab hands out a machine gun instead). Humans north for health.

func _ready() -> void:
	print("[weapons4_test] ready — WEST jeeps = RADIAL BLAST (%d charges: RB " % Tuning.item_radial_charges,
			"shoves + damages every saucer within %du, LOS-gated). " % int(Tuning.radial_radius),
			"EAST jeeps = DRONE SWARM (RB releases %d mini-yous one by one; " % Tuning.drone_count,
			"they muster then hunt the nearest enemy; each dies to 1 hit, 1 ram, ",
			"or its own %d-shot magazine — always with a bang). " % Tuning.drone_shot_budget,
			"SOUTH jeeps (by spawn) = SNIPER (tap RB: zoom + 3-2-1 telegraph, ",
			"tap again to cancel; obliterates on hold, fires-and-misses on break). ",
			"Global drone cap %d — the third swarm grab yields a machine gun. " % Tuning.drone_cap,
			"VAN ROW behind spawn, W->E: BOOST | MINE | CLOAK | DECOY | SHIELD ",
			"— LB deploys whatever the label says. (Chaff was cut 2026-07-27; ",
			"BOOST is now sustained star mode, and the MINE hurts YOU too.)")
