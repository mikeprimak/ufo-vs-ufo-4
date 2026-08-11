extends Node
## Sniper laser (4.3 — WEAPONS_SPEC §2.5): the long-range weapon — an aim test
## converted into a COMMITMENT test. Tap RB to start: the camera goes to the
## zoomed scope view (the game's ONE approved camera exception — the chase cam
## reads is_charging()), movement drops to ~40%, and a thin telegraph beam
## paints whoever you're pointing at for the whole countdown (visible to
## everyone — that warning is what makes the weapon fair). Tap again to cancel,
## weapon retained. At zero it fires AUTOMATICALLY. One script serves player and
## rival: the rival brain calls try_fire(enemy) instead of tapping.
##
## 2026-07-27 USER REWORK — THE RETICLE IS THE WEAPON:
##  · The scope aperture (drawn by sniper_scope.gd) IS the hit test. Anyone
##    inside it reads as TARGETED; at zero, whoever is inside it takes the shot.
##    Outside it, the shot fires along the facing and MISSES — more honest and
##    more dramatic than fizzling (§2.5). Since 2026-07-28 that aperture is a
##    narrow circle for BEARING inside a tall vertical slot for ELEVATION —
##    see _best_in_reticle for why the two axes are priced differently.
##  · The target is re-evaluated LIVE, every tick, instead of being captured
##    once at the start. What the scope shows you is what the shot will do.
##  · 2 seconds, not 3 (Tuning.sniper_charge_s), shown as a ring around the
##    reticle rather than a 3-2-1 numeral.
##  · 33% of a health pool, not 100% (Tuning.sniper_damage 150 → 50). It is a
##    heavy hit now, not a delete.
## A shield still absorbs the hit and pops (missile-class rule).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const TELEGRAPH_ALPHA := 0.6
const MUZZLE_OFFSET := 2.0

var _charge_t := 0.0          # > 0 = charging, counts down to the shot
var _target: Node3D = null    # whoever is in the reticle RIGHT NOW — re-read every tick
var _toggle_queued := false
var _flash_t := 0.0
var _hold_t := 0.0            # > 0 = the post-shot camera follow-through (see camera_hold)
var _shot_hit := false        # did the last shot connect? The scope's "HIT!" reads this (2026-07-31)
var _aim_point := Vector3.ZERO  # where the shot currently lands — the scope's reticle height
var _tinted := false          # identity paint (2026-07-27) — applied on first charge

var _telegraph: MeshInstance3D
var _telegraph_mat: StandardMaterial3D
var _flash: MeshInstance3D
var _flash_mat: StandardMaterial3D
var _burst: CPUParticles3D
var _burst_mat: StandardMaterial3D

@onready var body: CharacterBody3D = get_parent()
@onready var _slots: Node = get_parent().get_node("ItemSlots")
@onready var _aim: Node = get_parent().get_node_or_null("AimSystem")


func _ready() -> void:
	# telegraph: one thin unshaded beam, retinted for the fire flash — both
	# code-built like every FX (PERFORMANCE.md, zero lights)
	_telegraph_mat = StandardMaterial3D.new()
	_telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_mat.albedo_color = Color(1.0, 0.15, 0.15, TELEGRAPH_ALPHA)
	_telegraph = _make_beam(_telegraph_mat, 0.06)
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_mat.albedo_color = Color(1.0, 0.4, 0.3, 0.0)
	_flash = _make_beam(_flash_mat, 0.3)

	var burst_mesh := BoxMesh.new()
	burst_mesh.size = Vector3(0.35, 0.35, 0.35)
	_burst_mat = StandardMaterial3D.new()
	_burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_mat.albedo_color = Color(1.0, 0.35, 0.25)
	burst_mesh.material = _burst_mat
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.amount = 40
	_burst.lifetime = 0.5
	_burst.spread = 180.0
	_burst.initial_velocity_min = 14.0
	_burst.initial_velocity_max = 34.0
	_burst.gravity = Vector3.ZERO
	_burst.mesh = burst_mesh
	_burst.top_level = true
	add_child(_burst)
	# the on-screen 3-2-1 numeral is GONE (2026-07-27): the scope's countdown
	# ring around the reticle is the timer now — see sniper_scope.gd
	GameState.damage_dealt.connect(_on_damage)


