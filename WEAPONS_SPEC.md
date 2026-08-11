# WEAPONS & ITEMS SPEC — UFO vs UFO

> ⚑ **2026-08-10 — THE HARVEST PIVOT. `HARVEST_SPEC.md` (repo root) is the design authority and WINS wherever this document conflicts with it.** Headlines it overturns here: the win is the Harvest (quota / wreck-the-field / most banked), not kills · weapons own COLOUR (§10 — the identity-colour system is retired for projectiles; each weapon has its own hue, white-hot core) · the torpedo is ONE per pull, 3 rounds, one lesser missile shuffled per grant (§11.1 — the TNG pair is retired) · the Mothership Strike item is CANCELLED (§3.1 — its column IS the bank) · drones are SIDELINED (§11.2) and the decoy/gravity-well/plasma-trail trio with them (§11.3's clean 5/5 roster) · the refill mechanic is REMOVED (§11.4 — occupied slot = locked). Sections not contradicted still stand.

> **Purpose:** defines the offensive weapon set and defensive item set. Companion to `PROJECT_BRIEF.md`, `ARENA_SECTOR_51.md`, `AIMING_SPEC.md`, `ABDUCTION_ECONOMY_SPEC_V2.md`, `ART_DIRECTION_SPEC.md`.
>
> **Engine:** Godot 4.x. **Target:** integrated graphics, no discrete GPU.

---

## 1. STRUCTURE

- **Two slots only.** Right bumper = offensive weapon. Left bumper = defensive item.
- One of each carried at a time. Abducting the matching vehicle type **replaces** the current item.
- Weapons are not chosen — they are handed to you by the arena. **Distribution by district does as much design work as the weapons themselves** (see §5).
- All weapons obey the hard constraint from `AIMING_SPEC.md`: **no weapon may reliably hit a target that has broken line of sight.**
- **[2026-07-31, user spec] Every offensive item draws its OWN reticle** (`aim_hud.gd`): machine gun = gapped circle + iron-sight post · scatter = the true pellet cone as a large circle · sniper = fine scope hairs · missile = lock diamond · drones = three tiny saucers · radial = **no reticle** (no aim exists to indicate) · mothership = a ground circle at the strike point (the screen crosshair drops to a dot). AIMING_SPEC §3/§7 hold: the reticle's position is still pure facing and marks nothing — only its shape names the weapon.

---

## 2. OFFENSIVE WEAPONS

**Seven** weapons since the 2026-07-31 additions (§2.6 Scatter Beam, §2.7 Mothership Strike), each with a distinct skill demand.

### 2.1 Homing Missile → **PHOTON TORPEDOES**
**Skill demand:** prediction, cover-reading. **The core weapon of the game.**

- Soft lock, curving flight, leads the target.
- **Must lose tracking when line of sight breaks.** This is what makes arena geometry meaningful.
- Reference feel: Twisted Metal / Mario Kart — the joy is in watching it travel and seeing whether it connects.

**[AMENDED 2026-07-27, user call — THE LOOK AND THE PAIR]**
- **It is a Star Trek TNG photon torpedo:** no fins, no fuselage, no body — a **glowing ball of light**. A near-white core inside an additive halo in the shooter's identity colour (`torpedo_radius` · `torpedo_glow_scale`), so the one-colour ruling still names the shooter.
- **They launch in PAIRS, as TNG always did: two torpedoes per trigger pull, ONE round of ammo** (`missile_salvo`). Ammo economics are unchanged — a jeep still yields 3 pulls; you simply get two objects in the air per pull.
- **The two behave differently, on purpose.** #1 flies the normal lazy pursuit above. #2 is **WILD** — and **REWORKED 2026-07-28 (user: "the second missile fires on too much of an angle; it looks like a faulty gun")**. It is a second *tube*, not a second barrel: it leaves `missile_wild_delay_s` (0.2s) **after** its twin and from wherever the ship is by then, only `missile_wild_launch_min_deg`-`missile_wild_launch_max_deg` (**5-20°**, rolled per shot either side) off the aim line, runs blind for a brief `missile_wild_swoop_s` so that offset line is legible, and **leaves SLOW** (`missile_wild_speed_start` of full speed) **winding up to full over `missile_wild_speed_up_s` as it corrects** — the acceleration *is* the course correction. It then turns at `missile_wild_turn_mult`× the normal rate onto the **same** target. Two arrival angles from one pull, without either torpedo reading as a misfire.
  - *Superseded:* the original flat **40°** launch with a 0.5s blind run. Both torpedoes leaving the same muzzle in the same frame, one of them sideways, reads as a jammed weapon rather than a salvo — which is exactly the report.
- Cover still beats both (the LOS drop is unchanged), and the wild one performs no opportunist retargeting while its nose is pointed away.
- Rivals fire the identical pair. An item must behave the same in anyone's hands or it isn't worth stealing a jeep for.

### 2.2 Machine Gun
**Skill demand:** sustained tracking.

- Hold to fire. Chip damage, rewards steady aim over time.
- **Secondary role: anti-drone.** Drone swarms have very low HP, making the machine gun their natural counter. Weapons that interact with other weapons deepen the set without adding items.
- **[AMENDED 2026-07-27, user call — the LOOK]** The tracer is a **large, thick, long laser bolt**, not a dart: a hot near-white core inside an additive sheath in the shooter's identity colour, plus a muzzle pop at the nose. Sizes are Tuning dials (`gun_tracer_length` 7.0 · `gun_tracer_width` 0.30 · `gun_tracer_glow_scale` 2.8). Two unshaded meshes per tracer, no lights, no textures — the low-spec rule is untouched.

### 2.3 Drone Swarm
**Skill demand:** positioning, aggression.

- Releases **four mini-UFOs** that are visually **scaled-down copies of the player's own saucer**, retaining the player's emissive identity colour.
- ~~Drones **follow the player** — they do not fly off or hold position.~~ **[AMENDED 2026-07-24, playtest ×2] Drones SEEK the nearest enemy saucer** — attack dogs, not escorts: released from the hull's underside **one by one**, each flies to its own chaotic buzz point on a standoff ring around the prey (no coordinated formation). With no enemy in seek range (~60u) they fall back to buzzing around the player.
- They fire **simple lasers** at nearby enemy saucers. They do not use any other weapon.
- **[AMENDED 2026-07-24, playtest] Extremely fragile — one and done.** A drone is destroyed by **one weapon hit** of any kind, by **one ram** (an enemy saucer making contact — free, the high-durability counter), or by **firing its own weapon 10 times** (the magazine is the lifespan). Every drone death **explodes**, in the same visual language as a wrecked saucer.
- **[AMENDED 2026-07-31, user ruling] A 6-second LIFETIME is back** (`drone_lifetime_s`) — drones die 6s after release, whatever else happens (partially supersedes the 2026-07-24 no-expiry call; the magazine and fragility remain, this is a fourth exit). Drone copies are also **sanitized**: a drone never inherits its owner's shield bubble or cloak ghost — it always looks like a clean saucer.

**Entity budget controls (both required):**
1. **Global cap of two.** Only two players in the arena may hold this weapon at once. While two players hold it, the drone swarm cannot be granted by any pickup. *Holding the item unfired counts against the cap* — simpler and more predictable than counting only active swarms.
2. ~~**Limited lifetime.** Drones expire after a set duration (~15s) so they cannot accumulate.~~ **[AMENDED 2026-07-24, playtest — no timed expiry.]** The accumulation bound is the **shot budget + one-hit fragility** above: a firing drone spends itself dry in ~9s of combat, an idle one is trivially removed, and neither can stack.

*Rationale: 4 drones × 5 players = 20 additional firing entities. This is the most expensive weapon in the set on integrated graphics. Both controls are load-bearing.*

### 2.4 Radial Blast
**Skill demand:** timing under pressure.

- Instant. Damages and **propels outward** all saucers within a radius of the user.
- The panic button — escape tool as much as damage tool.
- Short range, no aim required. The skill is entirely in *when*.
- **[AMENDED 2026-07-27, user call — the SHAPE] The explosion is HORIZONTAL ONLY.** No vertical column, no shock sphere, no spherical debris — the damage was always a flat disc (elevation is zeroed), and the FX now says so. What replaces the height is **thickness**: two fat torus waves, a fast leading edge and a slower trailing one, each with a real vertical bite (`radial_ring_thickness`), spreading along the ground plane; debris is pinned flat (`CPUParticles3D.flatness = 1`). Kept deliberately low-alpha — a 16u wave fills the screen from a 9u chase camera, and this is the one moment you most need to see the fight.

### 2.5 Sniper Laser
**Skill demand:** nerve.

The long-range execution weapon. Converts an aim test into a commitment test.

**Activation — single button, tap to start, tap to cancel:**
- Press offensive fire once → camera transitions to a **true zoomed forward view** from the saucer along the firing axis. Reticle centred and locked to screen centre.
- On-screen countdown: **3 → 2 → 1**, then fires automatically.
- **Press again during countdown to cancel.** Weapon is retained, camera returns.

*Rationale for tap-not-hold: a hold gesture pins the right thumb to a bumper while the right stick still steers — awkward on a controller. Tap-to-start also means a player who taps it not knowing what it does gets the full intended experience: the camera lurches, a countdown appears, the mechanic teaches itself in one use. Serves the no-tutorial pillar.*

**Required behaviours:**
- **Camera transition ~0.2s** — fast, but visibly *happening to you*, so an accidental trigger is legible rather than instant.
- **Movement while charging: slowed to ~40%.** Full speed is too safe; frozen is a death sentence in a five-way fight.
- **Telegraph is mandatory.** A thin bright beam paints the target for the full countdown, visible to everyone. This is what makes the weapon fair — the target gets a chance to break line of sight, honouring the cover-is-king constraint. Without a telegraph it is an unavoidable execution.
- **On break:** if the target leaves the reticle or breaks LOS, the weapon **fires anyway and misses.** More honest and more dramatic than fizzling.

**[AMENDED 2026-07-27, user rework — THE SCOPE IS THE WEAPON]**
The counted-down execution above stands; what changed is that the reticle became real, and the damage stopped being a delete.

- **A real scope, drawn while zoomed** (`sniper_scope.gd`): a **large circle reticle with a dot in the middle**, everything **outside the circle covered by a dark semi-transparent overlay**, and a **circular bar around the reticle counting the timer down**.
- **THE CIRCLE IS THE HIT TEST.** Its pixel HALF-WIDTH is *derived* from `sniper_hold_cone_deg` (8° when written; **1.6°** since the 2026-07-28 cut) and the camera's live FOV, so the ring you see is exactly the angle the weapon tests. **An enemy inside it reads as TARGETED** (corner brackets + the word, and the whole reticle goes red); inside it the shot lands, **outside it the shot misses.** Because the radius rides the live FOV, the circle visibly *opens* as the 0.2s zoom blends in.
- **THE APERTURE IS A TALL SLOT, AND ELEVATION IS FREE (amended 2026-07-28, user ruling: "the sniper should flow up/down to meet targets that are not on your exact horizontal aim line — the machine gun already does this; all similar forward projectile weapons should work like this").** The weapon tests **bearing** against `sniper_hold_cone_deg` (1.6° since the 80% cut — still the entire skill test) and **elevation** separately against `weapon_elev_cone_deg` (10°). Facing has no vertical axis to aim WITH (`AIMING_SPEC` §3), and §4's assist layer has always made elevation to the mark automatic; testing height as one 3-D angle made a dead-centre shot at a rival hovering slightly low simply miss for no visible reason. **The scope draws both windows** — the small circle for bearing plus two faint vertical rails for elevation, with the blackout as a tall slot — so "what you see is the hit test" stays true in the vertical too: everything reachable is visible, everything visible is reachable.
- **The target is re-evaluated live, every tick** — not captured once at the start. What the scope shows you is what the shot will do. Still not a lock-on: nothing snaps, nothing is held, and cover cancels it outright.
- **Countdown is 2 seconds** (was 3), shown by the ring rather than a 3-2-1 numeral, which is now deleted.
- **On hit: 33% of a health pool** (`sniper_damage` 150 → 50). It is the heaviest single hit in the game and no longer an instant kill — the old 150 deleted a full-health Classic from across the map, which made the counter (break LOS) the *only* answer. A shield still absorbs it and pops.

**Cost of the mechanic:** during the countdown the player cannot see the rest of the arena — the blackout outside the circle now enforces that literally. Four other saucers may be converging. That blindness is the tension and should not be mitigated.

**[AMENDED 2026-07-31, user feel pass — RESPONSIVENESS + READABILITY]**
- **The scoped turn answers immediately.** Report: *"seems to start slow when i move left/right."* Two dials moved together: `sniper_zoom_turn_scale` 0.5 → **0.7**, and a scoped-only turn settle (`sniper_turn_settle` **20**/s vs the open-flight 8) so the turn rate reaches its target without the floaty wind-up — under a 30° FOV the ease reads as lag, not feel.
- **Reticle slightly larger:** `sniper_hold_cone_deg` 1.6 → **2.0°**.
- **Acquire is INCLUSIVE:** a saucer whose *edge* overlaps the circle is TARGETED — the hull's angular radius is credited toward the cone test (`sniper_acquire_slack`), so "just a bit inside the reticle" acquires. Ties still go to nearest-centre; cover still cancels outright.
- **The countdown is a circle INSIDE the reticle that shrinks from the full aperture to the centre dot over the 2s** — when it kisses the dot, the shot goes. Replaces the outer ring, which read as decoration.
- **A landed shot flashes "HIT!"** in the scope during the post-shot camera hold (`sniper_shot_hold_s`) — the reward lands in the same view the shot did.

**[AMENDED 2026-08-10, user ruling — DAMAGE DOES NOT BREAK THE FOCUS]**
Mike: *"the sniper rifle right now is disrupted out of focus if the ufo takes damage. Undo that — the ufo should be able to retain focus and fire even if taking damage."*

The 2026-08-01 interrupt is **deleted, not disabled**. Its argument was sound from the telegraph's side (the beam warns you, so shooting the sniper should be an answer) but the rule it produced was unconditional: *any* chip damage from *any* direction, including a stray round from a fight the sniper was not in, cancelled the commitment. A two-second window that a single machine-gun tick can always cancel is not a commitment test — it is a weapon that only works when nobody is looking, which is the opposite of what the mandatory telegraph is for.

The charge now ends where it always did and nowhere else: **your own trigger** (tap-cancel, weapon retained), **an EMP**, **the slot emptying**, and **death**. The counter-play to being painted is the one the telegraph actually points at — **break line of sight**, or kill them inside the two seconds. Note that with the sniper back to **1 round per grant** (HARVEST_SPEC §11.4a), a charge interrupted for free was also the whole item gone for free.

### 2.6 Scatter Beam **[NEW 2026-07-31, user spec]**
**Skill demand:** range management.

- **A shotgun of lasers:** one trigger pull throws `scatter_count` (**25**) individual short-range bolts across a cone (`scatter_cone_deg` 12° half-angle) — distinct beams like shot leaving a barrel, NOT a filled wall of light.
- **Limited distance** (`scatter_range` **60u** — doubled from 30 by same-day user retune) is the balance: at close-to-mid range one blast can rake several targets at once; at gun range it is nothing. Reload is quick (`scatter_cooldown` 0.45s, was 0.9 — same retune).
- Hitscan per bolt; the ray itself is the LOS gate (§1 holds per-pellet). Drones are hittable — a spray shreds a swarm. Shields deflect bolts without popping (the drone-laser rule; pellets never pop shields).
- Elevation follows the assist mark like every forward weapon (2026-07-28 ruling): the cone's **centreline** pitches to the mark, the bolts scatter around it. Bearing stays the skill.
- 3 blasts per grant · 3 damage per bolt · 0.9s between blasts.

### 2.7 Mothership Strike **[NEW 2026-07-31, user spec]**
**Skill demand:** placement, prediction.

- **Calls a large continuous beam down from orbit** onto a target of your choosing — the aim line's landing point, the same truth the crosshair shows (assist mark first, then terrain). Beam radius `strike_radius` **10u** (widened from 6 by same-day user retune).
- **While the item is held, the reticle is ON THE GROUND** (same-day user spec): a calm identity-colour circle rides the terrain at the strike point, drawn at the beam's true radius — where the ring is, the beam lands, exactly that wide. The screen crosshair drops to a bare dot.
- **Telegraphed:** the target ring throbs on the ground for `strike_windup_s` (0.8s) *before* the beam lands — the same fairness contract as the sniper's painted victim.
- Then it **burns for `strike_s` (5s), slowly creeping along the firer's aim line** (`strike_creep` 6 u/s) — everyone must run from it. Ticked damage (`strike_tick_damage` / `strike_tick_interval` ≈ 35 dps): standing in it is death, crossing it is a scare.
- **The beam is vertical, so ground cover does not block it.** This is area denial in the mine's family, not a sightline weapon — §1 is honoured the way the mine honours it: you beat it with your feet. It is also the anti-camping answer §7 open item 3 was waiting for.
- **No owner exemption** — you run from your own strike too.
- 1 per grant — an execution-tier item, like the sniper round.

---

## 3. DEFENSIVE ITEMS

**Eight** items since the 2026-07-31 additions (shield · speed boost · mine · cloak · decoy · **gravity well · plasma trail · EMP**, §3.8–§3.10). Note the deliberate spread across survival, mobility, denial, and manipulation.

### 3.1 Shield / Deflector
- Surrounds the craft. **Invisible to enemies** — they cannot tell the player has it.
- **Deflects incoming projectiles back at the firer.**
- **Persistent until it takes damage.** On activation the defensive slot empties immediately, so the player can pick up another defensive item while the shield is still active.
- The invisibility makes it a **bluff mechanic**: an enemy emptying a machine gun into a shielded target receives it all back.

### 3.2 Speed Boost — STAR MODE
- **[REWORKED 2026-07-27, user call]** No longer a Mario Kart **mushroom** (a short shove of raw speed you point in one direction and ride out). It is Mario Kart **star mode**: a long window in which the whole saucer is simply better.
- **Sustained**, not a burst: `item_boost_s` 8s (was 3).
- Lifts **speed AND handling** — `boost_speed_mult` 1.35 (a lower peak than the old mushroom's 1.6), `boost_accel_mult` 1.7, `boost_turn_mult` 1.35. Turn IS aim (AIMING_SPEC §3), so star mode out-aims as well as out-runs.
- **While boosting, contact with an enemy saucer deals high damage** (unchanged — offensive use of a defensive slot, escape or ram).
- Readable tell: a pulsing halo RING at the hull's rim in the owner's identity colour. A ring, not a bubble — an enveloping aura hid your own ship for eight seconds, which is a bad trade for a buff.
- *Why:* the mushroom was a disengage button you pressed once and forgot. Star mode is a window you get to **play** inside.

### 3.3 Mine — **TIMED BOMB (reworked 2026-07-31, user spec; supersedes the proximity model)**
- Dropped in place; **hovers** and remains stationary.
- **A timed charge, not a proximity trigger:** it detonates `mine_fuse_s` (**3.0s**) after the drop, *always* — nobody can set it off early, and nobody can wait it out standing next to it. `mine_arm_s` and `mine_trigger_radius` are deleted.
- **The look is a GLOWING BALL in the owner's identity colour** (hot core + additive halo — the photon torpedo's ball-of-light language). **As the fuse burns it PULSES**, swelling in size faster and faster toward zero: the pulse rate IS the countdown, readable from across the arena.
- **The detonation draws a visible blast ring at exactly `mine_radius`** (**20u** — enlarged from 14 by same-day user retune) — 40 damage + shove to every saucer inside, **including the one that dropped it** (the 2026-07-27 no-owner-immunity ruling carries over). A self-kill credits nobody. The ring is a **wide washer filling inward** (same retune: "deeper in the inward horizontal plane"), not a thin hoop at the rim.
- *Superseded:* the 2026-07-27 proximity version (dark shell, blinking beacon, 9u trigger, 1s arm grace). The timed fuse keeps the area-denial role — a lane you drop it in is a lane nobody wants to be in for the next three seconds — while making the danger window legible to everyone at once.
- *Design consequence:* the skill moves from *placement* alone to *placement + timing* — dropped into a duel orbit or a swipe scramble, the question it asks is "who has to leave first."

*Note: an earlier idea to disguise mines as pedestrians is rejected. Humans carry a warm amber emissive light as the "health pickup" tell (see `ART_DIRECTION_SPEC.md` §4.3). A mine disguised as a human would poison that signal, which is doing significant readability work.*

### 3.4 Cloak
- Player becomes **completely invisible** to other players.
- ~~**Firing a weapon raises the player to ~50% transparency for the duration of firing**, returning to full invisibility on ceasing fire.~~ **SUPERSEDED 2026-07-27: firing UNCLOAKS you outright.** There is no half-visible state; you cannot shoot from inside a cloak.
- ~~Duration ~10s.~~ **AMENDED 2026-07-28 (user ruling): `cloak_s` = 20s, and TAKING DAMAGE DOES NOT REVEAL YOU.** The two ends are the clock and your own first shot (a wreck also ends it).
  - The intermediate 2026-07-28 version — no clock at all, ending on fire *or* damage — is superseded and should not be reinstated: a stray tracer you couldn't see coming ended it, so the item only worked where nothing was happening.
  - A cloak hides you; it never made you intangible. Rams, swipes, mines and stray fire all still connect and still hurt. They just don't switch the lights on.
- **[AMENDED 2026-07-31, user ruling] Cloaking INSTANTLY breaks homing and targeting on you.** A torpedo already chasing you lets go the frame the lights go out — checked every frame, not at the scan cadence — and decloaking later does not resume the chase (re-acquire goes through the nose cone like anything else). This makes the cloak **a viable answer to an incoming homing missile**, not just a way to avoid being acquired. The aim assist, rival senses, drones and the sniper scope already dropped a cloaked saucer live; the mid-flight torpedo was the one pursuer that didn't.

### 3.5 Chaff — CUT
- **[CUT 2026-07-27, user call]** Removed from the game entirely: script, nodes, Tuning dials, HUD icon, district cycles and the missile's lock-breaking path all deleted.
- What beats a missile now: **cover** (LOS drops the lock, §1) and the **cloak** (a cloaked saucer cannot be acquired). There is no dedicated anti-missile item.
- Do not reintroduce without new user reasoning.

### 3.6 Decoy
- Spawns a **visually identical copy of the player's saucer**, including identity colour. **[2026-07-31 user ruling]** The copy is **sanitized**: it never inherits an active shield's bubble or a cloak's ghost material — a decoy (and a drone) always looks like a clean, ordinary saucer.
- The decoy **flies its own patrol** around the arena autonomously — it does not remain stationary.
- **[AMENDED 2026-07-24, user call — simplicity]** The decoy does **NOT interact with abductables at all**: no fake abductions, no pickups. It just flies around. (The earlier fake-abduction behaviour may return later if wanted; cut for simplicity.)
- The decoy **never fires weapons.**

**Why this is high value for low cost:** it uses the player's existing mesh (no new asset), absorbs homing missiles and sniper charges, and — most importantly — **pollutes the information layer.** Players can no longer trust that a saucer working a district is a real player. It combos strongly with Cloak.

### 3.7 Beam Jammer — CUT
- **[RESOLVED 2026-07-24, user call]** Cut from the set. Was a candidate that disabled nearby abduction beams; not built. Do not revisit without new user reasoning.

### 3.8 Gravity Well **[NEW 2026-07-31, user spec]**
- **Lobbed out in front ~20 saucer-lengths** (`gravity_well_range` 70u, a visible 0.9s throw), where it **stops** and hangs at hover height.
- For `gravity_well_s` (**3.5s**) it **attracts everything nearby — other saucers, humans, cows, tanks, vehicles — but NOT the owner**, dragging them toward its point like a black hole so they **aggregate in a ball**.
- Saucers are pulled through the shove channel (the universal no-control-loss contract): strong enough to drag a fight off you, escapable at full stick. Props have no physics to fight with — they are drawn straight into a floating cluster, then **fall back to the terrain** when the well dies (never a snap). Mid-abduction objects belong to the beam, not the well.
- **Look [reworked same day, user spec]: the physics-demo rubber sheet** — "a horizontal grid mesh, floating at ufo height, with a well in the center like is commonly depicted in physics demonstrations". A wireframe sheet in the owner's identity colour whose lines sag into a gaussian funnel, with a near-black mass sitting at the bottom of the dip. One line-primitive ArrayMesh — a single draw call. During the lob only the ball flies; the sheet unrolls when it parks.
- *Role:* disruption/escape — tie a knot behind you, or drag a knife fight apart. Also a set-up tool: a balled cluster is a scatter-beam or mine dream.

### 3.9 Plasma Trail **[NEW 2026-07-31, user spec]**
- **A crop duster:** deploy, and a cloud of plasma pours out of the BACK of the saucer as you fly, for `plasma_emit_s` (**5s**). Each puff lives `plasma_puff_s` (**5s**) then fades out — nothing lingers past ~10s.
- **ANY saucer inside the cloud takes tick damage — the owner included** (`plasma_tick_damage`/`plasma_tick_interval` ≈ 17 dps; same-day user ruling *"even the user should take damage if they fly through plasma cloud"* supersedes the owner-immunity this section first shipped with). Kill credit goes to the duster; a self-kill credits nobody. The one mercy is geometric: puffs are born just past their own damage radius behind the hull, so *laying* the trail is safe — only flying back into it burns.
- The trail is laid where you FLEW, so the item is a manoeuvre: dragged across a pursuit lane it is a wall; dumped around a duel orbit it is a fence.
- *§6's "lingering hazard fields" rejection is explicitly superseded here by user spec* — and the implementation respects the original overdraw concern: ~28 pooled additive puffs in the owner's colour, hard-capped, short-lived, no shaders, no lights.

### 3.10 EMP **[NEW 2026-07-31, user spec]**
- **The radial blast's shape with a DISABLE payload instead of damage:** instant, no aim, every OTHER saucer within `emp_radius` (18u) is **shut down for `emp_stun_s` (1.5s)** — it floats in place, dead stick, dead aim, dead trigger, dead defensive slot, dead beam. Hover stays on (it floats, it doesn't fall) and knockback still lands: the victim is cargo until the electronics reboot.
- **Anything electronic goes down, drones included:** every drone in radius — ANYONE'S, the deployer's own too; a pulse doesn't check registrations — **falls out of the sky ballistically and is destroyed** on the ground.
- **Zero damage.** The kill it sets up still has to be earned with a weapon. A mid-charge sniper is cancelled; a shield does NOT stop it (the bubble stops projectiles; this washes through).
- LOS-gated per target like the radial blast (§1): a wall between you eats the pulse.
- **Look [reworked same day, user note: "more visually distinct from the area blast"]: electricity, not explosion** — a thin expanding ring that hard-strobes (~17 Hz) plus a dozen lightning spokes re-rolled every frame, no debris, no fireball. The radial blast keeps its fat smooth waves; nothing about the two now rhymes.
- *Role:* the fight-starter and the panic answer in one — 1.5 helpless seconds is a missile pair, a scatter blast, or the space to leave.

