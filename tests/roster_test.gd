extends Node3D
## Phase 5 roster sandbox — the five saucers, STATS ONLY (PROJECT_BRIEF §4).
## A parked lineup north of spawn (W->E: Classic, Mothership, Scout,
## Interceptor, Harvester) gives the size/silhouette read side by side; keys
## 1-5 re-skin YOUR saucer as each profile live (full tank, no respawn) so
## every stat can be felt back to back — speed/turn on the open flat, beam
## radius + draw-up speed on the loot rows south. TEST-ONLY raw key input:
## the real select screen is Phase 7 shell work.

const ORDER := ["classic", "mothership", "scout", "interceptor", "harvester"]

var _label: Label

@onready var _player: CharacterBody3D = $PlayerUFO


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(16, 16)
	layer.add_child(_label)
	_set_profile(Tuning.player_saucer)
	print("[roster_test] ready — parked lineup W->E: CLASSIC | MOTHERSHIP | ",
			"SCOUT | INTERCEPTOR | HARVESTER (hold_position dummies, same ",
			"profiles arena_test's five rivals now fly). Keys 1-5 switch YOUR ",
			"saucer live. Loot rows south: humans + jeeps + vans to feel beam ",
			"radius and draw-up speed. Stats per profile:")
	for id in ORDER:
		var p: Dictionary = Tuning.saucer_profile(id)
		print("  %-12s spd %.2f  acc %.2f  turn %.2f  hp x%.2f  beamR %.2f  beamS %.2f  size %.2f"
				% [p.name, p.speed, p.accel, p.turn, p.durability,
					p.beam_radius, p.beam_strength, p.size])


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var idx := key.keycode - KEY_1
	if idx >= 0 and idx < ORDER.size():
		_set_profile(ORDER[idx])


func _set_profile(id: String) -> void:
	Tuning.player_saucer = id
	_player.apply_profile(id)
	var p: Dictionary = Tuning.saucer_profile(id)
	_label.text = "SAUCER: %s   (keys 1-5 switch)" % p.name
