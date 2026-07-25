extends Node
## Speed boost — defensive slot item (4.4, WEAPONS_SPEC §3.2): the Mario Kart
## mushroom. Deploy → boost_speed_mult for item_boost_s, and while it runs a
## saucer CONTACT deals boost_ram_damage instead of the ram chip — offensive
## use of a defensive slot, escape or ram is the player's choice. The body's
## movement code reads is_boosting(); the chase camera reads cam_sell() (the
## pre-wired 2.1 pullback + FOV dials finally light up again). Silent, like
## everything, until the audio phase.

var _t := 0.0

@onready var body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	_t = maxf(_t - delta, 0.0)
	if body.is_wrecked():
		_t = 0.0


## Deploy (from the defensive slot). Re-deploying mid-boost just restarts it.
func activate() -> void:
	_t = Tuning.item_boost_s


func is_boosting() -> bool:
	return _t > 0.0


## Camera contract (chase_camera's boost sell — donor dials, kept pre-wired
## since the 3.3 gauge cull exactly for this item).
func cam_sell() -> float:
	return 1.0 if _t > 0.0 else 0.0
