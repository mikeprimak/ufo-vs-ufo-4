# ROADMAP — UFO vs UFO Arena Brawl (build order)

> ⚡ **2026-07-24 BRAWLER PIVOT.** `PROJECT_BRIEF.md` + root specs re-found the game as Twisted-Metal-with-saucers: timed deathmatch (respawns, most kills wins), real death / no health regen, no crates, abduction-fed two-slot items, full-speed auto beam + the swipe. **Phases 0–2 below are the historical record** — built, tagged, and kept, but 2.2's crates, 2.3's pool scoring, and 2.4's pool win are now SUPERSEDED (2.5's five-rival goal moved to step 3.6). **Current work starts at Phase 3 (rewritten).** Old Phases 3–6 (Earth/Moon/Mars arenas etc.) were already stale — Sector 51 replaced them — and are folded into the new plan.

> Build **in order.** Every step ends playable + git-tagged. Art stays primitive until Phase 6. 🎮 = playable at end of step. Many steps **LIFT** working code from the old racer build (kept as a reference/parts-donor repo) — porting, not rewriting.

## PHASE 0 — Foundation
**Step 0.1 — Project + skeleton** 🎮
- New Godot 4.7.1 project, Compatibility renderer (PERFORMANCE.md), folder structure, `.gitignore`, `git init`, commit `/docs`.
- **Lift the skeleton** from the old build: `Tuning.gd` autoload pattern, `/docs` discipline, DECISIONS.md + HANDOFF.md, headless smoke-test convention, git-tag-per-step. Recreate the conventions exactly — this hygiene is a proven asset.
- `SaveData.gd` / `GameState.gd` stubs. Input Map: move (stick/WASD), aim (stick/mouse), gun, missile, boost, shield, pause — gamepad + keyboard.
- Debug FPS overlay (F3). Tag `step-0-setup`.

## PHASE 1 — Core feel (prove the brawl-and-abduct loop with primitives)
> Make-or-break. If flying + grabbing + fighting doesn't feel great with primitives, nothing else matters.
> **NOTE:** Steps 1.1 and 1.2 were first built with an omnidirectional twin-stick + detached-reticle scheme that was replaced (see GAME_SPEC §4/§5/§6a). They are being REVISED to the standard dual-stick 3D shooter scheme, not built fresh — keep the salvageable parts (hover, fixed height, terrain-follow, lifted target-detection/lock-bracket code).

**Step 1.1 — Movement + camera (dual-stick 3D)** 🎮 [REVISE]
- Left stick = move (fwd/back + strafe, relative to facing); right stick = look/aim (turns camera + UFO together). Follow-behind chase camera (lift/adapt from `_lift/`). Fixed height + terrain-follow (keep). Center crosshair.
- Test: move + look feel like a standard 3rd-person shooter; no disorientation. Tag `step-1.1-move-v2`.

**Step 1.2 — Nose-aim + target highlight** 🎮 [REVISE]
- Replace the detached reticle: aim is unified with facing (fire where you look). Targetable things highlight red near the crosshair. Keep the lifted target-detection/lock-bracket code — it feeds lock-on next.
- Test: look around, targets highlight when in your sights. Tag `step-1.2-aim-v2`.

**Step 1.3 — Lock-on (Zelda-style)** 🎮 [NEW — combat core]
- LB locks the highlighted/nearest target. Locked: camera frames both, UFO auto-faces target, left stick becomes target-relative (fwd/back = distance, left/right = circle-strafe/orbit), right stick switches targets, LB again releases. Generous acquisition.
- Test: lock a dummy, orbit it, switch targets, release. This is the combat centerpiece — make locking feel snappy and satisfying. Tag `step-1.3-lockon`.

**Step 1.4 — Weapons (LIFT)** 🎮
- Lift machine gun (cone-spread, pooled tracers) + homing missile. Nose-aim/locked-fire at target. Aim assist (magnetism/bullet-magnetism) so hits are generous. Dummy targets incl. distant.
- Test: lock + shred; watch a missile chase. Tag `step-1.4-weapons`.

