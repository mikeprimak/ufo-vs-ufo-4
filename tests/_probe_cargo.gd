extends Node
## Headless probe for the H7 cargo manifest (run: --headless tests/_probe_cargo.tscn).
## The hold's worth bookkeeping is what the bank, the HUD, the spill and the
## carrier tell all hang off — exercised here without a world.

const HOLD := preload("res://scripts/cargo_hold.gd")
const SCIENTIST_SCENE := preload("res://scenes/ground/scientist.tscn")

var _fails := 0


func _ready() -> void:
	var hold: Node = HOLD.new()
	add_child(hold)

	_check(hold.count == 0 and not hold.has_prize(), "starts empty, no prize")
	hold.add()
	hold.add(5)     # the scientist: ONE specimen, worth 5
	hold.add()
	_check(hold.count == 3, "three specimens aboard (scientist is ONE slot)")
	_check(hold.has_prize(), "prize detected in the manifest")

	# FIFO: first caught, first up the beam — worths come out in order
	_check(hold.take_one() == 1, "upload 1: the plain specimen caught first")
	_check(hold.take_one() == 5, "upload 2: the scientist's full worth")
	_check(not hold.has_prize(), "prize gone once uploaded")
	_check(hold.take_one() == 1, "upload 3: the last plain specimen")
	_check(hold.take_one() == 0, "empty hold uploads nothing")

	# the cap counts SPECIMENS, and over-cap adds are refused
	for i in Tuning.cargo_hold_cap + 3:
		hold.add()
	_check(hold.count == Tuning.cargo_hold_cap, "cap holds at %d" % Tuning.cargo_hold_cap)
	_check(not hold.has_room(), "no room at cap")

	# the spill returns the whole manifest and zeroes the hold
	var spilled: Array = hold.dump()
	_check(spilled.size() == Tuning.cargo_hold_cap, "dump returns every specimen")
	_check(hold.count == 0 and hold.dump().is_empty(), "hold zeroed after the spill")

	# the scientist scene carries its worth into cargo_worth()
	var sci: Node3D = SCIENTIST_SCENE.instantiate()
	sci.worth = 7
	add_child(sci)
	_check(sci.cargo_worth() == 7, "scientist banks as its assigned worth")
	_check(sci.is_in_group("abductable"), "scientist is beam-grabbable")

	# the director fires its first contest once the match frac passes the first
	# spawn mark — forced here by faking a half-elapsed match (no arena needed:
	# _snap falls back to the raw position when no terrain answers the ray)
	var director: Node3D = preload("res://scripts/scientist_director.gd").new()
	var sites: Array[Dictionary] = [{"at": Vector2(10.0, 10.0), "label": "PROBE FIELD"}]
	director.sites = sites
	add_child(director)
	GameState.match_running = true
	GameState.match_time_left = Tuning.match_time * 0.5
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sci_live: Node3D = null
	var guards := 0
	for n in get_children():
		if n.get_script() == preload("res://scripts/scientist.gd"):
			sci_live = n
		elif n.get_script() == preload("res://scripts/shotgunner.gd"):
			guards += 1
	_check(sci_live != null, "director spawned the first scientist")
	_check(sci_live != null and sci_live.worth == int(Tuning.scientist_values[0]),
			"first contest worth %d" % int(Tuning.scientist_values[0]))
	_check(guards == Tuning.scientist_guards,
			"%d guards ring the site" % Tuning.scientist_guards)
	GameState.match_running = false

	if _fails == 0:
		print("PROBE PASS (0 failures)")
	else:
		print("PROBE FAIL (%d failures)" % _fails)
	get_tree().quit(_fails)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)
