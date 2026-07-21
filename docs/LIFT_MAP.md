# LIFT_MAP.md — porting combat/feel systems from *UFO vs UFO* (racer)

**Read this before copying or adapting any donor code.**

This project (an omnidirectional twin-stick arena combat brawler, Godot 4) reuses
combat and game-feel systems from a **frozen** earlier project: *UFO vs UFO*, a
free-flight combat **racer**. That project is archived and no longer developed. It
is a parts donor only.

| | |
|---|---|
| Donor repo | https://github.com/mikeprimak/ufo-vs-ufo-3 (private) |
| Donor local path | `C:\Users\avoca\ufo-vs-ufo-3` |
| Frozen at commit | `348f935` — all line numbers in this doc are pinned to it |
| Godot | 4.7.1, Compatibility renderer, targets integrated graphics / no GPU |

**The donor repo is read-only.** Never edit, refactor, or commit into it. Copy out only.

If donor files are not present in this project, ask the user to stage them (see
§7 — *Getting the files across*). Do not attempt to reach into the donor path
unless the user has confirmed it is accessible from this session.

---

## 1. Genre change — what this means for the port

The donor is a **racer**: auto-forward motion, one speed value, a spline course,
a chase camera that follows facing, and a Diddy Kong Racing-style flight model
(upright-locked, self-levelling, yaw + clamped pitch, never rolls).

This project is **omnidirectional twin-stick**. So:

- **Movement, camera, and course code do not carry over at all.** See §6.
- **Combat, targeting, damage, and feel code carries over well** — most of it was
  already decoupled from facing and from the course.
- The single highest-value inheritance is the **aim system**: the donor's reticle
  was deliberately decoupled from where the nose points. That design survives the
  genre change intact and is the reason this port is cheap.

**Consequence-model caveat.** The donor expresses nearly every consequence as
*lost forward speed over time* (`apply_speed_penalty`), because in a racer time is
the currency. In an arena brawler that mapping is often wrong — a speed dip on a
twin-stick reads as sluggishness, not as a penalty. Port the *structure* (a
decaying penalty that never takes away control), but re-decide **per system**
what the penalty actually does. Flag this to the user rather than porting the
speed-tax semantics by default.

---

## 2. Clean lifts — self-contained, no racer coupling

These can be copied close to as-is. Expect to adjust `Tuning` references and the
cross-cutting contracts in §5, but the logic stands.

