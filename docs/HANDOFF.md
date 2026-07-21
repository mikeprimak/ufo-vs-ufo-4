# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Last session (2026-07-21, second sitting) — summary
- **Step 1.4 weapons BUILT** (`step-1.4-weapons`): machine gun (24 pooled tracers, segment-raycast, cone spread) + homing missile (6 pooled, lazy pursuit, nose-cone retarget) ported from `_lift/` per LIFT_MAP §2/§5 — **silent** (all donor SFX stripped; audio waits for 4.2).
- Aim assist wired: bullet magnetism 0.15 (launch slerp toward locked/highlighted mark), aim-assist magnetism 0.25 (look slows while a target is highlighted).
- Keyboard/mouse target-switch DECIDED: mouse wheel while locked (up = left, down = right), reusing the flick's screen-space pick. New actions `switch_target_left/right` in the Input Map.
- Weapons live in `player_ufo.tscn` (`MachineGun`, `MissileLauncher` nodes + GUN/MSL labels under `AimSystem/UI`), so every scene with the player has them.
- Test dummies (`tests/dummy_target.gd`): 30 hp, white hit-flash, 2s pop-back; wrecking one drops it from "targets" → missiles fly straight + lock releases (§5a proven). Real wreck model is 1.6.

## Current position
- **Steps 1.3 (lock-on) and 1.4 (weapons) BUILT but UNPLAYTESTED** — both testable in one sitting via `tests/weapons_test.tscn` (now the main scene). Playtest before building 1.5.
- 1.1/1.2 playtested and feel-tuned (see DECISIONS). Specs in /docs current.
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.

## Step 1.3 + 1.4 — how to playtest (main scene tests/weapons_test.tscn)
- **Lock-on (1.3):** aim near a dummy → red bracket. **LB / Q** → gold bracket = LOCKED; saucer auto-faces, camera frames both. Locked: left stick fwd/back = close/retreat, left/right = orbit; right-stick flick OR mouse wheel = switch; LB/Q = release; past 140u auto-releases.
- **Weapons (1.4):** **LMB / RT** = machine gun (hold — tracer stream, sparks on hit, dummies flash); **RMB / LT** = missile (locked = it chases, watch it; unlocked = dumbfire). Shred a dummy to zero → it vanishes 2s (missiles in flight go straight — that's correct §5a behavior, not a bug) and pops back.
- Checks: free-fire near a red bracket should feel sticky (magnetism); locked stream should bend onto the mark; far dummy (~110u) tests gun range 120 / lock-break 140; patroller tests tracking + leading.
- Dials: `gun_*`, `missile_*`, `bullet_magnetism`, `aim_assist_magnetism`; lock feel `lock_orbit_speed_deg`, `lock_auto_face_deg`, `lock_switch_*`, `cam_lock_focus_bias`, `combat_zoom_out`.

## Next session
1. **Playtest 1.3 + 1.4 together** (instructions above), retune dials to taste.
2. Then **step 1.5 — auto tractor beam + creep-and-grab**: scatter grabbable humans, auto-beam on dwell (`beam_dwell` 0.6s staged), analog creep-grab line, carried counter, vulnerable dwell. This is NEW code (no donor lift) — the signature verb, GAME_SPEC's make-or-break moment.
3. While there: add auto-heal dials (heal delay/rate) to Tuning + NUMBERS at 1.5/1.6 per the step-1.1 note below.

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
