extends Node
## Health / wreck / respawn component (LIFTED shape from the donor per LIFT_MAP
## §3c, deathmatch semantics since 3.4). The model: damage never costs control;
## at zero you explode and the world KEEPS RUNNING while the respawn delay
## ticks — no fade-to-black, no game-over screen. Death is REAL now: it scores
## a kill for whoever caused it (2026-07-24 deathmatch ruling) and the body
## relocates on respawn (the parent handles placement via `regenerated`).
## Owns the §5a "targets" group contract for its parent entity: in while
## alive, out while wrecked — missiles stop chasing a corpse and fly straight.
##
## ⚑ AND THE "ufo_targets" CONTRACT ALONGSIDE IT (2026-08-01 user ruling:
## "sometimes homing missiles lock onto ground targets… none of the weapons
## should be targeting anything other than other ufos"). The two groups answer
## two different questions that had been sharing one answer since 1.9:
##   · "targets"     — CAN THIS BE HIT? Damage delivery. A shotgunner is in it,
##                     so a bullet that physically arrives still kills it.
##   · "ufo_targets" — CAN THIS BE ACQUIRED? Aim assist, bullet magnetism,
##                     torpedo homing and the sniper reticle scan THIS one, and
##                     only saucer-class craft are ever in it.
## The old conflation is a relic of 1.9, when tanks and fighter jets shot back
## and "or ground target" was a real clause in AIMING_SPEC §6a. Those were CUT
## in 2026-07-27 ("nothing in the arena shoots you but another saucer"), which
## left exactly one ground member — the shotgunner — quietly stealing torpedo
## locks from the saucer you were actually fighting.
## Membership is: this component's entity (every saucer), plus the two things a
## saucer EMITS that are legitimate marks — drones (drone.gd) and the decoy
## (decoy.gd, whose entire job is baiting a torpedo).
## NO auto-heal (retired at 3.4): health comes ONLY from abducting
## humans/livestock (ECONOMY_V2 §2). heal() is the beam's entry point.

signal died
signal regenerated
signal health_changed(health: float)
## A notch broke (H4, HARVEST_SPEC §5): the saucer falters — tumble, cargo
## dump, recovery to a spawn point, and a PERMANENT quarter off the bar.
## Emitted alongside `died` (the bodies' whole tumble/respawn machinery hangs
## off died/regenerated and is reused unchanged); listeners that care about
## the spill (H5) subscribe here.
signal faltered
## THE RECOVERY BEAM IS STARTING (2026-08-10, user ruling — the respawn is no
## longer a cut). Fires `Tuning.recovery_beam_s` BEFORE `regenerated`, still
## inside the same respawn delay: the body uses it to pick its recovery point,
## put the mothership's beam down on it and start riding the hull to hover
## height, so that when `regenerated` lands the saucer is already there and
## simply takes over. Health, groups and targetability are untouched here —
## this signal is presentation, `regenerated` is still the one that revives.
signal recovering

var health := 0.0
var max_health := 0.0    # the ORIGINAL pool (saucer roster durability scales it, Phase 5) — never shrinks; the notches shrink segment_top()
var wrecked := false

## THE NOTCHED BAR (H4, HARVEST_SPEC §5 — Mike's design): Tuning.notch_count
## notches divide the pool into equal segments. Crossing a notch = a FALTER
## (knockdown: tumble, hold dumped, recovered to a spawn point); the last
## segment draining to zero = ELIMINATION, out of the match. BROKEN NOTCHES
## STAY BROKEN (§5.2): banking heals only to segment_top() — the ship never
## repairs, the match arcs toward fragility, and the shrinking bar is a lives
## counter that needed no lives counter built.
var notches_broken := 0        # 0..notch_count
var eliminated := false        # the fourth segment hit zero — no respawn
var _carry := 0.0              # overflow into the next segment (notch_clamp=false only)

## Wipeout hand-off (2026-07-27): saucer bodies play a tumbling crash BEFORE
## they blow up, so they set this and call explode() when the tumble lands.
## Everything else (decoys, bare dummies) keeps the instant burst.
var defer_burst := false

var _regen_left := 0.0
var _recovering := false       # the beam is already down — one `recovering` per death
## THE DAMAGE LEDGER (2026-07-28 user call — "I did 80% of the damage, then
## another ufo killed it and got credit; it felt unfair"). attacker Node ->
## Vector2(damage, seconds_left). The kill goes to the biggest number here, not
## to whoever happened to land the last shot; each entry expires
## damage_credit_memory_s after that attacker's last hit, so the ledger is
## always "who has been fighting me RECENTLY", and it is wiped on respawn.
var _book := {}
var _burst: CPUParticles3D
var _trail: CPUParticles3D        # smoke/sparks streaming off a wreck mid-tumble

@onready var entity: Node3D = get_parent()


