extends Node3D
## Auto tractor beam — brawler pivot (ABDUCTION_ECONOMY_SPEC_V2 §1/§4).
## AUTOMATIC, no button, NO DWELL: flying over anything abductable fires the
## beam instantly at ANY speed — capture is immediate, then the object is drawn
## up into the hull over ~beam_transit_time (~1s). That in-transit second is
## LOAD-BEARING: it is the abduction swipe's steal window (WEAPONS_SPEC §4,
## detected + resolved in this script — see _try_swipe). The beam visual is
## transient — lit only while something is in transit, so it reads as an
## event, not a state.
## Abductables opt in via the "abductable" group (most of the world is NOT).

const ArtPipeline := preload("res://scripts/art_pipeline.gd")
const HUMAN_SCENE := preload("res://scenes/ground/human.tscn")
const SCIENTIST_SCENE := preload("res://scenes/ground/scientist.tscn")
const RAY_DOWN := 120.0       # ground probe for beam length (same span as the player's)
const CONE_TOP_FRAC := 0.2    # beam mouth radius as a fraction of the capture radius
const DROP_RING_MIN := 3.0    # dropped humans scatter this far around the wreck...
const DROP_RING_MAX := 7.0    # ...to this far — spread out, grabbable again

var _transit: Array[Node3D] = []  # objects currently in transit (beam stays lit; the swipe's loot)
var _pending_thief: Node3D = null # inbound swiper we've committed the dive-under for
var _pulse := 0.0             # flash on capture, on each completed voomp, and on a swipe, decays fast

var _cone: MeshInstance3D
var _cone_mat: StandardMaterial3D
var _hum: AudioStreamPlayer3D = null  # the sustained abduction sound (see _update_hum)
var _hum_gain := 0.0                  # 0..1 eased — no clicks at either end
var _hum_pitch := 0.0                 # base pitch rolled for THIS beam; 0 = none rolled yet

@onready var player: CharacterBody3D = get_parent()
# null on rivals — they consume vehicles without gaining items until the
# economy-aware AI lands at 3.6 (denial-by-eating is legitimate meanwhile)
@onready var _slots: Node = get_node_or_null("../ItemSlots")
# the Harvest's hold (H1) — humans/livestock ride here instead of healing.
# Null on a decoy, which then just eats them cosmetically, as it always did.
@onready var _cargo: Node = get_node_or_null("../CargoHold")
# star mode makes our catch unstealable (see _try_swipe). Null on a decoy, which
# has a beam but no items — such a body is simply never immune.
@onready var _boost: Node = get_node_or_null("../SpeedBoostItem")


func _ready() -> void:
	# unit cone built in code, staged per-frame by scale + alpha — one unshaded
	# transparent mesh, no lights (PERFORMANCE.md)
	_cone_mat = StandardMaterial3D.new()
	_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# 2026-07-27 USER RULING (supersedes ART_DIRECTION_SPEC §4.5's reserved acid
	# #4DFFC3): the beam is the OWNER'S identity colour, like everything else a
	# saucer emits — so a beam lit up across the map names its owner, which is
	# exactly what the swipe wants you to know before you dive for it. The tint
	# is set below, after GameState.register — that call is what fixes the index.
	_cone_mat.albedo_color = Color(1, 1, 1, 0.0)
	var mesh := CylinderMesh.new()
	mesh.top_radius = CONE_TOP_FRAC
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.material = _cone_mat
	_cone = MeshInstance3D.new()
	_cone.mesh = mesh
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.visible = false
	add_child(_cone)
	if player.is_queued_for_deletion():
		return  # dev_no_rivals: the owner freed itself at _enter_tree — never register a ghost
	get_node("../Health").died.connect(_on_died)
	GameState.register(player)  # show every saucer on the scoreboard from t=0
	var c := ArtPipeline.color_for_combatant(player)
	_cone_mat.albedo_color = Color(c.r, c.g, c.b, 0.0)


func _physics_process(delta: float) -> void:
	_update_hum(delta)  # above the wreck gate so a death fades the hum instead of freezing it
	if player.is_wrecked() \
			or (player.has_method("is_stunned") and player.is_stunned()):
		# beam is dead too (wreck or EMP); risers already in flight finish on their own
		_cone.visible = false
		return
	_pulse = maxf(_pulse - delta * 4.0, 0.0)
	for obj in _find_captures():
		_grab(obj)
	# mid-dive our own catch can't be taken (we're below the plane) and we run
	# no swipe logic; without this the freshly-robbed victim steals straight
	# back on the very next tick and the loot ping-pongs forever
	if not _transit.is_empty() and not player.is_swipe_diving():
		_try_swipe()
	else:
		_pending_thief = null
	_update_cone(_probe_ground_y())


