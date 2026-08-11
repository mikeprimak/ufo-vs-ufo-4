# ABDUCTION ECONOMY SPEC (v2)

> ⚑ **2026-08-10 — THE HARVEST PIVOT. `HARVEST_SPEC.md` (repo root) is the design authority and WINS wherever this document conflicts with it.** Headlines it overturns here: humans/livestock yield **CARGO**, not health — they ride in a hold (cap 6) and are BANKED at the roving mothership for score AND the game's ONLY heal (§2–§4) · abduction is the OBJECTIVE now, not just the item economy · the refill mechanic is removed (§11.4 — occupied slot = locked, random roll into an empty slot only) · the scientist is the one specimen worth more than 1 (§8). The beam, the swipe, the category split and the plentiful-abundance ruling all still stand.

> **This system replaces conventional pickup boxes entirely.** There are no floating crates or spawned pickup items in the arena. All health, weapons, and defensive items are acquired by abducting objects from the environment with the tractor beam. This document supersedes v1.

**Changes from v1:** no weight/speed tiers (everything captures at full speed); no health regeneration; three clearly-differentiated yield categories; simplified yield mapping.

---

## 1. CORE MODEL

- **The tractor beam is always active. There is no abduct button.**
- Any **abductable** object entering the beam's capture volume is automatically pulled up and consumed.
- **All abduction occurs at full flight speed.** There is no requirement to slow down or stop for any object. Stopping in an arena brawler is death; the economy must not require it.
- Abduction yields health, an offensive weapon, or a defensive item depending on what was abducted.

**Design intent:** abduction is the game's identity and its entire item economy. The player's only decision is *where to fly*.

---

## 2. NO HEALTH REGENERATION

**Health does not regenerate under any circumstances.**

- No passive regen, no out-of-combat regen, no timed recovery.
- Health is obtained **solely** by abducting humans and livestock.

**Rationale:** regenerating health is a cover-shooter convention and is wrong for an arena brawler. It removes the pressure that makes the health economy meaningful and undermines the value of populated areas. Twisted Metal and arena shooters both use scarce, contested health pickups — that scarcity is a core source of tension.

**Health pool should be generous.** With 5 saucers in a cover-dense arena, fights need to last long enough that positioning, cover, and route decisions matter. Long health bars mean running battles rather than instant kills, giving players time to disengage, break line of sight, refill from a populated area, and re-enter. Short fights would waste the arena design.

---

## 3. THE ABDUCTABLE PROPERTY

**Critical rule: most of the world is NOT abductable.**

Objects carry an explicit `abductable` flag. Only flagged objects can be pulled up. Everything else is permanent scenery, ignored entirely by the beam.

**NOT abductable (permanent scenery):**
- Trees, forests, vegetation
- Rocks, boulders, terrain features
- Buildings, hangars, bunkers, structures
- Fences, walls, masts, radar dishes
- All arena geometry and cover objects

**Abductable:**
- Humans (civilians, scientists, soldiers — all types)
- Livestock (cows etc.)
- Military vehicles (tank, jeep, APC, parked aircraft)
- Civilian/utility vehicles (ambulance, fire truck, police car, van, car)
- A small number of **novelty objects** yielding nothing (§6)

**Rationale:** flying over a forest must not strip the map of trees. Scenery persistence keeps districts visually distinct across a match, keeps the beam selective rather than indiscriminate, and makes abductable objects read as loot on sight.

---

## 4. BEAM CAPTURE VOLUME ("greedy beam")

- The beam has a **capture radius** — objects near the saucer are pulled in, not only those directly beneath.
- Radius is generous enough that a strafing run vacuums a swathe rather than requiring precise threading.
- **Beam radius is a per-saucer stat** and a primary differentiator between characters (see §9).

**Tunable:** `beam_capture_radius` (per saucer), `beam_pull_speed`.

---

## 5. YIELD CATEGORIES — three types, visually distinct

**There is exactly one tier. All objects are captured at full speed.**

| Category | Source objects | Yields |
|---|---|---|
| **Health** | Humans, livestock | Health restoration |
| **Offensive** | Military vehicles (tank, jeep, APC, parked aircraft) | Offensive weapon |
| **Defensive** | Civilian/utility vehicles (ambulance, fire truck, police car, van) | Defensive item |

**Legibility is mandatory.** The three categories must be distinguishable at combat speed by silhouette and colour:
- **Person silhouette** = health
- **Military vehicle silhouette** = offensive weapon
- **Civilian vehicle silhouette** = defensive item

