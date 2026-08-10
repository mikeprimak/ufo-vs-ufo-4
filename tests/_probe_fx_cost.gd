extends Node
## WHAT EACH EFFECT ACTUALLY COSTS (ROADMAP 7.5, 2026-08-10). PERFORMANCE_AUDIT
## item 7 names four "biggest additive footprints" and asks for them to be
## trimmed. Three are still untrimmed, and every one of them is a weapon the
## player looks at — so before spending any of their appearance, this measures
## the price. An effect that costs nothing measurable does not get trimmed:
## trading a weapon's look for zero milliseconds is a bad trade, and the audit's
## own doctrine is measure-then-cut.
##
## Method: idle baseline first (nothing deployed, same camera, same arena), then
## each effect held continuously while the average frame cost is sampled. The
## camera sits behind the saucer, which is exactly where the plasma cloud is
## born — the natural worst case rather than a contrived one.
##
## THREE THINGS MAKE THE NUMBERS REAL, all learned the hard way (see the header
## comments in stress_test.gd):
##   · VSYNC OFF. Capped, every frame cheaper than the budget reads 16.7 ms and
##     no fill-rate change is visible AT ALL. This is why the audit recorded that
##     render_scale "measured nothing".
##   · RIVALS DISABLED, so nobody else's ordnance lands inside the sample window.
##   · AVERAGES over a long window, not worst frames — overdraw is a cost paid
##     every frame, so the mean is the honest statistic for it. (Worst-frame is
##     the right statistic for the STRESS bench, which hunts hitches.)
##
##   Godot_console --path . --resolution 1280x720 tests/_probe_fx_cost.tscn

const SETTLE := 150
const SAMPLE := 150        # frames averaged per case (~1.3 s uncapped)
const WARM := 25           # frames discarded after a change, before sampling

## The three untrimmed item-7 footprints, plus two controls: the radial blast
## (additive, but a brief one-shot) and the shield bubble (a big transparent
## sphere the player sits inside — the other obvious overdraw suspect).
const CASES := [
	{id = "plasma_trail", offensive = false},
	{id = "gravity_well", offensive = false},
	{id = "mothership", offensive = true},
	{id = "shield", offensive = false},
	{id = "radial_blast", offensive = true},
]

var _player: Node
var _slots: Node
var _idle := 0.0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var scene: Node = (load("res://tests/arena_test.tscn") as PackedScene).instantiate()
	add_child(scene)
	await _frames(SETTLE)
	_player = get_tree().get_first_node_in_group("player")
	_slots = _player.get_node_or_null("ItemSlots") if _player != null else null
	if _slots == null:
		print("[fxcost] no player/slots")
		get_tree().quit(1)
		return
	for c in GameState.combatants():
		if is_instance_valid(c) and c != _player:
			(c as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(40)

	_idle = await _average(SAMPLE)
	print("[fxcost] idle baseline: %.2f ms/frame (%.0f fps)" % [_idle, 1000.0 / _idle])
	print("[fxcost] effect            avg ms    delta    x idle")
	for case in CASES:
		await _case(case.id, case.offensive)
	get_tree().quit()


func _case(id: String, offensive: bool) -> void:
	var action := "fire_gun" if offensive else "defensive"
	if offensive:
		_slots.grant_offensive(id, 999)
	else:
		_slots.grant_defensive(id)
	Input.action_press(action)
	await _frames(WARM)
	var ms := await _average(SAMPLE)
	Input.action_release(action)
	await _frames(60)
	var delta := ms - _idle
	print("[fxcost] %-16s %6.2f   %+6.2f   %4.2fx" % [id, ms, delta, ms / maxf(_idle, 0.01)])


func _average(n: int) -> float:
	var total := 0.0
	for i in n:
		await get_tree().process_frame
		total += get_process_delta_time()
	return total / float(n) * 1000.0


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