---

## 4. THE ABDUCTION SWIPE — SIGNATURE MECHANIC

**The defining move of the game.** It is built entirely from mechanics that already exist — the beam travel time, fixed hover height, movement independent of facing. No new button, no new system. It is emergent rather than bolted on.

### 4.1 The mechanic
- Abducted objects are captured into the beam instantly at full flight speed, but take **~1 second to travel up into the saucer.**
- If an enemy saucer flies into the same space as a saucer that is **mid-abduction**, the enemy **steals the in-transit item** and continues flying on its pass.

### 4.2 Rules

| Condition | Behaviour |
|---|---|
| Thief is **not** currently abducting | **Swipe succeeds** — item transfers |
| Thief **is** currently abducting | **No swipe** — resolves as a normal UFO collision |
| Re-swipe by a third saucer immediately after | **Allowed.** No immunity window. Items may change hands repeatedly. |
| Item type | **All types stealable** — health, offensive (military vehicle), defensive (civilian vehicle) |

### 4.3 Animation
- On a successful swipe the thief's saucer **dives beneath the victim's and rises on the far side**, rather than passing through at the same altitude.
- This is a brief automatic manoeuvre — the player does not control it. It exists to make the steal readable at speed.

### 4.4 Readability requirements
This happens in a fraction of a second at full flight speed and is the game's signature move. It **must** be unmistakable:
- Distinct sound cue
- Visible flash / transfer of the item between beams
- The dive-under animation as the primary visual tell

