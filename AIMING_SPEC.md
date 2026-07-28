# AIMING SYSTEM SPEC — Twin-Stick Migration

> **This is a migration spec.** The project currently uses a free-floating reticle (right stick moves a reticle including vertical) with a lock-on system. This document replaces that entirely with a twin-stick facing-based aiming model. Remove the old system; do not attempt to run both.

---

## 1. RATIONALE (why this change — context for implementation decisions)

The arena design places all saucers on a **fixed hover plane**, with cover objects taller than that plane. This means:

- Enemy saucers are effectively **always at the player's altitude**. There is no meaningful vertical aiming target.
- Aiming is therefore a **bearing problem, not a bearing + elevation problem**.
- **Cover only has tactical value if breaking line of sight actually defeats incoming fire.** Lock-on tracking through/around obstacles destroys the entire purpose of the arena's geometry.

The new system is simpler, cheaper, more readable, and protects the arena design.

---

## 2. WHAT TO REMOVE

Remove these systems completely:

- **Free-floating reticle** — the decoupled screen-space/world-space reticle controlled by the right stick.
- **Vertical aim axis** — any up/down aiming component. There is nothing above or below to shoot at.
- **Lock-on system** — target acquisition, lock state, lock brackets/UI, locked-target tracking, any "switch target" input, and any weapon behaviour that depends on a locked target.
- Any camera mode changes tied to lock state.
- Any movement-mode changes tied to lock state (e.g. target-relative strafing / orbiting).

Retain and repurpose where useful:
- Target detection code (proximity/line-of-sight queries) — this is still needed for the **soft assist layer** (§4).
- Existing weapon firing/projectile code — only the *direction* it receives changes.

---

## 3. THE NEW CONTROL SCHEME

| Input | Function |
|---|---|
| **Left stick** | Movement on the hover plane — omnidirectional strafe. Movement is independent of facing. Analog magnitude controls speed. Zero input = stop/hover. |
| **Right stick** | **Aim = facing.** The right stick direction sets the saucer's facing. The saucer rotates to face that direction. **Horizontal only — no vertical component.** |
| **Right trigger** | Fire primary weapon |
| **Left trigger** | Fire secondary weapon (if applicable) |

**Core rule: the saucer's facing IS the aim direction. Where the saucer points, the weapon fires.** There is no separate reticle and no aim/facing divergence.

**Mouse & keyboard equivalent:**
- WASD — movement on the plane
- Mouse — sets facing (horizontal only; mouse Y is ignored for aiming)
- Left click / right click — primary / secondary fire

### Rotation behaviour
- The saucer **rotates toward the right-stick direction** at a defined turn rate (tunable). It should NOT snap instantly — a fast but visible rotation gives weight and readability.
- Turn rate must be fast enough that aiming never feels sluggish, slow enough that the saucer reads as a physical object turning.
- Movement (left stick) is **completely independent** of facing — full-speed strafing while facing any direction. This is essential for the circle-strafe combat fantasy.