func _ready() -> void:
	max_health = Tuning.max_health
	health = max_health
	entity.add_to_group("targets")
	entity.add_to_group("ufo_targets")   # acquirable — see the header
	_burst = _make_burst()
	add_child(_burst)
	_trail = _make_trail()
	add_child(_trail)


## The un-shrunk pool — the bar's full width; the notch maths runs on this.
func original_max() -> float:
	return max_health


## One segment as a fraction of the pool: 3 notches → quarters.
func _seg_frac() -> float:
	return 1.0 / float(Tuning.notch_count + 1)


## The most health this saucer can hold NOW — banking heals to here, never
## above (§5.2: broken notches stay broken).
func segment_top() -> float:
	return max_health * (1.0 - _seg_frac() * notches_broken)


## The floor of the current segment — where damage CLAMPS (§5.3) and where the
## falter fires. 0 under the last segment: the killing blow always lands there.
func segment_bottom() -> float:
	return maxf(max_health * (1.0 - _seg_frac() * (notches_broken + 1)), 0.0)


## Damage without control loss. `attacker` (optional) is whoever dealt it —
## booked on the ledger so the kill can go to whoever actually did the work,
## and so environment deaths (shoved into a wall, staggered into a mesa) still
## credit the aggressor whose damage is still on the books.
##
## H4: a hit can never carry past a notch (§5.3, RULED "notches clamp for
## now") — health floors at the segment bottom and the falter triggers there.
## Known consequence, accepted: a stray round finishes a segment as well as a
## sniper shot; big weapons are worth spending at the TOP of a segment. The
## overflow rule waits behind `Tuning.notch_clamp = false`: damage then carries
## into the next segment (never two notches in one hit) and the falter respawn
## comes back short by the overflow.
## `weapon` (H6, HARVEST_SPEC §10.3) is the id of what dealt it ("missile",
## "machine_gun", "ram", …, "" = anonymous/terrain) — carried through
## damage_dealt so the hull splatch can wear the WEAPON'S colour. One more
## parameter down the path every weapon already walks, not a new wiring
## pattern.
func take_hit(damage: float, attacker: Node = null, weapon := "") -> void:
	if wrecked:
		return
	var bottom := segment_bottom()
	var floor_hp := bottom
	if not Tuning.notch_clamp:
		floor_hp = maxf(max_health * (1.0 - _seg_frac() * (notches_broken + 2)), 0.0)
	health = maxf(health - damage, floor_hp)
	if attacker != null and attacker != entity and damage > 0.0:
		var entry: Vector2 = _book.get(attacker, Vector2.ZERO)
		# x accumulates their damage; y is refreshed to the full memory on every
		# hit, so staying in the fight keeps your whole contribution alive
		_book[attacker] = Vector2(entry.x + damage, Tuning.damage_credit_memory_s)
	health_changed.emit(health)
	# THE hit-feedback chokepoint (2026-07-27): every weapon, ram and wall in the
	# game lands here, so the victim flash / hitmarker / enemy health tag all
	# subscribe once instead of being wired weapon by weapon.
	GameState.damage_dealt.emit(attacker, entity, damage, health <= 0.0, weapon)
	if health <= bottom:
		_carry = bottom - health          # 0 in clamp mode
		_knockdown(attacker)


## Healing comes from BANKING since H3 (HARVEST_SPEC §4 — the mothership pays
## bank_heal_per_specimen per upload; abduction itself heals nothing). Still
## the ONLY healing in the game; the mechanism is unchanged, the caller moved
## from the tractor beam to mothership_bank. Never revives a wreck.
func heal(amount: float) -> void:
	if wrecked:
		return
	# clamps to segment_top(), never max_health (H4 §5.2): a broken notch is a
	# permanent quarter — a well-fed saucer can never heal back above one and
	# claim the segment back for free
	health = minf(health + amount, segment_top())
	health_changed.emit(health)


func _physics_process(delta: float) -> void:
	if wrecked:
		if eliminated:
			return   # out of the match (H4) — the corpse never respawns
		_regen_left -= delta  # the world keeps moving; we're just out for a beat
		# the last stretch of the downtime is the ride back in, not more waiting
		if not _recovering and _regen_left <= Tuning.recovery_beam_s:
			_recovering = true
			recovering.emit()
		if _regen_left <= 0.0:
			_regen()
		return
	_age_book(delta)


## Entries expire damage_credit_memory_s after their attacker's last hit. A
## handful of attackers at most, so this is nothing per frame.
func _age_book(delta: float) -> void:
	if _book.is_empty():
		return
	var stale: Array = []
	for a in _book:
		var e: Vector2 = _book[a]
		e.y -= delta
		if e.y <= 0.0 or not is_instance_valid(a):
			stale.append(a)
		else:
			_book[a] = e
	for a in stale:
		_book.erase(a)