### 4.5 Design consequences
- **Every abduction is now a moment of vulnerability.** Farming is no longer safe; a watching enemy is watching for the beam to light up.
- **Contested loot becomes genuinely contested** rather than a race to arrive first.
- **Beam radius as a character stat gains weight.** A wide beam means more items in transit, which means more to steal. The Mothership becomes a tempting target rather than merely a tanky one.
- **Stealing health from a low-health opponent** is brutal and should remain possible.

---

## 5. DISTRIBUTION BY DISTRICT

Because weapons are granted rather than chosen, **which weapon appears where** is a primary design lever. Districts should have distinct threat profiles.

| District | Sightlines | Weapon character |
|---|---|---|
| **Test Range** (east) | Long, open | **Sniper Laser** lives here. Long-range weapons worth their risk. |
| **Mesa Maze** (north) | Tight, ambush | Close-range and area weapons. Sniper is near-useless here — correct and intentional. |
| **Dry Wash Canyons** (south) | Chase terrain | Mobility-interacting items; mines on approach lines. |
| **Facility** (west) | Mixed, man-made, only interior | Mixed. |
| **Crater** (centre) | Best loot, maximum risk | Highest-value drops. |

**[RESOLVED 2026-07-24, built at 4.5]** The concrete table, implemented as per-district item CYCLES in the arena builder (`sector51_arena.gd DISTRICT_MIL/DISTRICT_CIV`) — a **bias on top of the abundance layout** (the 2026-07-24 abundance ruling stands: every district keeps its full slot count and always stocks both slot types; only the KIND of loot shifts):

