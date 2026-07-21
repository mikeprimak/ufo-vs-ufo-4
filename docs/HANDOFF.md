# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Current position
- **Roadmap step:** 1.2 BUILT (detached reticle, LIFT) — **awaiting user playtest** before 1.3 (weapons, LIFT).
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.

## Step 1.2 — how to playtest
- Run the project (main scene is `tests/aim_test.tscn`): WASD/left stick to fly, mouse/right stick to aim. Esc frees the mouse; click recaptures.
- Check: aim fully independent of movement (fly one way, aim another); reticle eases with no overshoot; lock bracket acquires the red dummies (incl. the far one at ~170u) and tightens; tracking assist nudges the reticle with a bracketed target.
- Aim feel dials: `Tuning.reticle_speed_px` (most important number in the game), `aim_settle_lerp`, `mouse_aim_scale`, `aim_sensitivity`.
- Aim lives in the player scene: `PlayerUFO/AimSystem` (+ `UI/AimHUD`), so every scene with the player gets the reticle. Twin near/far reticle kept as lifted — trim to single only if playtest says the depth cue is noise on a fixed-height plane.
- Camera framing note from 1.1 still open: `cam_height`/`cam_distance` are racer values; retune when it bothers you.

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
