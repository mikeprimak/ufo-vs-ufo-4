extends Area3D
## Weapon crate (LIFTED from the donor's ammo_pickup, GAME_SPEC §10): fly
## through it and you're holding that weapon — RT fires it until the ammo runs
## out, then the machine gun takes the trigger back. DISTINCT crate per weapon
## (silhouette + colour), never an item roulette: you always know what you're
## flying into.
##
## Renamed from the donor's "ammo" pickup on purpose — the machine gun has no
## ammo in this game (it eats the energy gauge), so a crate is a WEAPON, not a
## refill. Player-only, same as the donor: rivals get ammo concerns at 2.5.
## Code-built (no .tscn) and placed from data by pickup_field.gd — never
## hand-placed. Silent for now; the pickup blip returns at 4.2.

const SPIN_DEG_PER_S := 60.0                    # idle spin = "I'm a pickup"
const BOB_HEIGHT := 0.5
const BOB_HZ := 0.6
const MISSILE_COLOR := Color(1.0, 0.45, 0.15)   # explosion orange = missile
const MISSILE_SIZE := Vector3(1.6, 3.6, 1.6)    # tall pillar silhouette

var kind := "missile"  # the placer sets this before add_child; more kinds at 2.5+

var _respawn_left := 0.0
var _bob_time := 0.0
var _rest_y := 0.0
var _shape: CollisionShape3D
var _visual: MeshInstance3D


func _ready() -> void:
	monitorable = false
	body_entered.connect(_on_body_entered)
	_rest_y = global_position.y

	var mesh := BoxMesh.new()
	mesh.size = MISSILE_SIZE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = MISSILE_COLOR
	mesh.material = mat
	_visual = MeshInstance3D.new()
	_visual.mesh = mesh
	add_child(_visual)

	_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = Tuning.pickup_trigger_radius
	_shape.shape = sphere
	add_child(_shape)


func _physics_process(delta: float) -> void:
	if _respawn_left > 0.0:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			visible = true
			_shape.set_deferred("disabled", false)
		return

	rotate_y(deg_to_rad(SPIN_DEG_PER_S) * delta)
	# slow bob so a crate reads as "collectable" from across the arena, where
	# the spin is too small to see (same trick as the saucer's hover bob)
	_bob_time += delta
	global_position.y = _rest_y + sin(_bob_time * TAU * BOB_HZ) * BOB_HEIGHT


func _on_body_entered(body: Node3D) -> void:
	var weapon: Node = body.get_node_or_null("MissileLauncher")
	if weapon == null:
		return  # rivals and stray geometry pass straight through
	weapon.add_missiles(Tuning.missile_crate_refill)
	# blink out + respawn; grabbing at cap still consumes it (kart convention —
	# the crate you flew through is gone, no partial-pickup bookkeeping)
	visible = false
	_shape.set_deferred("disabled", true)
	_respawn_left = Tuning.pickup_respawn_s
