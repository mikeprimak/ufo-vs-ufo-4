extends Node
## ⚡ Headless probe for ENERGY MODE (2026-08-11 experiment — the A/B alternative
## to the pickup economy, ENERGY_ITEMS_SPEC.md). Flips Tuning.items_energy_based
## ON, boots a real arena, and asserts the mode's whole contract:
##   · the battery starts full, the gun/torpedo tills charge it per shot;
##   · the pickup engines' claims (sniper etc.) are refused; grants are refused;
##   · the beam's slot gate says every vehicle stays parked;
##   · the player's shield toggle drains the meter and the bubble dies with it;
##   · firing breaks a running cloak (the chokepoint survived the mode);
##   · rivals read as armed with gun+torpedo and a virtual shield.
## Player functions are driven through the real input actions (action_press) so
## the EnergySystem's own input path is what gets tested.
## Prints PASS/FAIL lines and quits; run headless:
##   Godot_v4.7.1-stable_win64_console.exe --headless --path . tests/_probe_energy.tscn

const STEP := 1.0 / 60.0

var _fails := 0


func _ready() -> void:
	Tuning.items_energy_based = true   # this run only — never written to the save
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "res://tests/crucible_test.tscn"
	var scene: Node = (load(path) as PackedScene).instantiate()
	add_child(scene)
	for i in 40:
		await get_tree().process_frame
	var player: Node3D = get_tree().get_nodes_in_group("player")[0]
	# park outside every rival's engage range — a stray missile popping the
	# bubble mid-probe would make the shield assertions flaky
	player.global_position += Vector3(120.0, 0.0, 120.0)
	await get_tree().physics_frame
	_probe_tills(player)
	_probe_economy(player)
	await _probe_shield(player)
	await _probe_cloak_break(player)
	_probe_rival(player)
	print("PROBE %s (%d failures)" % ["FAIL" if _fails > 0 else "PASS", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("  %s %s %s" % ["ok  " if ok else "FAIL", name, detail])


func _probe_tills(player: Node3D) -> void:
	print("the battery and the two tills:")
	var e: Node = player.get_node("EnergySystem")
	var slots: Node = player.get_node("ItemSlots")
	_check("battery starts full", is_equal_approx(e.energy, Tuning.energy_max),
			"%.1f / %.1f" % [e.energy, Tuning.energy_max])
	_check("gun owns the trigger", slots.offensive_is("machine_gun"))
	_check("sniper's claim refused", not slots.offensive_is("sniper"))
	_check("reticle reads machine_gun", slots.offensive_id == "machine_gun")
	var before: float = e.energy
	slots.consume_offensive()
	_check("gun round priced in energy",
			absf(before - e.energy - Tuning.energy_gun_shot) < 0.001,
			"%.2f -> %.2f" % [before, e.energy])
	_check("torpedo affordable", e.can_pay(Tuning.energy_torpedo_cost))


func _probe_economy(player: Node3D) -> void:
	print("no item pickups:")
	var slots: Node = player.get_node("ItemSlots")
	_check("offensive slot locked to the beam", not slots.slot_free("offensive"))
	_check("defensive slot locked to the beam", not slots.slot_free("defensive"))
	_check("grants refused", not slots.grant_offensive("sniper", 1)
			and not slots.grant_defensive("mine"))


func _probe_shield(player: Node3D) -> void:
	print("shield toggle — drain, and death at empty:")
	var e: Node = player.get_node("EnergySystem")
	var shield: Node = player.get_node("ShieldItem")
	e.energy = Tuning.energy_max
	Input.action_press("defensive")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("defensive")
	var t := 0.0
	while t < 1.0:
		t += STEP
		await get_tree().physics_frame
	_check("toggle raised the bubble", shield.active)
	# net drain = shield_drain - regen; a second of it must show on the meter
	var expect: float = Tuning.energy_shield_drain - Tuning.energy_regen
	_check("bubble drains the battery", e.energy < Tuning.energy_max - expect * 0.5,
			"%.1f after ~1s" % e.energy)
	e.energy = 2.0   # about a quarter second of bubble left
	t = 0.0
	while t < 1.0:
		t += STEP
		await get_tree().physics_frame
	_check("empty battery drops the bubble", not shield.active,
			"energy %.1f" % e.energy)
	_check("regen resumed after the blackout", e.energy > 0.5,
			"%.2f" % e.energy)


func _probe_cloak_break(player: Node3D) -> void:
	print("cloak — battery-clocked, broken by firing:")
	var e: Node = player.get_node("EnergySystem")
	var cloak: Node = player.get_node("CloakItem")
	e.energy = Tuning.energy_max
	Input.action_press("fn_cloak")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("fn_cloak")
	var t := 0.0
	while t < 0.5:
		t += STEP
		await get_tree().physics_frame
	_check("toggle cloaked the saucer", cloak.is_cloaked())
	# hold the gun trigger for a beat — the pay_fire chokepoint must uncloak
	Input.action_press("fire_gun")
	t = 0.0
	while t < 0.4:
		t += STEP
		await get_tree().physics_frame
	Input.action_release("fire_gun")
	_check("firing broke the cloak", not cloak.is_cloaked())
	await get_tree().physics_frame


func _probe_rival(player: Node3D) -> void:
	print("rivals play the same battery:")
	var rival: Node = null
	for c in GameState.combatants():
		if c != player and is_instance_valid(c):
			rival = c
			break
	if rival == null:
		print("  skip — no rival in this scene")
		return
	var slots: Node = rival.get_node("ItemSlots")
	_check("rival EnergySystem present", rival.get_node_or_null("EnergySystem") != null)
	_check("rival armed without a pickup", slots.has_offensive())
	_check("rival gun loaded", slots.offensive_is("machine_gun"))
	_check("rival torpedo loaded", slots.offensive_is("missile"))
	_check("rival holds the virtual shield", slots.defensive_id == "shield")
	_check("rival take_defensive hands out shield", slots.take_defensive() == "shield")
	_check("...without emptying it", slots.defensive_id == "shield")
