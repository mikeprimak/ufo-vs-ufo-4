# UFO vs UFO — Game Design Spec (Arena Brawl)

> Single source of truth for what the game *is*. If code and this doc disagree, this doc wins unless the change is recorded in DECISIONS.md. **This is the ARENA-BRAWL version** (Carmageddon-with-UFOs), pivoted from an earlier free-flight racer. Much of the combat/feel machinery is lifted from that racer build; the racing *spine* is replaced by an arena spine.

> **PROJECT PRIORITY: RECOGNITION ("glory") over profit.** The goal is a game that is recognized, reviewed, and liked. Raises the polish bar (ships when it *feels great*) and makes distinctiveness + visibility first-class (see §20). Likely free/cheap.

## 1. One-line pitch
An open-arena UFO brawl: hover around a battlefield abducting humans with your tractor beam while fighting rival saucers and blasting ground forces — most humans abducted wins. Carmageddon's chaotic sandbox energy, but you're a friendly-menace UFO hoovering up people. Runs on a potato, instantly playable, unmistakably its own thing.

## 2. Design pillars (never violate)
1. **Instantly legible.** New player gets it in 5 seconds: fly around, grab humans, shoot rivals, most humans wins. No manual.
2. **Runs on a potato.** Smooth on integrated graphics / no GPU. Performance beats fidelity. See PERFORMANCE.md.
3. **Feel over content.** The flight, the reticle combat, and the *voomp* of abducting humans must feel great with placeholder shapes before any art.
4. **Chaotic but readable.** It's a mayhem sandbox, but the player must always be able to read the battlefield — who's shooting them, where the humans are, who's winning.
5. **You can't really die.** Get wrecked → explode → regenerate → keep going. Cost is time, never a game-over. Forgiving beats punishing (Carmageddon's original model; its punishing sequel felt worse).

## 3. Signature moments to protect
- **Creep-and-grab:** ease along a sidewalk full of people, hoovering them up one after another — *voomp voomp voomp*.
- **Reticle combat:** track a juking rival saucer with the free-floating reticle and shred it.
- **Missile anticipation:** fire a slow homing missile across the arena and watch it chase.
- **The steal:** wreck a rival who's loaded with abductees and watch them spill their catch for you to grab.
- **Mayhem:** tanks firing up at you, planes strafing, a battlefield of chaos you hover through.

## 4. Movement & controls (omnidirectional twin-stick, fixed height)
The saucer is a hovering disc with **no facing / no front** — it moves any direction freely, like a classic twin-stick shooter. This eliminates any "flying blind behind me" problem: there is no behind.
- **Left stick / WASD:** omnidirectional movement — push a direction, go that direction, regardless of orientation. **Throttle is analog via how far you push** (ease the stick for slow creep-and-grab; full for fast). At zero input the saucer **stops and hovers in place** (no drift). Keyboard: WASD moves; movement magnitude is full (a "walk"/creep modifier could be added later if needed).
- **Right stick / mouse:** fully **detached aim reticle** — roams freely across the screen, independent of movement. (Lifted from the racer build.)
- **Right trigger / left-click:** machine gun (cone-spread; hold to stream).
- **Left trigger / right-click:** homing missile (tap).
- **Boost** (face button / Shift): heat-managed dash to reposition/disengage.
- **Shield** (face button / E): hold to deflect bullets/block missiles, drains the heat gauge (shared with boost). Lifted from racer.
- **Tractor beam is AUTOMATIC** — no button. See §6.
- **Pause:** Start / Esc.
- The saucer may **cosmetically tilt** in its travel direction for flavor, but there is NO functional facing and movement is fully omnidirectional. **Never add turn-to-face + throttle (tank controls)** — it reintroduces the blind-spot problem the disc shape avoids.

## 4a. Height
- The saucer hovers at a **fixed height above the terrain**, following ground contour automatically (rises/falls with hills, stays the same distance up). No manual altitude.
- Consequence — a clean, readable layering: **rival UFOs are at your height** (you fight them); **humans + ground enemies are below you** (you abduct or blast them); **planes rise to your height** (they become fightable). You never confuse a shoot-target with a grab-target because they're at different heights.
- No vertical axis to control → keeps the twin-stick scheme clean and pick-up-and-play.

