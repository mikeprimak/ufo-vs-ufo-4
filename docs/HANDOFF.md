# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Last session (2026-07-21, fifth sitting) — summary
- **1.7 approved → 1.8 built, fixed per playtest, approved (`step-1.8-rival`) → 1.9 ground forces built** (tanks + shotgunners + planes, details in DECISIONS).
- **Step 1.7 BUILT → PLAYTESTED → APPROVED → tagged `step-1.7-collision`.** Then **step 1.8 one-rival-brawler BUILT** (awaiting playtest): 3-state brain (HUNT nearest human / FIGHT: orbit + burst-fire with 6° error + ram charge every ~7s / FLEE under 30 hp until auto-heal hits 70) on the dummy-saucer skeleton; TractorBeam made parent-agnostic and SHARED, so rival grabs + drop-on-wreck reuse the §7 path; `rival_gun.gd` = pooled tracers, burst + scatter, infinite ammo (donor call, re-decide at 2.2); rival takes wall damage only via the shove-window slam (no three-feel — dumb pathing would self-grind); rival missiles deferred to 2.5.
- 1.7 details (approved as built), per LIFT_MAP §3a with the §3b seam cut: three-feel tiers (graze < 45° = tiny max-speed trim + glide; thud ≥ 45° = speed crush to 0.2 floor + rebound shove + 10 dmg; ≥ 70° = 35 dmg), damage per FRESH impact (0.12s linger debounce — grinding doesn't re-hit). **No orientation writes** — the donor's along-wall nose-knock dropped (facing = aim); move_and_slide supplies the deflection.
- **Penalty semantics decided (the open 1.7 question):** everything routes through `_speed_ramp` (max-speed crush, ramps back over ~1s); donor's forward-speed `_penalty` channel not ported.
- **`apply_shove` knockback** (§3d): separate decaying velocity channel on the player, subtracted back out of the intent read so move_accel can't clip it short. Missile stagger (wired at 1.4 behind a has_method guard) now lands on the player too.
- **Ram-as-weapon:** ≥ 35% max speed on saucer contact = speed-scaled knockback (12×frac) + 5 dmg to the rammed, 50% reaction to the rammer, no rammer damage; below that = harmless nudge. Any shove opens a 0.6s window in which a wall contact = 30 dmg slam. New dials `ram_min_speed_frac` 0.35, `ram_reaction_frac` 0.5 (Tuning + NUMBERS).
- **`tests/dummy_saucer.gd/.tscn`** — rammable hover dummy = the 1.8 rival's physical skeleton; first reuse of the Health component (wreck/regen/targets contract worked unchanged).

## Current position
- **✅ PHASE 1 COMPLETE — MVP MILESTONE REACHED. Steps 1.1–1.9 ALL BUILT + PLAYTESTED + APPROVED** (1.9 approved end of this sitting, no retunes; tagged `step-1.9-ground`). `tests/ground_test.tscn` is the main scene — the full MVP mix. Headless smoke test exit 0.
- 1.9 pieces: `scripts/tank.gd` + `tank_shell.gd` (turret slew + slow dodgeable shells, dead = scorched wreck), `scripts/shotgunner.gd` (extends human.gd — grab OR shoot), `scripts/plane.gd` (parked → rise → strafing passes, reuses RivalGun), scenes under `scenes/ground/`.
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.
- Earlier test scenes still runnable: `tests/weapons_test.tscn` (1.3/1.4), `tests/abduct_test.tscn` (1.5), `tests/wreck_test.tscn` (1.6), `tests/collision_test.tscn` (1.7), `tests/rival_test.tscn` (1.8).

## Step 1.8 — how to playtest (main scene tests/rival_test.tscn)
- **Contest abduction:** the red saucer beelines the nearest humans and hoovers with the same beam you have. Race it to a cluster; watch it creep-and-grab.
- **Fight:** close within ~45u → it turns to duel: orbits at ~14u, burst-fires (visibly scattered — strafe and it misses), and roughly every 7s charges a full-speed ram. Lock on (LB/Q), shred it, dodge the bursts.
- **Flee/recover:** drop it below 30 HP → it runs; auto-heal brings it back at 70. Chase or let it go.
- **Steal drops:** let it grab 2+ humans, then wreck it — burst, 1.5s regen, HALF its carry spills in a ring. Hoover the spill.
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

## Next session
1. **Phase 2 begins: step 2.1 — boost + shield (LIFT).** Port `heat_boost.gd` + `shield.gd` TOGETHER with both §5c couplings (shield holds boost cooling via `_ext_heat_hold` — consider making it an explicit method) plus heat_gauge HUD. Strip `pad_surge_left`/`apply_pad_surge` (racer-only). Camera already has boost-sell hooks behind null-guards (`cam_sell()`); player speed hook: `boost.speed_multiplier()` needs wiring into player_ufo's desired-speed calc. §5b shield contracts (`bullet_deflect`/`missile_blocked`) already stubbed on gun_tracer/missile_launcher sides — wire the body methods.
2. ROADMAP note: MVP loop confirmed fun by user across 1.8/1.9 playtests ("kinda fun" → fixes → "ok good" ×2). Re-tune Phase-1 feel anytime.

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
