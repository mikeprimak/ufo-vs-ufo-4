extends Node
## Headless behaviour probe for the FOUR DAMAGE STATES (2026-08-01, HUD_SPEC §2 —
## `saucer_damage.gd`). Not a look test (that's `_shot_damage`, run windowed);
## this asserts the LOGIC: every element of the state ladder toggles at its
## threshold, the antenna and dish take their damage geometry, and all of it
## restores on heal, on a hull rebuild and on respawn. Prints PASS/FAIL and
## quits with a nonzero code on any failure:
##   Godot_console --headless --path . tests/_probe_damage.tscn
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
	await _probe_states(player)
	await _probe_rebuild(player)
	await _probe_respawn(player)
	print("PROBE %s (%d failures)" % ["FAIL" if _fails > 0 else "PASS", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _check(check_name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("  %s %s %s" % ["ok  " if ok else "FAIL", check_name, detail])


## Waits count PHYSICS frames: headless runs _process uncapped, but physics ticks
## hold 60/s of real time — and the clocks under test (respawn delay, the list's
## ease) run on real seconds.
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## How far a greeble has moved off the transform the hull built it with — the
## one number that says "this part took damage" without hard-coding the pose.
func _moved(part: Node3D) -> float:
	if not part.has_meta("pristine_xform"):
		return 0.0
	var t0 := part.get_meta("pristine_xform") as Transform3D
	return (part.transform.origin - t0.origin).length() \
			+ (part.transform.basis.get_euler() - t0.basis.get_euler()).length()


func _probe_states(player: Node3D) -> void:
	print("damage states:")
	var h: Node = player.get_node("Health")
	var dmg: Node = player.get_node("DamageStates")
	var v := player.get_node("Visual")
	var mast: Node3D = v.get_node("Flair/Mast")
	var dish: Node3D = v.get_node("Flair/DishPivot/Dish")
	var mx: float = h.max_health
	_check("PRISTINE at full health", dmg.state() == 0, "state=%d" % dmg.state())
	_check("antenna upright", _moved(mast) < 0.001, "%.3f" % _moved(mast))
	# LIGHT (≤75%): two landing lights dead, first scorch up, greebles untouched
	h.take_hit(mx * 0.4)   # -> 60%
	await _frames(3)
	_check("60%% -> state LIGHT", dmg.state() == 1, "state=%d" % dmg.state())
	_check("landing lights 0+2 dead", not v.get_node("Lights/Light0").visible
			and not v.get_node("Lights/Light2").visible)
	_check("landing light 1 alive", v.get_node("Lights/Light1").visible)
	_check("first scorch up", v.get_node_or_null("DamageFX/Scorch0") != null
			and v.get_node("DamageFX/Scorch0").visible)
	_check("second scorch still hidden", not v.get_node("DamageFX/Scorch1").visible)
	_check("belt intact at LIGHT", v.get_node("RimLampsB").visible)
	_check("antenna still upright at LIGHT", _moved(mast) < 0.001)
	# HEAVY (≤50%): half the belt dead, ANTENNA BENT, DISH SEIZED + askew, beacon
	# dead, cracks up, wisp on
	h.take_hit(mx * 0.2)   # -> 40%
	await _frames(3)
	_check("40%% -> state HEAVY", dmg.state() == 2, "state=%d" % dmg.state())
	_check("belt half dead", not v.get_node("RimLampsB").visible)
	_check("ANTENNA BENT", _moved(mast) > 0.05, "%.3f" % _moved(mast))
	_check("...and it kept its full length",
			absf(mast.transform.basis.get_scale().y - 1.0) < 0.01)
	_check("DISH KNOCKED ASKEW", _moved(dish) > 0.05, "%.3f" % _moved(dish))
	var swept: float = v.get_node("Flair/DishPivot").rotation.y
	await _frames(20)
	_check("DISH SEIZED (stopped sweeping)",
			absf(v.get_node("Flair/DishPivot").rotation.y - swept) < 0.0001)
	_check("beacon dead", not v.get_node("Flair/Tip").visible
			and v.get_node("Flair/TipOff").visible)
	_check("wisp smoking", dmg._wisp.emitting)
	_check("dome cracks up", v.get_node("DamageFX/Crack0").visible)
	_check("last crack still hidden", not v.get_node("DamageFX/Crack2").visible)
	# CRITICAL (≤25%): dome AND dish dark, ANTENNA SNAPPED, all landing lights
	# dead, heavy smoke, listing
	h.take_hit(mx * 0.3)   # -> 10%
	await _frames(60)      # the list needs time to ease in
	_check("10%% -> state CRITICAL", dmg.state() == 3, "state=%d" % dmg.state())
	_check("dome dark", v.get_node("Dome").material_override == SaucerHulls.dead_material())
	_check("dish dark too", dish.material_override == SaucerHulls.dead_material())
	_check("ANTENNA SNAPPED to a stub",
			mast.transform.basis.get_scale().y < 0.6,
			"%.2f of full" % mast.transform.basis.get_scale().y)
	_check("...and the beacon ball went with it",
			not v.get_node("Flair/Tip").visible and not v.get_node("Flair/TipOff").visible)
	_check("DISH HANGING further than askew", _moved(dish) > 0.3, "%.3f" % _moved(dish))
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
	_check("dish restored", dish.material_override != SaucerHulls.dead_material())
	_check("antenna straight and whole", _moved(mast) < 0.001
			and absf(mast.transform.basis.get_scale().y - 1.0) < 0.01)
	_check("dish level", _moved(dish) < 0.001, "%.3f" % _moved(dish))
	_check("marks hidden", not v.get_node("DamageFX/Scorch0").visible)
	_check("smoke off", not dmg._smoke.emitting and not dmg._wisp.emitting)
	var spun: float = v.get_node("Flair/DishPivot").rotation.y
	await _frames(20)
	_check("dish sweeping again",
			absf(v.get_node("Flair/DishPivot").rotation.y - spun) > 0.0001)
	await _frames(150)
	_check("list eases back out", dmg.list_rot().length() < 0.01,
			"%.3f rad" % dmg.list_rot().length())


## A roster swap rebuilds the whole hull out from under us: DamageFX, the hidden
## landing lights and the greeble poses all go with it. The driver has to notice
## the freed marker node and re-dress the fresh hull.
func _probe_rebuild(player: Node3D) -> void:
	print("hull rebuild:")
	var h: Node = player.get_node("Health")
	var dmg: Node = player.get_node("DamageStates")
	var v := player.get_node("Visual")
	h.take_hit(h.max_health * 0.65)   # -> 35%, HEAVY
	await _frames(3)
	_check("35%% -> state HEAVY", dmg.state() == 2, "state=%d" % dmg.state())
	# NB not via apply_profile: that refills the pool to the new max (health.gd
	# set_max_health — "a profile lands as a clean full tank"), which heals the
	# patient before the rebuild it was meant to test. This is the same wipe the
	# swap performs, with the health left alone.
	SaucerHulls.build(v, "classic")
	player.repaint_hull()
	_check("rebuild wiped the marks", v.get_node_or_null("DamageFX") == null)
	await _frames(3)
	_check("...and the driver re-dressed the hull",
			v.get_node_or_null("DamageFX/Scorch0") != null
			and v.get_node("DamageFX/Scorch0").visible)
	_check("antenna re-bent on the fresh hull",
			_moved(v.get_node("Flair/Mast")) > 0.05)
	_check("belt half dead again", not v.get_node("RimLampsB").visible)
	h.heal(h.max_health)
	await _frames(3)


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
	_check("antenna whole again", _moved(v.get_node("Flair/Mast")) < 0.001)
	_check("smoke off after respawn", not dmg._smoke.emitting)
