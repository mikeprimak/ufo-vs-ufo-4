extends Node
## ⚡ THE ENERGY BATTERY (2026-08-11 user experiment — ENERGY_ITEMS_SPEC.md).
## The A/B alternative to the pickup economy: ONE meter, like an EV battery,
## powering FIVE always-available functions — machine gun · photon torpedo ·
## shield · cloak · turbo — each an unlimited-use ability that drains the meter
## per shot or per second. Dormant (zero work per frame) while
## `Tuning.items_energy_based` is false, so the pickup game is untouched.
##
## Node name "EnergySystem", sibling of ItemSlots on the player AND on rivals.
## The mode plugs in through the EXISTING slot API — item_slots/rival_slots ask
## this node "can the battery pay?" from offensive_is()/consume_offensive(), so
## the firing engines and the rival brain run unmodified. This script owns:
##   · the meter — trickle regen, full refill on respawn (a fresh saucer
##     arrives charged), no regen while wrecked;
##   · the PLAYER's three non-trigger functions — SHIELD toggle on "defensive"
##     (E/LB), CLOAK toggle on "fn_cloak" (Q/X), TURBO held on "fn_boost"
##     (SHIFT/LT). The gun keeps "fire_gun", the torpedo takes "fire_torpedo"
##     (RMB/RT) — five functions, five inputs, no slot juggling;
##   · the DRAIN on whatever is actually running — whoever switched it on.
##     Rivals reach shield the same way they always did (the brain's
##     _deploy_defensive → ShieldItem.activate()), and this node meters it.
## The items themselves (ShieldItem/CloakItem/SpeedBoostItem) are unchanged in
## behaviour — a missile still pops the shield, firing still breaks the cloak;
## this node notices the item died and lets the toggle follow it down.
## Input buffered in _process; consumed in _physics_process (CLAUDE.md).

var energy := 0.0

# player toggle intents — synced against the items every physics tick, so an
# external end (missile pop, fire-reveal, wreck) clears the intent too
var _shield_on := false
var _cloak_on := false
var _boost_held := false
var _shield_live := false   # what we saw last tick — detects the external pop
var _cloak_live := false

@onready var body: CharacterBody3D = get_parent()
@onready var _shield: Node = get_node_or_null("../ShieldItem")
@onready var _cloak: Node = get_node_or_null("../CloakItem")
@onready var _boost: Node = get_node_or_null("../SpeedBoostItem")
@onready var _is_player: bool = body.is_in_group("player")


func _ready() -> void:
	energy = Tuning.energy_max
	var health := get_node_or_null("../Health")
	if health != null:
		# regenerated = control handed back at the bottom of the recovery beam —
		# the mothership sends you back out with a full battery
		health.regenerated.connect(_on_regenerated)


func _on_regenerated() -> void:
	energy = Tuning.energy_max


func _process(_delta: float) -> void:
	if not Tuning.items_energy_based or not _is_player:
		return
	# toggles: same press turns a running function off (and off is always free)
	if Input.is_action_just_pressed("defensive"):
		_shield_on = not _shield_on and _can_start()
	if Input.is_action_just_pressed("fn_cloak"):
		_cloak_on = not _cloak_on and _can_start()
	_boost_held = Input.is_action_pressed("fn_boost")


func _physics_process(delta: float) -> void:
	if not Tuning.items_energy_based:
		return
	if body.is_wrecked():
		# dead electronics: intents drop, nothing drains, nothing charges —
		# the respawn refill covers the recharge
		_shield_on = false
		_cloak_on = false
		_boost_held = false
		return
	energy = minf(energy + Tuning.energy_regen * delta, Tuning.energy_max)
	if _is_player:
		_drive_player()
	_drain_active(delta)


## Anything that can switch ON right now? Wreck is handled above; an EMP means
## the electronics are dark, so no NEW function starts (running ones keep
## draining — the battery doesn't know the switchboard is fried).
func _can_start() -> bool:
	if body.has_method("is_stunned") and body.is_stunned():
		return false
	return energy >= Tuning.energy_min_activate


## Reconcile the player's toggle intents with what the items are actually doing.
func _drive_player() -> void:
	if _shield != null:
		var live: bool = _shield.active
		if _shield_on and not live:
			if _shield_live:
				_shield_on = false          # popped by a missile — toggle follows
			elif energy >= Tuning.energy_min_activate:
				_shield.activate()
			else:
				_shield_on = false
		elif not _shield_on and live:
			_shield.deactivate()            # player switched it off — no pop flash
		_shield_live = _shield.active
	if _cloak != null:
		var cloaked: bool = _cloak.is_cloaked()
		if _cloak_on and not cloaked:
			if _cloak_live:
				_cloak_on = false           # broken by firing — toggle follows
			elif energy >= Tuning.energy_min_activate:
				_cloak.activate()
			else:
				_cloak_on = false
		elif _cloak_on and cloaked:
			_cloak.sustain(0.3)             # outlive the item's own 20s clock —
			                                # in this mode the battery IS the clock
		elif not _cloak_on and cloaked:
			_cloak.shut_down()
		_cloak_live = _cloak.is_cloaked()
	if _boost != null and _boost_held and energy > 0.0 and _can_hold_boost():
		_boost.hold()                       # topped per tick: release = short tail


func _can_hold_boost() -> bool:
	return not (body.has_method("is_stunned") and body.is_stunned())


## Meter whatever is running — player toggles and rival-brain deploys alike.
func _drain_active(delta: float) -> void:
	var drain := 0.0
	if _shield != null and _shield.active:
		drain += Tuning.energy_shield_drain
	if _cloak != null and _cloak.is_cloaked():
		drain += Tuning.energy_cloak_drain
	if _boost != null and _boost.is_boosting():
		drain += Tuning.energy_boost_drain
	if drain <= 0.0:
		return
	energy = maxf(energy - drain * delta, 0.0)
	if energy <= 0.0:
		_power_down()


## The battery hit zero: every sustained function dies at once. The regen
## trickle starts immediately, but energy_min_activate keeps anything from
## flickering straight back on.
func _power_down() -> void:
	_shield_on = false
	_cloak_on = false
	if _shield != null and _shield.active:
		_shield.deactivate()
	if _cloak != null and _cloak.is_cloaked():
		_cloak.shut_down()
	if _boost != null and _boost.is_boosting():
		_boost.shut_down()


# ------------------------------------------------------------- weapons API ---
## The slot layer (item_slots/rival_slots) and the two missile launchers call
## these — the battery answers the same two questions ammo used to.
func can_pay(cost: float) -> bool:
	return energy >= cost


## Pay for a shot. Also the cloak's fire-reveal chokepoint in this mode — the
## same rule consume_offensive enforces in the pickup economy: firing while
## cloaked shows you, without any weapon knowing cloaks exist.
func pay_fire(cost: float) -> void:
	energy = maxf(energy - cost, 0.0)
	_cloak_on = false
	if _cloak != null:
		_cloak.notify_fire()


func frac() -> float:
	return energy / maxf(Tuning.energy_max, 0.001)


# ------------------------------------------------------------- HUD readouts ---
func shield_up() -> bool:
	return _shield != null and _shield.active


func cloak_up() -> bool:
	return _cloak != null and _cloak.is_cloaked()


func boost_up() -> bool:
	return _boost != null and _boost.is_boosting()