**Step 1.5 — Auto tractor beam + creep-and-grab** 🎮
- Scatter grabbable humans. Auto-beam on dwell. Analog movement → creep along a line grabbing them *voomp voomp*. Carried counter. Vulnerable dwell.
- Test: hoover a row by creeping. Tag `step-1.5-abduct`.

**Step 1.6 — Damage / wreck / regen (LIFT) + drop-on-wreck** 🎮
- Lift explode → regen-1.5s → keep going (no death/fade). Wrecked → drops carried humans. Auto-heal when not hit. Relocate/fallback (lift). Tag `step-1.6-wreck`.

**Step 1.7 — Collision feels + ramming (LIFT)** 🎮
- Lift graze/thud/shove. Ram as a weapon (mass matters); ram a dummy into a wall. Tag `step-1.7-collision`.

**Step 1.8 — One rival brawler** 🎮
- One AI UFO that hunts humans AND fights. Contest abduction; wreck it; steal its drops. **If this is fun, the game works.** Tag `step-1.8-rival`.

**Step 1.9 — Ground forces (core MVP)** 🎮
- Tanks (fire up), shotgunners (grab OR shoot), planes (rise + strafe). Below-you threats; wrecking you drops your humans.
- Test: fight through ground forces while grabbing. Tag `step-1.9-ground`.

> ✅ **MVP milestone.** Primitives, one arena's worth of systems: fly, grab, fight rivals + ground forces, wreck/steal. Confirm the loop is genuinely fun before Phase 2.

## PHASE 2 — Match systems
**Step 2.1 — Boost + shield (LIFT)** 🎮 — heat gauge shared; overheat. Tag `step-2.1-boost`.
**Step 2.2 — Ammo pickups + boundaries (LIFT)** 🎮 — arena bounds (invisible + relocate), ammo crates. Tag `step-2.2-pickups`.
**Step 2.3 — Human pool + respawn + scoring** 🎮 — shared depleting pool, slow respawn, per-combatant abduction counts. Tag `step-2.3-pool`.
**Step 2.4 — Win condition (Option 1 + timer)** 🎮 — match ends on pool-empty OR timer; most abducted wins. Steal/drop fully wired. Tag `step-2.4-win`.
**Step 2.5 — Full field (5 rivals) + brawl AI polish** 🎮 — 6 total; rivals hunt/fight/gang-up on leader, moderate skill, beatable. Tag `step-2.5-ai`.

> ✅ **Full match loop** playable end-to-end in one arena with primitives.

## PHASE 3 — Economy pivot (make it the brawler; specs: ABDUCTION_ECONOMY_SPEC_V2 + ADDENDUM)
**Step 3.1 — Beam rework** 🎮 — beam auto-triggers over any abductable at ANY speed (no dwell, no slowdown); capture instant, **~1s draw-up transit**; visible transient beam + per-capture *voomp* feedback (pitch-varied on runs); greedy capture radius tunable; `abductable` flag (scenery ignored). Remove crates from all scenes. Tag `step-3.1-beam`.
**Step 3.2 — Abduction swipe** 🎮 — enemy saucer through a mid-transit saucer steals the item (thief-not-abducting rule, no immunity window, re-swipes allowed); dive-under auto-animation + sound + transfer flash (readability is the point, WEAPONS_SPEC §4.4). Rivals can swipe and be swiped. Tag `step-3.2-swipe`.
**Step 3.3 — Yields + two item slots** 🎮 — three categories (humans/livestock → health · military vehicles → offensive · civilian vehicles → defensive); RB fires offensive, LB deploys defensive, one of each, replace-on-abduct, **empty = nothing**; machine gun becomes a regular ammo-limited item. **The energy/heat gauge dies here** (boost + shield abilities removed with it — they exist only as items now). Placeholder items to prove the plumbing: missile + machine gun offensive, shield defensive. Abductable vehicles (primitive) placed per district. Tag `step-3.3-slots`.
**Step 3.4 — Death + deathmatch win** 🎮 — no health regen of any kind, generous health pool, real death → **respawn**; **timed match, highest kills wins** (kills scoreboard replaces pool scoreboard). Pool scoring retired. Tag `step-3.4-deathmatch`.
**Step 3.5 — Diegetic regen + district economy** 🎮 — humans walk out of buildings, livestock wanders in, vehicles drive in (never pop); slow, per-district `regen_interval`/`regen_cap`; scarcity distribution per ECONOMY §8 (test range = weapons, mesa maze = thin, crater = best). Tag `step-3.5-regen`.
**Step 3.6 — Full field: 5 saucers + brawl AI** 🎮 — rivals navigate the arena (the mesa-wall grind fix), work the economy (seek health/weapons by district), fight, swipe, and contest the crater; moderate skill, beatable. Perf check: 5 saucers + ground forces on integrated graphics. Tag `step-3.6-ai`.

