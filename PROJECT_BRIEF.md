# UFO vs UFO — PROJECT BRIEF

> **Purpose:** this document carries the project state into a new conversation. It records the concept, the settled decisions with their reasoning, the rejected directions, and what remains open. Read alongside the three companion specs (arena, aiming, abduction economy).

---

## 1. THE GAME

**UFO vs UFO** — a 3D arena vehicular combat game. Essentially **Twisted Metal with flying saucers**.

Five saucers fight in an open-air arena over a caricatured Earth location. **[AMENDED 2026-07-24, user call]** The match is a **timed deathmatch with respawns — highest kills wins** (replaces the last-saucer-flying assumption used elsewhere in this doc). Weapons, defensive items, and health are acquired exclusively by abducting things from the environment with a tractor beam.

**Reference points:** Twisted Metal (primary), Mario Kart (roster differentiation, pick-up-and-play accessibility), arena shooters (health scarcity, map knowledge).

---

## 2. WHY THIS TITLE / PROJECT MOTIVATION

The title is part of the point. **"UFO vs UFO"** is a deliberate marketing experiment — a name intended to cut through noise on Steam and be instantly legible to someone browsing.

This matters as a design constraint: the title promises **symmetrical competitive saucer combat, arcadey and immediate**. The game must cash that cheque. A calm single-player sandbox under this title would mislead buyers and generate refunds — the opposite of the intended effect.

---

## 3. CORE PILLARS

1. **Pick-up-and-play.** Anyone should start having fun within seconds. No tutorial required.
2. **Runs on a potato.** Must perform on integrated graphics with no discrete GPU. This is non-negotiable and shapes art, scale, and entity counts.
3. **Efficiency of development.** Solo project. Build systems, not bespoke content. Minimise prompts, minimise wasted effort.
4. **The abduction beam is the identity.** It's the whole item economy and the thing no competitor has.

---

## 4. SETTLED DECISIONS

### Movement
- Saucers fly at a **fixed height above terrain** (terrain-following). Ground contour is a smooth ramp — hills and dunes are glided over.
- **Objects are hard obstructions.** Buildings, mesas, cliffs, masts. Saucers cannot fly over them.
- **Any cover object must be taller than hover height.** This is the fundamental level-design rule.
- **No ceiling.** Open sky always. (A ceiling was rejected as un-UFO-like; "things taller than you" achieves the same tactical result without enclosing the arena.)
- Movement is planar and omnidirectional; movement is independent of facing.

**Rationale:** open 3D flight deletes cover, chokepoints, and line-of-sight play — the things that make Twisted Metal work. Fixed hover height restores 2D-arena tactics while keeping the world visually and traversally 3D.

### Aiming
- **Twin-stick.** Left stick moves; right stick sets facing; facing *is* aim. No separate reticle, no vertical aim axis.
- **No lock-on.** Prohibited.
- Generous invisible aim assist: aim friction, projectile magnetism, inflated hitboxes.
- **Hard constraint: no weapon may reliably hit a target that has broken line of sight.** Homing weapons must lose tracking behind cover. This is what makes the arena's geometry meaningful.
- Chase camera follows facing with lag; horizon stays level.

*(See AIMING_SPEC.md — written as a migration doc, as the project currently has a free-reticle + lock-on system to remove.)*

### Item economy — abduction only
- **No pickup crates anywhere.** All items come from abducting environment objects.
- **Beam is always on, no button.** Automatic capture, at **full flight speed** — no slowdown or hovering required.
- **Greedy beam** — a capture radius, so strafing runs vacuum a swathe.
- **Most of the world is NOT abductable.** Trees, rocks, buildings are permanent scenery. Abductable is an explicit opt-in flag. (This prevents flying over a forest clearing a path through it.)
- **Three yield categories, one tier, distinguished by silhouette:**
  - Humans + livestock → **health**
  - Military vehicles → **offensive weapon**
  - Civilian/utility vehicles → **defensive item**
- Plus rare **novelty objects** that yield nothing, for playfulness.
- **No health regeneration of any kind.** Health only from abduction. Health pool is generous so fights are running battles.
- Abductable objects regenerate **diegetically** (people walk out of buildings, livestock wanders in, vehicles drive in) and **slowly**, so farming an area has a cost.
- **Scarcity is the primary balancing lever**, since capture is fast and free.

*(See ABDUCTION_ECONOMY_SPEC_V2.md)*