| District | Offensive cycle (jeeps) | Defensive cycle (vans) |
|---|---|---|
| Test Range | sniper · missile · machine gun | shield · decoy · boost |
| Mesa Maze | radial · drones · machine gun (**no sniper**) | cloak · mine · decoy · shield |
| Dry Wash | machine gun · missile · radial · drones | boost · mine · decoy |
| Facility | all five, even | all five, even |
| Crater | missile · sniper · drones · radial | shield · cloak · decoy · boost |

*Chaff was cut 2026-07-27; its slots went to the neighbouring items, so every district keeps the same count and the abundance ruling is untouched.*

*2026-07-31: the five new items joined the cycles in all three arenas — **scatter** in the close-cover districts, **mothership** in the open-ground ones, **gravity well / plasma trail / EMP** spread across the defensive cycles (see each arena's `DISTRICT_MIL`/`DISTRICT_CIV`).*

*The population probe (`tests/population_probe.tscn`) audits this every run: no maze snipers, snipers at the range, both slot types in every district, full id coverage map-wide.*

---

## 6. REJECTED

- **Lob / mortar / arcing weapons.** Rejected outright on designer preference. Would have been the counter to cover-camping; that role is currently unfilled and may need addressing another way.
- **Bouncing projectile.** Set aside for now.
- **Repair / heal item.** Health comes only from abduction (`PROJECT_BRIEF.md` §4). Non-negotiable.
- **Emergency ascent.** Breaks the fixed hover height rule.
- **Blink / teleport.** Previously rejected as a character ability; as an item it undermines the cover rules by breaking LOS instantly.
- **Lingering hazard fields / large smoke volumes.** Overdraw risk (`ART_DIRECTION_SPEC.md` §5.3) and poor readability at speed. **[PARTIALLY SUPERSEDED 2026-07-31 by user spec: the Plasma Trail (§3.9) is exactly this, requested by name.** The overdraw concern is answered with a hard pool cap (~28 short-lived puffs) rather than by keeping the rejection.]
- **Mines disguised as humans.** Poisons the health-pickup colour signal.
- **Stationary decoy.** Superseded by the patrolling, fake-abducting decoy.

---

## 7. OPEN

1. **Set size.** Currently 5 offensive, 6 defensive. Twisted Metal's roster was smaller than remembered; every addition is a balance problem plus an asset plus FX budget.
2. ~~**Beam Jammer** — commit or cut.~~ **[RESOLVED 2026-07-24: CUT]** (§3.7)
3. ~~**Anti-camping.** With the lob cut, no weapon currently punishes a player hiding behind cover. May need a different solution.~~ **[RESOLVED 2026-07-31: the Mothership Strike (§2.7) is the answer** — vertical area denial that ground cover can't block, telegraphed and outrunnable, so it flushes a camper without violating the LOS rule for aimed weapons.]
4. **Sniper camera** — true zoom is specified, but interaction with the chase camera's facing-lag and level horizon (`AIMING_SPEC.md`) needs resolving in-engine.
5. **Swipe edge cases** — behaviour when two mid-abduction saucers collide is defined (normal collision), but simultaneous multi-saucer overlap is not.
6. ~~**Full district distribution table.**~~ **[RESOLVED 2026-07-24: built at 4.5 — see §5.]**
7. **Damage and duration values** — all tuning values in this document are placeholders.