## Instant capture — begin_abduct pulls the object out of the "abductable"
## group, so a grab can never double-fire even with several beams overhead.
func _grab(obj: Node3D) -> void:
	obj.begin_abduct(player)
	obj.abducted.connect(_on_abducted.bind(obj))
	_transit.append(obj)
	_pulse = maxf(_pulse, 0.6)  # capture flash — one blink per object, reads on a strafing run


## THE RANDOM-YIELD POOLS (2026-08-01 user ruling — supersedes vehicle-decides:
## "any tank can give the player any weapon"). A vehicle's item_id no longer
## picks the grant; the roll below does, at abduction time. The vehicle's id
## survives as its model dressing and as the sandbox's weapon picker.
# "mothership" left the pool at H2 — the strike item is CANCELLED (HARVEST_SPEC
# §3.1): its column visuals are the bank now, and a beam-from-above must only
# ever mean one thing. mothership_strike.gd survives as the donor/revive path.
# H6 (§11.2/§11.3): drones and the legacy defensive trio are SIDELINED behind
# Tuning flags — the consts keep the full sets, _roll_* prunes them, so a flag
# flip restores an item with zero pool edits. The live roster is the clean 5/5.
const OFFENSIVE_POOL: Array[String] = ["machine_gun", "missile", "radial",
		"drone_swarm", "sniper", "scatter"]
const DEFENSIVE_POOL: Array[String] = ["shield", "boost", "mine", "cloak",
		"decoy", "gravity_well", "plasma_trail", "emp"]
const LEGACY_DEFENSIVES: Array[String] = ["decoy", "gravity_well", "plasma_trail"]


## The voomp lands — route the yield by category (3.3, ECONOMY_V2 §5):
## humans/livestock → health · military vehicle → offensive slot · civilian
## vehicle → defensive slot. An EMPTY slot takes a random roll from the
## category's pool; an occupied slot never reaches here because _wants already
## skipped the vehicle (2026-08-10, HARVEST_SPEC §11.4 — refill removed;
## empty your slot to reroll it). The slot_free re-check still guards the
## in-transit race: a slot can fill between capture and voomp (a swipe hands
## the catch to a thief whose slot is full — the vehicle is then eaten for
## nothing, the price of the steal). A stolen in-transit vehicle yields to the
## THIEF because this fires on whoever's beam finishes the draw-up.
func _on_abducted(obj: Node3D) -> void:
	_transit.erase(obj)
	_pulse = 1.0
	# the voomp lands WITH the loot (2026-07-31 rework: the grab itself is the
	# sustained hum now) — hoovering a row climbs the pentatonic run (§11)
	Sfx.voomp(player, player.global_position)
	match obj.yield_kind():
		"offensive":
			if _slots and _slots.slot_free("offensive"):
				var id := _roll_offensive(obj)
				_slots.grant_offensive(id, Tuning.item_full_ammo(id))
		"defensive":
			if _slots and _slots.slot_free("defensive"):
				_slots.grant_defensive(_roll_defensive(obj))
		_:  # humans/livestock → CARGO (H1, HARVEST_SPEC §2 — abduction no
			# longer heals; healing comes from BANKING the hold at the
			# mothership, H3). Worth 1 each (§2, user ruling) — except the
			# scientist (H7, §8), whose cargo_worth override rides along.
			if _cargo:
				_cargo.add(obj.cargo_worth() if obj.has_method("cargo_worth") else 1)


## Roll the offensive grant. Sandbox (dev_infinite_items) keeps the OLD
## deterministic yield — the parked vehicles ARE the weapon picker there, and
## a random roll would break "fly over any jeep to swap weapons".
func _roll_offensive(obj: Node3D) -> String:
	if Tuning.dev_infinite_items and obj.item_id != "":
		return obj.item_id
	var pool := OFFENSIVE_POOL.duplicate()
	# drones sidelined (H6, §11.2) — the one-line diversion, exactly like
	# saucer_hull_override. The entity budget below still applies if restored:
	# while two other saucers already own drones, the swarm leaves the roll.
	if Tuning.drone_sidelined \
			or GameState.drone_owners(player) >= Tuning.drone_cap:
		pool.erase("drone_swarm")
	return pool.pick_random()