## ⚑ TAKING A HIT BREAKS THE FOCUS (2026-08-01 user ruling: "someone in sniper
## rifle focus who takes damage should lose focus").
##
## The sniper is the game's one COMMITMENT weapon — two seconds of ~40% speed,
## with a beam painting your victim the whole time so they can see it coming
## (§2.5's fairness). Until now the only things that could end that commitment
## early were your own trigger, an EMP and death, which meant the telegraph's
## counter-play was incomplete: the victim (or anyone else who noticed the line)
## could pour fire into the sniper and it changed nothing — they ate the chip
## damage and fired on schedule. Now any damage at all drops the charge, so
## interrupting a sniper is a real answer to being painted by one, and standing
## still for two seconds in the open costs what it looks like it should.
##
## The weapon is RETAINED, exactly like a tap-cancel: you lose the two seconds,
## not the round. It hangs off `GameState.damage_dealt` because that is where ALL
## hit feedback hangs (CLAUDE.md) — this needs no knowledge of what hit us, and
## wiring it weapon-by-weapon is the thing that rule exists to prevent.
func _on_damage(_attacker: Node, victim: Node, amount: float, _lethal: bool,
		_weapon := "") -> void:
	if _charge_t <= 0.0 or victim != body or amount <= 0.0:
		return
	_cancel()


func _make_beam(mat: StandardMaterial3D, width: float) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, width, 1.0)
	mesh.material = mat
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.top_level = true
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


func _process(delta: float) -> void:
	_hold_t = maxf(_hold_t - delta, 0.0)
	if _flash_t > 0.0:
		_flash_t = maxf(_flash_t - delta, 0.0)
		_flash_mat.albedo_color.a = 0.9 * (_flash_t / maxf(Tuning.sniper_flash_s, 0.001))
		_flash.visible = _flash_t > 0.0
	# tap-to-start / tap-to-cancel (§2.5): one button, toggled
	if body.is_in_group("player") and Input.is_action_just_pressed("fire_gun") \
			and (_charge_t > 0.0 or _slots.offensive_is("sniper")):
		_toggle_queued = true


func _physics_process(delta: float) -> void:
	var toggle := _toggle_queued
	_toggle_queued = false

	if _charge_t <= 0.0:
		if toggle and _slots.offensive_is("sniper") and not body.is_wrecked() \
				and not _stunned():
			_start(_aim.highlighted_target if _aim else null)
		return

	# charging — the commitment window
	if toggle:
		_cancel()  # weapon retained (§2.5)
		return
	if body.is_wrecked() or not _slots.offensive_is("sniper") or _stunned():
		_cancel()  # died, EMP'd, or the slot emptied mid-charge
		return
	_charge_t -= delta
	# LIVE reticle (2026-07-27): whoever is inside the scope circle right now is
	# the target — painted by the telegraph, shown as TARGETED by the scope HUD,
	# and hit if they're still there at zero. No captured lock, no lock-on state.
	_target = _best_in_reticle()
	_update_telegraph()
	if _charge_t <= 0.0:
		_fire()


## Rival brain entry: start the 3-2-1 on this enemy. The brain keeps facing
## it; mesas breaking LOS are the counter — the shot fires anyway and misses.
func try_fire(target: Node3D) -> void:
	if _charge_t <= 0.0 and _slots.offensive_is("sniper") and not body.is_wrecked():
		_start(target)


## Movement/turn hooks (player_ufo + rival_ufo) key off this. It ends at the
## SHOT — you get your speed and your turn rate back the instant the trigger
## goes, which is the half of the commitment the weapon is actually pricing.
func is_charging() -> bool:
	return _charge_t > 0.0


## THE CAMERA's version of the same question, and it deliberately answers `true`
## for a little longer (2026-07-29 user report: "I do not see the shot very well
## because it fires as my camera is switching from zoomed sniper mode back to
## normal"). It was literally true: _fire() dropped is_charging() to false in the
## same frame it drew the beam, so the 0.2s blend-out and the beam flash ran
## together and the one thing you spent two seconds buying was smeared across a
## moving camera. The zoom now stays put for sniper_shot_hold_s AFTER the shot —
## a follow-through, not a longer commitment: nothing about your control is held,
## and a CANCEL still snaps straight back (there was no shot to watch).
func camera_hold() -> bool:
	return _charge_t > 0.0 or _hold_t > 0.0


## Where the shot lands right now — the target if one is in the reticle, else
## whatever the aim line runs into. The scope reads this to put its reticle at
## the shot's HEIGHT (sniper_scope.gd), the same contract the machine gun's
## crosshair has had since 2026-07-26. Refreshed by _update_telegraph, so it
## costs nothing extra: the telegraph already had to cast that ray.
func aim_point() -> Vector3:
	return _aim_point