## THE KNOCKDOWN (H4 — one path, two exits): crossing a notch is a FALTER
## (tumble, hold dumped, respawn at the top of a shorter bar); the last
## segment hitting zero is ELIMINATION (the corpse never respawns — out of
## the match). Both play the existing tumble via `died`, both credit kills
## (combat pays out per knockdown, §6.2 — that is what makes fighting
## continuously profitable instead of a gamble on one payoff).
func _knockdown(killer: Node) -> void:
	wrecked = true
	_recovering = false
	entity.remove_from_group("targets")
	entity.remove_from_group("ufo_targets")
	if notches_broken < Tuning.notch_count:
		notches_broken += 1
		_regen_left = Tuning.respawn_delay
	else:
		eliminated = true
	# the WHOLE hold spills at the crash site (§5.4/H5) — the tractor beam's
	# died-handler dumps it and spawns the drops, so nothing is zeroed here
	if defer_burst:
		_trail.global_position = entity.global_position
		_trail.emitting = true   # the wreck streams sparks through its tumble
		# the dying-engine sputter (2026-08-01 sound punch-up): the crash now
		# reads engine failure → fall → BANG instead of silence → BANG
		Sfx.play("wreck_fall", entity.global_position)
	else:
		explode()
	# EVERY saucer that did real work on this life gets the kill (2026-07-28,
	# third pass — see _credited). Suicides and pure terrain deaths still credit
	# nobody, and GameState ignores unregistered killers.
	for c in _credited(killer):
		GameState.record_kill(c, entity, c == killer)  # the flag is "did YOU finish it"
	_book.clear()
	# re-announce with the notch now broken: saucer_damage ladders off notches
	# (H4 §5.1), and the wreck should tumble already WEARING its new state
	health_changed.emit(health)
	if not eliminated:
		faltered.emit()
	died.emit()
	if eliminated:
		GameState.notify_elimination(entity)


## WHO GETS THE KILL — and the answer is "everyone who earned it".
##
## Two user reports, a month apart, both about the same swap: losing a kill you
## had done 80% of the work for, and then losing a kill you had personally
## finished with a sniper shot. Killing-blow credit produces the first;
## most-damage credit produces the second. There is no way to order ONE winner
## that doesn't hand somebody an unfair loss, because both players genuinely
## earned it — so nobody is ordered any more. The kill is SHARED:
##   · the FINISHER always scores (you pulled the trigger, you saw it die);
##   · so does every other attacker on the ledger who dealt at least
##     kill_credit_share of the damage that killed it.
## Kills stay the ONE number on the board (CLAUDE.md §5) — this doesn't add an
## assist currency, it just stops the board taking a kill away from one player to
## give it to another. Chip damage still buys nothing: 25% of a life is a real
## fight, and the ledger has already forgotten anyone who left it 10s ago.
func _credited(killer: Node) -> Array:
	var out: Array = []
	var total := 0.0
	for a in _book:
		if is_instance_valid(a):
			total += _book[a].x
	if total <= 0.0:
		return out
	var bar: float = total * Tuning.kill_credit_share
	for a in _book:
		if not is_instance_valid(a):
			continue
		if a == killer or _book[a].x >= bar:
			out.append(a)
	# a killer who is somehow NOT on the books (a shove with no damage of its
	# own) still finished it — but only if it dealt something at some point,
	# which is exactly what being absent from the ledger rules out. So: nothing.
	return out


## The explosion itself. Immediate for anything without a wipeout; saucer
## bodies call it at the END of their tumble (2026-07-27) so the crash reads as
## crash → BANG instead of bang → invisible debris.
func explode() -> void:
	_trail.emitting = false
	_burst.global_position = entity.global_position
	_burst.restart()
	Sfx.play("boom", entity.global_position)  # THE bang — every Health death lands here
	# ...and so, for the same reason, does the shake (JUICE §4.2/§5 "kill/saucer
	# death"). It hangs off the BURST, not off the lethal hit: a saucer dies, then
	# tumbles for wreck_tumble_s, then explodes — and the bang is the moment the
	# world is allowed to react. Distance-attenuated, so a wreck across the arena
	# is felt as nothing.
	Juice.boom(entity.global_position, Tuning.shake_death_trauma)


## The wreck trail follows the tumbling hull — called from the body's wipeout.
func move_wreck_fx(to: Vector3) -> void:
	_trail.global_position = to


## Saucer roster (Phase 5): the body applies its durability-scaled pool at
## spawn — refill to the new max so a profile lands as a clean full tank.
## A fresh profile is a fresh SHIP: the notch ladder resets with it.
func set_max_health(value: float) -> void:
	max_health = value
	notches_broken = 0
	eliminated = false
	_carry = 0.0
	health = value
	health_changed.emit(health)


## Recovery from a falter (H4): back at the TOP of the new, shorter bar
## (§5.4, assumed — no arbitrary partial-health number to tune). Under the
## overflow rule the carried damage comes off the top.
func _regen() -> void:
	wrecked = false
	_recovering = false
	health = maxf(segment_top() - _carry, segment_bottom() + 1.0)
	_carry = 0.0
	entity.add_to_group("targets")
	entity.add_to_group("ufo_targets")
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