Add a subtle colour tint, glow, or icon above abductable objects if silhouette alone is not readable at speed. Players must be able to route toward the resource they need without stopping to inspect objects.

**Do NOT differentiate by human sub-type** (e.g. paramedic vs engineer vs scientist). Human sub-types are not legible at combat speed. All humans yield health.

---

## 6. NOVELTY OBJECTS

A small number of grabbable-but-worthless props (portable toilet, mailbox, road sign, etc.) yield nothing when abducted. These exist so the world isn't a pure loot piñata and abduction retains a playful quality. Keep rare and clearly non-valuable.

---

## 7. WEAPON SLOTS

The player carries **two items simultaneously**:
- **One offensive weapon** — fired with the right bumper
- **One defensive item** — deployed with the left bumper

~~Abducting a military vehicle replaces the current offensive weapon. Abducting a civilian vehicle replaces the current defensive item.~~ There is no inventory beyond these two slots.

~~**[AMENDED 2026-07-27, USER RULING — A FULL SLOT IS LOCKED. Supersedes replace-on-abduct.]**~~ **SUPERSEDED 2026-08-01 — see RANDOM YIELD + REFILL below.**
"Abducting a new item should not replace the one you have if you already have one (offensive and defensive). You have to use the item to clear your slot before it can refill."

**[AMENDED 2026-08-01, USER RULING — RANDOM YIELD + REFILL. ⚠ EXPERIMENT ON TRIAL: the user has said "we may change the ammo system yet again" — treat as provisional, playtest verdict pending. Supersedes both the full-slot lock and vehicle-decides-the-item.]**
"Weapon pickups should now be random — any tank can give the player any weapon. If a player has depleted their ammo, abducting a new tank gives them a random weapon. If they have not depleted their ammo, it refills their ammo for the current weapon. Same with defensive items and civilian vehicles."

- **The vehicle's type no longer picks the item.** Abducting any military vehicle into an EMPTY offensive slot grants a **random** weapon from the full offensive set; any civilian vehicle into an empty defensive slot grants a **random** defensive item. The roll happens at abduction time (`tractor_beam._on_abducted`); a vehicle's `item_id` survives only as its model dressing and as the dev sandbox's deterministic picker.
- **An OCCUPIED slot is refilled, not replaced:** the vehicle tops the item you already hold back up to full ammo. What you hold never changes unless you emptied it first.
- ~~**The intended choice:** spend freely and gamble on the roll, or hoard the item you like and every vehicle just keeps it stocked. For the fork to exist, **every item carries at least 2 ammo** (machine gun 150 · missile 2 · radial 3 · drones 2 · sniper 2 · scatter 3 · mothership 2).~~ **BOTH HALVES SUPERSEDED 2026-08-10:** the hoard fork died with the refill (HARVEST_SPEC §11.4) and the ≥2 floor died with it (§11.4a). **Magazines are PER ITEM now** — torpedo 3 · machine gun 100 · sniper 1 · shotgun 2 · area blast 2 · shield 1 · turbo 1 · cloak 2 · mine 1 · EMP 1 — because ammo is how an item is priced, and an empty slot is the only slot that takes a roll, so a one-shot is also the fastest reroll you can buy.
- **The defensive slot has ammo now too** — the slot empties on the last deploy (supersedes §3.1's empty-on-deploy for the slot; the deployed effect's own lifetime is unchanged). ~~2 deploys each~~ **per item since 2026-08-10** — one map for both slots, `Tuning.item_full_ammo(id)`.
- The lock's one surviving rule: the beam still won't pick a vehicle up when its slot is full **and** already topped up — eating it would change nothing, and loot is never destroyed for nothing.
- Health is never refused (the heal clamps at the pool). Rivals live under the identical rules.

**Defensive item examples:** shield, chaff/flare (breaks homing), proximity mine, smoke/scrambler, deflector, **drone swarm** (deploys harassing drones), **cloak** (brief invisibility).

*(Swarm and Cloak were formerly character abilities; they are now deployable defensive items available to all players.)*

---

## 8. DISTRIBUTION — risk/reward geography

> **[AMENDED 2026-07-24, user playtest ruling — ABUNDANCE]** This section is **superseded**: district-divided loot played wrong. Pickups are spread **evenly across the whole arena** and kept **plentiful** — every area has a few of each category, and using one should leave another in sight. District *bias* may return later only as flavor on top of abundance, never as scarcity.

**Governing rule: the more exposed the position, the better the loot.**

