# ROADMAP — UFO vs UFO Arena Brawl (build order)

> Build **in order.** Every step ends playable + git-tagged. Art stays primitive until Phase 4. 🎮 = playable at end of step. Many steps **LIFT** working code from the old racer build (kept as a reference/parts-donor repo) — porting, not rewriting.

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

## PHASE 3 — Arenas
**Step 3.1 — Arena format + builder** 🎮 — bounded open space, data-driven prop/human/enemy placement (reuse "not hand-placed" discipline). Tag `step-3.1-arena`.
**Step 3.2 — Arena 1: Earth (tutorial)** 🎮 — open, forgiving, teaches by playing. Tag `step-3.2-earth`.
**Step 3.3 — Moon, Mars, Planet X** 🎮 — progressively denser/tighter/more aggressive; difficulty via layout + enemy mix + AI, not new mechanics. Tag `step-3.3-arenas`.

## PHASE 4 — Presentation
- **4.1 Art** (low-poly, per-planet palettes; replace primitives; cheap). **4.2 Audio** (full spec — Doppler, the abduction *voomp*, ground-fire, ambience, music). **4.3 Camera/juice** (shake, hit feedback, explosion/beam FX). Tag `step-4-presentation`.

## PHASE 5 — Shell & ship
- **5.1 Menus/flow. 5.2 HUD** (glanceable scoreboard). **5.3 Settings. 5.4 Save. 5.5 Performance pass** (60fps integrated GPU; cull). **5.6 Onboarding** (teach-by-design). **5.7 Ship** (native + HTML5 web demo, icon, low-spec test). Tag `v1.0`.

## PHASE 6 — Recognition & launch (glory — GAME_SPEC §20)
- **6.1 Clippable-moments pass. 6.2 Trailer. 6.3 Press kit. 6.4 Store/itch + web demo. 6.5 Outreach** (streamers/press/communities/festivals).

## Rules
- End every step runnable + tagged. Re-tune Phase-1 feel anytime. No deferred features (§19). LIFT working code from the old build where marked; adapt inputs, don't rewrite. Split steps if too big, keep each runnable.
