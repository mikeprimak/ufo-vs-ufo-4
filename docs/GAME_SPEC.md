# UFO vs UFO — Game Design Spec (Arena Brawl)

> ⚑ **2026-08-10 — THE HARVEST PIVOT, on top of everything below. `HARVEST_SPEC.md` (repo root) is THE design authority now.** The 2026-07-24 deathmatch this banner's successor describes is itself REMOVED: the game is the Harvest — abduct specimens into a hold, bank them at the roving mothership (score AND the only heal), notched health with permanent falters, quota / wreck-the-field / most-banked wins. Weapons own colour; the refill is gone; the roster is 5/5. This doc is two pivots deep into history — read it for the systems the pivots kept (controls, the beam, the swipe, arena design), never for the objective.

> ⚡ **2026-07-24 BRAWLER PIVOT — this doc is no longer the sole source of truth.** `PROJECT_BRIEF.md` + the root spec set (`ABDUCTION_ECONOMY_SPEC_V2.md`, `ABDUCTION_ECONOMY_ADDENDUM.md`, `WEAPONS_SPEC.md`, `AIMING_SPEC.md`, `ARENA_SECTOR_51.md`, `ART_DIRECTION_SPEC.md`) **win wherever they conflict with this doc.** Specifically SUPERSEDED here: §2.5 "can't really die" and the wreck→regen loop (you CAN die; no health regen; health only from abduction) · the most-humans-abducted win condition (win = **timed deathmatch, respawns, highest kills** — 2026-07-24 user ruling; abduction is the item economy, not the objective) · weapon crates / energy-gauge machine gun (two abduction-fed item slots, RB offensive / LB defensive, empty = nothing) · the dwell/creep beam (beam auto-triggers over abductables at full speed, ~1s draw-up, swipeable in transit) · §6a lock-on (removed 2026-07-22). Sections not contradicted by the root specs still stand.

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

## 4. Movement & controls (standard dual-stick 3D shooter, fixed height)
This is the **universally-understood third-person/FPS control scheme** (Halo/CoD-style) applied to a hovering UFO. Chosen because it's already in everyone's muscle memory → maximum "easy + quick to understand," and it unifies aim/facing/camera so there's no reticle-vs-facing tension. The saucer HAS a facing (where it looks/aims), turned by the right stick.
- **Left stick / WASD:** MOVE — forward/back = advance/retreat, left/right = strafe. Relative to current facing when free; relative to the target when locked (§6a). Analog magnitude → ease for slow creep-and-grab, full for fast. Zero input = stop/hover (no drift).
- **Right stick / mouse:** AIM / LOOK — turns the **camera AND the UFO together** (facing = aim = where the nose points, unified). Where you look is where you shoot. This is the "facing" control.
- **Right trigger / left-click:** FIRE — the **one and only shoot button**. Fires whatever weapon you're holding, where you're facing/aiming (nose-aim). Default = the machine gun (cone-spread, hold to stream, **never runs out** — it costs energy off the shared gauge instead of ammo). Pick up a weapon crate and RT fires *that* until its ammo runs out, then it silently reverts to the machine gun. **No weapon-select button** — the pickup IS the select.
- **Left trigger LT:** boost (heat-managed dash). **Left bumper LB / E:** shield (hold to deflect).
- **Right bumper RB / Q:** lock on / off (§6a).
- **One energy gauge for everything you hold down** — gun, boost, and shield all drain it; max it out and all three lock out for the overheat stall. Choosing what to spend it on is the moment-to-moment skill.
- **Tractor beam is AUTOMATIC** — no button. See §7-beam.
- **Pause:** Start / Esc.
- Nose-aim means you fire in the direction you're facing/looking; the cone-spread gun makes this forgiving. No free-floating detached reticle — aim and facing are one (this is what removes the earlier reticle confusion). A reticle/crosshair is drawn at screen-center to show where you're aiming.

## 4a. Height
- The saucer hovers at a **fixed height above the terrain**, following ground contour automatically (rises/falls with hills, stays the same distance up). No manual altitude.
- Clean readable layering: **rival UFOs at your height** (fight them); **humans + ground enemies below** (abduct/blast them); **planes rise to your height** (fightable). You never confuse a shoot-target with a grab-target — different heights.
- No vertical axis to control → keeps the scheme simple and pick-up-and-play.

## 5. Camera (follow-behind, turned by the right stick)
- **Follow-behind chase camera** (can lift/adapt the racer's chase cam from `_lift/`) — sits behind and slightly above the UFO, looking where the UFO faces.
- **Right stick turns the camera + UFO together** — standard 3rd-person look. "Forward on left stick = the way you're looking." Because move (left) and look (right) are separate sticks, this is the familiar, non-disorienting model everyone knows.
- Pull back far enough to read the battlefield (Rare's lesson: more pullback = more room). Subtle zoom-out in dense combat OK.
- **When locked (§6a):** camera auto-frames you + the target (Zelda-style), keeping both readable.

## 6a. Lock-on (Zelda Z-target style — the combat core)
The centerpiece of combat. Solves the circling/lost-target/hard-tracking problems that dogged earlier versions, and makes the player feel lethal (goal: lots of successful locks + kills).
- **Acquire:** a target near your facing/crosshair highlights (goes red = "lockable"). Press **RB** to lock the highlighted/nearest rival UFO (or ground target).
- **When locked:**
  - Camera auto-frames you + the target (keeps both on screen).
  - The UFO **auto-faces the target**; your aim/fire is trained on it.
  - **Left stick becomes target-relative:** forward/back = close/retreat distance; **left/right = circle-strafe (orbit) around the target.** This is the Zelda/Dark Souls duel feel — orbit and blast.
  - **Right stick = switch targets** (flick to lock the next nearby target). It no longer needs to aim (the lock handles facing), so it's repurposed to target-cycling.
  - Your weapon (RT) fires at the locked target; the cone-spread gun makes hits generous.
- **Release:** press RB again (or the target dies/leaves range) → back to free look/aim.
- **Design intent:** lock-on is a *focus tool for duels*, not required for all shooting. Unlocked, you drive/look/shoot freely and grab humans; lock when you want to commit to killing a specific rival. Keep acquisition **generous** (targets highlight and lock readily) — this is the key dial for "lots of kills."
- Aim assist (magnetism, bullet-magnetism, target friction) layered on top so both free-fire and locked-fire connect easily and the player feels deadly.

## 6-beam. Tractor beam & abducting humans (automatic — the signature verb)
- **Automatic:** hover over a grabbable target for a short **dwell**, and the beam pulls it up. No button.
- **Creep-and-grab:** analog left-stick movement lets you ease slowly over a line of humans to hoover them one by one. Dwell short enough that creeping grabs at a satisfying pace; each grab is juicy (beam cone + *voomp* + figure rising).
- **The dwell creates a vulnerable moment:** you linger, briefly committed — a rival can ram you or steal the human. This is where competition for humans lives. NOT instant.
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
