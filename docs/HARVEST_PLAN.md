# HARVEST_PLAN.md — the build plan for THE HARVEST

> ✅ **EXECUTED IN FULL, 2026-08-10** — H0→H9 built, tagged and pushed on
> branch `harvest`; the ⛳ gate after H5 was flown and cleared the same day
> ("ok tested and good. keep building"). This file is now the record of the
> ordered build; live state lives in `docs/HANDOFF.md`.

> **Read `HARVEST_SPEC.md` (repo root) first — it is the design authority.** This
> file is the ordered build: what to touch, in what order, how to know each step
> works, and what to commit.
>
> **Written 2026-08-10 at the end of the design conversation, for execution in a
> fresh session.** Everything needed to execute is in these two files plus the
> code — no conversation context is required.

---

## Where you are

```
branch:  harvest          (created 2026-08-10, pushed to origin)
base:    25a7f6a          (main, untouched — the deathmatch game)
tag:     deathmatch-v1    (the restore point, pushed)
```

`main` stays the deathmatch game. **Do not merge to main until Mike has played
the Harvest and said so.** To revert the whole direction: `git checkout main`.

**Proving arena: Sector 51** (`tests/arena_test.tscn` is `GameState.GAME_SCENE`).
Build and test there only. The other four arenas get the bank in H9.

---

## Ground rules for every step

- **Leave the game runnable.** Never end a step on a broken build.
- **All numbers to `Tuning.gd` AND `docs/NUMBERS.md`.** Never hard-code.
- **Smoke test before every commit:**
  `Godot_v4.7.1-stable_win64_console.exe --headless --path . tests/arena_test.tscn --quit-after 120`
  (exit 0 = clean). Also run `tests/shell_probe.tscn` after any menu/HUD/scene work.
- **One commit per step, tagged.** Update `docs/HANDOFF.md` at the end of each.
- **Log rulings in `docs/DECISIONS.md`.**
- Steps H1–H5 are the loop. **Playtest after H5 before building H7/H8** — that is
  the whole point of this ordering: the loop gets judged before the expensive
  parts get built.

---

## H0 — REMOVE THE REFILL MECHANIC
**Goal:** an occupied slot is a locked slot again. Empty it to reroll it.

Independent of the whole Harvest loop, tiny, and **instantly playable** — do it
first so it can be judged on its own. See `HARVEST_SPEC.md` §11.4.

| File | Change |
|---|---|
| `scripts/item_slots.gd` | **delete** `refill_offensive()` and `refill_defensive()`. `slot_wants(kind)` collapses to `slot_free(kind)` — an occupied slot no longer "wants" a vehicle at any ammo level. Keep the `dev_infinite_items` sandbox branch. |
| `scripts/tractor_beam.gd` | `_on_abducted` — drop both `else: _slots.refill_*()` branches (lines ~129 and ~135). A vehicle whose slot is occupied simply never reaches here, because `_wants()` already skipped it. |
| `scripts/Tuning.gd` + `docs/NUMBERS.md` | remove the ⚠ ON TRIAL refill flags; the random-roll-into-empty-slot half stays |

**Acceptance:** hold a machine gun with 40 rounds left and fly over a tank — it
stays parked, nothing happens. Spend the gun to empty, fly over the same tank —
you get a **random** offensive item. Same for civilian vehicles and the defensive
slot.

**Commit:** `H0 Refill removed: an occupied slot is locked again`
**Tag:** `h0-no-refill`

---

## H1 — CARGO HOLD
**Goal:** abducted humans/livestock stop healing and start riding in a hold.

**New file — `scripts/cargo_hold.gd`**
A component node, sibling of `ItemSlots` / `TractorBeam`, on both player and
rivals. Mirrors `item_slots.gd`'s shape (small, one responsibility, `changed`
signal).

```
signal changed
var count := 0
func cap() -> int              # Tuning.cargo_hold_cap
func has_room() -> bool
func add(n := 1) -> void       # clamps at cap, emits changed
func take_one() -> bool        # the bank's per-specimen upload
func dump() -> int             # returns count, zeroes it — the falter spill
```