func _roll_defensive(obj: Node3D) -> String:
	if Tuning.dev_infinite_items and obj.item_id != "":
		return obj.item_id
	var pool := DEFENSIVE_POOL.duplicate()
	if Tuning.legacy_defensives_sidelined:
		for id in LEGACY_DEFENSIVES:      # H6 §11.3: the roster is a clean 5/5
			pool.erase(id)
	return pool.pick_random()


## THE ABDUCTION SWIPE (WEAPONS_SPEC §4 — the signature mechanic), detected
## victim-side in two phases. ENGAGE: while our catch is mid-transit, any
## saucer inside swipe_engage_range whose gap is CLOSING commits to the pass —
## it starts its dive-under out there, arc fitted to the approach, so the
## underpass clears our hull instead of bumping it (user retune: the 3u
## contact-trigger read as a collision). STEAL: when the committed thief
## passes inside swipe_radius (now beneath us), the loot transfers. A thief
## that is itself abducting never engages (§4.2 — normal collision instead).
##
## ⚑ STAR MODE IS SWIPE-PROOF (2026-08-01 user ruling: "if I have item 'speed
## boost' on, no one can steal an abduction from me. I can still steal from
## others"). The gate is HERE, at the top of the victim's own detector, and that
## placement is the whole implementation: a boosting saucer never engages a
## thief, so nobody is even sent on the dive-under, and a pass already committed
## simply flies through and takes nothing. Deliberately ONE-WAY — the thief side
## of the swipe is untouched, so a boosted saucer still robs everyone else. The
## asymmetry is the point: star mode already out-runs and out-turns the field,
## and making it the best stealing tool as well as the only safe carrying tool
## would collapse the abduction economy onto one item.
func _try_swipe() -> void:
	if _boost != null and _boost.is_boosting():
		_pending_thief = null   # a thief already committed to the pass just misses
		return
	var p := player.global_position
	if _pending_thief != null:
		_update_pending(p)
		if _pending_thief != null:
			return  # committed to this pass — no second engagement meanwhile
	_scan_for_thief(p)


## Ride the committed pass: steal at the underpass, or call it off if the
## thief broke away, got wrecked, or grabbed its own loot on the way in.
func _update_pending(p: Vector3) -> void:
	var thief := _pending_thief
	if not is_instance_valid(thief) \
			or (thief.has_method("is_wrecked") and thief.is_wrecked()):
		_pending_thief = null
		return
	var d := Vector2(thief.global_position.x - p.x,
			thief.global_position.z - p.z).length()
	if d > Tuning.swipe_engage_range * 1.25:
		_pending_thief = null  # broke off — its dive just plays out, a feint
		return
	var thief_beam := thief.get_node_or_null("TractorBeam")
	if thief_beam == null or thief_beam.is_engaged():
		_pending_thief = null  # started abducting mid-run — §4.2, no steal
		return
	var dy := thief.global_position.y - p.y
	if d <= Tuning.swipe_radius and dy < Tuning.swipe_height_window \
			and dy > -(Tuning.swipe_dive_depth + 3.0):
		_robbed_by(thief_beam, thief)
		_pending_thief = null


## Look for an inbound swiper. Closing rate uses RELATIVE velocity, so flying
## your loot over a parked saucer counts as an approach too (it dips and takes
## it). A slow same-plane drift into overlap still steals via the old contact
## radius — you can't creep through a beam untouched.
func _scan_for_thief(p: Vector3) -> void:
	for s in GameState.combatants():
		var thief := s as Node3D
		if thief == null or thief == player or not is_instance_valid(thief):
			continue
		if thief.has_method("is_wrecked") and thief.is_wrecked():
			continue
		if thief.has_method("is_swipe_diving") and thief.is_swipe_diving():
			continue  # already mid-pass on someone — not available
		if absf(thief.global_position.y - p.y) > Tuning.swipe_height_window:
			continue
		var to_t := Vector2(thief.global_position.x - p.x,
				thief.global_position.z - p.z)
		var d := to_t.length()
		if d > Tuning.swipe_engage_range:
			continue
		var thief_beam := thief.get_node_or_null("TractorBeam")
		if thief_beam == null or thief_beam.is_engaged():
			continue  # thief mid-abduction → no steal, normal UFO collision (§4.2)
		if d <= Tuning.swipe_radius:
			_robbed_by(thief_beam, thief)  # already on top of us — contact steal
			return
		var closing := 0.0
		if d > 0.01 and thief is CharacterBody3D:
			var rel_v: Vector3 = (thief as CharacterBody3D).velocity - player.velocity
			closing = -(to_t / d).dot(Vector2(rel_v.x, rel_v.z))
		if closing < Tuning.swipe_min_closing:
			continue  # not actually coming for it
		# commit: fit the dive so its trough lands at the underpass (time to
		# cross ≈ d/closing; the arc's trough sits at half its duration)
		thief.swipe_dive(clampf(2.0 * d / closing,
				Tuning.swipe_dive_min_s, Tuning.swipe_dive_max_s))
		_pending_thief = thief
		return


