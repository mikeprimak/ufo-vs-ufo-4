# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Last session (2026-07-21, fifth sitting) — summary
- **Step 1.7 collision feels + ramming BUILT** (`step-1.7-collision`), per LIFT_MAP §3a with the §3b seam cut: three-feel tiers (graze < 45° = tiny max-speed trim + glide; thud ≥ 45° = speed crush to 0.2 floor + rebound shove + 10 dmg; ≥ 70° = 35 dmg), damage per FRESH impact (0.12s linger debounce — grinding doesn't re-hit). **No orientation writes** — the donor's along-wall nose-knock dropped (facing = aim); move_and_slide supplies the deflection.
- **Penalty semantics decided (the open 1.7 question):** everything routes through `_speed_ramp` (max-speed crush, ramps back over ~1s); donor's forward-speed `_penalty` channel not ported.
- **`apply_shove` knockback** (§3d): separate decaying velocity channel on the player, subtracted back out of the intent read so move_accel can't clip it short. Missile stagger (wired at 1.4 behind a has_method guard) now lands on the player too.
- **Ram-as-weapon:** ≥ 35% max speed on saucer contact = speed-scaled knockback (12×frac) + 5 dmg to the rammed, 50% reaction to the rammer, no rammer damage; below that = harmless nudge. Any shove opens a 0.6s window in which a wall contact = 30 dmg slam. New dials `ram_min_speed_frac` 0.35, `ram_reaction_frac` 0.5 (Tuning + NUMBERS).
- **`tests/dummy_saucer.gd/.tscn`** — rammable hover dummy = the 1.8 rival's physical skeleton; first reuse of the Health component (wreck/regen/targets contract worked unchanged).

## Current position
- **Steps 1.1–1.6 BUILT + PLAYTESTED + APPROVED. Step 1.7 BUILT, awaiting playtest.** `tests/collision_test.tscn` is the main scene. Headless smoke test exit 0.
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.
- Earlier test scenes still runnable: `tests/weapons_test.tscn` (1.3/1.4), `tests/abduct_test.tscn` (1.5), `tests/wreck_test.tscn` (1.6).

## Step 1.7 — how to playtest (main scene tests/collision_test.tscn)
- **Graze:** fly nearly parallel along the long east wall — slide along it, barely any cost, no damage.
- **Thud:** hit the front wall or the angled west wall steeper than 45° — speed crushed + bounced off + 10 HP; a near-head-on (≥70°) costs 35. Grind after impact — damage should NOT repeat (per-impact debounce).
- **Ram:** full speed into an orange saucer → it flies away (5 dmg) and you feel a half-strength reaction. Creep into it slowly → harmless nudge. The saucer parked by the east wall: ram it INTO the wall → 30 dmg slam inside the 0.6s shove window. Two slams + chips = wreck → burst → 1.5s regen in place.
- **Missile stagger:** lock the far saucer, missile it — watch it stagger; stagger near a wall can slam it too.
- **R = relocate to spawn** (test scaffolding).
- Dials: `hard_hit_angle_deg`, `crash_impact_angle_deg`, `hard_hit_damage`, `crash_impact_damage`, `hard_hit_bounce`, `wall_hit_speed_floor`, `wall_scrape_speed_loss`, `scrape_tax_cooldown`, `knockback_decay`, `ram_knockback`, `ram_damage`, `ram_wall_damage`, `ram_cooldown`, `ram_kill_window`, `ram_min_speed_frac`, `ram_reaction_frac`, `missile_stagger`.

## Next session
1. **Playtest 1.7** (tier angles were donor-tuned for a racer's narrow approach cone — omnidirectional approach may want a higher `hard_hit_angle_deg` so strafing along walls stays forgiving; retune per feel).
2. **Step 1.8 — one rival brawler:** AI brain on the dummy-saucer skeleton (`tests/dummy_saucer.gd` is the body: hover + Health + shove/slam already work). Hunts humans AND fights; contest abduction, wreck it, steal its drops. **If this is fun, the game works.**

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
