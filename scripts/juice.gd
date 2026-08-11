extends Node
## THE JUICE BUS (JUICE_SPEC §4.2 + §4.3) — camera shake and hit-stop, the two
## techniques on that spec's list the game had none of.
##
## ⚑ §2 IS THE GOVERNOR AND IT IS WHY THIS FILE IS SMALL: "when juice and clarity
## conflict, clarity wins — juice PUNCTUATES key moments, it does not FILL every
## frame." So neither effect is available to every event that could plausibly ask
## for one. Shake fires on damage YOU take, on explosions near you, and on your
## own biggest shot; hit-stop fires on exactly two things in the whole game (a
## kill you finished, and your own death), because a freeze that happens often is
## just a frame-rate problem.
##
## It is an AUTOLOAD for the same reason GameState is: the events that feed it
## (damage, kills) are match-level, and the thing that consumes it (the chase
## camera) is a node in a scene that gets freed and rebuilt. Nothing subscribes
## to a weapon here — shake hangs off `GameState.damage_dealt` and
## `GameState.kill_scored`, the two signals every damage source and every kill in
## the game already passes through (CLAUDE.md: "never wire feedback weapon-by-
## weapon"). The three explicit `boom()` / `add_trauma()` call sites that exist
## are for things NO signal reports — an explosion that MISSED you, and the
## recoil of your own sniper — and they are deliberately the only ones.
##
## Cost: one FastNoiseLite sampled twice a frame while trauma is above zero, and
## one float compare while it is not. Nothing is allocated per event, nothing is
## drawn, and there is no full-screen pass anywhere in here (PERFORMANCE.md).

## Trauma model (the standard one): events ADD trauma, trauma decays on its own,
## and the applied angle is trauma SQUARED. The square is what keeps this
## restrained without extra dials — a half-trauma bump lands at a quarter of the
## angle, so chip damage is a twitch and a mine is a wallop, off one number.
var _trauma := 0.0
var _t := 0.0                     # noise clock
var _noise: FastNoiseLite
var _listener: Node3D             # the chase camera, for distance falloff
var _stop_until_ms := 0           # hit-stop deadline, REAL milliseconds


func _ready() -> void:
	# the hit-stop has to be able to end itself while the tree is paused —
	# otherwise pausing inside the freeze leaves Engine.time_scale stuck at 0.05
	process_mode = Node.PROCESS_MODE_ALWAYS
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0        # the SPEED lives in the clock, not here
	GameState.damage_dealt.connect(_on_damage)
	GameState.kill_scored.connect(_on_kill)


## The chase camera announces itself so booms can be attenuated by distance.
## No listener (a test scene with no player camera) = no positional shake at all,
## which is correct: there is nothing to shake.
func set_listener(cam: Node3D) -> void:
	_listener = cam


func reset() -> void:
	_trauma = 0.0
	_stop_until_ms = 0
	_listener = null            # it points into the scene that is being freed
	Engine.time_scale = 1.0


## ---- Shake --------------------------------------------------------------

func add_trauma(amount: float) -> void:
	if not Tuning.shake_enabled:
		return
	_trauma = minf(_trauma + amount, 1.0)


## A bang at a place in the world. Trauma falls off LINEARLY to nothing at
## shake_falloff_range, so a wreck across the arena is felt as nothing and the
## same explosion at your hull is felt in full — the attenuation is the whole
## reason this takes a position instead of just a number.
func boom(at: Vector3, strength: float) -> void:
	if not Tuning.shake_enabled or _listener == null or not is_instance_valid(_listener):
		return
	var d := _listener.global_position.distance_to(at)
	var k := 1.0 - clampf(d / maxf(Tuning.shake_falloff_range, 0.001), 0.0, 1.0)
	if k <= 0.0:
		return
	add_trauma(strength * k)


## PITCH AND YAW ONLY, IN RADIANS — never roll. chase_camera.gd's contract is
## "no roll, ever: the horizon stays flat", and a tilting horizon is exactly the
## kind of thing §2 says loses to clarity when the two disagree. Two axes read as
## an impact just as well; the third only reads as nausea.
func shake_angles() -> Vector2:
	if _trauma <= 0.0:
		return Vector2.ZERO
	var amp: float = _trauma * _trauma * deg_to_rad(Tuning.shake_max_deg)
	var u: float = _t * Tuning.shake_freq
	return Vector2(_noise.get_noise_2d(u, 0.0), _noise.get_noise_2d(u, 137.0)) * amp


func _process(delta: float) -> void:
	# real-time deadline: _process delta is itself scaled by Engine.time_scale,
	# so counting the freeze in delta would make the freeze count its own slowdown
	if _stop_until_ms > 0 and Time.get_ticks_msec() >= _stop_until_ms:
		_stop_until_ms = 0
		Engine.time_scale = 1.0
	if _trauma <= 0.0:
		return
	# scaled delta on purpose: during a hit-stop the shake HOLDS and then releases
	# with the world, instead of shaking itself out behind a frozen picture
	_t += delta
	_trauma = maxf(_trauma - Tuning.shake_decay * delta, 0.0)


## ---- Hit-stop -----------------------------------------------------------

## §4.3: "on BIG hits only… reserve for big moments so it stays special."
## Longest pending stop wins; a second call inside a freeze never extends it into
## a stutter. Audio is NOT time-scaled in Godot, so the bang plays at full speed
## over the frozen frame — which is the entire effect.
func hit_stop(seconds: float) -> void:
	if not Tuning.hit_stop_enabled or seconds <= 0.0:
		return
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	if until <= _stop_until_ms:
		return
	_stop_until_ms = until
	Engine.time_scale = Tuning.hit_stop_scale


## ---- The two hubs -------------------------------------------------------

## Damage YOU take shakes the camera, sized by the hit off the same curve the
## hull splatch uses (hit_flash_full_damage) so the two feedbacks agree about how
## hard you were hit. Damage you DEAL gets nothing — the splatch on their hull and
## the hitmarker on your crosshair already report it, and shaking the camera every
## machine-gun tick is the "juicy everywhere" failure §2 names.
func _on_damage(_attacker: Node, victim: Node, amount: float, lethal: bool,
		_weapon := "") -> void:
	if victim == null or not victim.is_in_group("player"):
		return
	var k := clampf(amount / maxf(Tuning.shake_hit_full_damage, 0.001), 0.0, 1.0)
	add_trauma(lerpf(Tuning.shake_hit_min_trauma, Tuning.shake_hit_trauma, k))
	if lethal:
		hit_stop(Tuning.hit_stop_s)   # your own death — the other big moment


## §6.3: kills are the emotional peak. FINISHER ONLY — a contribution kill is
## credit for a wreck you may not have been looking at (CLAUDE.md), and freezing
## the game for something off screen reads as a hitch, not a punch.
func _on_kill(killer: Node, _victim: Node, finisher: bool) -> void:
	if not finisher or killer == null or not killer.is_in_group("player"):
		return
	hit_stop(Tuning.hit_stop_s)