### Weapons — two slots
- **Right bumper** = offensive weapon. **Left bumper** = defensive item.
- One of each carried at a time; abducting the matching vehicle type replaces it.
- Defensive items include shield, chaff, mine, smoke, deflector, **drone swarm**, **cloak**.

### Arena
- First arena: **"Sector 51"** — Nevada desert. Central crash-site crater (centre of gravity, best loot, maximum risk) ringed by four districts: Mesa Maze (north, tight/ambush), Test Range (east, open/long sightlines/military hardware), Dry Wash Canyons (south, chase terrain), Facility (west, man-made/mixed, contains the only interior).
- Districts have **distinct economic character**, so "I need a weapon" and "I need health" send you to different places.
- Build order: crater + mesa maze first, then dry wash, then test range + facility.

*(See ARENA_SECTOR_51.md)*

### Characters
- **No special abilities.** Differentiation is by **stats only** — Mario Kart model.
- Differentiating axes: **beam radius** (unique to this game — how wide a swathe you vacuum), **beam strength**, speed, acceleration, durability, turn rate (which is also aim speed), size/hitbox.
- Swarm and Cloak, formerly character concepts, became **defensive items** available to everyone.

**Rationale for cutting specials:** they add a third combat input, a charge mechanic, and five bespoke balance problems. Twisted Metal's specials were often less useful than its standard weapons anyway. Mario Kart differentiates on stats alone and works fine.

---

## 5. REJECTED DIRECTIONS (do not revisit without new reasoning)

- **Calm/relaxing single-player sandbox** (drifting over a caricature of LA abducting farmers, no rush, no rivals). Genuinely appealing, but it's a different game, it doesn't match the title, and it plays away from the strengths of the arena design. Explored at length; set aside.
- **Racing / combat racer versions.** Earlier direction, abandoned.
- **Full open 3D flight with vertical freedom.** Deletes cover and line-of-sight play; makes the camera and aiming hard; was the source of persistent design trouble.
- **Arena ceilings.** Rejected as un-UFO-like.
- **Lock-on targeting.** Defeats cover, which defeats the arena.
- **Abduction as win condition / scoring mechanic.** Considered seriously. Rejected because it turns the game into a scoring game with combat attached rather than Twisted Metal. Abduction is the *economy*, not the objective.
- **Weight/speed tiers on abduction** (heavier objects requiring a slow pass). Cut for simplicity and pace; risk is carried by *location* instead.
- **Health regeneration.** Cover-shooter convention, wrong genre.
- **Human sub-type yields** (paramedic vs engineer etc.). Not legible at combat speed.
- **Blink/teleport** as a character ability.

---

## 6. OPEN ITEMS

1. **Weapon set** — what the offensive weapons and defensive items actually are, tuned to the arena's sightline profile (long at Test Range, short in Mesa Maze). Probably the highest-value next item.
2. **Character roster** — how many saucers, and their stat profiles now that specials are cut. Suggested spread: Classic (balanced), Mothership (slow/tanky/huge beam), Scout (fast/fragile/small beam), plus one or two more.
3. **Win condition** — **[RESOLVED 2026-07-24, user call]** timed deathmatch with respawns, highest kills wins. Match length and respawn timing/placement still to tune in-engine.
4. **AI behaviour** — how AI saucers navigate the arena, use cover, contest the centre, and manage the abduction economy.
5. **Asset manifest** — enumerated list of every visual asset needed (saucer variants, vehicle types, human types, livestock, arena props, terrain pieces).
6. **Audio design** — sound effect list and approach. Note: audio is free on a potato (no GPU cost), so it's an area to invest disproportionately for quality-per-effort.
7. **Art direction** — settled approach is a **single consistent low-poly asset library** (Kenney, Synty, or similar) rather than bespoke art, since consistency of source is what makes assembled assets look intentional. Not yet formally specced.

---

## 7. WORKING CONTEXT

- **Engine:** Godot 4.x, GDScript.
- **Solo developer**, side project, low art confidence — relies on asset libraries and Claude Code for implementation.
- **Planning happens in conversation; implementation happens in Claude Code.** The intent is that specs are detailed enough that the Code session implements rather than invents.
- There is an existing partial build with a free-reticle aiming system and lock-on that needs migrating per AIMING_SPEC.md.

---

## 8. COMPANION DOCUMENTS

- `ARENA_SECTOR_51.md` — first arena layout, districts, pickup geography, build phasing
- `AIMING_SPEC.md` — twin-stick aiming migration (removes reticle + lock-on)
- `ABDUCTION_ECONOMY_SPEC_V2.md` — item economy, abductable rules, yields, regeneration
