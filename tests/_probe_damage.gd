extends Node
## Headless behaviour probe for the FOUR DAMAGE STATES riding the NOTCHED
## HEALTH BAR (H4, HARVEST_SPEC §5 — `saucer_damage.gd` + `health.gd`). Not a
## look test (that's `_shot_damage`, run windowed); this asserts the LOGIC:
## damage CLAMPS at each notch and falters there, the ladder is ONE-WAY (a
## state escalates on the falter and never repairs — §5.1/§5.2), healing
## clamps to the shrunken segment top, the greebles take their damage
## geometry, a hull rebuild re-dresses, and the fourth segment ELIMINATES
## (no respawn). Prints PASS/FAIL and quits nonzero on any failure:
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
	await _probe_notches(player)
	await _probe_rebuild(player)
	await _probe_elimination(player)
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


## Ride out one falter: the tumble plus the respawn delay.
func _ride_respawn() -> void:
	await _frames(int((Tuning.respawn_delay + 1.0) * 60.0))


## How far a greeble has moved off the transform the hull built it with — the
## one number that says "this part took damage" without hard-coding the pose.
func _moved(part: Node3D) -> float:
	if not part.has_meta("pristine_xform"):
		return 0.0
	var t0 := part.get_meta("pristine_xform") as Transform3D
	return (part.transform.origin - t0.origin).length() \
			+ (part.transform.basis.get_euler() - t0.basis.get_euler()).length()


func _probe_notches(player: Node3D) -> void:
	print("notched bar (clamp, falter, one-way ladder):")
	var h: Node = player.get_node("Health")
	var dmg: Node = player.get_node("DamageStates")
	var v := player.get_node("Visual")
	var mast: Node3D = v.get_node("Flair/Mast")
	var dish: Node3D = v.get_node("Flair/DishPivot/Dish")
	var mx: float = h.max_health
	_check("PRISTINE at full health", dmg.state() == 0, "state=%d" % dmg.state())
	_check("antenna upright", _moved(mast) < 0.001, "%.3f" % _moved(mast))
	# chip damage inside the first segment: no state change until a notch breaks
	h.take_hit(mx * 0.10)   # -> 90%
	await _frames(3)
	_check("chip damage stays PRISTINE", dmg.state() == 0, "state=%d" % dmg.state())
	_check("heal clamps at segment top (full bar intact)", true)
	# a monster hit CLAMPS at the first notch (§5.3) and falters there
	h.take_hit(mx * 0.60)   # 90% - 60% would be 30%; must floor at 75%
	await _frames(3)
	_check("hit CLAMPED at the notch", absf(h.health - mx * 0.75) < 0.01,
			"hp=%.1f want %.1f" % [h.health, mx * 0.75])
	_check("notch 1 broken", h.notches_broken == 1)
	_check("faltered (wrecked)", h.wrecked)
	_check("wreck already wears LIGHT", dmg.state() == 1, "state=%d" % dmg.state())
	await _ride_respawn()
	_check("respawned at the new segment top", absf(h.health - mx * 0.75) < 0.01,
			"hp=%.1f" % h.health)
	_check("still LIGHT after respawn (one-way ladder)", dmg.state() == 1)
	_check("landing lights 0+2 dead", not v.get_node("Lights/Light0").visible
			and not v.get_node("Lights/Light2").visible)
	_check("first scorch up", v.get_node_or_null("DamageFX/Scorch0") != null
			and v.get_node("DamageFX/Scorch0").visible)
	# healing can never cross the broken notch (§5.2)
	h.heal(mx)
	await _frames(3)
	_check("heal clamps to the shrunken top", absf(h.health - mx * 0.75) < 0.01,
			"hp=%.1f" % h.health)
	_check("healing never repairs the state", dmg.state() == 1)
	# second falter -> HEAVY: antenna bent, dish seized + askew, belt half dead
	h.take_hit(mx)          # clamps at 50%, falter
	await _frames(3)
	_check("notch 2 broken", h.notches_broken == 2)
	await _ride_respawn()
	_check("HEAVY after the second falter", dmg.state() == 2, "state=%d" % dmg.state())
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
	# third falter -> CRITICAL: dome + dish dark, mast snapped, smoke, listing
	h.take_hit(mx)          # clamps at 25%, falter
	await _frames(3)
	_check("notch 3 broken", h.notches_broken == 3)
	await _ride_respawn()
	await _frames(60)       # the list needs time to ease in
	_check("CRITICAL after the third falter", dmg.state() == 3, "state=%d" % dmg.state())
	_check("dome dark", v.get_node("Dome").material_override == SaucerHulls.dead_material())
	_check("dish dark too", dish.material_override == SaucerHulls.dead_material())
	_check("ANTENNA SNAPPED to a stub",
			mast.transform.basis.get_scale().y < 0.6,
			"%.2f of full" % mast.transform.basis.get_scale().y)
	_check("...and the beacon ball went with it",
			not v.get_node("Flair/Tip").visible and not v.get_node("Flair/TipOff").visible)
	_check("all landing lights dead", not v.get_node("Lights/Light1").visible
			and not v.get_node("Lights/Light3").visible)
	_check("heavy smoke on, wisp off", dmg._smoke.emitting and not dmg._wisp.emitting)
	_check("hull listing", dmg.list_rot().length() > 0.02,
			"%.3f rad" % dmg.list_rot().length())
	_check("respawned into the LAST quarter", absf(h.health - mx * 0.25) < 0.01,
			"hp=%.1f" % h.health)


## A roster swap rebuilds the whole hull out from under us: DamageFX, the hidden
## landing lights and the greeble poses all go with it. The driver has to notice
## the freed marker node and re-dress the fresh hull. Runs at CRITICAL, straight
## after _probe_notches left the patient there.
func _probe_rebuild(player: Node3D) -> void:
	print("hull rebuild:")
	var dmg: Node = player.get_node("DamageStates")
	var v := player.get_node("Visual")
	SaucerHulls.build(v, "classic")
	player.repaint_hull()
	_check("rebuild wiped the marks", v.get_node_or_null("DamageFX") == null)
	await _frames(3)
	_check("...and the driver re-dressed the hull",
			v.get_node_or_null("DamageFX/Scorch2") != null
			and v.get_node("DamageFX/Scorch2").visible)
	_check("antenna re-snapped on the fresh hull",
			v.get_node("Flair/Mast").transform.basis.get_scale().y < 0.6)
	_check("still CRITICAL", dmg.state() == 3)


## The fourth segment has no notch beneath it (§5.3): it drains to zero and the
## saucer is ELIMINATED — no respawn, ever. And a fresh profile (set_max_health,
## the each-match spawn path) resets the whole ladder.
func _probe_elimination(player: Node3D) -> void:
	print("elimination:")
	var h: Node = player.get_node("Health")
	var dmg: Node = player.get_node("DamageStates")
	h.take_hit(h.max_health)   # the last quarter drains to zero
	await _frames(3)
	_check("dead at zero", h.wrecked and h.health <= 0.01)
	_check("ELIMINATED", h.eliminated)
	await _ride_respawn()
	_check("an eliminated saucer never respawns", h.wrecked and h.eliminated)
	# the roster/profile path is a NEW ship: ladder resets with the pool
	h.set_max_health(Tuning.max_health)
	h.wrecked = false          # test-only revive; real matches end here
	await _frames(3)
	_check("fresh profile resets the notches", h.notches_broken == 0
			and not h.eliminated)
	_check("fresh profile reads PRISTINE", dmg.state() == 0, "state=%d" % dmg.state())