**Edits**
| File | Change |
|---|---|
| `scenes/player/player_ufo.tscn` | add `CargoHold` node |
| `scenes/rivals/rival_ufo.tscn` | add `CargoHold` node |
| `scripts/tractor_beam.gd` | `_on_abducted`'s `_:` branch — replace `player.heal(obj.yield_amount())` with `_cargo.add(1)`. `@onready var _cargo := get_node_or_null("../CargoHold")`. Keep the `carried` counter for now; H5 replaces its drop logic. |
| `scripts/tractor_beam.gd` | `_wants()` — a saucer with a FULL hold must skip humans/livestock, same "never destroy loot for nothing" spirit as `slot_wants`. Route the health case to `_cargo.has_room()`. |
| `scripts/combat_hud.gd` | `_draw_kill_block` → cargo block. Reuse the big slanted number treatment; read `_cargo.count` / `cap()`. Keep `KILL_LADDER`-style colour escalation as the hold fills. |
| `scripts/Tuning.gd` + `docs/NUMBERS.md` | `cargo_hold_cap := 6` |

**Acceptance:** fly over cows — the HUD counter climbs, health does **not**.
At 6 the beam stops picking them up (they stay parked). Vehicles still yield
items normally.

**Commit:** `H1 Cargo hold: abduction fills a hold instead of healing`
**Tag:** `h1-cargo`

---

## H2 — THE ROVING MOTHERSHIP BANK
**Goal:** a drifting beam column you fly into to upload cargo, one specimen at a
time.

**New file — `scripts/mothership_bank.gd`** + `scenes/arena/mothership_bank.tscn`

Lift the column FX wholesale from `scripts/mothership_strike.gd` — it already
does everything needed:
- `_ready()`'s additive sheath + hot core cylinders + ground ring (lines 50–128)
- `_place_column()` (line 298) — the 140u column that reads "from orbit"
- `_ground_y()` (line 345) — the ring rides the terrain
- `Sfx.attach_loop(_hum_anchor, "beam_loop")` at pitch 0.6 — the big-beam hum

**What is new**
- **Drift.** Slow lissajous over the arena bounds at fixed altitude — no
  collision, no pathing, nothing to hit (the ship is above the top of the
  screen; only the column is in the world). `bank_drift_speed`.
- **Deposit detection.** Each `_physics_process`, walk `GameState.combatants()`;
  a saucer within `bank_radius` horizontally (any altitude), not wrecked, not
  stunned, with `CargoHold.count > 0`, is uploading.
- **The upload.** One `take_one()` per `bank_upload_interval`, each spawning a
  riser: a small unshaded mesh that lerps up the column and fades out — code
  built, no lights (PERFORMANCE.md). Leaving the radius stops it and **keeps the
  remainder** — that is the whole drama of the step.
- **Colour: neutral**, not an identity colour.

**Cancel the strike item** (§3.1 of the spec — the reuse is what makes the beam
unambiguous):
| File | Change |
|---|---|
| `scripts/tractor_beam.gd` | remove `"mothership"` from `OFFENSIVE_POOL` |
| `scripts/Tuning.gd` | `item_full_ammo` — drop the `"mothership"` case |
| `scripts/combat_hud.gd` | drop `_icon_strike` from the icon router + `OFF_NAMES` |
| `scripts/mothership_strike.gd` | **keep the file** (it is the FX donor and a revive path); it simply stops being grantable |

**Edits**
| File | Change |
|---|---|
| `scripts/sector51_arena.gd` | instance the bank in the arena build |
| `scripts/Tuning.gd` + `docs/NUMBERS.md` | `bank_radius`, `bank_upload_interval := 0.5`, `bank_drift_speed`, `bank_altitude` |

**Acceptance:** the column is visible from across the map and drifts. Fly into it
with 6 cargo — specimens leave one at a time, visibly, over ~3s. Fly out at 3 and
the hold still holds 3.

**Commit:** `H2 The bank: the orbital strike becomes the roving mothership`
**Tag:** `h2-bank`

---

## H3 — SCORE, HEAL, AND THE WIN CONDITION
**Goal:** banking is the score and the only heal; kills stop winning.

**`scripts/GameState.gd`** — the big one.
- `_scores` becomes **banked cargo**, not kills. Add `_kills` as a separate
  dictionary so the kill feed and callouts survive without being the score.
- `record_bank(saucer, n := 1)` — increments, emits `changed`, checks the quota.
- `record_kill()` keeps firing `kill_scored` (the callout and shared-credit logic
  in `health.gd::_credited` are untouched) but **no longer increments the board**.
- End conditions: **`"QUOTA"`** (someone hit `harvest_quota`) · **`"TIME UP"`**
  (most banked) · **`"LAST SAUCER"`** (H4 adds elimination; stub the hook here).
- `_winner()` reads banked.
- Keep `scoreboard_lines()` working — change the number it prints.

