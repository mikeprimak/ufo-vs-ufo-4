extends Node
## Headless behaviour probe for the 2026-08-01 ship-as-HUD pass (HUD_SPEC §2/§3):
## hardpoint visuals on the back-quarter mounts, and the four diegetic damage
## states. Not a look test (that's _shot_ship — run windowed); this asserts the
## LOGIC: shapes appear/clear with the slots, survive a hull rebuild, and every
## element of the state ladder toggles at its threshold and restores on heal and
## on respawn. Prints PASS/FAIL lines and quits; run headless:
##   Godot_console --headless --path . tests/_probe_ship.tscn
## Scene arg (first ++ user arg) defaults to weapons4_test — the rival-free
## bench, so nothing shoots the patient mid-measurement.

const SaucerHulls := preload("res://scripts/saucer_hulls.gd")

var _fails := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else "res://tests/weapons4_test.tscn"
	var scene: Node = (load(path) as PackedScene).instantiate()
	add_child(scene)
	for i in 40:
		await get_tree().process_frame
	var player: Node3D = get_tree().get_nodes_in_group("player")[0]
	_probe_mounts(player)
	await _probe_hardpoints(player)
	await _probe_states(player)
	await _probe_respawn(player)
	print("PROBE %s (%d failures)" % ["FAIL" if _fails > 0 else "PASS", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("  %s %s %s" % ["ok  " if ok else "FAIL", name, detail])


## Waits count PHYSICS frames: headless runs _process uncapped (measured ~2×
## real time), but physics ticks hold 60/s of real time — and the clocks under
## test (respawn delay, the list's ease) run on real seconds.
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _probe_mounts(player: Node3D) -> void:
	print("mounts (the greeble cull):")
	var v := player.get_node("Visual")
	_check("offensive pylon exists", v.get_node_or_null("MountOff/Pylon") != null)
	_check("defensive pylon exists", v.get_node_or_null("MountDef/Pylon") != null)
	_check("beacon survives on the flair node", v.get_node_or_null("Flair/Beacon") != null)
	_check("mast is gone", v.get_node_or_null("Flair/Mast") == null)
	_check("dish is gone", v.get_node_or_null("Flair/DishPivot") == null)


func _probe_hardpoints(player: Node3D) -> void:
	print("hardpoints:")
	var slots: Node = player.get_node("ItemSlots")
	var v := player.get_node("Visual")
	slots.grant_offensive("sniper", 3)
	slots.grant_defensive("decoy")
	await _frames(3)
	_check("sniper appears on the offensive rack",
			v.get_node_or_null("MountOff/Item/Barrel") != null)
	_check("decoy appears on the defensive rack",
			v.get_node_or_null("MountDef/Item/MiniDome") != null)
	# a roster swap rebuilds the whole hull out from under the driver — the poll
	# must notice the freed shapes and rebuild them on the fresh mounts
	player.apply_profile("classic")
	_check("hull rebuild wipes the shape", v.get_node_or_null("MountOff/Item") == null)
	await _frames(3)
	_check("...and the driver rebuilds it",
			v.get_node_or_null("MountOff/Item/Barrel") != null)
	# spend the magazine — at zero the slot empties and the rack must bare
	for i in 3:
		slots.consume_offensive()
	await _frames(3)
	_check("spent slot bares the rack", v.get_node_or_null("MountOff/Item") == null)
	_check("defensive shape still mounted",
			v.get_node_or_null("MountDef/Item/MiniDome") != null)


func _probe_states(player: Node3D) -> void:
	print("damage states:")
	var h: Node = player.get_node("Health")
	var dmg: Node = player.get_node("DamageStates")
	var v := player.get_node("Visual")
	var mx: float = h.max_health
	# LIGHT (≤75%): two landing lights dead, first scorch up
	h.take_hit(mx * 0.4)   # -> 60%
	await _frames(3)
	_check("60%% -> state LIGHT", dmg.state() == 1, "state=%d" % dmg.state())
	_check("landing lights 0+2 dead", not v.get_node("Lights/Light0").visible
			and not v.get_node("Lights/Light2").visible)
	_check("landing light 1 alive", v.get_node("Lights/Light1").visible)
	_check("first scorch up", v.get_node_or_null("DamageFX/Scorch0") != null
			and v.get_node("DamageFX/Scorch0").visible)
	_check("belt intact at LIGHT", v.get_node("RimLampsB").visible)
	# HEAVY (≤50%): half the belt dead, racks askew, beacon dead, wisp on
	h.take_hit(mx * 0.2)   # -> 40%
	await _frames(3)
	_check("40%% -> state HEAVY", dmg.state() == 2, "state=%d" % dmg.state())
	_check("belt half dead", not v.get_node("RimLampsB").visible)
	_check("racks knocked askew", v.get_node("MountOff").rotation.length() > 0.01)
	_check("beacon dead", not v.get_node("Flair/Beacon").visible)
	_check("wisp smoking", dmg._wisp.emitting)
	_check("dome cracks up", v.get_node("DamageFX/Crack0").visible)
	# CRITICAL (≤25%): dome dark, all landing lights dead, heavy smoke, listing
	h.take_hit(mx * 0.3)   # -> 10%
	await _frames(60)      # the list needs time to ease in
	_check("10%% -> state CRITICAL", dmg.state() == 3, "state=%d" % dmg.state())
	_check("dome dark", v.get_node("Dome").material_override == SaucerHulls.dead_material())
	_check("all landing lights dead", not v.get_node("Lights/Light1").visible
			and not v.get_node("Lights/Light3").visible)
	_check("heavy smoke on, wisp off", dmg._smoke.emitting and not dmg._wisp.emitting)
	_check("hull listing", dmg.list_rot().length() > 0.02,
			"%.3f rad" % dmg.list_rot().length())
	# HEAL back to full: everything restores through the same ladder
	h.heal(mx)
	await _frames(3)
	_check("healed -> PRISTINE", dmg.state() == 0, "state=%d" % dmg.state())
	_check("landing lights restored", v.get_node("Lights/Light0").visible
			and v.get_node("Lights/Light2").visible)
	_check("dome restored", v.get_node("Dome").material_override != SaucerHulls.dead_material())
	_check("marks hidden", not v.get_node("DamageFX/Scorch0").visible)
	_check("racks level", v.get_node("MountOff").rotation.length() < 0.001)
	_check("smoke off", not dmg._smoke.emitting and not dmg._wisp.emitting)
	await _frames(150)
	_check("list eases back out", dmg.list_rot().length() < 0.01,
			"%.3f rad" % dmg.list_rot().length())


func _probe_respawn(player: Node3D) -> void:
	print("wreck -> respawn:")
	var h: Node = player.get_node("Health")
	var dmg: Node = player.get_node("DamageStates")
	var v := player.get_node("Visual")
	h.take_hit(h.max_health * 2.0)
	await _frames(3)
	_check("dead -> CRITICAL dressing on the wreck", dmg.state() == 3)
	# ride out the tumble + respawn delay (physics keeps running while wrecked)
	var wait := int((Tuning.respawn_delay + 1.0) * 60.0)
	await _frames(wait)
	_check("respawned clean -> PRISTINE", dmg.state() == 0, "state=%d" % dmg.state())
	_check("belt back on", v.get_node("RimLampsA").visible and v.get_node("RimLampsB").visible)
	_check("smoke off after respawn", not dmg._smoke.emitting)
