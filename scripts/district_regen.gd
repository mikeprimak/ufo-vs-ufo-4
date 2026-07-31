extends Node
## Diegetic district regeneration (3.5 — ECONOMY_V2 §10). The arena's whole
## abductable population lives in SLOTS: each slot owns one object, a spot,
## and an entry SOURCE (a doorway, a road mouth, the map edge). At load every
## slot fills instantly (the arena starts stocked); once its object is
## consumed, the slot waits its interval (jittered so districts never refill
## in a wave) and then the replacement appears at the source and travels to
## the spot — humans walk out of buildings, livestock wanders in, vehicles
## drive in. Nothing ever pops into view (§10 acceptance test 8).
##
## Caps fall out of the model: one object per slot, so a district can never
## exceed its authored population. Scarcity = slot count × interval (§9).
## Built and fed by the arena builder (sector51_arena.gd) — the slot table is
## arena data, the same not-hand-placed discipline as everything else.
## Also owns starting the deathmatch clock (the retired 2.3 spawner's job).

var slots: Array[Dictionary] = []   # {scene, spot, source, interval, speed, item}
var owns_match := true

var _live: Array[Node3D] = []       # per-slot current object (null = empty)
var _cd: Array[float] = []          # per-slot countdown; <0 = not yet started
var _was: Array[bool] = []          # edge-detect: had an object last tick
var _filled := false                # initial fill done (it must be deferred)


func _ready() -> void:
	if owns_match:
		GameState.start_match()
	_live.resize(slots.size())
	_cd.resize(slots.size())
	_was.resize(slots.size())
	# DEFERRED initial fill: our _ready runs while the arena is still mid
	# scene-setup, and add_child into a busy parent is rejected outright
	# ("Parent node is busy setting up children") — every slot would silently
	# fail. Same trap the retired human_spawner documented. The fill is still
	# instant AT the spots — regen is what must be diegetic, the pre-match
	# arena just starts populated.
	_initial_fill.call_deferred()


func _initial_fill() -> void:
	for i in slots.size():
		_live[i] = _spawn(slots[i], false)
		_was[i] = true
	_filled = true


func _process(delta: float) -> void:
	if not _filled:
		return  # before the deferred fill, empty slots aren't "eaten"
	for i in slots.size():
		if is_instance_valid(_live[i]):
			continue
		if _was[i]:  # just got eaten — start this slot's clock
			_was[i] = false
			_cd[i] = slots[i].interval * randf_range(
					1.0 - Tuning.regen_jitter, 1.0 + Tuning.regen_jitter)
			if Tuning.dev_infinite_items:
				_cd[i] = 1.0  # sandbox: pickups are effectively infinite —
				              # the replacement appears AT the spot a beat later
		_cd[i] -= delta
		if _cd[i] <= 0.0:
			# sandbox waives the walk-in diegesis; the live game never pops (§10)
			_live[i] = _spawn(slots[i], not Tuning.dev_infinite_items)
			_was[i] = true


func _spawn(slot: Dictionary, enters: bool) -> Node3D:
	var obj: Node3D = slot.scene.instantiate()
	if slot.item != "":
		obj.item_id = slot.item
	get_parent().add_child(obj)
	if enters:
		obj.walk_in(slot.source, slot.spot, slot.speed)
	else:
		obj.global_position = slot.spot
		obj.rotation.y = randf() * TAU
	return obj
