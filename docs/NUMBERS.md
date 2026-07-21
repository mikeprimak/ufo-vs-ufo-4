# UFO vs UFO Arena — Starting Numbers

> **Placeholder starting values.** All live in `Tuning.gd`. Never hard-code. Many are LIFTED from the racer build's Tuning — reuse those proven feel numbers as starting points and re-tune for the arena.

## Movement (omnidirectional, fixed height)
| Value | Start | Notes |
|---|---|---|
| Max move speed | 30 units/s | full stick |
| Creep threshold | stick < 0.4 | below this = slow precise creep for grabbing |
| Acceleration | 80 units/s² | responsive but not instant |
| Stop damping | high (hover in place) | zero input = stop, no drift |
| Fixed hover height | 6 units above terrain | consistent for auto-beam |
| Terrain-follow lerp | 5.0/s | smooth rise/fall over hills |
| Cosmetic tilt | up to 15° into travel | visual only, no functional facing |

## Camera (fixed orientation, angle lifted from racer)
| Value | Start | Notes |
|---|---|---|
| Distance / height / tilt | = racer values | same familiar angle |
| Orientation | FIXED (no rotation) | push-left = go-left always |
| Combat zoom-out | up to +15% | subtle, when threats/action dense |

## Aim / reticle (LIFTED — simplify for plane)
| Reticle speed, smoothing, response curve, sensitivity | = racer values | lift; trim twin-reticle depth to arena needs |
| Aim independent of movement | yes | |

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