| System | Files | Notes |
|---|---|---|
| **Machine gun** (cone-spread, pooled tracers) | `scripts/machine_gun.gd` (130 ln)<br>`scripts/gun_tracer.gd` (67 ln)<br>`scenes/weapons/gun_tracer.tscn` | `machine_gun.gd` owns pools `_tracers[]` and `_sparks[]`, `ammo`, `add_ammo()`, `_on_tracer_hit()`, `_spawn_spark()`. `gun_tracer.gd` is one pooled tracer that moves along its line and **segment-raycasts** between frames (so fast tracers can't tunnel through thin geometry). Pooling and the raycast-per-segment approach are both low-spec choices — keep them. |
| **Homing missiles** | `scripts/missile_launcher.gd` (124 ln)<br>`scripts/missile.gd`<br>`scenes/weapons/missile.tscn` | `missile.gd` exposes `signal exploded(position, collider)`, `activate()`, `deactivate()`, `_scan_nose_cone()`. Pooled, same as tracers. Homing resolves targets via the `"targets"` group — see §5. |
| **Decoupled aim reticle + lock brackets** | `scripts/aim_system.gd` (121 ln)<br>`scripts/aim_hud.gd` (45 ln)<br>`tests/aim_test.tscn` | **The keystone lift.** `aim_system.gd` holds `reticle_pos` (screen px), `aim_dir` (world), `near_point`/`far_point` on the aim line, their screen projections, `locked_target`, `lock_time` (drives the bracket animation), and `_update_lock()`. Takes both stick (`_vel`, smoothed) and raw mouse (`_mouse_delta`) input. `aim_hud.gd` only draws. Zero racer coupling — verify the screen-projection math against the new camera and it should work. |
| **Heat-managed boost** | `scripts/heat_boost.gd` (124 ln)<br>`scripts/heat_gauge.gd` (34 ln, HUD) | `heat`, `overheat_left`, `boosting`, `speed_multiplier()`, `add_heat()`, `_overheat()`, `cam_sell()` (camera FOV feedback), `_update_whine()` (audio). **Strip `pad_surge_left` / `apply_pad_surge()`** — those exist for course-placed boost pads and are racer-only. Also note `_ext_heat_hold`, which is the shield coupling (§5). |
| **Energy shield** | `scripts/shield.gd` (104 ln) | `active`, `deflect_dir(hit_pos, shooter_pos)`, `absorb_missile()`, plus a code-built `_bubble` MeshInstance3D and flash material. Clean. Its two outward contracts are in §5. |
| **Ammo pickups** | `scripts/ammo_pickup.gd` | `Area3D` with `kind` = `"gun"` \| `"missile"`, `_respawn_left` timer, `_on_body_entered()`. The pickup/respawn logic is clean and portable. **Only the placement is racer-coupled** — in the donor, pickups are placed by the course builder along a spline at offset ratios. In an arena you place them at fixed arena points or spawn nodes instead. The donor is also player-only pickup (rivals had infinite ammo); re-decide that. |
| **Disciplined skeleton** | `scripts/Tuning.gd` (203 ln — see §4)<br>`CLAUDE.md`<br>`docs/NUMBERS.md`, `docs/DECISIONS.md`, `docs/HANDOFF.md`, `docs/GIT_WORKFLOW.md`, `docs/PERFORMANCE.md`<br>`.gitignore` | The working conventions, not the content. `CLAUDE.md` and the docs are full of racer-specific design rules — carry the *structure* (one autoload for all tunables, NUMBERS.md as the source of those numbers, DECISIONS.md for one-line calls, HANDOFF.md for session state, a roadmap built in playable steps) and rewrite the content for this game. `.gitignore` is a correct Godot 4 ignore (`.godot/`, exports, `export_presets.cfg`) — copy verbatim. |

**Supporting audio** (donor `audio/`, `.wav` files): `gun_shot`, `gun_hit`,
`missile_launch`, `missile_loop`, `missile_explode`, `boost_loop`, `overheat`,
`pickup`, `bump`, `relocate`. All placeholders. **Exclude `boost_pad.wav`** —
course boost pads are racer-only.

---

## 3. Harvest-by-function — `scripts/player_ufo.gd` (309 ln)

**Do not copy this file.** Three of the wanted systems live in the same file as
the DKR flight model, which is explicitly excluded. Lift these functions
individually into this project's own player/entity script.

Line numbers pinned to commit `348f935`.

### 3a. Three-feel collision system (graze / thud / shove)

| Piece | Location |
|---|---|
| `_handle_geometry_contact(travel_dir, delta)` | L135 — the tier decision |
| `_deflect(travel_dir, normal)` | L182 — the thud response |
| `_play_contact_sfx(pitch, force)` | L167 — rate-limited contact audio |
| `CONTACT_LINGER`, `SCRAPE_PITCH`, `THUD_PITCH` | L10–12 |
| State: `_scrape_cooldown`, `_hard_contact`, `_contact_gap`, `_contact_sfx_cooldown` | L26–29 |

**How it works** (worth preserving exactly — this is play-tested feel):

- Tier is chosen by **impact angle**, computed from the *pre-slide* travel
  direction against the surface normal:
  `incidence_deg = rad_to_deg(asin(clamp(travel_dir.dot(-normal), 0, 1)))`.
  Capture `velocity.normalized()` **before** `move_and_slide()` — after the slide
  the direction has already been bent and the angle is wrong. This is the single
  easiest thing to get wrong in the port.
- **Shallow** (< `hard_hit_angle_deg`) = graze: a small speed tax on a cooldown,
  and `move_and_slide()` already glides you along the wall. Forgiving.
- **Steep** (≥ `hard_hit_angle_deg`) = thud: speed crush + rebound + damage.
- **Near-perpendicular** (≥ `crash_impact_angle_deg`) = the bigger damage number.
- **Damage is per distinct impact, not per physics tick.** `_hard_contact` latches
  on impact and only clears after `CONTACT_LINGER` (0.12 s) of no contact —
  `_contact_gap` provides the debounce so frame-flicker doesn't register as a new
  hit. Grinding along a wall therefore costs speed continuously but damage once.
- **One contact sound**, pitched light (1.2) for grazes and heavy (0.8) for thuds,
  rate-limited to the hover-bob tempo so grinding bumps ride the visual bob rather
  than machine-gunning. A fresh impact always plays (`force`).
- **There is no instant-destroy on impact** — an explicit design call. You only
  explode at zero health, however you got there.

**The thud response** (`_deflect`, L182) is deliberately **kart-style, not a
billiard reflection** — a mirror bounce play-tested as unnatural. It: crushes
speed to a floor that then ramps back, breaks the flow bonus, applies a modest
rebound along the normal, and knocks the nose a *capped* amount toward the
along-wall direction. A pure head-on has no along-wall component and keeps its
heading entirely. Control is never taken away.

### 3b. The flight-model seam to cut

`_deflect()` is the **only** collision function entangled with the flight model.
It writes `_yaw_rad` / `_pitch_rad` directly (L189–195) and re-commits
`rotation = Vector3(_pitch_rad, _yaw_rad, 0.0)`. That is the DKR orientation
model — excluded from this project.

**Cut there.** Keep the speed crush (L183), the flow break (L184), and the
rebound `apply_shove(normal * Tuning.hard_hit_bounce)` (L185). **Drop the entire
along-wall nose-knock block** (L186–195) and replace it with whatever heading
response suits omnidirectional movement — most likely a pure velocity reflection
or deflection, with no orientation write at all, since in a twin-stick facing is
usually driven by aim rather than by travel.

Likewise `_handle_geometry_contact()` depends on `get_slide_collision()`, so it
assumes a `CharacterBody3D` using `move_and_slide()`. If this project uses
`RigidBody3D` or a different motion approach, the tier *decision* still ports —
you just source `normal` and `travel_dir` differently.

### 3c. Damage / wreck / regenerate

| Piece | Location |
|---|---|
| `signal died`, `signal regenerated` | L7–8 |
| `take_hit(damage)` | L227 |
| `_die()` | L237 |
| `_regen()` | L249 |
| `_make_burst()` | L263 — code-built CPUParticles3D explosion |
| `_update_health_label()` | L257 |
| State: `health` (L16), `_regen_left` (L30), `_burst` (L31) | |

**The model:** damage never costs control. Health drops, a speed dip lands,
steering stays live. At zero you explode and enter a **continuous regen** —
`_regen_left` counts down `Tuning.regen_downtime` while *the world keeps running*.
No fade-to-black, no game-over screen, no respawn menu. The cost of dying is
**time**. Then `_regen()` restores full health and emits `regenerated`, and some
other system decides where you come back (in the donor, the boundary system
repositions you onto the path).

Port this whole shape — it is the donor's best structural idea and it fits an
arena brawler better than it fit a racer.

Two details: `_die()` clears knockback and **removes the entity from the
`"targets"` group** (so missiles stop chasing a corpse and fly straight);
`_regen()` re-adds it. The explosion burst uses `top_level = true` so it stays at
the death point instead of following the respawned body.

### 3d. Shove / knockback

| Piece | Location |
|---|---|
| `apply_shove(impulse)` | L208 |
| `_knockback` decay | L87 — `_knockback *= exp(-Tuning.knockback_decay * delta)` |
| `_knockback` applied to velocity | L92 |

An additive impulse that decays exponentially and is summed into velocity each
frame. Used for saucer-to-saucer bumps, wall rebound, and missile stagger. It
pushes the player around **without ever taking the stick away** — that is the
whole design rule. Ports directly and unchanged; it has no orientation
dependency at all.

### 3e. Relocate

`relocate_to(pos, yaw)` — L297.

Teleports, levels out, faces a given yaw, zeroes penalty/knockback/latches, and
critically restarts at **reduced speed ramping back to full** (`_speed_ramp` =
`Tuning.relocate_start_speed_scale`, ramped in `_physics_process` L66–68) rather
than a dead stop. Control is live throughout. The rolling-restart idea is worth
keeping for arena respawns; the `yaw` parameter is a racer artifact (facing along
the path) and in an arena probably becomes a full facing or is dropped.

### 3f. Deliberately **not** on the lift list (present in this file)

- The DKR flight model itself: `_process` input buffering (L52), yaw/pitch
  integration and self-levelling (L70–83), cosmetic bank + hover bob (L98–102).
  Note if you want idle hover-bob as pure decoration, L101–102 is two lines and
  is genre-neutral.
- `get_forward_speed()` (L287) and `_speed_ramp` — the single auto-forward speed
  value. Racer-only.
- `_update_flow()` / `_break_flow()` / `speed_sell()` (L111–124) — the
  clean-flight momentum bonus (clean flying ramps speed up; any penalty resets
  it). Racer pacing. **Leave behind** unless the user explicitly wants a
  reward-clean-play mechanic, in which case port it as something other than speed.
- `apply_speed_penalty(fraction)` (L200) — port the *shape* (a decaying penalty
  that never removes control), re-decide the *effect*. See §1.

---

## 4. `scripts/Tuning.gd` — roughly half racer

The **pattern** is a prime directive and carries over verbatim:

> ALL gameplay numbers live in one autoload (`Tuning.gd`), sourced from
> `docs/NUMBERS.md`. Never hard-code speeds/damage/rates in gameplay scripts.
> New tunable → add to `Tuning` **and** note it in NUMBERS.md.

Declared with `var`, not `const`, specifically so values can be tweaked live
while tuning feel. Keep that.

**Keep** (sections backing the lifted systems): weapon/gun values, missile
values, heat/boost values, shield values, collision values
(`hard_hit_angle_deg`, `crash_impact_angle_deg`, `hard_hit_damage`,
`crash_impact_damage`, `hard_hit_bounce`, `wall_hit_speed_floor`,
`wall_scrape_speed_loss`, `scrape_tax_cooldown`, `knockback_decay`), health/regen
values (`max_health`, `regen_downtime`, `weapon_hit_speed_penalty`,
`speed_penalty_recovery`), pickup values, and `crash_anim_time`.

**Drop** (racer-only): `forward_speed`, `forward_speed_scale` (the per-track
table), `track_speed_scale`, `turn_rate_deg`, `pitch_rate_deg`,
`auto_bank_max_deg`, `self_level_speed`, `max_pitch_deg`, `wall_deflect_max_deg`,
all `flow_*` (`flow_speed_max`, `flow_ramp_time`, `flow_fov_add_deg`), all
`relocate_*` if arena respawn differs, all course/pacing dials
(`pacing_tight_share_max`, `pacing_tunnel_max_seconds`,
`course_landmark_spacing`, bound radii), and all `rival_*` (racing AI).

**Re-decide**: `hover_bob_amplitude` / `hover_bob_hz` — cosmetic, genre-neutral,
but note the collision SFX rate-limit is keyed to `hover_bob_hz`. If you drop the
bob, give the contact-sound cooldown its own tunable rather than leaving a dangling
reference.

---

## 5. Cross-cutting contracts — these break silently

These are the invisible glue between the lifted files. Copy the files without
them and you get weapons that fire but never hit anything, and shields that do
nothing — with **no errors**. Verify each one after porting.

### 5a. The `"targets"` group

Homing missiles and aim-lock both resolve candidates by scanning the Godot group
`"targets"`. Every damageable entity must manage its own membership:

- `add_to_group("targets")` in `_ready()` (donor L45)
- `remove_from_group("targets")` in `_die()` (L240)
- `add_to_group("targets")` again in `_regen()` (L252)

The add/remove on death is load-bearing: it is what makes missiles stop homing on
a corpse and fly straight instead. Aim lock also **skips self** when scanning.

In the donor the player was explicitly joined to this group so that enemy
missiles could home on it through the exact same code path as player missiles
homing on enemies. **Keep that symmetry** — one targeting contract for all
entities is much cheaper than two.

### 5b. Shield ↔ bullets and missiles

The shield is queried **on the body**, which forwards to the shield component.
Weapons ask the target *before* connecting:

```gdscript
# on the body (donor player_ufo.gd L214, L220)
func bullet_deflect(hit_pos: Vector3, shooter_pos: Vector3) -> Vector3
        # returns ricochet direction while the shield is up, Vector3.ZERO to hit normally
func missile_blocked() -> bool
        # true = the bubble ate it; the explosion still plays, but no damage/
        # stagger/speed-dip gets through
```

which call `shield.deflect_dir(hit_pos, shooter_pos)` and
`shield.absorb_missile()` respectively (`shield.gd` L64, L89), with a null-guard
so a shieldless entity behaves normally.

**Two things to preserve:** the query lives on the *body*, not the shield, so
weapons never need to know whether a target has a shield component at all; and a
blocked missile **still plays its explosion** — the block is felt, not silent.

### 5c. Shield ↔ heat

`shield.gd` drives `heat_boost._ext_heat_hold` — holding the shield bubble up
**suppresses boost cooling** (`heat_boost.gd` L19). This is the resource tension
between defence and speed, and it is easy to lose because it's a one-variable
reach from one component into another. If you port the shield without the boost,
or vice versa, this coupling silently disappears and both systems feel cheaper.

If both are ported, consider making it an explicit method
(`heat_boost.hold_cooling(seconds)`) rather than a direct field write.

### 5d. Weapon activation signature

Both pooled weapon types share one activation contract:

```gdscript
func activate(from: Vector3, dir: Vector3, target: Node3D, shooter: CollisionObject3D) -> void
func deactivate() -> void
```

`shooter` is typed `CollisionObject3D` (deliberately loosened in the donor so
both the player and AI entities could fire the same weapons) and is used for
self-hit rejection. `missile.gd` also emits `signal exploded(position, collider)`
for FX and damage application.

Keep this uniform across any new weapon types — it is what lets weapons be pooled
and shared between player and AI with no branching.

### 5e. Pooling and low-spec discipline

Every projectile and FX object in the donor is **pre-allocated and reused**, never
instantiated per shot: tracer pools, missile pools, spark pools, per-entity SFX
players, and code-built `CPUParticles3D` bursts (not GPU particles). The donor
targets integrated graphics with no discrete GPU. Preserve the pooling approach in
the port; it is a performance requirement, not a style preference.

---

## 6. Explicit exclusion list — do NOT port

Racing-specific by design. Do not copy, adapt, or use as reference:

| Area | Donor files |
|---|---|
| Course system | `scripts/course.gd`, `scripts/course_builder.gd`, `scripts/course_data.gd`, `scripts/course_kit.gd`, all of `courses/` (`earth.tres`, `fork_test.tres`, `kit_demo.tres`, `pacing_course.tres`, `sandbox.tres`, `sandbox_course_data.gd`) |
| Splines, forks, pacing | fork resolution and branch curves in `course.gd`, `scripts/pacing_probe.gd`, `tools/path_offsets.gd` |
| Race management | `scripts/race_manager.gd`, `scripts/race_hud.gd` |
| Racing-line AI | `scripts/rival_ufo.gd`, `scenes/rivals/rival_ufo.tscn` (its combat behaviour may be worth reading later as a reference for arena AI, but do not port the file — its steering is entirely path-lookahead based) |
| DKR flight model | `player_ufo.gd` L52, L70–83, L98–102, L287 (see §3f) |
| Chase camera | `scripts/chase_camera.gd` — follows facing; wrong for twin-stick |
| Course boost pads | `scripts/boost_pad.gd`, `audio/boost_pad.wav`, and `pad_surge_left` / `apply_pad_surge()` inside `heat_boost.gd` |

---

## 7. Three corrections to the donor's reputation

Assumptions that sound true from the donor's docs but are not. Each one would
cost time if taken at face value.

### 7a. The "headless smoke test" is a convention, not a file

There is **no test harness, no CI, no `.github/`, no test runner, and no assert
framework** in the donor. `tests/*.tscn` are hand-flown scenes for manual
play-testing, not automated tests.

What actually exists is a one-line command recorded in the donor's
`docs/HANDOFF.md`:

```
Godot_v4.7.1-stable_win64_console.exe --headless --path . --quit-after 120
# exit 0 = clean; run --import first when assets were added
```

…plus a **habit**: systems print a one-line build/pacing report on `_ready()` and
call `push_warning()` when an authoring threshold is breached, so problems surface
in that headless run instead of in play.

**There is nothing to copy.** Carry the habit — boot headless, exit 0, print a
report, warn on threshold — and if this project wants real automated smoke tests,
that is a build task to schedule, not a lift. Say so plainly rather than
reporting it as ported.

### 7b. "Invisible boundaries + relocate" is two halves, one of them racer

`scripts/boundary_system.gd` (88 ln) is **a tube around a `Path3D` spline**. It
holds `@export var course_path: NodePath`, resolves `course: Path3D`, and calls
`course.out_of_bounds(player.global_position)` and `course.closest_state(...)`
to find where to put the player back — including per-segment bound radii, ceiling
checks, and an `open_interior` rule for loop courses. **All of that geometry is
racer-only and must be rewritten** for an arena (sphere/box test, or a spawn-point
list).

What *does* carry over:

- `player_ufo.relocate_to()` — the rolling-restart teleport (§3e)
- The **shape** of `boundary_system.gd`: an out-of-bounds dwell timer (`_oob_time`)
  so brief excursions are forgiven, a warning banner, a relocate SFX, and a
  `relocate()` entry point — plus its `_on_player_regenerated()` hook, which is
  what repositions an entity after death.

Take it as a pattern, not a file. The dwell-timer-then-relocate structure is the
reusable idea; the spline math is not.

### 7c. `Tuning.gd` is roughly half racer — see §4

Copying it wholesale imports ~100 lines of dead flight, course, pacing, and rival
numbers, which will then be quietly referenced by half-ported code. Port it
section by section against §4.

---

## 8. Suggested porting order

Each step should leave the project runnable and be play-tested before the next —
matching the donor's step-and-stop discipline.

1. **`Tuning.gd`** (kept sections only) + `NUMBERS.md`, so nothing downstream
   hard-codes a number.
2. **Aim system** (`aim_system.gd` + `aim_hud.gd`) against the new camera —
   this is the keystone; prove the reticle feels right before anything shoots.
3. **Machine gun** + tracer pool, plus the `"targets"` group contract (§5a) and
   the `activate()` signature (§5d).
4. **Damage / wreck / regenerate** (§3c) — now the gun has consequences.
5. **Shove** (§3d), then **three-feel collision** (§3a) with the seam cut (§3b) —
   the tier decision needs re-tuning for omnidirectional impacts, since a racer
   only ever hits walls in a narrow cone of approach angles.
6. **Homing missiles**.
7. **Heat boost**, then **shield** — port the two couplings (§5c) at the same
   time, not separately.
8. **Ammo pickups** with arena placement.
9. **Boundaries** — new geometry, donor pattern (§7b).

---

## 9. Working conventions worth inheriting

From the donor's `CLAUDE.md`, genre-independent and proven over 8 sessions:

- **Feel before polish** — prove gameplay with primitive shapes before any art.
- **Always leave the game runnable**; never end a change set on a broken build.
- **Performance is a feature** — target integrated graphics, choose the cheaper
  approach, pool everything.
- **Decouple input → intent → motion.** Input read via Input Map actions (never
  hard-coded keys), buffered in `_process`, consumed in `_physics_process`. This
  is what made the donor's systems portable at all.
- **One responsibility per script**; small composed scenes over god-objects.
- Naming: `snake_case` vars/funcs, `PascalCase` nodes/scenes/classes,
  `SCREAMING_SNAKE` consts.
- **A test scene per new system** (`tests/<thing>_test.tscn`).
- Ambiguous and not in the specs → make the simplest reasonable choice, note it
  in one line in `DECISIONS.md`, keep moving.
- Comment the **why**, briefly. The donor's best comments explain rejected
  alternatives ("kart-style, NOT a billiard reflection — play-tested unnatural"),
  which is what stops a later session from re-litigating a settled call.

One donor lesson worth stating outright: several of its best feel decisions were
**play-tested rejections**, not first designs. Where this doc says a behaviour was
play-tested, treat it as settled and don't "improve" it during the port — port it
faithfully, then re-tune it in this game's context deliberately.
