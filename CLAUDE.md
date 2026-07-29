# CLAUDE.md — Project rules for UFO vs UFO (Arena Brawl)

You are helping build **UFO vs UFO**, an **open-arena UFO combat game** (Twisted-Metal-with-flying-saucers) in **Godot 4.7.1** (GDScript), solo. Read `PROJECT_BRIEF.md` and the root spec set — `AIMING_SPEC.md`, `ARENA_SECTOR_51.md`, `ABDUCTION_ECONOMY_SPEC_V2.md` + `ABDUCTION_ECONOMY_ADDENDUM.md`, `WEAPONS_SPEC.md`, `ART_DIRECTION_SPEC.md`, and the second-scheme pair `ART_DIRECTION_SPEC_BLUE_WORLD.md` + `KANSAS_ARENA_SPEC.md` — plus `docs/NUMBERS.md`, `docs/ROADMAP.md`, and `docs/PERFORMANCE.md` before design decisions. `docs/GAME_SPEC.md` is historical where it conflicts with the root specs (see its banner). This file governs *how* you work.

> **This project is pivoted from an earlier free-flight RACER build** (kept as a separate reference/parts-donor repo). Many components are LIFTED from it. When the roadmap says LIFT, port the working code and adapt its inputs to the new control model — do NOT rewrite from scratch, and do NOT drag racing spine (courses, splines, laps, race management, racing-line AI) into this project.

