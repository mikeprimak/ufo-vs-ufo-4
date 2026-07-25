extends Node
## The two-slot item system (3.3 — ECONOMY_V2 §7 / WEAPONS_SPEC §1): ONE
## offensive item fired on RB ("fire_gun") and ONE defensive item deployed on
## LB ("defensive"). Slots fill ONLY by abduction — military vehicle →
## offensive, civilian vehicle → defensive — and abducting the matching type
## REPLACES what you hold (no stacking, no top-up). Empty slot = nothing.
## There is no default weapon anymore: the machine gun is a regular ammo item
## like everything else. The firing engines (MachineGun/MissileLauncher) stay
## separate components — they ask this node who owns the trigger and pay ammo
## per shot. Input buffered in _process; consumed in _physics_process.

signal changed

var offensive_id := ""       # "" = empty; placeholder set: "machine_gun" / "missile"
var offensive_ammo := 0
var defensive_id := ""       # "" = empty; placeholder set: "shield"

var _deploy_queued := false

@onready var player: CharacterBody3D = get_parent()
@onready var _off_label: Label = get_node("../AimSystem/UI/AmmoLabel")
@onready var _def_label: Label = get_node("../AimSystem/UI/DefensiveLabel")


func _ready() -> void:
	_repaint()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("defensive"):
		_deploy_queued = true


func _physics_process(_delta: float) -> void:
	if _deploy_queued:
		_deploy_queued = false
		_deploy_defensive()


## Replace-on-abduct (§7): whatever the slot held is simply gone.
func grant_offensive(id: String, ammo: int) -> void:
	offensive_id = id
	offensive_ammo = ammo
	changed.emit()
	_repaint()


func grant_defensive(id: String) -> void:
	defensive_id = id
	changed.emit()
	_repaint()


## Trigger arbitration: does `id` own RB right now?
func offensive_is(id: String) -> bool:
	return offensive_id == id and offensive_ammo > 0


## Pay one shot. At zero the slot EMPTIES — empty = nothing, no fallback.
func consume_offensive() -> void:
	offensive_ammo -= 1
	if offensive_ammo <= 0:
		offensive_id = ""
		offensive_ammo = 0
	changed.emit()
	_repaint()


func _deploy_defensive() -> void:
	if defensive_id == "" or player.is_wrecked():
		return  # empty slot = nothing (no error, no fallback)
	if defensive_id == "shield":
		var shield := get_node_or_null("../ShieldItem")
		if shield:
			shield.activate()
	# the slot empties on DEPLOY (WEAPONS_SPEC §3.1) — you can pick up another
	# defensive item while the deployed one is still working
	defensive_id = ""
	changed.emit()
	_repaint()


## Bottom-left readout: what each bumper would do right now.
func _repaint() -> void:
	var off := "RB —"
	if offensive_is("machine_gun"):
		off = "RB GUN %d" % offensive_ammo
	elif offensive_is("missile"):
		off = "RB MSL %d" % offensive_ammo
	elif offensive_is("radial"):
		off = "RB BLAST %d" % offensive_ammo
	elif offensive_is("drone_swarm"):
		off = "RB DRONES"
	elif offensive_is("sniper"):
		off = "RB SNIPE %d" % offensive_ammo
	if _off_label and _off_label.text != off:
		_off_label.text = off
	var def := "LB SHIELD" if defensive_id == "shield" else "LB —"
	if _def_label and _def_label.text != def:
		_def_label.text = def
