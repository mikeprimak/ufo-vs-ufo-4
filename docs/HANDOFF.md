# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Last session (2026-07-21) — summary
- Steps 0.1 → 1.3 all built and tagged: skeleton (`step-0-setup`), dual-stick movement + chase cam (`step-1.1-move-v2`), nose-aim + red highlight (`step-1.2-aim-v2`), Zelda lock-on (`step-1.3-lockon`).
- Mid-session CONTROL PIVOT: omnidirectional twin-stick + detached reticle → standard dual-stick shooter (see DECISIONS). Updated specs adopted into /docs.
- Playtest feel passes (all user calls, in DECISIONS/NUMBERS): camera never below saucer, no camera roll, saucer stays flat, crosshair leads the nose, slower look (90°/s smoothed), slower move (20 u/s), hover 9u, lazy bob + occasional wobble, blob shadow, floaty accel 50, terrain swell 3/s, spinning rim lights, idle camera breathing. ALL SOUND REMOVED for now (placeholder hum rejected — real audio waits for 4.2).
- **Step 1.3 lock-on is UNPLAYTESTED** — that's where next session starts.

## Current position
- **Step 1.3 (lock-on) BUILT** — **awaiting user playtest** before 1.4 (weapons, LIFT). 1.1/1.2 playtested and feel-tuned (see DECISIONS).
- Specs in /docs are current (user's updated GAME_SPEC §4/§5/§6a + ROADMAP + NUMBERS adopted).
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.

## Step 1.3 — how to playtest (main scene tests/lockon_test.tscn)
- Aim near a dummy → red bracket (lockable). **LB / Q** → gold bracket = LOCKED; saucer auto-faces, crosshair rides the target, camera pulls back a touch and frames both.
- Locked: left stick fwd/back = close/retreat, left/right = orbit (patrolling dummy proves tracking); right-stick flick = switch targets; LB/Q again = release; flying past 140u auto-releases.
- Dials: `lock_orbit_speed_deg`, `lock_auto_face_deg`, `lock_break_range`, `lock_switch_*`, `cam_lock_focus_bias`, `combat_zoom_out`.
- Known gap: keyboard/mouse has no target-switch gesture yet (flick is stick-only) — decide in 1.4 if wanted (e.g. mouse wheel).

## Revised scheme — how to playtest
- Run the project (main scene `tests/aim_test.tscn`; `tests/flight_test.tscn` for pure movement). WASD/left stick = move (fwd/back + strafe relative to facing); mouse/right stick = look (turns saucer + camera together). Esc frees the mouse; click recaptures.
- Check: camera swings smoothly behind on turns (positional lag, donor feel); center crosshair sweeps with the turn; pitch down reaches ground, pitch up reaches your height; lock bracket acquires red dummies near the crosshair (incl. the far one); hover/creep/terrain-follow unchanged from 1.1; orange nose marker shows facing.
- Feel dials: `Tuning.look_yaw_speed_deg` / `look_pitch_speed_deg` / `mouse_look_deg_per_px` (look feel), `cam_lag` (swing-behind), `look_pitch_min/max_deg` (pitch reach).
- Kept for next step (lock-on): `aim_system.gd` lock scan (`lock_range`, `lock_radius_px`, `lock_segment_*`), bracket HUD, `gun_stickiness_bias` for aim assist.

## Next session
1. **Playtest lock-on** (instructions above), retune dials to taste.
2. Then **step 1.4 — weapons (LIFT)**: machine gun (pooled tracers) + homing missile from `_lift/scripts/` per LIFT_MAP §2/§5 (mind the `"targets"` contract §5a, `activate()` signature §5d, pooling §5e). Wire to nose-aim + locked-fire; layer aim assist (`aim_assist_magnetism`, `bullet_magnetism` dials already staged). Weapons need SFX eventually but audio is deferred — port weapons silent.
3. Decide keyboard/mouse target-switch gesture (mouse wheel?) while wiring weapons.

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