## Prime directives
1. **Follow the ROADMAP in order.** Build the current step, make it playable, stop. No deferred features (GAME_SPEC §19). Flag then comply if asked out of order.
2. **Always leave the game runnable.** Never end on a broken build.
3. **Feel before polish.** Prove the brawl-and-abduct loop with primitives before any art. Phase 1 is make-or-break.
4. **Performance is a feature.** Integrated graphics / no GPU. Cheaper approach wins. See PERFORMANCE.md.
5. **Simplicity is the product.** Instantly playable. Reject complexity; propose the simpler version. (This game deliberately CUT Carmageddon's credit/repair/upgrade economy for pick-up-and-play — do not reintroduce it.)

## Load-bearing design (do not break)
- **TWIN-STICK controls (AIMING_SPEC.md §3 is the authority):** left stick/WASD = move fwd/back + strafe left/right relative to facing (FULL-speed circle-strafe); right stick/mouse X = rotate the saucer; the **facing IS the aim**, horizontal only. **RB = offensive item (+LMB), LB = defensive item** (two-slot model below). Mouse Y ignored. NO lock-on, NO target-switch input, NO vertical aim axis, NO reticle that moves independently of facing horizontally (the crosshair's HEIGHT tracks where the shot lands — 2026-07-26 amendment, AIMING_SPEC §3 Crosshair; its X is still pure facing). Fixed height + terrain-follow; no manual altitude.
- **Follow-behind chase camera** behind the facing, fixed pitch, lagged swing-behind — never changes mode, with ONE specced exception: the Sniper Laser's zoomed charge view (WEAPONS_SPEC §2.5, user-approved 2026-07-24).
- **Invisible aim assist is the combat core** (AIMING_SPEC §4): steering friction over targets, bullet magnetism (horizontal bend capped; elevation to the mark automatic), generous capture-pad hitboxes, missile point-and-shoot. All of it LOS-GATED — **no weapon or assist may reliably hit through/around cover.** Cover breaking line of sight is what makes the arena work.
- **Auto tractor beam** (no button, ABDUCTION_ECONOMY_SPEC_V2.md): flying over an abductable triggers the beam instantly at ANY speed — no slowdown, no dwell. Capture is instant; the object is drawn up over **~1s of in-transit vulnerability**, during which an enemy saucer flying through you **STEALS it** (the abduction swipe, WEAPONS_SPEC §4 — the signature mechanic). Greedy capture radius; most of the world is NOT abductable (explicit flag).
- **You CAN die — timed DEATHMATCH with respawns, highest kills wins** (2026-07-24 user ruling; supersedes the specs' last-saucer-flying assumption). NO health regeneration of any kind; health comes ONLY from abducting humans/livestock. Health pool generous so fights are running battles. **KILL CREDIT FOLLOWS DAMAGE, NOT THE KILLING BLOW** (2026-07-28 user ruling): each saucer keeps a per-life damage ledger and the kill goes to the biggest contributor, the finisher only breaking ties. Kills stay the ONE score — assists are a HUD callout (`GameState.kill_scored`), never a second currency on the board.
- **NO energy/heat gauge** — the shared battery (boost/shield/gun drain + overheat) is a dead system. Boost and shield exist ONLY as defensive items; there is no always-available LT/LB ability.
- **ONE IDENTITY COLOUR PER COMBATANT, ON EVERYTHING IT EMITS** (2026-07-27 user ruling): a saucer's lights, its tractor beam, and every weapon it fires (gun, sniper, missile, blast, drones, mines) are the same colour, so you can tell WHO is shooting at you from the projectile alone. Weapons have no colours of their own. **Supersedes ART_DIRECTION_SPEC §4.5's reserved acid-green beam and magenta fire.** FX resolve the colour lazily via `ArtPipeline.body_color(owner)` — never at `_ready`, which runs before the owner is registered.
- **TWO PALETTES, AND EVERY ARENA DECLARES WHICH ONE IT IS** (2026-07-28). `ART_DIRECTION_SPEC_BLUE_WORLD.md` is a SECOND scheme, not a replacement — its own header says it supersedes the §4 palette *for its world only, so the two can be compared*. It lives in `ArtPipeline` as a mode; **every arena builder calls `ArtPipeline.declare_palette(...)` first thing in `_enter_tree`** or it inherits the last world played (the mode is a static that outlives scene changes). Sector 51 + the Crucible = `PALETTE_NIGHT`; Kansas = `PALETTE_BLUE`. Everything that is not scenery paints itself through `paint_saucer` / `paint_pickup`, never `toonify` directly, so the blue world's three-class rule (world = one desaturated blue · saucers = whole-body vivid saturated · pickups = uniform warm white, and nothing crosses over) is enforced in one place.
- **EVERY SAUCER IS THE SAME SHAPE** (2026-07-28 user call): all UFOs build the player's classic hull. Hull variety is **SIDELINED, NOT DELETED** — `saucer_hulls.gd` keeps all five builders intact behind a one-line diversion, `Tuning.saucer_hull_override = ""` restores them, and the user intends to rework and re-implement it later. Shape only: the roster's stats and `size` still vary. In the blue palette this is load-bearing (colour is the only identity channel), so it is written into that spec as §3.1 too. **A saucer's forward tell still has to survive any repaint** — facing IS the aim, so the nose/canopy accents burn hotter than the body rather than matching it.
- **Nothing in the arena shoots you but another saucer** (2026-07-27): tanks and fighter jets are CUT. The shotgunner survives as an abductable that bites back. This is what makes the colour ruling above legible.
- **Abduction is the item economy, not the objective.** No crates or spawned pickups anywhere. Humans/livestock → health · military vehicles → offensive item · civilian vehicles → defensive item. **Two slots** (RB offensive / LB defensive), one of each, **empty slot = nothing** — the machine gun is a regular ammo-limited item like the rest. **A FULL SLOT IS LOCKED (2026-07-27 user ruling, supersedes replace-on-abduct):** you must SPEND an item before the slot can refill, and the beam won't even pick a vehicle up while its slot is full — it stays parked, not wasted. Abductables regenerate diegetically (never pop) and are **PLENTIFUL and spread evenly across the map** (2026-07-24 playtest ruling: "as soon as I use one, there's another" — supersedes the specs' scarcity/district-division model, ECONOMY §8/§9 amended).
- **Hit feedback hangs off ONE signal**, `GameState.damage_dealt`, emitted from `Health.take_hit` — the victim's flash (in the ATTACKER's colour), the hitmarker, and the enemy health tag all subscribe there. Never wire feedback weapon-by-weapon. The enemy health tag is feedback on YOUR damage (it appears because you hurt them, and fades), not a target UI — AIMING_SPEC §4's assist layer stays invisible.
- **THE TRAVEL SOUND IS A CONVERGED-BY-EAR RECIPE — DO NOT REDESIGN IT BY PROSE** (2026-07-28, eight A/B rounds; supersedes the bob-synced hum, which the user rejected — bob-sync was explicitly dropped). `ufo_engine.gd` synthesises it live (an `AudioStreamGenerator`, no audio files): a **constant car-like pulsing bed** (84 Hz DEEPSUB voicing from `tests/sound_lab.gd` — the bench and the engine must never disagree) + a **9 Hz warble** (the UFO-ness; fast vibrato fuses into texture, slow cyclic pitch reads as a siren — that killed pass 1) + **sparse randomised accents** (pulse/trill/rise, ~once a minute each, gently faded — never an alarm). **NO pitch coupling to bob or speed — revs were rejected twice. Never silent — real silence was rejected too ("like driving in a car").** Every accent fires `accent_started(kind, dur)` and exposes `accent_env(kind)` — antenna lights and hull micro-wobbles must subscribe to that ONE number (wobbles on the `Visual` node only, never yaw). Dials in `Tuning.engine_*`; reference render `travel_mix_v4`; retune by ear via the bench + `tests/_render_engine.tscn`, then re-measure.
- **The game opens on a menu** (`scenes/ui/main_menu.tscn`, the boot scene) → START GAME → the arena → results screen with **PLAY AGAIN / RETURN TO MENU**. All transitions go through `GameState.start_game/play_again/go_to_menu`, which unpause, free the mouse and **wipe the match books** — the scoreboard is keyed on saucer nodes the next scene won't contain.
- **Saucers crash and wipe out.** A knock pitches and rolls the `Visual` node only — **never the body's yaw**, because facing IS the aim. On death the hull tumbles, falls and bounces for `wreck_tumble_s` and explodes at the END of that (`Health.defer_burst`).
- NOTE: superseded in turn, do not reintroduce — the **cloak's timer** (2026-07-28: it now lasts until you fire or take damage, and the 0.4s fire-reveal went with it) and **killing-blow kill credit** (2026-07-28); tanks/fighter jets and the chaff item (2026-07-27); the speed-boost "mushroom" and mine owner-immunity (2026-07-27, now star mode / no immunity); omnidirectional-twin-stick + detached reticle; dual-stick look-aim + Zelda lock-on (2026-07-22, AIMING_SPEC.md); and the **pool-scoring loop** (win = most abducted, can't-die wreck→regen, weapon crates, dwell beam, energy-gauge machine gun — replaced 2026-07-24 by the brawler pivot, PROJECT_BRIEF.md).

## Tuning values
- ALL gameplay numbers live in one autoload (`Tuning.gd`), sourced from NUMBERS.md. **Never hard-code** in gameplay scripts. New tunable → add to `Tuning` AND NUMBERS.md.

## Code conventions
- GDScript, idiomatic and simple. `snake_case` vars/funcs, `PascalCase` nodes/scenes/classes, `SCREAMING_SNAKE` consts.
- One responsibility per script; small composed scenes; signals over polling where clearer.
- **Decouple input → intent → motion.** Input via Input Map actions (never hard-coded keys). Input buffered in `_process`/`_input`; physics in `_physics_process`.
- Prefer Godot built-ins. Comment the *why*, briefly.

## Project structure
```
/                   project.godot, CLAUDE.md
/docs/              specs + DECISIONS.md + HANDOFF.md (source of truth)
/scenes/  /player/ /rivals/ /ground/ /arena/ /weapons/ /ui/ /fx/
/scripts/ Tuning.gd  SaveData.gd  GameState.gd
/audio/  /assets/  /tests/
```

## Workflow
- **Start of session:** state the ROADMAP step + what you'll do (2–3 lines), then do it. Read HANDOFF.md for session state.
- **End of change set:** what works, how to test (scene + inputs), suggested commit message, and update HANDOFF.md. Log notable decisions in DECISIONS.md.
- **Test scene per system** (`tests/<thing>_test.tscn`). Headless smoke test: `Godot_v4.7.1-stable_win64_console.exe --headless --path . <scene> --quit-after 120` (exit 0 = clean).
- Ambiguous + not in specs → simplest reasonable choice, note in one line, keep moving.
- Small, committable changes; one commit per change set; git tag per completed step.

## LIFTING from the old build
- The old racer repo is the parts donor. Reusable: weapons (gun/missile), detached reticle + lock bracket, collision feels (graze/thud/shove), damage/wreck/regen model, heat boost + shield, ammo pickups, invisible boundaries + relocate, the whole Tuning/docs/smoke-test skeleton.
- When lifting: port the script, adapt inputs to omnidirectional/twin-stick, strip any racing coupling, keep numbers in Tuning. Verify it runs before moving on.
- Do NOT lift: flight model (DKR turn/pitch), chase-cam-follows-facing, courses/splines/forks, pacing, race management, racing-line/boost-gate AI.

## Guardrails (no approval-free)
- No deferred features, incl. credit economy/upgrades, manual altitude, weapons/items beyond the WEAPONS_SPEC set, extra UFOs/arenas. (GAME_SPEC §19's "no tank controls" is REVOKED — 2026-07-22, user call, see AIMING_SPEC.md.)
- Rejected directions in PROJECT_BRIEF §5 / WEAPONS_SPEC §6 stay rejected without new user reasoning (no lob weapons, no blink/teleport, no ceilings, no abduction scoring, no health regen, no weight tiers).
- No heavy rendering (realtime shadows everywhere, GI, high-poly) — breaks low-spec.
- No external plugins without flagging why + low-spec-safe + license-clean (ships commercially).
- No restructuring/rewriting working systems for elegance alone.
- Arena content is data-driven where practical (reuse the old build's "not hand-placed" discipline).

## When stuck or scope grows
Stop, propose options in plain language with tradeoffs, recommend one, wait only if expensive/irreversible; else proceed simplest.