## Hand the whole in-transit catch to the thief. Their transit restarts (the
## re-inflate + re-suck is the transfer tell), our beam flashes as it dies,
## and the thief plays the automatic dive-under (§4.3 — the primary visual
## tell) under the §4.4 "distinct sound cue" — nothing else in the mix rises
## like the swipe sweep, so a steal is audible before it is legible.
func _robbed_by(thief_beam: Node3D, thief: Node3D) -> void:
	Sfx.play("swipe", player.global_position)
	for obj in _transit:
		if not is_instance_valid(obj):
			continue
		obj.abducted.disconnect(_on_abducted.bind(obj))
		thief_beam.receive_stolen(obj)
	_transit.clear()
	_pulse = 1.0  # the robbed flash — your beam blinks out as the loot leaves
	if thief.has_method("swipe_dive"):
		thief.swipe_dive()


## Thief side of the hand-off: adopt the object as if freshly grabbed.
func receive_stolen(obj: Node3D) -> void:
	obj.abducted.connect(_on_abducted.bind(obj))
	_transit.append(obj)
	obj.swipe_to(player)
	_pulse = 1.0  # transfer flash on the receiving beam too (§4.4 readability)


## THE FALTER SPILL (H5, HARVEST_SPEC §7 — supersedes the 3.4 half-spill and
## retires drop_on_wreck_fraction): every knockdown dumps the victim's ENTIRE
## hold at the crash site as re-abductable specimens. `died` fires on falters
## AND eliminations since H4, so one connection covers both. The crash site
## becomes a brief, contested pile that both saucers race for — the scramble
## is the payoff, not the kill. Drops live cargo_drop_lifetime and fade
## (human.gd): permanent drops would silt the map with free score, instant
## despawn would make kills hollow. Symmetric for rivals.
func _on_died() -> void:
	var manifest: Array = _cargo.dump() if _cargo != null else []
	if manifest.is_empty():
		return
	for w in manifest:
		# a scientist (worth > 1, H7 §8) falls back out AS a scientist — the
		# contest survives the knockdown, on the same 25s drop clock as the rest
		var human: Node3D = SCIENTIST_SCENE.instantiate() if int(w) > 1 \
				else HUMAN_SCENE.instantiate()
		if int(w) > 1:
			human.worth = int(w)
		get_tree().current_scene.add_child(human)
		# spawn AT the wreck and tumble down to the ring — the spill must be
		# SEEN to read as theft bait (playtest call)
		human.global_position = player.global_position
		var angle := randf() * TAU
		var ring := randf_range(DROP_RING_MIN, DROP_RING_MAX)
		var pos := player.global_position \
				+ Vector3(cos(angle) * ring, 0.0, sin(angle) * ring)
		human.begin_drop(_snap_to_ground(pos))


## Dropped humans land ON the terrain wherever the scatter ring put them.
func _snap_to_ground(pos: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
			pos + Vector3.UP * 10.0, pos + Vector3.DOWN * RAY_DOWN)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(pos.x, hit.position.y + 0.02, pos.z) if hit else pos