## 5. Camera (lifted angle from the racer, but FIXED orientation)
- Same **distance / height / tilt** as the racer's chase cam (the familiar 3/4-ish behind-and-above angle).
- BUT **fixed orientation** — it does NOT rotate to follow the craft (the craft has no facing to follow). "Push left = go left on screen" is always true. This is the twin-stick requirement; a rotating camera + omnidirectional movement = disorientation.
- Pull back far enough to read the battlefield (Rare's lesson: more pullback = more room). Light dynamic sway/zoom OK; orientation stays locked.
- Must keep the player + nearby threats + grabbable humans readable at once. Consider a subtle zoom-out in dense combat.

## 6. Tractor beam & abducting humans (automatic — the signature verb)
- **Automatic:** hover over a grabbable target for a short **dwell**, and the beam pulls it up. No button. (Frees a control and makes it feel effortless.)
- **Creep-and-grab:** because throttle is analog, ease slowly over a line of humans to hoover them one by one. Dwell tuned short enough that creeping grabs at a satisfying pace; each grab is juicy (beam cone + *voomp* + figure rising).
- **The dwell creates a vulnerable moment:** you linger over a human, briefly slow/committed — a rival can ram you or steal the human. This is where competition for humans lives. NOT instant.
- Humans you've abducted are *held* (carried); see §7 steal/drop.

## 7. Win condition & scoring (Option 1 + timer backstop)
- Humans are a **shared, depleting pool** scattered across the arena. Everyone (player + rivals) competes to abduct them.
- **Win = most humans abducted.** The match ends when **either** the human pool runs out **or** a match timer expires — whichever first. Most abducted at that point wins. (Humans may respawn slowly so the pool doesn't starve before the timer; tune so matches usually end dramatically near a depleted pool.)
- **Steal/drop mechanic (ties combat to abduction):** when a UFO is wrecked, it **drops some of its carried humans** back onto the battlefield, grabbable again. This applies to the player too (symmetry + catch-up). So attacking a leader is how you catch up, and a big lead is never safe. This makes combat the *means* to win the abduction race — no separate "destroy all rivals" win condition needed.
- **Ground enemies** don't score directly but threaten you (damage, knock you out of a beam, make you drop humans if they wreck you). Clearing them makes an area safe to farm.

## 8. Combat (lifted from racer, now central)
- **Machine gun — cone-spread/bloom** (continuous fire, each beam randomly deviated within a tight cone; tight-but-forgiving so aiming matters but range is viable; accuracy scales damage). Pooled tracers. Lifted.
- **Homing missile** — slow travel, lazy turn (dumb enough to miss/dodge), retargets mid-flight, bright trail. Lifted.
- **Ramming** — saucer-vs-saucer weighty shove (mass matters); shove rivals into ground/hazards. A real tactic. Lifted from the three-feel collision system.
- **Collision feels** — shallow graze / hard thud / shove. Lifted.
- **Boost + shield** share a heat gauge (boost to reposition, shield to tank fire); overuse overheats. Lifted.
- Reticle aim decoupled from movement (§4). Depth is simpler than the racer's (mostly a plane below you) — can trim the twin-reticle system to what a fixed-height arena needs.

## 9. Ground forces (core to MVP — build early)
Below-you threats that make the battlefield dangerous and give the guns constant purpose:
- **Tanks** — stationary/slow, fire up at you (aimed shots you can dodge). Tougher; reward missiles.
- **Armed humans (shotgunners)** — on foot, fire up at you at close range. **Can be grabbed OR shot** — a fun player choice (abduct to neutralize + score, or just blast). Note: keep abductees/enemies as broad silly archetypes, never real people/groups.
- **Planes** — fly up to your height and strafe you; mobile, must be tracked and shot like a rival. Bridge between ground and air threats.
- Ground forces don't score, but wrecking you costs time + drops your carried humans, so they protect the human pool by threatening you near it.

## 10. Damage / death / regen (can't die — Carmageddon model, lifted)
- Take damage → at zero health, **explode, regenerate in ~1.5s, keep going.** No lives, no game-over, no fade-to-black. (Lifted from racer.)
- Being wrecked costs **time** + **drops carried humans** (§7). That's the whole penalty.
- **No manual repair economy** (deliberately cut for pick-up-and-play): health **auto-regenerates** when not taking fire, or is restored on regen after a wreck. No credits, no repair button, no upgrades. (Simplified from Carmageddon.)
- **Universal fallback / relocate:** stuck / out of bounds → relocate to a valid arena position. Lifted.

## 11. The arena
- A **bounded open space** (invisible walls + ceiling + relocate — lifted). Not a track. Fixed-height plane of play with terrain contour below.
- Populated with: scattered **humans** (the pool), **ground forces**, **pickups** (ammo; maybe temporary power-ups later), and **hazards / structures** (to ram rivals into, to take cover behind).
- **Four themed arenas** from the four planets (Earth/Moon/Mars/Planet X), differing by look, layout, density, and enemy mix — NOT by new mechanics. Earth = the tutorial arena (open, forgiving, teaches by playing).
- Arenas are simpler to author than the racer's splined courses (bounded open areas + placed props), but reuse the "data-driven, not hand-placed" discipline where practical.

## 12. Match structure & flow
- Boot → menu (**PLAY**, Settings, Quit) → arena select (four) → match → results (humans abducted, placement) → replay/menu.
- A match: drop into the arena with 5 rivals + a full human pool + ground forces. Scramble to abduct the most. Ends on pool-empty or timer. Winner = most abducted.
- **Pause:** Resume, Restart, Quit-to-menu.

## 13. Combatant count
- **6 total: player + 5 rival UFOs** (matches the racer's field). Tunable. Plus ground forces (not counted as combatants for scoring).

## 14. Rival AI (arena brawl — new spine, reuses combat instincts)
Rivals both **abduct and fight** (co-equal, like the racer's dual AI, minus the racing line):
- **Hunt humans** — navigate the arena toward the nearest/densest humans, compete for the pool.
- **Fight** — shoot/ram the player and each other with moderate effectiveness (imperfect, misses often); attack a loaded leader to make them drop humans.
- **React** — flee when low, contest a human you're beaming, gang up on the leader (light auto-balance).
- Difficulty per arena = aggression + skill, not new behaviors. Beatable, imperfect.
- Reuses the racer's combat-AI feel; drops racing-line/boost-gate/cornering logic.

## 15. HUD (minimal, readable)
Player saucer + rivals + ground forces + humans + arena, plus: **your abduction count** and **rivals' counts** (a compact scoreboard — who's winning is the core tension), **health**, **heat gauge** (boost/shield), **ammo** (gun/missile), **humans carried** (at risk if wrecked), **match timer / humans remaining**, the **reticle**. Uncluttered but the scoreboard must be glanceable.

## 16. Settings
Audio (master/music/SFX), **aim sensitivity** (critical), controls (gamepad/keyboard + remap), **performance/quality toggle + resolution**.

## 17. Save data (tiny)
Best results per arena (e.g. most humans in a match, with date) + settings. Local `user://`. No progression/economy.

## 18. Audio (over-invest — immersion lives here)
Every event needs sound; Doppler on passers-by (cheap, huge speed cue). Gun fire/hit, missile launch/impact, ram/shove, boost whine, shield hum, **the abduction *voomp*** (make it satisfying — it's the signature), crash/explosion, regen, ground-fire (tank boom, shotgun crack, plane strafe), pickup, scoreboard sting when you take the lead, match-end. Per-arena ambience. Music per planet (or menu + match loop for MVP).

## 19. Explicitly DEFERRED (do NOT build v1)
Online/multiplayer; credit economy / repair-cost / upgrades (deliberately cut); more weapons than gun+missile (+ram); more UFO types (rivals recolored); more than four arenas; progression/story beyond light abduction framing; achievements; throttle-as-separate-button (movement is analog-magnitude); manual altitude; slipstream; per-rival personalities (defer until core proven). Temporary power-up pickups are a *maybe-later*, not MVP.

## 20. Recognition & Visibility (glory strategy — first-class)
- **Distinctiveness:** lead with the premise — "an open-arena UFO brawl where you hoover up humans while dogfighting rival saucers." Funny, clear, screenshot-able, arguably stronger than the racer's hook. Own the Carmageddon-lineage + friendly-abduction twist.
- **Polish bar:** ships when it *feels great*. Small but flawless beats big but janky.
- **Clippable moments (design on purpose):** creep-and-grab a whole crowd, wreck a loaded rival and watch humans spill, a chaotic tank-and-plane firefight, a last-second steal to win. Fun to watch = streamer pickup; the premise is thumbnail gold.
- **Deliverables:** trailer (highest-leverage), press kit, punchy store/itch page, streamer/press/community outreach, festivals. Budget real energy here — it's ~half the glory equation.
- **Platforms:** Steam (primary, reviews/legitimacy) + itch.io + a **free web demo** as a frictionless try-it on-ramp (verify Godot HTML5 export early — PERFORMANCE.md).
- Expectations: recognition is partly luck/timing; win it by making the premise + feel + a few clippable moments *exceptional*, and by doing the unglamorous visibility work.

## 21. MVP vs v1
- **MVP (prove the feel):** omnidirectional twin-stick flight (fixed height), fixed camera, detached reticle + both weapons + ram, auto tractor beam + creep-and-grab, humans as a shared pool with most-abducted+timer scoring + steal/drop, 5 rival brawl-AI, **ground forces (tanks/shotgunners/planes)**, one arena, primitives for art. Goal: the brawl-and-abduct loop feels great.
- **v1:** four arenas, full scoring/flow, menus, HUD scoreboard, settings, save, audio, art pass, abduction juice, web demo.
