extends "res://scripts/human.gd"
## Abductable vehicle / livestock — the 3.3 yield props (ECONOMY_V2 §5).
## Reuses the human's entire transit machine (instant capture, ~1s draw-up,
## spin-shrink voomp, swipe hand-off) — only the groups and the yield differ.
## NOT in "humans" (rival hunt AI + the 2.3 pool books stay humans-only until
## 3.5/3.6) and NOT in "human" (the spawner's field count). Category → yield:
##   military → offensive item · civilian → defensive item · livestock → health
## Category legibility is silhouette + color (§5) — the scenes carry that.

@export_enum("military", "civilian", "livestock") var category := "military"
# 2026-08-01 RANDOM YIELD: item_id no longer decides the grant — the beam rolls
# a random item of the category at abduction (tractor_beam.gd). The id survives
# as the model dressing (ModelLib) and as the sandbox's deterministic picker.
@export var item_id := ""   # "machine_gun" / "missile" / "radial" / "drone_swarm" / "shield" / ...


func _ready() -> void:
	add_to_group("abductable")  # the explicit ECONOMY §3 opt-in — and nothing else
	idle_sway = category == "livestock"  # a cow shifts its weight; a parked truck doesn't
	# THE CROWD (2026-08-10): animals graze and stampede, vehicles do neither.
	# ECONOMY_V2 §3.3 parks vehicles dead still and that is unchanged — a car
	# that drives itself around is a traffic system, which is a different (and
	# much more expensive) feature than a field that looks alive.
	wanders = category == "livestock"
	panics = category == "livestock"
	# 6.2 (2026-07-31): primitives swapped for imported models by category —
	# tanks (by item), cars (varied), farm animals — before the palette paints
	ModelLib.dress_pickup(self)
	ArtPipeline.paint_pickup(self)  # 6.1: abductables outline (§3.2); palette-routed
	_crowd_ready()   # super() is deliberately not called here — see human.gd


func yield_kind() -> String:
	match category:
		"military":
			return "offensive"
		"civilian":
			return "defensive"
	return "health"


func yield_amount() -> float:
	return Tuning.yield_health_livestock


func pool_tracked() -> bool:
	return false


# ---- the crowd, in animal (2026-08-10). A grazing cow moves less, more slowly,
# ---- and over a tighter patch than a person strolling — and there is no walk
# ---- POSE for it (the animal models ship one pose each), so the bob is doing
# ---- all of the work and a slow drift is what it can carry convincingly.

func _speed() -> float:
	return Tuning.livestock_speed


func _run_speed() -> float:
	return Tuning.panic_livestock_speed


func _wander_radius() -> float:
	return Tuning.livestock_wander_radius


func _pause_min() -> float:
	return Tuning.livestock_pause_min


func _pause_max() -> float:
	return Tuning.livestock_pause_max


func voice_lines() -> Array:
	return Lines.LIVESTOCK if category == "livestock" else []


## A frightened cow moos at the sky exactly like it moos at anything else.
func bystander_lines() -> Array:
	return voice_lines()
