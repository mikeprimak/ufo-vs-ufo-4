# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Current position
- **Steps 1.1-move-v2 + 1.2-aim-v2 DONE** (dual-stick revision, reconciled to the updated specs) — **awaiting user playtest** before step 1.3 (lock-on, the combat core).
- Specs in /docs are current (user's updated GAME_SPEC §4/§5/§6a + ROADMAP + NUMBERS adopted).
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.

## Revised scheme — how to playtest
- Run the project (main scene `tests/aim_test.tscn`; `tests/flight_test.tscn` for pure movement). WASD/left stick = move (fwd/back + strafe relative to facing); mouse/right stick = look (turns saucer + camera together). Esc frees the mouse; click recaptures.
- Check: camera swings smoothly behind on turns (positional lag, donor feel); center crosshair sweeps with the turn; pitch down reaches ground, pitch up reaches your height; lock bracket acquires red dummies near the crosshair (incl. the far one); hover/creep/terrain-follow unchanged from 1.1; orange nose marker shows facing.
- Feel dials: `Tuning.look_yaw_speed_deg` / `look_pitch_speed_deg` / `mouse_look_deg_per_px` (look feel), `cam_lag` (swing-behind), `look_pitch_min/max_deg` (pitch reach).
- Kept for next step (lock-on): `aim_system.gd` lock scan (`lock_range`, `lock_radius_px`, `lock_segment_*`), bracket HUD, `gun_stickiness_bias` for aim assist.

## Notes for new step 1.3 (lock-on)
- LB (Zelda Z-target): locked → camera frames both, auto-face target, left stick target-relative (fwd/back = distance, left/right = orbit), right stick = switch targets, LB again = release. Needs a `lock_on` input action (LB / keyboard key) added to the Input Map.
- Acquisition stays generous; layer aim assist on top for lots of kills.

## Known benign noise
- Headless smoke test prints `2 ObjectDB instances were leaked at exit` — it's the hover-hum AudioStreamWAV caught mid-playback by `--quit-after`. Exit code stays 0; not a real leak. Don't chase it.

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
