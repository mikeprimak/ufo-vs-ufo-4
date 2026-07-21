# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## This session (2026-07-21, seventh sitting) — control retune, STEP 2.2, then SOFT LOCK

### Soft lock — targeting without a button (2.2r, user call, BUILT — awaiting playtest)
- **Big reticle circle** drawn at screen center at the TRUE size of the claim cone (`soft_lock_cone_deg` 12°, computed against camera FOV — it widens when boost widens the FOV). Enemy inside it → claimed automatically: red bracket, bullets bend onto it (`bullet_magnetism` 0.15 → **0.45**), missiles chase it. No button, aim stays free.
- **Sticky, two cones:** claim at 12°, hold until aim drifts to 22°, and another target only steals the claim by being 0.6× nearer the crosshair. One cone flickers; this doesn't.
- **Neither lock changes movement any more** — the target-relative orbit mode is deleted. Left stick is always forward/back + strafe relative to facing. With the nose auto-faced by hard lock, strafing already circles the target, so the orbit falls out for free.
- **Hard lock (RB) survives as the commitment layer:** auto-face + camera framing + target switching, and it one-taps whatever soft lock already claimed.
- `highlighted_target` → `soft_target` throughout; `lock_orbit_speed_deg` deleted. Verified headless (claim / sticky hold / release all correct). Smoke test exit 0.

### Step 2.2 (earlier this sitting)

**Weapon crates + arena boundaries — BUILT + PLAYTESTED + APPROVED (`step-2.2-pickups`)**
- **`weapon_pickup.gd`** (donor `ammo_pickup.gd`, renamed — the gun has no ammo now, so a crate is a WEAPON): orange spinning/bobbing pillar, 5u grab sphere, +2 missiles, blinks out and returns after 6s. Player-only. Silent (audio 4.2).
- **`pickup_field.gd`** places crates from an exported `Array[Vector2]` of XZ points, raycast down so they float 6u above whatever ground is under them — data-driven, never hand-placed; the same point list feeds the 3.1 arena builder.
- **`arena_bounds.gd`** — donor's dwell-then-relocate PATTERN on new geometry: a flat XZ circle (`arena_radius` 220; test scenes override). Out of bounds → flashing TURN BACK for `oob_grace` 8s (playtest retune, was 0.5) → set back on the rim you left from (12u inset), facing untouched, rolling at 25% speed. No visible wall, no ceiling.
- **`missile_start_count` 3 → 0** — you spawn with the gun and nothing else, so the first crate is a real event. This completes the one-shoot-button model below.
- Crates + bounds also added to `tests/ground_test.tscn` (the full MVP mix). New `tests/pickup_test.tscn` is now the main scene.
- Verified in headless with a throwaway harness (deleted): 0→2 missiles on pickup, crate returns at 6s, out-of-bounds relocated to 98u inside a 110u test arena. Smoke test exit 0 on pickup_test, ground_test, boost_test.

### PLAYTEST VERDICT (end of session): 2.1 + 2.2 both PASS
User ran both test passes under the new control scheme: **"both tests pass."** One retune only — `oob_grace` 0.5s → **8.0s** (half a second was a yank; 8s is a warning you can act on, and the relocate becomes the consequence of ignoring it). Tagged `step-2.1-boost` and `step-2.2-pickups`.
- No complaint about the one-shoot-button model, the auto weapon switch, the gun's energy cost, or the overheat stall locking the gun — all three stand as built.

### Control + weapon model retune (user call, applied first)
Applied before playtesting 2.1. Details in DECISIONS (2.1r block).
- **One shoot button (RT).** Machine gun = permanent default, **unlimited ammo** — it drains the shared boost/shield gauge instead (`gun_heat_per_shot` 1.2 ≈ 22/s hosing vs 25/s cooling → ~7s of unbroken fire from cold). Every other weapon is a crate pickup with real ammo, also fired on RT; a loaded pickup owns the trigger and hands it back to the gun the moment it empties. **No weapon-select button.** Missiles are now that pickup — `fire_missile` action DELETED, launcher reads `fire_gun` held.
- **Overheat locks the gun too** (not just boost + shield). One meter, one penalty. Flip by deleting the `boost.overheat_left` guard in `machine_gun._physics_process` if the 1.5s helpless window plays badly.
- **Bigger meter:** `overheat_threshold` 100 → 150; gauge bar 260×10 → 360×13.
- **Rebinds:** RT fire · **LT boost** · **LB shield** · **RB lock-on**. Keyboard unchanged (LMB / Shift-Space / E / Q).
- HUD: `MissileLabel` deleted; one active-weapon readout ("MSL n" while a pickup holds the trigger, else "GUN ∞"), owned by machine_gun.gd. Test scenes' `infinite_ammo` scaffolding turned OFF (the gun can't run dry now).
- Smoke test exit 0 on boost_test, ground_test, weapons_test. **2.1 playtest is still the open item** — now playtest it under the new scheme.