### Crosshair
- Draw a **fixed crosshair at screen centre** (or at the saucer's forward vector projected forward). This is a visual indicator of facing only — it does not move independently.
- **AMENDED 2026-07-26 (user playtest — height only).** Projecting the forward vector at the saucer's own altitude made the crosshair LIE over rolling terrain: §4b already bends elevation to the mark, so shots hit an enemy up a mesa, but the crosshair sat well below them and the shot read as impossible. **The crosshair's HEIGHT now tracks where the shot actually lands** (the assist mark, else what the aim line hits). **Its horizontal position remains pure facing** — the §7 rule holds on the only axis the player aims; elevation was never the player's axis to begin with. This is not a lock-on and not a target marker: nothing snaps, nothing is highlighted, and a target behind cover still gets no assist and no crosshair.

---

## 4. AIM ASSIST LAYER (invisible, generous)

Raw twin-stick aiming against moving targets is difficult on a controller. Implement all three of the following. **Tune generously — the goal is players feeling like crack shots.** These should be invisible; players should never perceive them as automation.

**4a. Aim friction**
- When the saucer's facing passes over/near an enemy, **reduce right-stick rotation speed** slightly.
- Makes fine adjustment easier without moving aim for the player.
- Tunable: friction strength, angular threshold for "near".

**4b. Projectile magnetism**
- Projectiles fired *nearly* on-target curve slightly toward the enemy.
- Converts near-misses into hits.
- **Hard constraint: magnetism must NOT curve projectiles around obstacles.** If line of sight is broken, magnetism does not apply. Validate with a line-of-sight check.
- Tunable: max correction angle, correction strength, max range.

**4c. Generous hitboxes**
- Enemy saucer hitboxes slightly larger than their visual mesh.
- Tunable: inflation factor.

**All assist values must live in the central tuning config, not hard-coded.**

---

## 5. CAMERA

- **Chase camera positioned behind the saucer's facing.**
- **Follows facing with lag** — the camera swings to behind the saucer's new facing, but lazily/smoothly, not rigidly locked. This preserves peripheral awareness during fast turns.
- **Pulled back far enough** to maintain situational awareness with 5 simultaneous combatants. Err toward too far rather than too close.
- **Horizon stays level.** No roll. Fixed pitch angle.
- Camera does NOT change mode for any reason (no lock-on cam, no aim-down-sights).

Tunable: follow distance, height, follow lag/damping, field of view.

---

## 6. WEAPON DIRECTION RULES

- All weapons fire along the **saucer's facing vector**, on the horizontal plane.
- **No weapon may reliably hit a target that has broken line of sight.** This is a design constraint, not a suggestion — it is what makes the arena's cover meaningful.
- Homing/tracking weapons, if present, must:
  - Home **weakly** (wide turn radius, easily out-manoeuvred).
  - **Lose tracking when line of sight is broken.** A missile that follows a target around a mesa is a bug, not a feature.

---

## 7. EXPLICITLY PROHIBITED

Do not implement, and do not reintroduce:

- Hard lock-on of any kind.
- Target cycling / target switching inputs.
- Vertical aim axis.
- Any aiming reticle that moves independently of facing.
- Any weapon or assist behaviour that tracks a target through or around solid geometry.
- Movement mode changes based on targeting state.

---

## 8. TUNING VALUES (add to central config)

| Value | Purpose |
|---|---|
| `turn_rate` | Saucer rotation speed toward right-stick direction |
| `turn_acceleration` | Optional ramp on rotation for weight |
| `aim_friction_strength` | How much rotation slows over a target |
| `aim_friction_angle` | Angular window where friction applies |
| `projectile_magnetism_angle` | Max correction angle for projectile curving |
| `projectile_magnetism_strength` | How strongly projectiles curve |
| `projectile_magnetism_range` | Max range for magnetism |
| `hitbox_inflation` | Enemy hitbox scale multiplier |
| `camera_distance` | Chase cam follow distance |
| `camera_height` | Chase cam height offset |
| `camera_follow_lag` | Camera swing damping |
| `camera_fov` | Field of view |

---

## 9. ACCEPTANCE TESTS

The migration is complete when:

1. Right stick rotates the saucer; the saucer faces the stick direction. No reticle moves independently.
2. Left stick moves the saucer omnidirectionally at full speed regardless of facing (strafing works while facing elsewhere).
3. Firing sends projectiles along the saucer's facing, horizontally.
4. No lock-on exists — no brackets, no lock state, no target cycling.
5. Flying behind a mesa reliably breaks incoming fire, including homing weapons.
6. Circle-strafing an enemy while keeping guns on them is possible and feels fluid.
7. Camera swings behind facing with visible lag and stays level.
8. All values in §8 are adjustable from the central config without code changes.

---

## 10. NOTE FOR IMPLEMENTATION ORDER

Migrate in this order to keep the build runnable at each step:

1. Strip lock-on entirely (game should still run with free reticle).
2. Replace reticle aiming with facing-based aiming; remove vertical axis.
3. Update camera to follow facing with lag.
4. Add aim assist layer.
5. Audit all weapons for line-of-sight compliance (§6).