## THE SUSTAINED ABDUCTION SOUND (2026-07-31 user ruling: "the abducting sound
## is a little brrrp. it should be a sustained sound that runs while u are
## abducting" — supersedes the per-grab one-shot). The beam-loop hum runs while
## anything is in transit — fast fade in, quicker fade out, player built lazily
## on the first grab. Every saucer's beam hums; it's positional, so a lit beam
## across the map SOUNDS like a lit beam too.
##
## ⚑ THE BASE PITCH IS ROLLED EACH TIME THE BEAM LIGHTS (2026-07-31 user ask:
## "you can make a repetitive sound in a video game sound less monotonous by
## varying the pitch on it randomly — each time it initiates, start with a varied
## base pitch either higher or lower or right on where it is now. Do not vary
## within the same pickup"). So the roll happens at play(), once, and nothing
## touches pitch_scale again until the hum has fully faded and starts over: the
## sound WOBBLING mid-abduction would read as a machine straining, which is a
## different thing being said. A run of hoovered cows keeps ONE pitch, because
## the hum never drops out between them — that is the same event continuing.
func _update_hum(delta: float) -> void:
	var want := 1.0 if not _transit.is_empty() and not player.is_wrecked() else 0.0
	_hum_gain = lerpf(_hum_gain, want, 1.0 - exp(-(12.0 if want > 0.5 else 8.0) * delta))
	if _hum_gain < 0.02:
		if _hum != null and _hum.playing:
			_hum.stop()
		_hum_pitch = 0.0        # next beam rolls a fresh pitch
		return
	if _hum == null:
		_hum = Sfx.attach_loop(self, "beam_loop")
	if _hum_pitch <= 0.0:
		# gated on OUR OWN flag rather than on `playing`, so the roll happens
		# exactly once per beam no matter how the mixer reports itself
		var j: float = Tuning.sfx_beam_pitch_jitter
		_hum_pitch = randf_range(1.0 - j, 1.0 + j)
		_hum.pitch_scale = _hum_pitch
	if not _hum.playing:
		_hum.play()
	# base level re-read live so the family dials keep working mid-hum
	_hum.volume_db = Sfx.db_for("beam_loop") + linear_to_db(_hum_gain)


## Camera hook: something in transit = the camera's brief beam zoom-out.
## Also the swipe's thief test (§4.2): engaged = "currently abducting".
func is_engaged() -> bool:
	return not _transit.is_empty()


## Everything abductable inside the horizontal vacuum radius, below the
## saucer — ALL of them, not the nearest: the greedy beam sweeps a swathe
## on a strafing run (ECONOMY §4).
func _find_captures() -> Array[Node3D]:
	var caught: Array[Node3D] = []
	var p := player.global_position
	var radius := _capture_radius()
	for a in get_tree().get_nodes_in_group("abductable"):
		var a3 := a as Node3D
		if a3 == null or a3.global_position.y > p.y - 1.0:
			continue
		if not _wants(a3):
			continue  # slot occupied — leave it parked (2026-08-10 lock, §11.4)
		var d := Vector2(a3.global_position.x - p.x, a3.global_position.z - p.z).length()
		if d <= radius:
			caught.append(a3)
	return caught


## Worth stopping for? (2026-08-10, HARVEST_SPEC §11.4 — the full-slot lock is
## back: refill removed.) A vehicle is picked up ONLY when its category's slot
## is EMPTY; an occupied slot leaves it parked regardless of remaining ammo —
## never destroy loot for nothing. Humans/livestock are cargo now (H1): a FULL
## hold leaves them parked too, same spirit. A body with neither node — a
## decoy — behaves exactly as it did before and grabs everything.
func _wants(obj: Node3D) -> bool:
	if not obj.has_method("yield_kind"):
		return true
	var kind: String = obj.yield_kind()
	match kind:
		"offensive", "defensive":
			return _slots == null or _slots.slot_free(kind)
	return _cargo == null or _cargo.has_room()


## Saucer roster (Phase 5): the vacuum swathe is a character stat — read the
## owner's profile. Guarded so bodies without a roster (decoys etc.) keep the
## baseline radius.
func _capture_radius() -> float:
	return player.beam_radius() if player.has_method("beam_radius") \
			else Tuning.beam_capture_radius


## Transient visual (ECONOMY §11): full-width column while anything is in
## transit, flash on capture and on the voomp, gone otherwise. The elaborate
## treatment (reserved acid-green, decal pool) lands at Phase 6.
func _update_cone(ground_y: float) -> void:
	var active := not _transit.is_empty() or _pulse > 0.0
	if not active or is_nan(ground_y):
		_cone.visible = false
		return
	var length := maxf(global_position.y - ground_y, 0.1)
	var radius := _capture_radius()
	_cone.visible = true
	_cone.scale = Vector3(radius, length, radius)
	_cone.position = Vector3(0.0, -length * 0.5, 0.0)
	_cone_mat.albedo_color.a = (0.26 if not _transit.is_empty() else 0.10) + 0.30 * _pulse


func _probe_ground_y() -> float:
	var from := global_position + Vector3.UP * 1.0
	var to := global_position + Vector3.DOWN * RAY_DOWN
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else NAN
