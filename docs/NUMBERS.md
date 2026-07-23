# UFO vs UFO Arena — Starting Numbers

> **Placeholder starting values.** All live in `Tuning.gd`. Never hard-code. Many are LIFTED from the racer build's Tuning — reuse those proven feel numbers as starting points and re-tune for the arena.

## Movement (dual-stick 3D, fixed height)
| Value | Start | Notes |
|---|---|---|
| Max move speed | 20 units/s | left stick full (retuned from 30 — slower, user call) |
| Strafe speed | 16 units/s | slightly under forward |
| Creep threshold | stick < 0.4 | slow precise creep for grabbing |
| Acceleration | 50 units/s² | floaty drift-away starts (user call, was 80) |
| Look/turn rate (right stick) | 90°/s | turns camera + UFO together (retuned from 120 — slower, user call) |
| Look pitch rate / range | 60°/s, −45°…+30° | down = ground targets, up = planes at height; disc stays level |
| Look settle smoothing | 8/s | turn rate eases in/out — smooth, no snap (donor settle-lerp) |
| Look stick response exponent | 2.0 | small tilt = fine aim (donor curve) |
| Mouse look sensitivity | 0.12°/px | × sensitivity slider |
| Look sensitivity slider | 0.4×–2.0× | player-facing |
| Stop decel | 50 u/s² linear | smooth ease to rest, no crawl-then-snap (user call) |
| Fixed hover height | 9 units above terrain | +50% from 6 (user call); consistent for auto-beam |
| Terrain-follow lerp | 3.0/s | gentle swell over hills (user call, was 5) |
| Cosmetic tilt | none — saucer stays flat | user call; feel lives in bob + wobble below |
| Hover bob | 0.45u @ 0.6 Hz | slow, lazy float (user call); fades with speed |
| Idle wobble | 4° @ 1.1 Hz, decay 1.4/s | occasional (every 4–9 s), random axis, settles flat (user call) |
| Blob shadow | r 1.6u, 32% black, unshaded | pinned to ground under saucer — grounds the hover |
| Rim lights | 4 emissive, 35°/s lazy spin | idle personality |
| Hover hum | REMOVED for now | placeholder sounded bad (user call); revisit with real audio in 4.2 |
| Camera breathing | ±0.6° FOV @ 0.06 Hz | idle only, fades out in action |

## Lock-on (Zelda-style — combat core)
| Value | Start | Notes |
|---|---|---|
| Highlight range | 300 units | max 3D distance a target can be locked from |
| Lock circle (reticle) | radius 0.125 × viewport height | the on-screen lock zone — a target whose SCREEN position falls inside the reticle circle turns red = lockable; direction-aware, so nothing behind you can lock |
| Highlight bracket tighten | 0.15 s | bracket animation (donor value) |
| Lock acquire | instant on RB, in-circle only | locks the red-highlighted target; nothing in the circle → no lock |
| Orbit speed (locked left/right) | 60°/s around target | circle-strafe rate |
| Target-switch (right stick flick) | nearest in flick direction | flick ≥0.6, re-arm <0.35, direction cone dot 0.5 |
| Target-switch (kb/mouse) | mouse wheel while locked | up = left, down = right; same screen-space pick |
| Auto-face rate when locked | 180°/s | snappy but not instant; includes aim pitch |
| Lock break range | 450 units | target too far → auto-release (also on target death) |
| Orbit linear cap | = strafe speed (16 u/s) | far targets orbit slower — no slingshot |
| Locked camera | +15% pullback (combat zoom-out), focus 30% toward target, blend 4/s | frames both, Zelda-style |

## Camera (follow-behind, right-stick turned)
| Value | Start | Notes |
|---|---|---|
| Distance / height / FOV | 9 / 2.5 / 75° | racer chase-cam values (lift) — familiar angle |
| Follow lag | 0.12 s moving → 0.05 s at rest | swing-behind while flying; settles WITH the saucer on stop (user call) |
| Bank / roll | none — horizon stays flat | user call |
| Position | always above + behind, never below | look-up tilts the view; look-down orbits the camera up over |
| Pitch clamp / geometry clip | 55° / 0.4u (min 2u) | gimbal safety; terrain never blocks the shot |
| Locked framing | frames player + target | Zelda-style |
| Beam zoom-out | +35% pullback while beaming, blend 3/s | user call — zoom only (no camera tilt) frames the human without throwing off aim/perspective |
| Combat zoom-out | up to +15% | dense action |

## Aim / weapons — nose-aim + assist
| Value | Start | Notes |
|---|---|---|
| Aim = facing | yes | fire where you look; center crosshair |
| Aim assist magnetism | 0.25 | look/mouse slows while a target is highlighted |
| Bullet magnetism | 0.15 | shot dir slerped toward locked/highlighted target at launch |
| No-lock assist (DEV `dev_no_lock_on`) | slow 0.55 · bullet 0.45 · missile point-and-shoot | stronger profile when lock-on is OFF — manual right-stick aim carries combat, so friction + bullet-bend are turned up and missiles home the crosshair target |
| Machine gun (cone-spread, LIFT) | dmg 2/beam · 18/s · cone 2.5° · 480 u/s · range 300 (matches lock-on) · **no ammo** — costs 1.2 energy/shot off the shared gauge | lift + retune |
| Homing missile (LIFT, now a PICKUP weapon on RT) | dmg 25 · 55 u/s · turn 90°/s · life 6s (~330u reach) · retarget range 300 · 3/+2/cap6 · cd 0.6s | lift |

