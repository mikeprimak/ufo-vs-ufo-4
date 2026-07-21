# DECISIONS.md — one-line calls (newest first)

> Log notable decisions here so later sessions don't re-litigate them.

- **2026-07-21 (playtest)** Step 1.6 (wreck/regen/drop, auto-heal, relocate) **playtested and approved by user** — no retunes requested.
- **2026-07-21 (playtest)** Steps 1.3 (lock-on), 1.4 (weapons), 1.5 (abduction) **playtested and approved by user** — feel signed off, no retunes requested.
- **2026-07-21 (1.6)** Health is a reusable COMPONENT (`scripts/health.gd`), not inlined like the donor — rivals reuse it at 1.8. It owns the §5a "targets"-group contract for its parent (in while alive, out while wrecked). The player now JOINS "targets" (donor symmetry: enemy missiles will home on the player through the same code path; missile retarget already skips its shooter).
- **2026-07-21 (1.6)** Donor's weapon-hit SPEED PENALTY not ported (LIFT_MAP §1 caveat: a speed dip on a dual-stick reads as sluggish, not as a penalty) — damage costs health only. Hit weight arrives with missile stagger + shove at 1.7; `weapon_hit_speed_penalty` dials stay in Tuning pending that decision.
- **2026-07-21 (1.6)** Regen happens IN PLACE (the donor repositioned onto the racing path — racer artifact). `relocate_to(pos)` ported as the universal-fallback utility (yaw arg dropped: facing = aim here), on a test key until boundaries arrive at 2.2. Both regen and relocate restart with the donor's rolling speed ramp — never a dead stop.
- **2026-07-21 (1.6)** While wrecked: visual + shadow hidden, collision DISABLED (nothing bumps an invisible ghost), lock released, gun/missile/beam gated off; world keeps running. Drop-on-wreck spills floor(carried × 0.5) humans in a 3–7u ring snapped to terrain, grabbable again.