## Scope HUD contract (sniper_scope.gd, player only): how much of the countdown
## is left (1 → 0) and who is currently inside the circle. Nothing else in the
## game gets a target readout — this is the scope, and AIMING_SPEC §4's assist
## layer stays invisible everywhere outside it.
func charge_frac() -> float:
	return clampf(_charge_t / maxf(Tuning.sniper_charge_s, 0.001), 0.0, 1.0)


func scope_target() -> Node3D:
	return _target if is_instance_valid(_target) else null


## Did the last shot actually damage someone? Read by the scope during the
## post-shot camera hold — the "HIT!" callout (2026-07-31 user ask).
func shot_hit() -> bool:
	return _shot_hit


func _stunned() -> bool:
	return body.has_method("is_stunned") and body.is_stunned()


func _start(target: Node3D) -> void:
	if not _tinted:
		# H6 (HARVEST_SPEC §10): the telegraph is SNIPER PURPLE for every
		# shooter. Purple painting you now means exactly one thing — "a sniper
		# is charging on you, interrupt it or break LOS" — which is the
		# dodge-or-eat answer the weapon-colour system exists to give. The
		# three-second warning (§2.5's fairness) is unchanged.
		_tinted = true
		var c := ArtPipeline.weapon_color("sniper")
		_telegraph_mat.albedo_color = Color(c.r, c.g, c.b, TELEGRAPH_ALPHA)
		_flash_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)
		_burst_mat.albedo_color = c.lerp(Color(1, 1, 1), 0.45)
	_charge_t = Tuning.sniper_charge_s
	# the assist mark seeds the paint for frame one; from the next tick the
	# reticle re-decides for itself (see _physics_process)
	_target = target
	_update_telegraph()


func _cancel() -> void:
	_charge_t = 0.0
	_hold_t = 0.0    # nothing was fired, so there is nothing to follow through on
	_target = null
	_telegraph.visible = false


