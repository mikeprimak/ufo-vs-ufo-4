# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Last session (2026-07-21, fourth sitting) — summary
- **1.3 + 1.4 + 1.5 PLAYTESTED AND APPROVED by user** (no retunes requested).
- **Step 1.6 wreck/regen BUILT** (`step-1.6-wreck`): `scripts/health.gd` — reusable component (rivals reuse at 1.8) lifted per LIFT_MAP §3c: take_hit → explode (code-built burst) → world keeps running → regen 1.5s in place, full health. Owns the §5a "targets" contract for its parent; **player now joins "targets"** (symmetry for 1.8 — missile retarget already skips its shooter).
- NEW auto-heal: `heal_delay` 3.0s after last hit, then `heal_rate` 15 hp/s. HP label bottom-left.
- **Drop-on-wreck** (GAME_SPEC §7): wreck spills floor(carried × `drop_on_wreck_fraction` 0.5) humans in a 3–7u terrain-snapped ring — grabbable again.
- While wrecked: visual/shadow hidden, collision disabled, lock released, gun/missile/beam gated. Regen + `relocate_to(pos)` (ported fallback utility) both restart on the donor's rolling speed ramp.
- Donor's weapon-hit speed penalty NOT ported (LIFT_MAP §1 caveat) — hit weight comes via stagger/shove at 1.7.

## Current position
- **Steps 1.1–1.6 ALL BUILT, PLAYTESTED, AND APPROVED** (1.6 approved end of this sitting — no retunes). `tests/wreck_test.tscn` is the main scene. Specs in /docs current.
- **Next up: step 1.7 — collision feels + ramming (LIFT).** Nothing started yet.
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.
- Earlier test scenes still runnable: `tests/weapons_test.tscn` (1.3/1.4), `tests/abduct_test.tscn` (1.5).

## Step 1.6 — how to playtest (main scene tests/wreck_test.tscn)
- Nothing shoots the player yet, so damage is on a debug key: **K = take 40** (test scaffolding only), **R = relocate to spawn**.
- **Wreck loop:** grab 4+ humans from the row, K ×3 → burst, saucer vanishes ~1.5s (world keeps running, no fade), regen at full HP with a rolling speed ramp, and HALF the carried humans scatter around the wreck — grab them back.
- **Auto-heal:** one K, hold fire 3s → HP climbs 15/s to 100.
- **Checks:** wrecking mid-beam kills the cone; wrecking while locked releases the lock; weapons dead during downtime; a human already rising when you wreck still arrives (counted).
- Dials: `heal_delay`, `heal_rate`, `regen_downtime`, `crash_anim_time`, `drop_on_wreck_fraction`, `relocate_time_cost`, `relocate_start_speed_scale`.

## Next session
1. **Step 1.7 — collision feels + ramming (LIFT)**: harvest the three-feel system (graze/thud/shove) per LIFT_MAP §3a with the §3b seam cut (no orientation writes — velocity deflection only), `apply_shove` knockback (§3d), ram-as-weapon vs dummies (they'll need collision the saucer can hit — pushable dummy or wall-shove test layout). Re-tune tier angles for omnidirectional approach. Decide the 1.7 penalty semantics (speed-tax caveat, LIFT_MAP §1 — 1.6 already declined the weapon-hit speed tax).
2. Test scene: walls/props to graze + thud + ram into.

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