## Tractor beam / abduction
| Value | Start | Notes |
|---|---|---|
| Beam dwell (grab time) | 0.6 s | vulnerable window; short enough for creep-grab pace |
| Beam range (below) | at hover height | auto when over a grabbable |
| Beam catch radius | 2.5 u horizontal | nearest human inside this, below the saucer |
| Dwell slip decay | 2.0 charge-s/s | drifting off decays the charge, no hard reset — forgiving creep |
| Rise (the pull) | 0.5 s ramp, 4→30 u/s | accelerating vacuum; figure spins + shrinks to nothing at the mouth |
| Humans carried cap | none (or high) | you can hoard; risk = dropping on wreck |
| Drop-on-wreck fraction | 50% | wrecked UFO spills half its carried humans |

## Win / scoring
| Value | Start | Notes |
|---|---|---|
| Humans in pool (Earth) | 40 | whole-match shared reserve; tune per arena |
| Humans on field at once | 16 | field cap; the rest are reserve the respawn trickles in |
| Human respawn | slow (1 per 4s) | keeps pool from starving before timer |
| Match timer | 180 s | backstop; match usually ends on pool-empty |
| Win | most abducted at end | pool-empty OR timer |

## Combatants
| Player + rivals | 6 total (5 rivals) | tunable |

## Ground forces
| Value | Start | Notes |
|---|---|---|
| Tank health / fire rate | tanky / slow aimed shots | reward missiles; dodgeable |
| Shotgunner | grab OR shoot; short-range fire | archetype, silly |
| Plane | rises to your height, strafes | track like a rival |

## Damage / regen (LIFTED)
| Max health 100 · explode 1.0s · regen 1.5s · full on regen · auto-heal when not hit | lift |
| Auto-heal: delay 3.0 s after last hit · rate 15 hp/s | dials staged at 1.5, built at 1.6 |

## Energy gauge (shared: gun + boost + shield — one meter, one overheat)
| Gun 1.2/shot (≈22/s hosing) · boost 40/s · shield 35/s · cool 25/s · cap 150 · overheat locks ALL THREE for the 1.5s stall | user call, 2.1 retune |

## Boost + shield (LIFTED, shared heat gauge — built at 2.1)
| Boost 1.6× (whole move vector — omnidirectional call) · heat gain 40/s · cool 25/s · overheat 150 (user retune: was 100 — gauge feeds the gun too) → 1.5s stall at ×0.5 speed · multiplier eases 6/s up, 1.5/s down (coasts off) · camera sell: +25% pullback, +12° FOV | lift |
| Shield: drains same gauge 35/s · holding it pauses cooling · bullets ricochet, 75% snap back at shooter in a 6° cone (user retune, was 25%) · missiles AND tank shells burst on the bubble, nothing through · bubble radius 2.2 | lift; shell-block is a 2.1 call |

## Pickups + boundaries (built at 2.2)
| Missile crate: +2 toward cap 6 · trigger sphere 5u · respawn 6s · spins 60°/s, bobs 0.5u @ 0.6 Hz · placed from a Vector2 point list, 6u above the ground under each point | lift; placement is new |
| Arena: circle radius 220 (test scenes override) · out-of-bounds grace 8s (user playtest retune, was 0.5) → relocate to the rim, 12u inset · rolling restart at 25% speed over 1.0s | pattern lift, geometry new |
| Player starts with 0 missiles — the machine gun is the only thing you always have | new (one-shoot-button model) |

## Collision / ram (LIFTED)
| Graze / thud / shove three-feel · mass 1.0 · ram knockback 12 (speed-scaled) · ram dmg 5 · ram-into-wall dmg 30 (0.6s shove window) · ram needs ≥35% max speed · rammer reaction 50% | lift |

## Rival brawler AI (1.8)
| Speed 85% of player · accel 40 · turn 140°/s · think 5 Hz · engage 45u / disengage 60u · orbit 14u @ 40°/s, weave ±40% rerolled every ~3.5s · gun range 50u, 12° fire cone, 6° aim error, 0.8s burst / 1.2s rest, infinite ammo · ram charge every 7s for 1.2s · fight bouts 7s then back to hunting (re-engage cd 6s; being hit re-provokes) · flee < 30 hp until ≥ 70 · wander ring 40u | new |

## Ground forces (1.9)
| Tank: 60 hp · range 60u · shell 30 u/s, 15 dmg, every 2.5s · turret 60°/s, 8° fire cone · dead = scorched wreck (area cleared) | new |
| Shotgunner: grab OR shoot (1 hp) · 5 pellets × 2 dmg, 7° spread · range 18u · every 1.5s | new |
| Plane: 20 hp · 24 u/s (faster than player), turn 70°/s · gun range 40u, 15° cone (rival gun cadence/error) · strafing pass overshoot 25u · parked until saucer within 70u | new |

## Boundaries (LIFTED)
| Invisible walls + ceiling · out-of-bounds grace 0.5s · relocate ~1.0s | lift |

## Performance
| 60fps integrated GPU · render only around player · cull rest | see PERFORMANCE.md |