## The mandatory telegraph (§2.5): the thin beam TRACKS the captured target
## (that pointing-at-you line is the victim's warning), stopped by whatever
## geometry it hits — when the victim breaks LOS the beam visibly splashes on
## the cover. With no target it paints along the facing.
func _update_telegraph() -> void:
	var from := _muzzle()
	var dir := _fwd()
	if is_instance_valid(_target) and _target.is_in_group("ufo_targets"):
		var to_t := _target.global_position - from
		if to_t.length() > 0.5:
			dir = to_t.normalized()
	var end := from + dir * Tuning.sniper_range
	var query := PhysicsRayQueryParameters3D.create(from, end, 0xFFFFFFFF, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		end = hit.position
	_aim_point = end          # the scope's reticle height rides this (aim_point())
	_stretch(_telegraph, from, end)
	_telegraph.visible = true
	# the last second burns brighter — the victim's final warning
	_telegraph_mat.albedo_color.a = TELEGRAPH_ALPHA + 0.3 * (1.0 - _charge_t / Tuning.sniper_charge_s)


## Zero. THE JUDGEMENT IS THE RETICLE (2026-07-27 rework): whoever is inside the
## scope circle with LOS at this instant takes the hit — the same test that was
## showing them as TARGETED a frame ago, so the shot never surprises you. Nobody
## in the circle → the weapon fires along the FACING and misses, though anything
## standing in that line is honestly hit (a straight laser is a straight laser).
## A shield absorbs it and pops (missile-class rule).
func _fire() -> void:
	_slots.consume_offensive()
	_telegraph.visible = false
	_shot_hit = false
	var from := _muzzle()
	Sfx.play("sniper", from)
	# JUICE §5, "weapon fire → tiny shake (big weapons)" — and this is the ONLY
	# weapon that gets one. It is recoil, not a world event, so it is trauma
	# straight up rather than a positional boom, and it is gated to the player:
	# a rival's sniper going off 200u away is not your camera's business.
	if body.is_in_group("player"):
		Juice.add_trauma(Tuning.shake_sniper_trauma)
	var dir := _fwd()
	var end := from + dir * Tuning.sniper_range

	_target = _best_in_reticle()
	if _target != null:
		end = _target.global_position
		_impact(_target, end)
	else:
		var query := PhysicsRayQueryParameters3D.create(from, end, 0xFFFFFFFF, [body.get_rid()])
		var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
		if hit:
			end = hit.position
			var node := hit.collider as Node
			if node and node.is_in_group("targets") and node.has_method("take_hit"):
				_impact(node, end)  # a bystander in the beam line gets the beam

	_stretch(_flash, from, end)
	_flash_t = Tuning.sniper_flash_s
	_flash.visible = true
	_burst.global_position = end
	_burst.restart()
	_charge_t = 0.0
	# the camera stays down the barrel for a beat so the beam and the burst play
	# in the scope view instead of across a blend-out (see camera_hold)
	_hold_t = Tuning.sniper_shot_hold_s
	_target = null


func _impact(target: Node, at: Vector3) -> void:
	if target.has_method("missile_blocked") and target.missile_blocked():
		return  # the bubble ate the biggest hit in the game — and popped
	target.take_hit(Tuning.sniper_damage, body, "sniper")  # kill credit (3.4)
	_shot_hit = true  # damage actually landed — the scope's "HIT!" fires off this


## WHO IS IN THE SCOPE — two separate tests since 2026-07-28, because the two
## axes are not the same job (user: "the sniper should flow up/down to meet
## targets that are not on your exact horizontal aim line; the machine gun
## already does this").
##   · BEARING — the horizontal angle off the facing, against
##     sniper_hold_cone_deg. This is the skill test and it is untouched: it is
##     exactly the half-angle sniper_scope.gd draws the circle at.
##   · ELEVATION — a far wider window (weapon_elev_cone_deg), because facing has
##     no vertical axis to aim WITH. AIMING_SPEC §4 has always said elevation to
##     the mark is automatic; the sniper was the one weapon testing height as if
##     the player could do something about it, which made a dead-centre shot at a
##     rival hovering slightly low simply miss for no reason you could see.
## The scope draws the whole window — the circle plus the vertical rails — so
## this stays "what you see is the hit test" in both directions. Cover still wins
## outright (the LOS ray), a cloaked saucer is not in the scope at all (4.4), and
## nearest-to-centre HORIZONTALLY wins ties: the circle is still the aim.
func _best_in_reticle() -> Node3D:
	var from := body.global_position
	var fwd := _fwd()
	var cone := deg_to_rad(Tuning.sniper_hold_cone_deg)
	var elev_cone := deg_to_rad(Tuning.weapon_elev_cone_deg)
	var best: Node3D = null
	var best_bearing := cone
	# "ufo_targets" since 2026-08-01 (see health.gd's group header): the reticle
	# is an acquisition test, so it sees saucer-class craft only. A bystander
	# standing in the beam LINE is still hit — that path is unchanged, and a
	# straight laser is a straight laser.
	for t in get_tree().get_nodes_in_group("ufo_targets"):
		if not is_instance_valid(t):
			continue
		var t3 := t as Node3D
		if t3 == null or t3 == body:
			continue
		if t3.get("owner_body") == body:
			continue  # our own drones buzz the nose — they are not the shot
		if t3.has_method("is_wrecked") and t3.is_wrecked():
			continue
		if t3.has_method("is_cloaked") and t3.is_cloaked():
			continue
		var to_t := t3.global_position - from
		var dist := to_t.length()
		if dist < 0.5 or dist > Tuning.sniper_range:
			continue
		var dir := to_t / dist
		var flat := Vector3(dir.x, 0.0, dir.z)
		if flat.length() < 0.001:
			continue  # directly overhead: no bearing to speak of
		var bearing := fwd.angle_to(flat.normalized())
		# INCLUSIVE ACQUIRE (2026-07-31 user call: "if a ufo is just a bit inside
		# ur reticle it is acquired"): credit the hull's own angular size toward
		# the cone test, so a saucer whose EDGE overlaps the circle is targeted —
		# not only one whose centre crossed it. Slack scales with distance for free.
		bearing = maxf(bearing
				- atan(_hull_radius(t3) / dist) * Tuning.sniper_acquire_slack, 0.0)
		if bearing >= best_bearing:
			continue
		if absf(asin(clampf(dir.y, -1.0, 1.0))) >= elev_cone:
			continue
		if not _clear_los(t3):
			continue  # cover beats the sniper, every time
		best = t3
		best_bearing = bearing
	return best


## Approximate hull radius for the acquire slack — the same 1.75u base disc the
## hit-flash shell uses, scaled by the profile's Visual scale (a Mothership is a
## genuinely bigger thing to have inside your reticle than a drone).
func _hull_radius(t: Node3D) -> float:
	var visual := t.get_node_or_null("Visual")
	return 1.75 * (visual.scale.x if visual != null else 1.0)


func _clear_los(target: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			body.global_position, target.global_position, 0xFFFFFFFF, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target


func _muzzle() -> Vector3:
	return body.global_position + _fwd() * MUZZLE_OFFSET


func _fwd() -> Vector3:
	var f := -body.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _stretch(beam: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var span := to - from
	var length := span.length()
	if length < 0.1:
		beam.visible = false
		return
	beam.global_position = from + span * 0.5
	var up := Vector3.UP if absf(span.normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	beam.look_at(to, up)
	beam.scale = Vector3(1.0, 1.0, length)