> ✅ **The brawler loop** playable end-to-end with primitives. Confirm it's fun before widening the item set.

## PHASE 4 — Weapons & items (WEAPONS_SPEC; one at a time, each playable)
**4.1 Homing missile (the core weapon) + machine gun** as slot items — LOS-drop tracking mandatory. **4.2 Radial blast + drone swarm** (global cap 2, ~15s lifetime, ram-killable — both entity controls load-bearing). **4.3 Sniper laser** (tap-start/tap-cancel, 3-2-1, zoom camera exception, telegraph beam, fires-and-misses on break). **4.4 Defensive set** — shield/deflector, speed boost, mine, cloak, chaff, decoy (patrols only — no abducting, no firing; 2026-07-24 simplification). Beam Jammer CUT (2026-07-24). **4.5 District distribution table** (sniper lives at Test Range etc.) + balance pass. Tag per step.

## PHASE 5 — Characters
- Five saucers, **stats only, no specials** (PROJECT_BRIEF §4): beam radius/strength, speed, accel, turn (= aim speed), durability, size. Suggested spread: Classic / Mothership (slow, tanky, huge beam — swipe magnet) / Scout (fast, fragile, small beam) + two more, user call. Tag `step-5-roster`.

## PHASE 6 — Presentation (ART_DIRECTION_SPEC)
- **6.1 Toon pipeline:** banded (2–3 step) shader on everything, inverted-hull outlines on saucers + abductables ONLY, night palette + sky + oversized moon. **6.2 Synty POLYGON import** (Military/Western; silhouettes only, materials rebuilt) — **executed 2026-07-31 with user-supplied Quaternius CC0 packs instead** (farm/buildings/tanks/cars/people/animals; `assets/models/`, `scripts/model_lib.gd`). **6.3 VFX:** reserved combat colors (beam `#4DFFC3`, fire `#FF4DD8`), emissive+bloom (tight radius), GPU particles, ribbon trails. **6.4 Audio** (invest here — free on a potato): the *voomp*, per-capture pitch runs, Doppler, ambience, music. Tag `step-6-presentation`.

> ✅ **PHASE 6 COMPLETE (2026-08-10, "played. all approved.")** — 6.1 toon pipeline · 6.2 models (Quaternius CC0, not Synty) · 6.3 VFX · **6.4 audio CLOSED**: the synthesised bank is approved as it stands, and both alternatives (struck-wire demos, real-foley/CC0 samples) are RETIRED, so `sfx.gd`'s no-audio-files design is the shipping architecture. **Current position: PHASE 7** — 7.1 and 7.2 are built and approved; 7.3 onward is the live work.

