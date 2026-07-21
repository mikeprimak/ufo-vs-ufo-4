# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

## Last session (2026-07-21, third sitting) — summary
- **Step 1.5 abduction BUILT** (`step-1.5-abduct`): auto tractor beam — NEW code, no donor lift. `scripts/tractor_beam.gd` (TractorBeam node in `player_ufo.tscn`) + `scripts/human.gd` / `scenes/ground/human.tscn`.
- Beam is AUTOMATIC (no button): nearest human inside `beam_radius` (2.5u) below the saucer builds a dwell charge (0.6s); the staged cone fades in/widens with charge; at full, the human rises on an accelerating pull (spin + shrink-to-nothing voomp, beam flash), CARRIED counter (top-left label) ticks. Silent until 4.2.
- Forgiveness model: slipping off a human DECAYS charge (2.0/s) instead of resetting; switching humans resets. Next dwell starts while the last human is still rising → creep chains grabs.
- Humans: collision-free Node3Ds in group "humans" (never "targets" — can't be locked or shot; §4a layering). Idle sway, shiver while beamed, queue_free on abduct.
- Auto-heal dials staged in Tuning + NUMBERS (`heal_delay` 3.0s, `heal_rate` 15 hp/s) — system built at 1.6.

## Current position
- **Steps 1.3 (lock-on), 1.4 (weapons), 1.5 (abduction) BUILT but UNPLAYTESTED.** 1.3/1.4 via `tests/weapons_test.tscn`; 1.5 via `tests/abduct_test.tscn` (now the main scene). Playtest all three before building 1.6.
- 1.1/1.2 playtested and feel-tuned (see DECISIONS). Specs in /docs current.
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.

## Step 1.5 — how to playtest (main scene tests/abduct_test.tscn)
- **Creep-and-grab:** fly over the sidewalk row, then creep (small stick / WASD taps) along it — beam cone fades in over each human, ~0.6s dwell, then the figure spins up into the hull. A steady creep should chain grabs voomp-voomp without stopping.
- **Checks:** cluster (−28, −30) tests bunches (nearest wins, one at a time); mound humans test slope grabs (shorter beam); drifting half-off a human then back should NOT restart the dwell from zero (decay, not reset); humans never show a red bracket and bullets pass through them; CARRIED counts top-left.
- **1.3/1.4 regression:** the two dummies still highlight/lock/shred as before (`tests/weapons_test.tscn` has the fuller weapons layout).
- Dials: `beam_dwell`, `beam_radius`, `beam_dwell_decay`, `beam_rise_time`.

## Step 1.3 + 1.4 — how to playtest (tests/weapons_test.tscn)
- **Lock-on (1.3):** aim near a dummy → red bracket. **LB / Q** → gold bracket = LOCKED; saucer auto-faces, camera frames both. Locked: left stick fwd/back = close/retreat, left/right = orbit; right-stick flick OR mouse wheel = switch; LB/Q = release; past 140u auto-releases.
- **Weapons (1.4):** **LMB / RT** = machine gun (hold — tracer stream, sparks on hit, dummies flash); **RMB / LT** = missile (locked = it chases, watch it; unlocked = dumbfire). Shred a dummy to zero → it vanishes 2s (missiles in flight go straight — that's correct §5a behavior, not a bug) and pops back.
- Checks: free-fire near a red bracket should feel sticky (magnetism); locked stream should bend onto the mark; far dummy (~110u) tests gun range 120 / lock-break 140; patroller tests tracking + leading.
- Dials: `gun_*`, `missile_*`, `bullet_magnetism`, `aim_assist_magnetism`; lock feel `lock_orbit_speed_deg`, `lock_auto_face_deg`, `lock_switch_*`, `cam_lock_focus_bias`, `combat_zoom_out`.

## Next session
1. **Playtest 1.3 + 1.4 + 1.5** (instructions above), retune dials to taste — the abduction feel is make-or-break (GAME_SPEC §3), so spend real time on the creep-grab pace.
2. Then **step 1.6 — damage / wreck / regen (LIFT) + drop-on-wreck**: port explode → regen-1.5s → keep going from `_lift/` per LIFT_MAP, wire auto-heal (dials already in Tuning), wrecked UFO drops carried humans (grabbable again), relocate/fallback. Player + dummies get the real health model.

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