Because yields are tied to object type, and object types are concentrated by district, **each district has an economic character**. "I need a weapon" and "I need to survive" send players to different parts of the map. This is the primary strategic value of the arena's geography.

| District | Abductable population | Economic role | Risk |
|---|---|---|---|
| **Test Range (east, open)** | Military vehicles, parked aircraft | Offensive weapons | Very high — longest sightlines in map |
| **Facility (west)** | Military + utility vehicles, scientists | Mixed offensive/defensive | High — dense, ambush-prone |
| **Crater (centre)** | Investigators (humans), some vehicles | Health + mixed | Maximum — arena centre of gravity |
| **Dry Wash (south)** | Livestock, occasional civilian vehicle | Health, some defensive | Medium — safer, requires travel |
| **Mesa Maze (north)** | Sparse humans | Minor health only | Low — safe retreat, poor loot |

**Do not distribute loot evenly.** "Where do I fly next" must be a live question roughly every 30 seconds.

---

## 9. SCARCITY IS THE PRIMARY BALANCING LEVER

> **[AMENDED 2026-07-24, user playtest ruling — ABUNDANCE]** Superseded with §8: err toward **plentiful**, not scarce. Weapons and health regenerate fast (~8–15s + a short walk-in) and are everywhere. Diegetic regeneration (§10) still applies — nothing pops.

With full-speed capture and no tiers, acquisition is fast. **Object scarcity and regeneration rate are therefore the main tools for keeping the economy tense.**

- **Military vehicles should be relatively rare** and slow to regenerate. If everyone is always armed, weapons stop feeling like a prize.
- **Populated areas must be specific places, not evenly spread.** If humans are everywhere, the no-regeneration rule is undermined because topping up becomes trivial.
- **Watch for abundance in playtesting.** The moment the economy feels plentiful, all tension leaks out. Err toward scarce.

---

## 10. REGENERATION (of abductable objects)

Abductable objects replenish over time so the arena never fully depletes.

**Regeneration must be diegetic:**
- Humans **walk out of buildings** and doorways
- Livestock **wanders in** from map edges
- Vehicles **drive in** along roads/runways

Objects must not pop into existence.

**Regeneration is slow enough that farming an area has a real cost.** If a player strips a district, it stays thin long enough to push them to range elsewhere. This is what keeps players circulating.

**Tunable:** `regen_interval` and `regen_cap` per district and object type.

---

## 11. FEEDBACK REQUIREMENTS

Abduction is the signature action and must feel good:

- **Visible beam** — bright column/cone under the saucer whenever capturing.
- **Per-capture feedback** — each object gives a distinct sound and visual pop. Rapid multi-captures produce a satisfying rhythmic sequence, not one merged effect.
- **Pitch variation** on repeated captures so hoovering a group sounds musical.
- **Clear yield indication** — the player must immediately understand what they gained (health tick, weapon acquired, defensive item acquired).
- Captured objects are **visibly drawn upward** into the saucer, not deleted.

---

## 12. TUNING VALUES (central config)

| Value | Purpose |
|---|---|
| `beam_capture_radius` | Per-saucer capture volume |
| `beam_pull_speed` | Draw-up speed |
| `health_max` | Health pool (generous) |
| `yield_health_human` | Health from a human |
| `yield_health_livestock` | Health from livestock |
| `regen_interval_*` | Per-district/object regeneration rate |
| `regen_cap_*` | Per-district population cap |

---

## 13. EXPLICITLY PROHIBITED

- No abduct button — capture is automatic.
- No health regeneration of any kind.
- No conventional pickup boxes, crates, or spawned item pickups.
- No abduction of scenery (trees, rocks, buildings, cover objects).
- No weight tiers or speed requirements — everything captures at full speed.
- No human sub-type yield differentiation — all humans yield health.
- No abduction-based scoring or win condition. Abduction is the **item economy only**; the win condition is combat-based (**[AMENDED 2026-07-24]** timed deathmatch with respawns, highest kills wins — was "last saucer flying").

---

## 14. ACCEPTANCE TESTS

1. Flying over a forest at any speed removes no trees.
2. Flying at full speed over a group of humans captures them in sequence with individual feedback per capture.
3. A tank is captured at full speed — no slowdown required.
4. No pickup crates exist anywhere in the arena.
5. Health never increases except by abducting humans or livestock.
6. Abducting a military vehicle replaces the offensive weapon; abducting a civilian vehicle replaces the defensive item.
7. The three yield categories are distinguishable at combat speed without stopping.
8. A depleted district visibly repopulates over time via humans exiting buildings / livestock wandering in / vehicles driving in.
