extends Node3D
## Phase 4 weapon sandbox (4.2: radial blast + drone swarm), flat and
## undistracted. Olive military vehicles carry the new offensive items —
## labelled by position: the WEST pair grant RB BLAST, the EAST trio grant
## RB DRONES. Two rivals contest the field (and the drone cap: with three
## drone vehicles but a GLOBAL cap of two owners, the third grab hands out a
## machine gun instead). Humans north for health / re-bait.

func _ready() -> void:
	print("[weapons4_test] ready — WEST jeeps = RADIAL BLAST (%d charges: RB " % Tuning.item_radial_charges,
			"shoves + damages every saucer within %du, LOS-gated). " % int(Tuning.radial_radius),
			"EAST jeeps = DRONE SWARM (RB releases %d mini-yous one by one; " % Tuning.drone_count,
			"they buzz around you and lase; each dies to 1 hit, 1 ram, or its ",
			"own %d-shot magazine — always with a bang). " % Tuning.drone_shot_budget,
			"Global drone cap %d — the third swarm grab yields a machine gun." % Tuning.drone_cap)