- **2026-07-21 (1.5)** Humans are collision-FREE Node3Ds in a "humans" group — never in "targets", never block bullets or the saucer: grab-targets and shoot-targets stay unmistakable (§4a). Shootable armed humans are the 1.9 shotgunner archetype, not these.
- **2026-07-21 (1.5)** Dwell model: charge builds on the nearest human inside beam_radius; switching humans hard-resets it, but *slipping off* only decays it (beam_dwell_decay 2.0 charge-s/s) — a wobbly creep line stays forgiving. Next dwell can start while the previous human is still rising, so a creep chains grabs without waiting.
- **2026-07-21 (1.5)** The voomp is visual-only for now (accelerating 4→30 u/s pull + spin + shrink-to-nothing at the hull, beam flash on completion) — abduction audio waits for 4.2 like everything else. Abducted humans queue_free (no pooling; pool/respawn is 2.3's problem).
- **2026-07-21 (1.5)** Beam cone is one code-built unshaded transparent mesh staged by scale+alpha (narrow/faint at first sight → wide/bright at full charge) — no lights, no shader (PERFORMANCE.md).
- **2026-07-21 (1.5)** Auto-heal dials (heal_delay 3.0s, heal_rate 15 hp/s) added to Tuning + NUMBERS now per the step-1.1 note; the system itself is built at 1.6.

- **2026-07-21 (1.4)** Weapons ported SILENT (all SFX stripped from the donor code — audio waits for 4.2 per the 1.2 playtest call). Donor logic otherwise kept verbatim: pooled tracers with segment-raycast, pooled missiles with lazy pursuit + nose-cone retarget.
- **2026-07-21 (1.4)** Aim assist wired: bullet magnetism (0.15) = launch-time slerp toward the locked — or red-highlighted — target (donor's stickiness-bias structure, new dial); aim-assist magnetism (0.25) slows look/mouse while a target is highlighted. Both in Tuning/NUMBERS already.
- **2026-07-21 (1.4)** Keyboard/mouse target-switch = MOUSE WHEEL while locked (up = left, down = right), reusing the flick's screen-space pick; stick flick stays the gamepad gesture. (Resolves the 1.3 TBD.)
- **2026-07-21 (1.4)** Test dummies got minimal scaffolding (30 hp, white hit-flash, 2s pop-back); a wrecked dummy leaves the "targets" group — proves the §5a contract (missiles fly straight, lock auto-releases). The REAL wreck/regen model is step 1.6, not this.

- **2026-07-21 (1.3)** Lock-on: LB with nothing highlighted locks the nearest target in highlight range (generous). Orbit is angular (60°/s) with linear speed capped at strafe speed so distant targets don't slingshot. Locked camera = existing behind-facing cam + combat zoom-out + focus biased 30% toward target (auto-face does the framing work). Locked bracket = gold; highlight stays red. Target-switch is right-stick flick only for now — keyboard/mouse switch method TBD (Q re-lock releases; add wheel-cycle later if wanted).

- **2026-07-20 (playtest feel pass)** Camera NEVER goes below the saucer: look-up tilts the view only (position holds behind-and-above); look-down orbits the camera up and over. No camera roll/bank — horizon stays flat (donor bank removed, `cam_turn_catchup`/`cam_bank_max_deg` dropped). Saucer visual stays FLAT — travel tilt removed, only hover bob remains. Crosshair is drawn at the aim point projected out in front of the nose (aim_dir now derives from facing+pitch, not the camera ray). All user playtest calls.

- **2026-07-20 (1.1r/1.2r)** CONTROL SCHEME PIVOT (user call): omnidirectional-twin-stick + detached reticle REPLACED by standard dual-stick 3D shooter — left stick = move relative to facing, right stick/mouse = look (turns saucer + camera together, facing = aim), follow-behind chase cam (donor lift), center crosshair. Steps 1.1/1.2 revised in place, not rebuilt: hover/terrain-follow/creep/stop-damping and the screen-space lock-detection code all kept.
- **2026-07-20 (1.1r/1.2r)** Donor `chase_camera.gd` staged to `_lift/` and adapted (was on the old exclusion list): scene-level node + exported target, look-pitch orbits the rig, racer flow-FOV stripped, boost-sell kept behind a null-guard.
- **2026-07-20 (1.1r/1.2r)** Look pitch clamps −45°/+30° (down for ground targets, up for planes); saucer body yaws only, disc stays level; emissive nose marker added so facing is readable on a symmetric disc.
- **2026-07-20 (1.1r/1.2r)** User's updated GAME_SPEC/ROADMAP/NUMBERS (dropped at repo root) moved into /docs, replacing the stale copies — /docs is the single home for specs. Tuning reconciled to the updated NUMBERS.md: turn 120°/s (was 160 guess), strafe 24 separate from forward 30, cam_lag 0.12; highlight model (80u range + 35° cone, red = lockable) replaces the old screen-px lock gate; aim-assist + lock-on dials staged for 1.3/1.4.
- **2026-07-20 (1.1r/1.2r)** Bindings per updated §4: shield = E + face button X (was LB); lock_on added = LB + Q (used in 1.3). Boost already RB/A/Shift/Space.

- **2026-07-20 (1.2)** Aim system ported with ONE edit: camera resolved lazily from the viewport (fixed camera is scene-level, not a player child like the donor's ChaseCamera). Twin near/far reticle kept as lifted — trim decision deferred to playtest with weapons.
- **2026-07-20 (1.2)** AimSystem + AimHUD live inside `player_ufo.tscn` (donor structure `AimSystem/UI/AimHUD` preserved so `aim_hud.gd` ports verbatim).

- **2026-07-20 (0.1)** Spec docs moved from repo root into `/docs` to match CLAUDE.md's structure (user approved).
- **2026-07-20 (0.1)** Where NUMBERS.md and the donor's Tuning disagree (gun rate/spread/ammo, missile lifetime/stock, oob grace), **NUMBERS.md wins** — donor values kept only where NUMBERS.md defers to "racer values" (aim, camera framing, collision, boost/shield).
- **2026-07-20 (0.1)** Input actions renamed `fly_*` → `move_*` (arena has no flying-forward); donor bindings otherwise kept verbatim (proven).
- **2026-07-20 (0.1)** Debug FPS overlay is a code-built autoload (`scripts/debug_overlay.gd`), no scene file — smallest thing that works.
- **2026-07-20 (0.1)** Godot 4.7.1 exes live at `C:\Users\avoca\Godot\` (extracted from the Downloads zip; console exe used for headless smoke tests).
- **2026-07-20 (0.1)** Kept cosmetic hover-bob dials from the donor (genre-neutral); contact-SFX tempo stays keyed to `hover_bob_hz` per the donor's play-tested call.