## PHASE 7 — Shell & ship
- ✅ **7.1 Menus/flow** (menu → arena select → match → podium). ✅ **7.2 HUD** (three rounds, glanceable). ✅ **7.3 Settings** (2026-08-10 — volume · aim sensitivity · screen shake · render scale · fullscreen; five existing dials exposed, none invented; live-applied and saved on change, `shell_probe` guards the path). ✅ **7.4 Save** (2026-08-10 — best KILLS per arena, keyed on scene path, written once at match end by the results screen; shown as a NEW ARENA BEST badge there and as a per-row record on arena select. Personal best only: no totals, no unlocks, no career). ✅ **7.5 Performance pass** (2026-08-10 — **target met with ~2x headroom**: 6.6-8.4 ms/frame uncapped across all five arenas under six-saucer stress on the target machine. The pass found the INSTRUMENT was the problem, not the game: every past measurement was vsync-capped, which is why `render_scale` "measured nothing" and why 19 ms frames were reported as 50. Bench gained `uncapped` + `scale=` args; item 7 closed on measurement at ≤0.3 ms per effect; the machine is draw-submission bound, not fill-rate bound). ✅ **7.6 Onboarding** (2026-08-10 — teach-by-design, no tutorial; `ONBOARDING_SPEC.md`. **The Harvest is a bigger machine than the deathmatch it replaced and never got a teaching pass** — a capped hold, a roving bank, banking as the only heal, notch falters that spill everything, and an item economy whose central rule is a REFUSAL that looks like a bug. The whole answer is `scripts/coach.gd`: SIX one-shot lines through the H7 event banner, posted the moment each rule first bites and never shown to that player again. No modal, no gate, no control prompts, no marker to the bank — §3.2's "the beam IS the compass" is intact. `_probe_coach` 18/18, `shell_probe` 41/41). **7.7 Ship** (native + HTML5 demo, low-spec test). Tag `v1.0`.

## PHASE 9 — THE HARVEST (2026-08-10 pivot — HARVEST_SPEC.md is the authority; supersedes the deathmatch as THE game)
> ⚡ **The 2026-07-24 deathmatch (3.4's "timed match, highest kills wins") is REMOVED, not kept as a mode** — user ruling 2026-08-10. The whole deathmatch game is preserved at tag `deathmatch-v1` on `main`; the Harvest lives on branch `harvest`. Build order in `docs/HARVEST_PLAN.md`. **The 2026-07-27 one-identity-colour rule is retired with it (§10): weapons own colour now.**

- ✅ **H0 refill removed** (occupied slot = locked, `h0-no-refill`) · ✅ **H1 cargo hold** (specimens ride, cap 6, `h1-cargo`) · ✅ **H2 the roving mothership bank** (the cancelled strike's column, `h2-bank`) · ✅ **H3 banking = score + the ONLY heal, quota wins** (`h3-score`) · ✅ **H4 notched health** (3 notches, falters, permanent quarters, 4th = elimination, `h4-notches`) · ✅ **H5 dropped cargo** (a falter spills the whole hold, 25s piles, `h5-drops`)
- ⛳ **Playtest gate CLEARED 2026-08-10** ("ok tested and good. keep building") after the resilience retune (max_health 300, heal 24).
- ✅ **H6 weapon colours + torpedo shuffle** (`h6-colour`) · ✅ **H7 the scientist** (three escalating contests, cargo not score, `h7-scientist`) · ✅ **H8 rival harvest AI** (HARVEST/BANK states, cargo-weighted hunting, `h8-ai`) · ✅ **H9 all arenas + reconciliation** (`h9-shell`).

## PHASE 10 — THE RETURN LOOP (2026-08-11 — `DAILY_RUN_SPEC.md` is the authority)
> ⚡ **Mike's ruling 2026-08-11: "campaign is on ramp."** The campaign is not the product — the **seeded daily run** is. This phase builds the thing a player comes back to for years; Phase 11 builds the thing that delivers them to it. Both specs are still CONVERSATION status: **argue them out before building D0.**
> 🚧 **GATED on the unplayed playtest batch** (7.6 onboarding, the four-part retune, THE CROWD). `human.gd`'s crowd is one of the systems D0's seeding pass touches, and a balance retune after the daily ships invalidates every score ever set (`DAILY_RUN_SPEC` §5.2). Do the verdicts first or do this twice.

- **D0 Seeded world** — split the RNG into per-system streams (arena · spawns · rivals · **the item roll**), each seeded off one day seed. A single global RNG looks like it works and is wrong: draw counts diverge with play, so a pilot who fires more bullets gets different items (§3). ~90 hits across the five arena builders, plus the spawners, the rival director and `tractor_beam.gd`; the ~180 cosmetic hits (`sfx.gd` 94, engine, flair, FX, weapon spread) are NOISE and stay untouched. **`tests/daily_probe.tscn` asserts two runs of one seed produce identical world state and identical spawn/roll sequences** — without it this rots silently, which is the worst property a scoreboard can have. Tag `d0-seeded`.
- **D1 The daily** 🎮 — UTC date → seed → config roll (arena, 2–5 rivals; 5:00 and most-banked fixed). The daily screen, unlimited retries, `SaveData` bests (today · all-time · best first attempt), the **build stamp** (§5.2), past ~30 days playable, **no streaks ever**. Tag `d1-daily`.
- **D2 Share string** — copy-to-clipboard result on the results screen. The shared *world* needs no server (§5.1); this is the only thing that turns it into a conversation. Tag `d2-share`.
- **D3 The tape** 🎮 — record transforms + sparse events at 20 Hz, quantised/delta/zstd, target <500 KB per run; playback is a puppet show with no AI or physics. **NOT input replay** — that needs the deterministic sim §2 declines to build, and a desynced replay is fiction claiming to be evidence. Watch your own last run. Tag `d3-tape`.
- **D4 Your own ghost** 🎮 — fly today's run against a translucent ghost of your best. **Needs no backend and is worth building even if the leaderboard never happens** (§13.7). Only meaningful because the world is seeded. Tag `d4-ghost`.
- **D5 The board** — ✅ **Steam confirmed 2026-08-11**, so: Steam Leaderboards via GodotSteam (free hosting, Valve-moderated names, friends board, no running cost, outlives the studio). Needs a Steamworks App ID; dev-test against Spacewar 480. ⚠ Verify Steam's cap on runtime-created leaderboards before committing to one board per day — fallback is 365 day-of-year boards reused annually. **Offline-first and never in the critical path** (§12.5): no net → plays normally, submissions queue, a dead backend in 2031 costs one panel. Percentile not rank; friends first (§12.6). **The HTML5 demo (7.7) gets local bests only** — a browser build cannot reach Steamworks, and standing up a parallel backend for the demo reintroduces every cost §9 rejected. Tag `d5-board`.
- **D6 Watch the leader** — tapes attached to board entries (**Steam hosts this natively** via leaderboard UGC — §13 loses its storage problem the moment Steam is confirmed), watch today's best, free camera, the leader's ghost. Tag `d6-watch`.
- **Export-pipeline consequence:** GodotSteam ships per-platform GDExtension binaries, so **ROADMAP 7.7's export step grows** — wire this when D5 lands, not at ship.
- **D7 Hardening** — HMAC the payload · plausibility checks · **the seed-bounded score ceiling** (computable from the day seed alone — this game's unfair anti-cheat advantage, free off D0) · tape-gated top-100 · a way to delete a row. Then stop. Tag `d7-hardening`.

## PHASE 11 — THE CAMPAIGN, i.e. the on-ramp (`CAMPAIGN_SPEC.md`)
> Gates nothing, unlocks nothing, locks nothing — everything is on the menu from first boot (§1.1.1). Progression is never power. **Open: whether it is twelve missions or eight** (§7 Q2) — an on-ramp wants to be as short as it can be while doing its job. **Open: how it reconciles with the 7.6 coach** — the campaign IS onboarding, and there cannot be two.

- **C0 Mission wrapper** — a mission is a *data file* (quota · rivals · arena · time limit · one rule flip) plus a loader. Already the shelved position in `HARVEST_SPEC` §14. Tag `c0-wrapper`.
- **C1 Three missions: 1, 4, 7** 🎮 — the three claims the curriculum makes: the loop teaches itself · the falter lands (mission 4 is the most important one in the game) · an alternate win door is a different game. **If these three don't play, the structure was wrong and the other files got saved.** Tag `c1-curriculum`.
- **C2 The rest**, after a playtest verdict, at whatever count survives §7 Q2. Act 3's flips are a **showroom** for free-play parameters, chosen by "would they re-enable this voluntarily?" — not by difficulty.
- **C3 The door** — the last mission ends by handing over the sandbox and today's run. No credits. A campaign that ends *well* failed at being an on-ramp.

## PHASE 8 — Recognition & launch (glory — GAME_SPEC §20)
- **8.1 Clippable-moments pass** (the swipe is the clip). **8.2 Trailer. 8.3 Press kit. 8.4 Store/itch + web demo. 8.5 Outreach.**

## Rules
- End every step runnable + tagged. Re-tune Phase-1 feel anytime. No deferred features (§19). LIFT working code from the old build where marked; adapt inputs, don't rewrite. Split steps if too big, keep each runnable.
