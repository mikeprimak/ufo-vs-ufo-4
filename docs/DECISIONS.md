# DECISIONS.md — one-line calls (newest first)

> Log notable decisions here so later sessions don't re-litigate them.

- **2026-07-20 (1.2)** Aim system ported with ONE edit: camera resolved lazily from the viewport (fixed camera is scene-level, not a player child like the donor's ChaseCamera). Twin near/far reticle kept as lifted — trim decision deferred to playtest with weapons.
- **2026-07-20 (1.2)** AimSystem + AimHUD live inside `player_ufo.tscn` (donor structure `AimSystem/UI/AimHUD` preserved so `aim_hud.gd` ports verbatim).

- **2026-07-20 (0.1)** Spec docs moved from repo root into `/docs` to match CLAUDE.md's structure (user approved).
- **2026-07-20 (0.1)** Where NUMBERS.md and the donor's Tuning disagree (gun rate/spread/ammo, missile lifetime/stock, oob grace), **NUMBERS.md wins** — donor values kept only where NUMBERS.md defers to "racer values" (aim, camera framing, collision, boost/shield).
- **2026-07-20 (0.1)** Input actions renamed `fly_*` → `move_*` (arena has no flying-forward); donor bindings otherwise kept verbatim (proven).
- **2026-07-20 (0.1)** Debug FPS overlay is a code-built autoload (`scripts/debug_overlay.gd`), no scene file — smallest thing that works.
- **2026-07-20 (0.1)** Godot 4.7.1 exes live at `C:\Users\avoca\Godot\` (extracted from the Downloads zip; console exe used for headless smoke tests).
- **2026-07-20 (0.1)** Kept cosmetic hover-bob dials from the donor (genre-neutral); contact-SFX tempo stays keyed to `hover_bob_hz` per the donor's play-tested call.
