extends Node
## Health / wreck / regen component (LIFTED from the donor per LIFT_MAP §3c —
## its best structural idea). The model: damage never costs control; at zero
## you explode and the world KEEPS RUNNING while a downtime ticks — no
## fade-to-black, no game-over. The cost of dying is time (GAME_SPEC §10).
## Owns the §5a "targets" group contract for its parent entity: in while
## alive, out while wrecked — missiles stop chasing a corpse and fly straight.
## New at 1.6: auto-heal after heal_delay without damage (no repair economy).
## A component (not inlined like the donor) so rivals reuse it at 1.8.

signal died
signal regenerated
signal health_changed(health: float)

var health := 0.0
var wrecked := false

var _regen_left := 0.0
var _heal_wait := 0.0
var _burst: CPUParticles3D

@onready var entity: Node3D = get_parent()


func _ready() -> void:
	health = Tuning.max_health
	entity.add_to_group("targets")
	_burst = _make_burst()
	add_child(_burst)


## Damage without control loss. The donor also taxed forward speed here —
## racer semantics, NOT ported (LIFT_MAP §1): on a dual-stick a speed dip
## reads as sluggishness. Hit weight comes from missile stagger at 1.7.
func take_hit(damage: float) -> void:
	if wrecked:
		return
	health -= damage
	_heal_wait = Tuning.heal_delay
	health_changed.emit(health)
	if health <= 0.0:
		_die()


## Abduction health yield (3.3, ECONOMY_V2 §5): humans/livestock restore this
## much on the voomp — the only healing that will remain once auto-heal
## retires at 3.4. Never revives a wreck.
func heal(amount: float) -> void:
	if wrecked:
		return
	health = minf(health + amount, Tuning.max_health)
	health_changed.emit(health)


func _physics_process(delta: float) -> void:
	if wrecked:
		_regen_left -= delta  # the world keeps moving; we're just out for a beat
		if _regen_left <= 0.0:
			_regen()
		return
	if health < Tuning.max_health:
		if _heal_wait > 0.0:
			_heal_wait = maxf(_heal_wait - delta, 0.0)
		else:
			health = minf(health + Tuning.heal_rate * delta, Tuning.max_health)
			health_changed.emit(health)


func _die() -> void:
	wrecked = true
	_regen_left = Tuning.regen_downtime
	entity.remove_from_group("targets")
	_burst.global_position = entity.global_position
	_burst.restart()
	died.emit()


func _regen() -> void:
	wrecked = false
	health = Tuning.max_health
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
