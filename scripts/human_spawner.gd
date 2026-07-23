extends Node3D
## Human pool spawner (step 2.3). Scatters the shared human pool across the
## arena — data-driven (uniform random within a radius, ray-snapped to the
## ground), NEVER hand-placed (same discipline as pickup_field). Fills the field
## to `human_field_cap` up front so the arena isn't empty on spawn, then trickles
## ONE replacement every `human_respawn_interval`, drawn from the pool's reserve.
##
## The field target is capped by the pool itself (`GameState.humans_remaining`),
## so as abductions outrun drop-on-wreck refunds the reserve drains, the field
## thins, and the pool heads for empty. Acting on that empty pool (match end) is
## 2.4's job — here the spawner just keeps the field fed while there's reserve.

const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const RAY_UP := 100.0
const RAY_DOWN := 200.0
const GROUND_CLEARANCE := 0.06   # sit humans just above the terrain
const SPAWN_TRIES := 8           # rerolls when a point lands on top of hard cover

@export var spawn_radius := 0.0   # 0 = use Tuning.arena_radius
@export var edge_inset := 8.0     # keep scatter off the very rim
@export var owns_match := true    # this spawner resets + owns the match pool

var _respawn_cd := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if owns_match:
		GameState.start_match()
	_respawn_cd = Tuning.human_respawn_interval
	# deferred: the scene is still adding its own children during our _ready, so
	# add_child into current_scene has to wait until it's finished setting up
	_initial_fill.call_deferred()


## Fill the field to the cap up front — no dead first seconds waiting on the
## slow trickle.
func _initial_fill() -> void:
	for i in _field_target():
		_spawn_one()


func _process(delta: float) -> void:
	_respawn_cd -= delta
	if _respawn_cd > 0.0:
		return
	_respawn_cd = Tuning.human_respawn_interval
	# one at a time (slow respawn) and never past what the pool still holds
	if _materialized() < _field_target():
		_spawn_one()


## How many humans SHOULD be on the field: the steady-state cap, but never more
## than the pool has left (so the field shrinks as the pool drains).
func _field_target() -> int:
	return mini(Tuning.human_field_cap, GameState.humans_remaining)


## Humans physically present (grabbable, rising, or mid-drop) — all stay in the
## "human" group until freed on abduction.
func _materialized() -> int:
	return get_tree().get_nodes_in_group("human").size()


func _spawn_one() -> void:
	var radius: float = spawn_radius if spawn_radius > 0.0 else Tuning.arena_radius
	radius = maxf(radius - edge_inset, 1.0)
	var spot := Vector3.ZERO
	for attempt in SPAWN_TRIES:
		# uniform over the disc: sqrt keeps density even instead of clumping center
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * radius
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var hit := _probe_ground(pos)
		spot = Vector3(pos.x, GROUND_CLEARANCE, pos.z)
		if not hit.is_empty():
			spot = Vector3(pos.x, hit.position.y + GROUND_CLEARANCE, pos.z)
			# on TOP of hard cover (mesa, bunker, wreck) = unreachable at hover
			# height — reroll. Arena builders tag obstructions "arena_obstacle";
			# flat test scenes never hit this and keep the first roll.
			if hit.collider is Node and (hit.collider as Node).is_in_group("arena_obstacle"):
				continue
		break
	var human: Node3D = HUMAN_SCENE.instantiate()
	get_tree().current_scene.add_child(human)
	human.global_position = spot


func _probe_ground(pos: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
			pos + Vector3.UP * RAY_UP, pos + Vector3.DOWN * RAY_DOWN)
	return get_world_3d().direct_space_state.intersect_ray(query)
