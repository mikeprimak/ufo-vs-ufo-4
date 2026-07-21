# UFO vs UFO Arena — Starting Numbers

> **Placeholder starting values.** All live in `Tuning.gd`. Never hard-code. Many are LIFTED from the racer build's Tuning — reuse those proven feel numbers as starting points and re-tune for the arena.

## Movement (dual-stick shooter scheme, fixed height — REVISED from omnidirectional)
| Value | Start | Notes |
|---|---|---|
| Max move speed | 30 units/s | full stick; left stick = fwd/back + strafe relative to facing |
| Creep threshold | stick < 0.4 | below this = slow precise creep for grabbing |
| Acceleration | 80 units/s² | responsive but not instant |
| Stop damping | 12/s (hover in place) | zero input = stop, no drift |
| Fixed hover height | 6 units above terrain | consistent for auto-beam |
| Terrain-follow lerp | 5.0/s | smooth rise/fall over hills |
| Cosmetic tilt | up to 15° into travel | visual only; facing comes from look, not travel |

## Look (right stick / mouse — turns saucer + camera together; facing = aim)
| Value | Start | Notes |
|---|---|---|
| Yaw speed | 160°/s | full stick |
| Pitch speed | 100°/s | camera/aim pitch; the disc stays level |
| Pitch range | −45° … +30° | down for ground targets, up for planes at height |
| Stick response exponent | 2.0 | small tilt = fine aim (donor curve) |
| Mouse sensitivity | 0.12°/px | × aim sensitivity (settings, 0.4–2.0) |

## Camera (follow-behind chase cam, LIFTED from racer)
| Value | Start | Notes |
|---|---|---|
| Distance / height / FOV | 9 / 2.5 / 75° | racer values, same familiar angle |
| Positional lag | 0.15 s | the swing-behind on turns |
| Bank / turn catchup | 15° / 0.2 s | camera's own life (donor values) |
| Pitch clamp / clip margin | 55° / 0.4u (min 2u) | gimbal safety; geometry never blocks the shot |
| Combat zoom-out | up to +15% | subtle, when threats/action dense |

## Aim (center crosshair, nose-aim; lock detection LIFTED — feeds lock-on)
| Value | Start | Notes |
|---|---|---|
| Aim line length | 120 units | gun/aim reach, from the saucer through the crosshair |
| Lock range / radius | 300 units / 55 px | generous screen-space acquisition, far past gun reach |
| Lock segment | 0.33–1.0 of aim line | scans a segment, not a point |
| Bracket tighten | 0.15 s | |
| Gun stickiness bias | 0.15 | aim-assist lean toward the bracketed target |

## Machine gun (cone-spread, LIFTED)
| Damage/beam 2 · fire rate 18/s · cone half-angle 2.5° · proj 220 u/s · range 120 · ammo 300/refill+200/cap900 | lift + retune |

## Homing missile (LIFTED)
| Dmg 25 · travel 55 u/s · turn 90°/s · life 5s · start 3/refill+2/cap6 · cooldown 0.6s | lift |

## Tractor beam / abduction
| Value | Start | Notes |
|---|---|---|
| Beam dwell (grab time) | 0.6 s | vulnerable window; short enough for creep-grab pace |
| Beam range (below) | at hover height | auto when over a grabbable |
| Humans carried cap | none (or high) | you can hoard; risk = dropping on wreck |
| Drop-on-wreck fraction | 50% | wrecked UFO spills half its carried humans |

## Win / scoring
| Value | Start | Notes |
|---|---|---|
| Humans in pool (Earth) | 40 | tune per arena |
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

## Boost + shield (LIFTED, shared heat gauge)
| Boost 1.6× · heat gain 40/s · cool 25/s · overheat 100 → 1.5s stall · shield drains same gauge | lift |

## Collision / ram (LIFTED)
| Graze / thud / shove three-feel · mass 1.0 · ram knockback 12 · ram-into-wall dmg 30 | lift |

## Boundaries (LIFTED)
| Invisible walls + ceiling · out-of-bounds grace 0.5s · relocate ~1.0s | lift |

## Performance
| 60fps integrated GPU · render only around player · cull rest | see PERFORMANCE.md |
