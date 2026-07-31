extends Node3D
## Phase 4+ weapon sandbox, flat and undistracted: labelled jeep/van rows carry
## every offensive and defensive item (see the tscn node names). Humans north
## for health. DELIBERATELY ENEMY-FREE (2026-07-31 user ask — this bench only;
## the arenas keep their rivals): the rivals were removed from the scene, so
## use a DECOY as a target dummy when a weapon needs something to hit.
##
## 2026-07-31 (user ask: "make the weapon pickups reload so i can pick them up
## over and over"): THE SANDBOX RESTOCKS ITSELF — every abductable placed in
## the scene respawns at its own spot a beat after being eaten, forever. Same
## edge-detect pattern as district_regen, without the diegetic walk-in (this is
## a test bench, not a world).

const RESTOCK_S := 2.0     # s between a pickup being eaten and its clone appearing

var _spots: Array[Dictionary] = []   # {scene, item, xform} — snapshot of the authored layout
var _live: Array[Node3D] = []
var _was: Array[bool] = []
var _cd: Array[float] = []


func _ready() -> void:
	print("[weapons4_test] ready — jeep rows: W pair = RADIAL, E trio = DRONES, ",
			"S pairs = SNIPER | SCATTER | STRIKE. Van row behind spawn: ",
			"GRAV | BOOST | MINE | CLOAK | DECOY | SHIELD | PLASMA | EMP. ",
			"RB fires the offensive slot, LB deploys the defensive one. ",
			"Pickups RESTOCK ~%.0fs after being eaten — grab them forever." % RESTOCK_S)
	_snapshot.call_deferred()  # after every abductable's _ready has registered it


func _snapshot() -> void:
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or a3.scene_file_path == "":
			continue
		_spots.append({
			"scene": a3.scene_file_path,
			"item": a3.item_id if "item_id" in a3 else "",
			"xform": a3.global_transform,
		})
		_live.append(a3)
		_was.append(true)
		_cd.append(0.0)


func _process(delta: float) -> void:
	for i in _spots.size():
		if is_instance_valid(_live[i]):
			continue
		if _was[i]:   # just got eaten — start this spot's clock
			_was[i] = false
			_cd[i] = RESTOCK_S
		_cd[i] -= delta
		if _cd[i] <= 0.0:
			var obj: Node3D = load(_spots[i].scene).instantiate()
			if _spots[i].item != "" and "item_id" in obj:
				obj.item_id = _spots[i].item
			add_child(obj)
			obj.global_transform = _spots[i].xform
			_live[i] = obj
			_was[i] = true
