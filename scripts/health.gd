extends Node
## Health / wreck / respawn component (LIFTED shape from the donor per LIFT_MAP
## §3c, deathmatch semantics since 3.4). The model: damage never costs control;
## at zero you explode and the world KEEPS RUNNING while the respawn delay
## ticks — no fade-to-black, no game-over screen. Death is REAL now: it scores
## a kill for whoever caused it (2026-07-24 deathmatch ruling) and the body
## relocates on respawn (the parent handles placement via `regenerated`).
## Owns the §5a "targets" group contract for its parent entity: in while
## alive, out while wrecked — missiles stop chasing a corpse and fly straight.
## NO auto-heal (retired at 3.4): health comes ONLY from abducting
## humans/livestock (ECONOMY_V2 §2). heal() is the beam's entry point.

signal died
signal regenerated
signal health_changed(health: float)

var health := 0.0
var max_health := 0.0    # per-entity pool (saucer roster durability scales it, Phase 5)
var wrecked := false

## Wipeout hand-off (2026-07-27): saucer bodies play a tumbling crash BEFORE
## they blow up, so they set this and call explode() when the tumble lands.
## Everything else (decoys, bare dummies) keeps the instant burst.
var defer_burst := false

var _regen_left := 0.0
var _last_attacker: Node = null   # most recent damager that could take kill credit
var _credit_left := 0.0           # s the memory stays valid (shove-into-wall kills)
var _burst: CPUParticles3D
var _trail: CPUParticles3D        # smoke/sparks streaming off a wreck mid-tumble

@onready var entity: Node3D = get_parent()


func _ready() -> void:
	max_health = Tuning.max_health
	health = max_health
	entity.add_to_group("targets")
	_burst = _make_burst()
	add_child(_burst)
	_trail = _make_trail()
	add_child(_trail)


## Damage without control loss. `attacker` (optional) is whoever dealt it —
## remembered briefly so environment deaths inside the window (shoved into a
## wall, staggered into a mesa) still credit the aggressor.
func take_hit(damage: float, attacker: Node = null) -> void:
	if wrecked:
		return
	health -= damage
	if attacker != null and attacker != entity:
		_last_attacker = attacker
		_credit_left = Tuning.kill_credit_window
	health_changed.emit(health)
	# THE hit-feedback chokepoint (2026-07-27): every weapon, ram and wall in the
	# game lands here, so the victim flash / hitmarker / enemy health tag all
	# subscribe once instead of being wired weapon by weapon.
	GameState.damage_dealt.emit(attacker, entity, damage, health <= 0.0)
	if health <= 0.0:
		_die()


## Abduction health yield (3.3, ECONOMY_V2 §5): humans/livestock restore this
## much on the voomp — the ONLY healing in the game. Never revives a wreck.
func heal(amount: float) -> void:
	if wrecked:
		return
	health = minf(health + amount, max_health)
	health_changed.emit(health)


func _physics_process(delta: float) -> void:
	if wrecked:
		_regen_left -= delta  # the world keeps moving; we're just out for a beat
		if _regen_left <= 0.0:
			_regen()
		return
	_credit_left = maxf(_credit_left - delta, 0.0)


func _die() -> void:
	wrecked = true
	_regen_left = Tuning.respawn_delay
	entity.remove_from_group("targets")
	if defer_burst:
		_trail.global_position = entity.global_position
		_trail.emitting = true   # the wreck streams sparks through its tumble
	else:
		explode()
	# kill credit: the killing blow's attacker, or the recent aggressor whose
	# shove/stagger put us into the wall. Suicides and pure terrain deaths
	# credit nobody (GameState ignores unregistered killers like tanks).
	if is_instance_valid(_last_attacker) and _credit_left > 0.0:
		GameState.record_kill(_last_attacker)
	_last_attacker = null
	_credit_left = 0.0
	died.emit()


## The explosion itself. Immediate for anything without a wipeout; saucer
## bodies call it at the END of their tumble (2026-07-27) so the crash reads as
## crash → BANG instead of bang → invisible debris.
func explode() -> void:
	_trail.emitting = false
	_burst.global_position = entity.global_position
	_burst.restart()


## The wreck trail follows the tumbling hull — called from the body's wipeout.
func move_wreck_fx(to: Vector3) -> void:
	_trail.global_position = to


## Saucer roster (Phase 5): the body applies its durability-scaled pool at
## spawn — refill to the new max so a profile lands as a clean full tank.
func set_max_health(value: float) -> void:
	max_health = value
	health = value
	health_changed.emit(health)


func _regen() -> void:
	wrecked = false
	health = max_health
	entity.add_to_group("targets")
	health_changed.emit(health)
	regenerated.emit()


## Explosion burst, code-built like the weapon FX pools (PERFORMANCE.md).
func _make_burst() -> CPUParticles3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.4, 0.4, 0.4)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.6, 0.2)
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 48
	p.lifetime = Tuning.crash_anim_time
	p.spread = 180.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 26.0
	p.gravity = Vector3.ZERO
	p.mesh = mesh
	p.top_level = true  # burst stays at the death point, not glued to the body
	return p


## Wreck trail: sparks shed continuously while a dead saucer tumbles, so the
## wipeout has a smear behind it and you can follow the crash across the sky.
func _make_trail() -> CPUParticles3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.22, 0.22, 0.22)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.5, 0.15)
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 26
	p.lifetime = 0.55
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0.0, -6.0, 0.0)
	p.mesh = mesh
	p.top_level = true  # driven by move_wreck_fx, not parented to the spinning hull
	return p