**Edits**
| File | Change |
|---|---|
| `scripts/mothership_bank.gd` | each upload → `GameState.record_bank(saucer, 1)` **and** `Health.heal(Tuning.bank_heal_per_specimen)` |
| `scripts/health.gd` | header comment: healing now comes from BANKING, not abduction (`heal()` itself is unchanged — the caller moved) |
| `scripts/combat_hud.gd` | banked/quota readout + rivals-remaining |
| `scripts/match_result.gd` | line 454 `"kills"` → banked; podium copy |
| `scripts/scoreboard.gd` | line 49 rows on banked |
| `scripts/SaveData.gd` | `record_match(arena_id, banked, rank)`; dict key `"kills"` → `"banked"` (old saves just fall back to no record) |
| `scripts/arena_select.gd` | the per-row best badge reads the new key |
| `scripts/match_intro.gd` | the start card announces the mode + quota |
| `tests/_shot_beats.gd`, `tests/_shot_hud.gd` | they call `record_kill` directly — update to `record_bank` where the shot needs a score |
| `scripts/Tuning.gd` + `docs/NUMBERS.md` | `harvest_quota := 20`, `bank_heal_per_specimen := 12`, `match_time := 180` |

**`match_time` may be raised — Mike approved this on 2026-08-10** (*"ya u cn make
the match time longer"*), superseding the 2026-08-01 2-minute round. 180s is the
first guess: it is roughly 3.5 uncontested harvest→bank cycles, so the quota is
reachable only if you are efficient, and combat is what stops you. **Re-time it
once H5 is playable** — measure one real cycle (gather 6, fly to the bank, upload
6) and set the match to about 4 of them.

**Acceptance:** banking scores and heals. Reaching the quota ends the match with
reason QUOTA. Clock expiry gives it to the most banked. Results and arena select
show banked, not kills. Kill callouts still fire; the board ignores them.

**Commit:** `H3 Banking is the score and the only heal; quota wins`
**Tag:** `h3-score`

---

## H4 — THE NOTCHED HEALTH BAR
**Goal:** three notches, four segments; a falter costs cargo and a permanent
quarter; the fourth is fatal.

**`scripts/health.gd`**
```
var notches_broken := 0          # 0..3
var eliminated := false
func original_max() -> float     # the un-shrunk pool
func segment_top() -> float      # original_max * (1 - 0.25 * notches_broken)
func segment_bottom() -> float   # original_max * (1 - 0.25 * (notches_broken + 1)), floors at 0
```
- `take_hit`: **CLAMP** — `health = maxf(health - damage, segment_bottom())`.
  A hit can never carry past a notch. When `health <= segment_bottom()`:
  `notches_broken < 3` → `_falter()`, else → `_die()` (elimination).
- `heal()`: clamps to `segment_top()`, never `max_health`.
- `_falter()`: `notches_broken += 1`, emit a new **`faltered`** signal alongside
  the existing tumble path, dump the cargo hold (H5 spawns the drops), respawn at
  `segment_top()` of the NEW segment.
- `_die()`: `eliminated = true` — out of the match, not respawning.
- **Items are kept** through a falter. Cargo is what it costs.

**`scripts/saucer_damage.gd`** — `_on_health` currently ladders on a health
fraction. **Change it to read `notches_broken` directly** (0–3 → the four
states). The ladder becomes one-way for free and the states can never visually
repair as the bar shrinks.

**Edits**
| File | Change |
|---|---|
| `scripts/player_ufo.gd` | `_on_died` path splits: falter → tumble + respawn (existing behaviour) · elimination → tumble + match over |
| `scripts/rival_ufo.gd` | same split; an eliminated rival leaves play |
| `scripts/GameState.gd` | track eliminated combatants; `rivals_remaining()`; fire `_end_match("LAST SAUCER")` when the field is clear; player elimination ends the match |
| `scripts/combat_hud.gd` | the slim top bar gains three notch marks and visibly **shortens** as segments are lost |
| `scripts/Tuning.gd` + `docs/NUMBERS.md` | `notch_count := 3`, `notch_clamp := true` (the "for now" flag — flipping it to false is the overflow rule) |

**Acceptance:** take damage — the bar floors at each notch and you falter. Three
falters, then the fourth segment drains to zero and you are out. Max health
visibly shrinks each time. Banking never heals above the current segment top.
The ship's damage state never improves.

**Commit:** `H4 Notched health: three falters, then you are out`
**Tag:** `h4-notches`

---

## H5 — DROPPED CARGO
**Goal:** a falter spills the whole hold; the crash site becomes a contested
pile.

| File | Change |
|---|---|
| `scripts/tractor_beam.gd` | `_on_died` (line 291) currently spills `carried * drop_on_wreck_fraction`. **Replace:** spill the WHOLE `CargoHold.dump()`, on `faltered` as well as `died`. Keep the existing `DROP_RING_MIN/MAX` scatter and `begin_drop` — it already works and was a playtest call. |
| `scripts/human.gd` | dropped specimens get a **lifetime** (`cargo_drop_lifetime`) and a fade-out tell in the last second or so. Re-abducted before that, they behave normally. |
| `scripts/Tuning.gd` + `docs/NUMBERS.md` | `cargo_drop_lifetime := 25.0`; retire `drop_on_wreck_fraction` |

**Acceptance:** knock a rival through a notch — its entire hold spills at the
crash site, grabbable by anyone, gone after ~25s.

**Commit:** `H5 A falter spills the whole hold`
**Tag:** `h5-drops`

> ### ⛳ PLAYTEST GATE
> **Stop here and have Mike play it.** The loop is complete: harvest → carry →
> bank → get knocked down → lose it → scramble. Rivals are still the dumb
> deathmatch AI, and that is deliberate — the loop must be judged before H8 gets
> built. Update HANDOFF with the queue.

---

## H6 — WEAPON COLOURS + TORPEDO REWORK
**Goal:** colour answers *what*, not *who*. Torpedoes get the 3-round shuffle.

**`scripts/art_pipeline.gd`** — one table, three consumers:
```
const WEAPON_COLORS := {
    "missile": RED, "machine_gun": GREEN, "sniper": PURPLE,
    "scatter": RAINBOW_MARKER, "radial": YELLOW,
    "shield": BLUE, "boost": GOLD_WHITE, "cloak": WHITE,
    "mine": BLACK_RED, "emp": CYAN,
}
static func weapon_color(id: String) -> Color
```
Read by **projectile FX**, **HUD icon**, and **hull splatch** — never
re-declared.

**Projectiles: white-hot core + coloured glow/trail** (spec §10.4) — world colour
now varies between arenas, so a hue tuned against one sky is not enough. Touches
`gun_tracer.gd`, `missile.gd`, `sniper_laser.gd`, `scatter_beam.gd`,
`radial_blast.gd`, `mine_item.gd`.

⚠ **One architectural change:** the hull splatch must take the WEAPON's colour,
so `GameState.damage_dealt` (or `Health.take_hit`) has to carry a weapon id.
Add an optional `weapon := ""` argument — every weapon already passes `attacker`
through the same path, so this is one more parameter, not a new wiring pattern.
`hit_feedback.gd` reads it.

**Torpedo** — `scripts/missile_launcher.gd`:
- `missile_salvo := 1` (was 2) — one projectile per pull. The paired-tube logic at
  lines 126–156 collapses to a single launch.
- `item_missile_rounds := 3` (was 2).
- **Shuffle, not roll:** on grant, build a 3-entry magazine containing exactly one
  *lesser* (slow/indirect) missile in a random position. Never a per-shot 50/50 —
  that makes a pickup a dud on two bad rolls.

**Drones sidelined** (spec §11.2) — remove `"drone_swarm"` from `OFFENSIVE_POOL`,
add `Tuning.drone_sidelined := true`, keep `drone.gd` / `drone_swarm.gd` intact
behind the flag exactly like `saucer_hull_override`.

**Acceptance:** every projectile is its weapon's colour with a white core and
reads against both a dark and a light background. HUD icons are filled in the
weapon colour, hollow when spent. The splatch names the weapon. A torpedo pickup
gives three shots, one of which is visibly the lesser missile.

**Commit:** `H6 Colour answers what, not who; torpedo is a 3-round shuffle`
**Tag:** `h6-colour`

---

## H7 — THE SCIENTIST
**Goal:** a repeating, escalating, defended high-value specimen that forces
convergence.

- **New `scripts/scientist.gd`** extending `human.gd`. Worth `scientist_values[n]`
  cargo — the one exception to all-cargo-is-1.
- **It is CARGO, not score** — grabbing banks nothing; you have to fly it home.
  This is the load-bearing balance decision (spec §8).
- Spawns 3× at ~25% / 55% / 85% of the match at a lit facility, **location
  announced only at spawn** and varied — otherwise everyone parks there early and
  normal play stops.
- **Guarded by a couple of `shotgunner.gd`s** — existing machinery; a careless
  grab costs health so whoever commits arrives weaker.
- Distinct bright tell on the carrier so the whole lobby knows who has it.
- `Tuning` + `NUMBERS`: `scientist_spawns := 3`, `scientist_values := [3,5,7]`,
  `scientist_spawn_fracs := [0.25,0.55,0.85]`.

**Acceptance:** the facility lights up mid-match, a fight happens over it, and
the carrier is visibly marked all the way home.

**Commit:** `H7 The scientist: three escalating contests, and it is cargo`
**Tag:** `h7-scientist`

---

## H8 — RIVAL HARVEST AI
**Goal:** rivals harvest, bank, and hunt carriers. **The largest single cost in
the direction, and the one that decides whether the mode works.**

`scripts/rival_ufo.gd` — the brain is `_think()` (line 300) over
`enum State { HUNT, FIGHT, FLEE }`.

- **Add `HARVEST` and `BANK` states.** `_nearest_yield("health")` (line 570)
  already finds abductables by category — that is the seed for specimen seeking.
- **Bank when the hold is full, when hurt, or when the clock is short.** The
  hurt case matters: banking is the only heal, so a wounded rival that never
  banks simply dies.
- **Read cargo and prioritise loaded targets** — `_nearest_enemy()` (line 536)
  gains a cargo weighting. This is what makes the hull tell matter in both
  directions.
- **Defend a run** — a rival being chased with a full hold should use its
  defensive item, which is exactly what the five defensive items are for.

**Acceptance:** with the player idle, rivals still fill holds, run to the bank,
and score. A rival with 6 cargo gets hunted by other rivals.

**Commit:** `H8 Rivals harvest: seek, fill, bank, and hunt carriers`
**Tag:** `h8-ai`

---

## H9 — SHELL, ARENAS, AND CLEANUP
- Bank instanced in the other four arenas (`crucible`, `kansas`, `nevada`,
  `farmland`), each with a drift region fitted to its bounds.
- Kill-feed and callout wording updated for a game where kills are not the score.
- `tests/shell_probe.tscn` extended: exactly one bank in a loaded arena.
- `docs/ROADMAP.md` — add **PHASE 9 — THE HARVEST** with these steps; mark the
  deathmatch phases historical.
- `docs/GAME_SPEC.md`, `ABDUCTION_ECONOMY_SPEC_V2.md`, `WEAPONS_SPEC.md`,
  `HUD_SPEC.md`, `CLAUDE.md` — rewrite the load-bearing lines this pivot
  overturns (health source, win condition, kills-as-score, one-identity-colour,
  the mothership item). **`HARVEST_SPEC.md` is the authority where they
  conflict**; add a banner to each saying so.

**Commit:** `H9 The Harvest across all arenas; specs reconciled`
**Tag:** `h9-shell`

---

## The CLAUDE.md rewrites (do these in H9, not before)

These are load-bearing lines that this direction **overturns**. Listed so nothing
is missed:

| Current rule | Becomes |
|---|---|
| "health comes ONLY from abducting humans/livestock" | health comes ONLY from **banking** |
| "timed DEATHMATCH with respawns, highest kills wins" | the Harvest: quota / wreck-the-field / most-banked |
| "kill credit is shared… kills stay the ONE score" | shared credit **logic stays**; kills stop being the score |
| "ONE IDENTITY COLOUR PER COMBATANT, ON EVERYTHING IT EMITS" | **retired** — weapons own colour; saucer identity parked |
| "the hull splatch is the whole you-are-being-attacked tell" | unchanged as a mechanism; takes the **weapon's** colour |
| "every item carries ≥2 ammo" | unchanged; torpedo goes to 3 |
| "RANDOM YIELD + REFILL… an occupied slot gets its held item REFILLED to full" | **refill removed** (H0) — occupied slot is locked, random roll into an empty slot only |
| mothership item in the weapon set | **cancelled** — it is the bank |
| drones in the item set | **sidelined** behind a flag |

---

## Open questions for Mike (non-blocking — assumptions are in place)

1. **The torpedo "dud"** — assumed to be the *lesser missile*, not a misfire.
2. **Turbo / cloak / EMP colours** — assumed gold-white / white / cyan.
3. **Does the shotgunner yield cargo?** Assumed yes, worth 1.
4. **Saucer identity colour** — parked; needs a call before any art pass.

*(Closed 2026-08-10: **the match may run longer than 120s.** See H3.)*