## Previous session (2026-07-21, sixth sitting) — summary
- **Phase 2 begun: step 2.1 boost + shield BUILT (awaiting playtest).** `heat_boost.gd` + `shield.gd` + `heat_gauge.gd` ported together per LIFT_MAP §5c: shared 0-100 heat gauge, overheat = 1.5s stall at ×0.5 speed with both locked out; shield pauses cooling while held (via `add_heat()`'s built-in hold — no direct field write). Pad-surge + all SFX stripped (racer-only / audio 4.2).
- Boost multiplier wired into the player's desired-move vector (whole vector, incl. locked orbit — omnidirectional call). §5b body contracts `bullet_deflect`/`missile_blocked` added to player_ufo, forwarding to Shield null-guarded; gun_tracer/missile_launcher stubs now live. Tank shells also ask `missile_blocked` (one-line 2.1 call — shell = missile weight class); shotgunner pellets deflect free (they reuse gun_tracer). Camera boost-sell (pullback + FOV) was pre-wired at 1.1 and lit up untouched.
- Heat gauge HUD: bottom-center bar in `player_ufo.tscn` under AimSystem/UI (donor path preserved so heat_gauge.gd ports near-verbatim); flashes OVERHEAT during the stall.
- New `tests/boost_test.tscn` (now the main scene): open ground + east wall for boost runs, one rival for incoming fire (deflect + revenge shots), humans to farm under pressure. Headless smoke test exit 0 (boost_test + ground_test).
- **Mid-session retune (user call):** `shield_reflect_chance` 0.25 → 0.75 — deflections now mostly snap back at the shooter (shield = mirror, not wall). Re-check at 2.5 with five rivals.
- Session ended here — 2.1 built + retuned, committed clean, **playtest verdict still pending** (user has not run it yet).

## Step 2.1 — how to playtest (main scene tests/boost_test.tscn)
- **Fire** (RT / LMB): you start with 3 missiles — RT throws those first, then the trigger silently reverts to the machine gun, which never runs out. Hold the gun down and watch the same bar climb: hosing ~7s stalls you. Bursts cost nothing.
- **Boost** (Shift/Space, LT): hold it — quick kick up to 1.6×, bottom bar climbs cyan→red. Release: speed coasts off (no snap) and the bar drains. Ride the edge.
- **Overheat:** pin the bar to the top → OVERHEAT flashes, 1.5s crawl at half speed, boost, shield AND the gun all locked out; camera sagging back in is the penalty read.
- **Shield** (E / LB): bubble up — the rival's tracers ricochet, ~75% snap straight back at it (watch it eat its own bursts). Its ram still lands (shield stops projectiles, not mass). While held the gauge won't cool — guard too long and you stall.
- **Shell block:** stand near a tank in ground_test with the shield up — shells burst on the bubble, no damage, no stagger.
- **The tension (the real question this sitting):** boost to a cluster, hose the tank, shield through the crossfire — three things, one gauge. Does budgeting it feel like a decision or like a nag? Is 150 capacity enough, and is the gun's 1.2/shot too cheap or too dear?
- Dials: `boost_*`/`heat_*`/`overheat_*`/`shield_*` block in Tuning + NUMBERS.md "Boost + shield".

## Step 2.2 — how to playtest (main scene tests/pickup_test.tscn)
- **You start with the gun only** — top-left reads GUN ∞. Fly through an orange pillar: it flips to MSL 2, RT throws missiles until they're gone, then hands the trigger back to the gun. No button, no menu. The spent crate blinks out and returns 6s later.
- **The boundary:** fly ~110u out in any direction (small test arena). TURN BACK flashes and you have 8s to turn around yourself; ignore it and you're set back inside the rim — same facing, still moving.
- **The question worth answering:** with missiles scarce, does the gun-plus-crate rhythm hold up against a tank in `tests/ground_test.tscn` (crates are in there too)? Dial `missile_crate_refill` (2) / `pickup_respawn_s` (6) / `missile_cap` (6).

## Next session
0. **Playtest the soft lock first** (it changes how all combat feels): does the circle read? do kills come easy? does hard lock still feel worth pressing, or should it go too? Dials: `soft_lock_cone_deg` / `soft_lock_release_deg` / `bullet_magnetism`.
1. **Step 2.3 — human pool + respawn + scoring:** shared depleting pool, slow respawn, per-combatant abduction counts. This is what makes the rival's grabs actually cost you something.

## Soft lock — how to playtest (main scene tests/pickup_test.tscn, or ground_test for the mix)
- **The circle IS the lock:** fly so the rival sits inside the big center circle. It should brighten (cyan→red arcs), a red bracket lands on the rival, and your gun stream visibly bends onto it — no button pressed. Missiles fired now chase it too.
- **Aim stays free:** swing your aim off and the claim holds until the rival leaves the *outer* cone (drift ~22° off), then drops. Nudge back and forth across the edge — it should NOT flicker.
- **No stick weirdness:** unlike before, the left stick never changes meaning. Forward is forward whether or not something's locked. Creep over humans with a shotgunner nearby — your creep-and-grab is untouched now.
- **Hard lock (RB/Q) is now optional:** tap it to commit — nose auto-faces, bracket goes gold, camera frames both, right stick switches targets. Then strafe: you circle the target with your nose pinned (the orbit, for free). The open question: does RB still feel worth pressing, or should its camera-framing also just be automatic?
- Dials: `soft_lock_cone_deg` (circle size / claim), `soft_lock_release_deg` (stickiness), `soft_lock_steal_frac`, `bullet_magnetism` (how hard shots bend) in Tuning + NUMBERS.md.

## Previous session (2026-07-21, fifth sitting) — summary
- **1.7 approved → 1.8 built, fixed per playtest, approved (`step-1.8-rival`) → 1.9 ground forces built** (tanks + shotgunners + planes, details in DECISIONS).
- **Step 1.7 BUILT → PLAYTESTED → APPROVED → tagged `step-1.7-collision`.** Then **step 1.8 one-rival-brawler BUILT** (awaiting playtest): 3-state brain (HUNT nearest human / FIGHT: orbit + burst-fire with 6° error + ram charge every ~7s / FLEE under 30 hp until auto-heal hits 70) on the dummy-saucer skeleton; TractorBeam made parent-agnostic and SHARED, so rival grabs + drop-on-wreck reuse the §7 path; `rival_gun.gd` = pooled tracers, burst + scatter, infinite ammo (donor call, re-decide at 2.2); rival takes wall damage only via the shove-window slam (no three-feel — dumb pathing would self-grind); rival missiles deferred to 2.5.
- 1.7 details (approved as built), per LIFT_MAP §3a with the §3b seam cut: three-feel tiers (graze < 45° = tiny max-speed trim + glide; thud ≥ 45° = speed crush to 0.2 floor + rebound shove + 10 dmg; ≥ 70° = 35 dmg), damage per FRESH impact (0.12s linger debounce — grinding doesn't re-hit). **No orientation writes** — the donor's along-wall nose-knock dropped (facing = aim); move_and_slide supplies the deflection.
- **Penalty semantics decided (the open 1.7 question):** everything routes through `_speed_ramp` (max-speed crush, ramps back over ~1s); donor's forward-speed `_penalty` channel not ported.
- **`apply_shove` knockback** (§3d): separate decaying velocity channel on the player, subtracted back out of the intent read so move_accel can't clip it short. Missile stagger (wired at 1.4 behind a has_method guard) now lands on the player too.
- **Ram-as-weapon:** ≥ 35% max speed on saucer contact = speed-scaled knockback (12×frac) + 5 dmg to the rammed, 50% reaction to the rammer, no rammer damage; below that = harmless nudge. Any shove opens a 0.6s window in which a wall contact = 30 dmg slam. New dials `ram_min_speed_frac` 0.35, `ram_reaction_frac` 0.5 (Tuning + NUMBERS).
- **`tests/dummy_saucer.gd/.tscn`** — rammable hover dummy = the 1.8 rival's physical skeleton; first reuse of the Health component (wreck/regen/targets contract worked unchanged).

## Current position
- **Phase 2: steps 2.1 (boost + shield) and 2.2 (crates + boundaries) BUILT + PLAYTESTED + APPROVED**, tagged `step-2.1-boost` / `step-2.2-pickups`, under the retuned one-shoot-button control scheme. `tests/pickup_test.tscn` is the main scene. **Next up: step 2.3 (human pool + respawn + scoring).**
- **✅ PHASE 1 COMPLETE — MVP MILESTONE. Steps 1.1–1.9 ALL BUILT + PLAYTESTED + APPROVED** (tagged through `step-1.9-ground`). `tests/ground_test.tscn` = the full MVP mix. Headless smoke test exit 0.
- 1.9 pieces: `scripts/tank.gd` + `tank_shell.gd` (turret slew + slow dodgeable shells, dead = scorched wreck), `scripts/shotgunner.gd` (extends human.gd — grab OR shoot), `scripts/plane.gd` (parked → rise → strafing passes, reuses RivalGun), scenes under `scenes/ground/`.
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.
- Earlier test scenes still runnable: `tests/weapons_test.tscn` (1.3/1.4), `tests/abduct_test.tscn` (1.5), `tests/wreck_test.tscn` (1.6), `tests/collision_test.tscn` (1.7), `tests/rival_test.tscn` (1.8).

## Step 1.8 — how to playtest (main scene tests/rival_test.tscn)
- **Contest abduction:** the red saucer beelines the nearest humans and hoovers with the same beam you have. Race it to a cluster; watch it creep-and-grab.
- **Fight:** close within ~45u → it turns to duel: orbits at ~14u, burst-fires (visibly scattered — strafe and it misses), and roughly every 7s charges a full-speed ram. Lock on (RB/Q), shred it, dodge the bursts.
- **Flee/recover:** drop it below 30 HP → it runs; auto-heal brings it back at 70. Chase or let it go.
- **Steal drops:** let it grab 2+ humans, then wreck it — burst, 1.5s regen, HALF its carry spills in a ring. Hoover the spill.
- **Weapon switch:** dump your 3 missiles into the rival and feel the trigger hand back to the gun — no button, no menu.
- **Ram kill:** shove it into the east wall inside the 0.6s window → 30 dmg slam. Missile stagger near the wall works too.
- **Checks:** lock-on acquires the rival; missiles chase it and fly straight once it wrecks; it never shoots through walls (LOS-gated); wrecking IT doesn't affect your carry; R = relocate.
- Dials: whole `rival_*` block in Tuning (speed/turn/think/engage/orbit/gun/ram/flee) + NUMBERS.md "Rival brawler AI".

## 1.8 playtest round 1 (this sitting): "kinda fun" + three fixes applied
- **Visible spill:** dropped humans tumble out of the wreck (0.7s fall, not grabbable mid-air) instead of appearing on the ground.
- **Fight bouts:** duels no longer circle forever — rival breaks off after 7s to go steal humans (hit it to re-provoke); orbit weaves ±40% and flips direction.
- **Beam-dip camera:** 22° orbit-up while beaming so the human under you is framed.
- Test scene flips `infinite_ammo` ON (player ran dry vs the auto-healing rival; real economy = 2.2 crates).
- **Round 2 pending user verdict** on: does the spill read? do bouts fix the stalemate? is the dip enough (dial `cam_beam_dip_deg`)?

## Step 1.9 — how to playtest (main scene tests/ground_test.tscn)
- **Tanks** (green, guarding the two human clusters): watch the turret track you — orbit and it can't keep up; slow orange shells aim where you WERE. Eat one: 15 dmg + a stagger. Missile it twice (or chip 60 hp) → burst, scorched wreck stays, area is safe to farm.
- **Shotgunners** (olive, standing in the crowds): creep your beam over one — it scores like a human — or shoot it (one hit, gone, no score). Hover low in its 18u range mid-dwell and you'll feel why they exist.
- **Planes** (purple, parked east): approach within ~70u → they rise and start strafing passes; guns only on the run-in, then they overshoot and bank around. Lock on, shred, watch the nose-dive.
- **The mix** (the real test): grab a cluster while a tank pressures you, a shotgunner pecks, the rival races your beam, and a plane strafes through. Wrecked = your humans spill as usual.
- Dials: whole ground-forces block in Tuning (`tank_*`, `shotgunner_*`, `plane_*`).

- ROADMAP note: MVP loop confirmed fun by user across 1.8/1.9 playtests ("kinda fun" → fixes → "ok good" ×2). Re-tune Phase-1 feel anytime.

## How to run
- Editor: open the project in Godot 4.7.1 (`C:\Users\avoca\Godot\Godot_v4.7.1-stable_win64.exe`).
- Headless smoke test (exit 0 = clean; run `--import` first when assets were added):
  ```
  C:\Users\avoca\Godot\Godot_v4.7.1-stable_win64_console.exe --headless --path . --import
  C:\Users\avoca\Godot\Godot_v4.7.1-stable_win64_console.exe --headless --path . --quit-after 120
  ```

## What exists
- `project.godot` — Compatibility renderer, 1280×720, autoloads (Tuning, SaveData, GameState, DebugOverlay), full Input Map (move/aim/gun/missile/boost/shield/pause/debug_toggle; keyboard+mouse and gamepad).
- `scripts/Tuning.gd` — arena tunables per docs/NUMBERS.md + donor feel values. SaveData/GameState are stubs.
- `scenes/main.tscn` — placeholder boot scene (ground plane, light, camera); prints a boot report.
- Folder skeleton: `scenes/{player,rivals,ground,arena,weapons,ui,fx}`, `scripts/`, `audio/`, `assets/`, `tests/`.

## Notes for step 1.1
- Camera: fixed orientation, donor distance/height framing (`Tuning.cam_*`) — re-derive the exact fixed angle against the new plane; never rotates.
- Player: hovering disc, no facing; velocity from move_* action vector × analog magnitude; `stop_damping` at zero input; fixed `hover_height` above terrain via `terrain_follow_lerp`.
- Auto-heal dials (heal delay/rate) are NOT in Tuning yet — add to Tuning + NUMBERS.md at step 1.5 when built.
