# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Current position
- **Roadmap step:** 0.1 COMPLETE (project + skeleton). **Next: 1.1 — omnidirectional flight + fixed camera.**
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.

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
