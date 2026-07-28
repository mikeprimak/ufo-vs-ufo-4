# UFO vs UFO Arena — Starting Numbers

> **Placeholder starting values.** All live in `Tuning.gd`. Never hard-code. Many are LIFTED from the racer build's Tuning — reuse those proven feel numbers as starting points and re-tune for the arena.

## Movement (TWIN-STICK, AIMING_SPEC §3: left = move + strafe, right = rotate; fixed height)
| Value | Start | Notes |
|---|---|---|
| Max move speed | 20 units/s | left stick fwd/back at full tilt |
| Strafe speed | 20 units/s | FULL speed — circle-strafing is the combat fantasy (§3) |
| Creep threshold | stick < 0.4 | slow precise creep for grabbing |
| Acceleration | 50 units/s² | floaty drift-away starts (user call, was 80) |
| Turn rate (right stick X / mouse X) | 140°/s | rotating IS aiming — facing = aim, horizontal only |
| Turn settle smoothing | 8/s | turn rate eases in/out — smooth, no snap (donor settle-lerp) |
| Turn stick response exponent | 2.0 | small tilt = fine aim (donor curve) |
| Mouse sensitivity | 0.12°/px | mouse X rotates; mouse Y IGNORED (no vertical aim) |
| Sensitivity slider | 0.4×–2.0× | player-facing |
| Buttons | **RB offensive** (+ LMB) · **LB defensive** | 3.3 two-slot model; LT/RT free — the boost/shield abilities died with the energy gauge |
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

## Camera (follow-behind facing, fixed pitch — AIMING_SPEC §5)
| Value | Start | Notes |
|---|---|---|
| Distance / height / FOV | 9 / 2.5 / 75° | racer chase-cam values (lift) — familiar angle |
| Follow lag | 0.12 s moving → 0.05 s at rest | swing-behind while steering; settles WITH the saucer on stop (user call) |
| Bank / roll | none — horizon stays flat | user call |
| Pitch | fixed (falls out of distance/height) | no aim pitch, no mode changes — the one camera the game has |
| Pitch clamp / geometry clip | 55° / 0.4u (min 2u) | gimbal safety; terrain never blocks the shot |
| Beam zoom-out | **OFF (`cam_beam_zoom_out` = 0.0) since 2026-07-27** | user call: the pullback read as SPEEDING UP mid-abduction rather than framing the catch. The machinery is intact — set the dial back to 0.35 to restore it |

## Aim / weapons — facing = aim + invisible assist (AIMING_SPEC §4; NO lock-on)
| Value | Start | Notes |
|---|---|---|
| Aim = facing | yes, HORIZONTAL only | steering aims; fixed crosshair; no vertical axis, no lock-on, no target UI |
| Assist mark detection | range 300 · cone 12° · LOS-gated | best bearing off the nose wins; **no line of sight = no assist of any kind** (cover is real) |
| Assist max pitch | 35° off the horizontal | a target steeper than this can't take the mark — ground clutter almost underneath you has a ~0° bearing and used to STEAL it off the saucer you were shooting (2026-07-26) |
| Crosshair height follow | 14 /s ease | the crosshair sits where the shot LANDS (the mark, else what the aim line hits). X is pure facing; only the height follows |
| Aim friction | 0.55 within 10° bearing | steering slows while the nose sweeps the mark |
| Bullet magnetism | 0.45 of bearing error, capped 12°, range 300 | horizontal bend at launch; **elevation to the mark is AUTOMATIC** (tanks below / planes above — no pitch stick) |
| Generous hitboxes | 0.9u capture pad | player tracers capture near-misses (code-level — physics shapes untouched); enemies keep honest ballistics |
| Missile point-and-shoot | on | the assist mark is the launch target; pursuit + retarget DROP any target without LOS |
| Machine gun (cone-spread, LIFT; a SLOT ITEM since 3.3) | dmg 2/beam · 18/s · cone 2.5° · 480 u/s · range 300 · **150 rounds per grant**, slot empties at zero | no default weapon — an empty slot fires nothing |
| Machine gun BOLT geometry (2026-07-27 user bug + ask) | `gun_muzzle_offset` **2.9u** · bolt mesh offset **forward by half its length** · `gun_tracer_round` true, `gun_tracer_sides` 8 | **the bug:** the 7u bolt mesh was CENTRED on the spawn point, so half of it sat inside the hull and read as a bright bar through your own ship ("they appear in the middle of my ufo"). It now grows forward only, from outside the widest saucer's rim (Mothership 1.82u). **Rounder edges:** capsules instead of boxes — ~70 extra tris per live bolt and **zero extra draw calls**, i.e. free; set `gun_tracer_round` false to revert |
| **Photon torpedoes** (ex-homing missile; SLOT ITEM since 3.3, TNG rework 2026-07-27) | dmg 25 **each** · 55 u/s · turn 90°/s · life 6s (~330u reach) · retarget range 300 · **3 pulls per grant** · cd 0.6s | weak on purpose — easily out-manoeuvred; cover drops the pursuit |
| Torpedo LOOK | `torpedo_radius` 0.40 · `torpedo_glow_scale` 2.3 | a **glowing ball of light** (TNG): near-white core inside an additive halo in the shooter's identity colour. No fins, no fuselage. Rebuilt per pool in code — the scene's mesh is shared across every saucer, so tinting in place would repaint everybody's |
| Torpedo PAIR (`missile_salvo` 2) | **2 torpedoes per pull, ONE round of ammo** · launched `missile_spread` 1.6u apart | TNG always fired two. Ammo economics unchanged — you just get two objects in the air |
| ...the WILD twin | exits `missile_wild_launch_deg` **40°** off the aim line · runs BLIND `missile_wild_swoop_s` **0.5s** (no homing, no retargeting) · then turns at `missile_wild_turn_mult` **2.0×** | the blind run is what makes the peel-off a real arc instead of a wobble. Same target, two arrival angles — the dodge that beats one can feed you to the other |

## Tractor beam / abduction (REWORKED at 3.1 — brawler pivot, ECONOMY_V2 §1/§4: NO dwell)
| Value | Start | Notes |
|---|---|---|
| Trigger | automatic, ANY speed | fly over an abductable → beam fires, capture instant; no button, no slowdown, no dwell |
| Capture radius (greedy) | 4.0 u horizontal | ALL abductables inside it captured, not just nearest — a strafing run vacuums a swathe (was 2.5 nearest-only under dwell) |
| Transit (draw-up) | 1.0 s, fixed DURATION | **LOAD-BEARING** — the swipe steal window (3.2), uniform for every object type (ADDENDUM §1/§5.2); accelerating suction, spins + shrinks to the voomp |
| Abductable flag | group `abductable` | explicit opt-in (ECONOMY §3) — scenery is never in it; beam scans only this group |
| Beam visual | transient | lit only while something is in transit + capture/voomp flashes; elaborate treatment at Phase 6 |
| Humans carried cap | none (or high) | you can hoard; risk = dropping on wreck |
| Drop-on-wreck fraction | 50% | a killed saucer spills half the abductees it ate back out — the kill site is a health bounty (3.4) |

## Abduction swipe (built at 3.2, anticipation rework same sitting — WEAPONS_SPEC §4)
| Value | Start | Notes |
|---|---|---|
| Engage range | 12.0 u horizontal | a saucer CLOSING on a mid-transit victim commits to the pass this far out — its dive-under starts there, so the underpass clears the victim's hull instead of bumping it (user retune: the 3u contact trigger read as a collision) |
| Min closing rate | 4.0 u/s (relative velocity) | slower = not an inbound run, no engage — parked/idle-adjacent saucers never ping-pong; relative, so flying YOUR loot over a parked saucer lets it dip and take it |
| Steal radius | 3.0 u horizontal | the underpass takes the loot here (thief beneath, up to dive_depth+3 below); a slow same-plane drift into overlap still steals on contact |
| Height window | 3.0 u vertical | for ENGAGING — terraced saucers aren't in the same space |
| Dive-under (§4.3) | fitted 2·distance/closing, clamped 0.9–2.2 s · 4.5 u deep · follow 12/s | sin arc timed so the trough lands at the underpass; automatic, not player-controlled; mid-dive a saucer runs no swipe logic and can't be engaged; saucer rams suppressed while either party dives; saucer hulls are EXCLUDED from hover probes (a hull overhead read as ground and yanked the diver up into its victim — harness-caught) |
| Rules (§4.2) | thief must NOT be abducting | at engage AND at the steal (grabbing loot mid-run aborts the pass); ALL in-transit objects transfer at once; transit RESTARTS under the thief — fresh ~1s window; a surfaced thief can be chased and re-swiped (closing gate applies), no immunity |
| Transfer tells (§4.4) | the long glide-under · re-inflate + re-suck · flash on both beams | sound cue lands with all audio at Phase 6, same as the voomp |

## Yields + the two item slots (built at 3.3 — ECONOMY_V2 §5/§7, WEAPONS_SPEC §1)
| Value | Start | Notes |
|---|---|---|
| Categories | humans/livestock → HEALTH · military vehicle → OFFENSIVE · civilian vehicle → DEFENSIVE | silhouette + color legibility: person/blue · jeep/olive · van/white-red · cow/white |
| Slots | ONE offensive (RB) + ONE defensive (LB) | **empty = nothing** — no inventory, no select, no default weapon |
| **A FULL SLOT IS LOCKED** (2026-07-27 USER RULING — supersedes replace-on-abduct) | a grant into an occupied slot is REJECTED; **the beam won't even pick the vehicle up**, so the jeep/van stays parked for later | "you have to use the item to clear your slot before it can refill". Health is never refused (heal clamps). Rivals live under it too. Moves the slot decision from *pickup* to *spend* — and removes the feel-bad of losing a sniper round to an accidental machine-gun jeep |
| Health yield | human +15 hp · livestock +30 hp | the ONLY health source (auto-heal died at 3.4); rivals heal off the same beam |
| Offensive grants | machine gun 150 rounds · missile 3 · radial blast 2 · drone swarm 1 deploy · sniper 1 round | per-district cycles since 4.5 (WEAPONS_SPEC §5 table): range=sniper country · maze=close/area, NO sniper · wash=chase+mines · facility=even mix · crater=best of both; bias only — abundance layout untouched, probe audits it every run |
| Defensive grant | shield · boost · mine · cloak · decoy (vans cycle all **five** — chaff cut 2026-07-27) | full §3 roster live |
| Shield item | deploy on LB → slot empties immediately (§3.1) · bullets ricochet forever (75% snap-back, 6° cone, r 2.2) · a missile-class hit is absorbed AND pops it | "persistent until it takes damage"; rams/swipes still land — it stops projectiles, not mass |
| Vehicles placed (Sector 51) | test range 3 military · facility 1 mil + 2 civ · crater 1 + 1 · dry wash 5 livestock + 1 civ · mesa maze none | per-district economy (§8); NO regeneration until 3.5 — stripped stays stripped |

## Phase 4 defensive set (4.4 — WEAPONS_SPEC §3; LB deploys, slot empties on deploy §3.1; vans cycle all six)
| Value | Start | Notes |
|---|---|---|
| Speed boost — **STAR MODE (reworked 2026-07-27)** | ×1.35 speed · **×1.7 accel · ×1.35 turn** for **8.0s** · boosted CONTACT deals **30** (normal ram 5) | §3.2 no longer a mushroom: a sustained lift to speed AND handling (turn is aim, so it out-aims too), long enough to PLAY inside. Halo RING tell at the hull rim in the owner's colour — a bubble hid your own ship. The 2.1 boost camera-sell dials still light it (chase_camera reads `cam_sell()`) |
| Mine | 3 live per owner (4th recycles oldest) · arm 1.0s · **trigger 9u · blast 14u** (both ~doubled 2026-07-27) · dmg 40, shove 20 | §3.3 deliberately VISIBLE (blinking beacon, now in the owner's identity colour); **NO owner immunity since 2026-07-27 — going near your own mine sets it off and hurts you**; arm time is the only grace; missile-class vs shields (absorb + pop); a self-kill credits nobody |
| Cloak | 10s fully invisible · firing reveals at 50% for 0.4s/shot (the consume_offensive chokepoint calls notify_fire) · **own hull is a ghost at `cloak_self_alpha` 0.18 per surface** | §3.4 invisible = render AND senses: rivals/drones/aim-assist/missile-acquire/shotgunners all skip `is_cloaked()`; blob shadow hides; already-locked missiles keep chasing; ends on wreck. **REBUILT 2026-07-27**: the old version drove `GeometryInstance3D.transparency`, which has NO EFFECT in the Compatibility renderer this project ships — the player's ghost was a silent no-op. Now a real ghost material via `material_override`, which also kills the 6.1 floating-outline bug. Alpha is per-surface and low because a hull is ~6 overlapping primitives and the alpha stacks |
| ~~Chaff~~ | **CUT 2026-07-27 (user call)** | §3.5 deleted outright — script, nodes, dials, HUD icon, district cycles, and missile.gd's lock-breaking path. Cover and the cloak are what beat a missile now; there is no dedicated anti-missile item |
| Decoy | one per owner (re-deploy refreshes) · 60 hp · ~25s patrol · rival-speed wander around its drop point, one whisker | §3.6 full-scale copy of the owner's Visual; in "targets" (absorbs missiles/sniper/assist attention); never fires, never abducts; dies LOUD to damage, expires QUIET at end of life; does not fool rival AI yet (combatant-scans only) — noted for later |
| Rival use | hurt below 90 hp → pops banked shield/cloak/decoy (a second shield stays banked while one is up) · boost + mine wait for FLEE (boost the run / seed the pursuit lane) | same economy — and star mode lifts a rival's accel/turn exactly as it does yours |

## Phase 4 weapons (4.2 radial blast + drone swarm · 4.3 sniper laser — WEAPONS_SPEC §2; player AND rivals)
| Value | Start | Notes |
|---|---|---|
| Radial blast | radius 16u · dmg 30 · shove **40** u/s (user retune, was 26 — a STRONG push) · cd 0.8s · **2 charges per grant** | instant, no aim — the panic button; LOS-gated per target (a wall blocks the wave); a shield absorbs the DAMAGE (missile-class → bubble pops) but the shove is mass and still lands. **FX HORIZONTAL ONLY since 2026-07-27** (user call): shock sphere deleted, debris pinned flat (`flatness = 1`), replaced by TWO fat torus waves — fast leading edge + slow trailing one — with vertical bite `radial_ring_thickness` 6.0 and reach ×`radial_ring_reach` 1.15. Alpha deliberately low (0.40): a 16u wave fills the screen from a 9u camera |
| Drone swarm | 4 drones, released ONE BY ONE from the hull bottom (0.3s apart), each **musters at the hull 1.2s** then cruises out at **18 u/s** (capped — watchable, outrunnable) · **HUNT the nearest enemy saucer within 60u** (standoff ring 10u; bearings ROTATE ±1.2 rad on re-roll ~1.2s, so the buzz orbits the prey instead of cutting through its ram radius; no enemy in range → escort the owner) · **NO lifetime** — each dies to 1 weapon hit, 1 enemy-saucer contact (≤2.2u, free), or its own **10-shot magazine** · laser: range 30u, dmg 2, every 0.9s/drone (LOS-gated, deflected by shields) · **1 deploy per grant** | 2026-07-24 playtest retunes (spec §2.3 amended ×2): mini-copies of the OWNER's saucer (Visual duplicated at **0.22×**); every death EXPLODES (wreck burst language); owner's aim/tracers/missiles ignore AND fly through its own drones (they swarm the owner's target now); swarm dies with a wrecked owner |
| Drone GLOBAL cap | **2 owners** — holding unfired OR flying a live swarm counts | §2.3 both budgets load-bearing; at cap the abducted vehicle yields its **machine gun** instead of nothing (an empty grant would punish the abduction); replace-on-abduct never blocks an existing owner |
| Sniper laser **(REWORKED 2026-07-27, user spec)** | dmg **50 = 33% of a pool** (was 150) · range 300 · charge **2.0s** (was 3.0) · move ×0.4 while charging · **reticle cone 8°** (was 10) · **1 round per grant** | tap RB to start, tap to cancel (weapon retained); telegraph beam paints the target the whole charge (brightens over the last second, splashes visibly on cover); fires AUTOMATICALLY at zero; a shield absorbs the hit AND pops (missile-class rule); consume on FIRE, not on start. **150 deleted a full-health saucer from across the map — 50 makes it the heaviest single hit rather than an execution** |
| **THE SCOPE** (`sniper_scope.gd`) | large circle reticle + centre dot · **blackout outside it at `sniper_scope_dim` 0.78** · circular countdown bar around it · TARGET brackets on anyone inside | **the circle IS the hit test**: its pixel radius is DERIVED from the 8° cone and the camera's live FOV (`(vp.y/2)·tan(cone)/tan(fov/2)`), so what you see is exactly what the weapon tests — inside it the shot lands, outside it MISSES. Rides the live FOV, so the circle visibly OPENS as the 0.2s zoom blends in. The target is re-evaluated **live every tick**, not captured at start; cover cancels it outright; a cloaked saucer isn't in the scope at all. The 3-2-1 numeral is deleted — the ring is the timer |
| Sniper zoom (THE one camera exception, §2.5) | FOV 30 (from 75) · blend 0.2s each way · aim rate ×0.5 while zoomed | true forward view from the saucer along the firing axis, zero lag, level horizon — the crosshair centres itself because the camera sits ON the aim line (resolves spec open #4); blends back on fire/cancel/death |
| Rival use | swarm released the moment a fight starts · blast when the enemy is ≤0.8× ring (or ≤0.7× as a FLEE panic) · sniper: starts the 3-2-1 on a clear shot (same ×0.4 slow, no ram lunges mid-charge — the telegraph is your 3s warning: break LOS or punish) · a live swarm counts as "armed" | same economy, same engines |

## Match — timed DEATHMATCH (3.4, 2026-07-24 pivot ruling; replaces the 2.3/2.4 pool-scoring loop)
| Value | Start | Notes |
|---|---|---|
| Win | MOST KILLS when the timer ends | the one end condition; DRAW on a tie, NOBODY if no one scored |
| Match timer | 180 s | tune for "one more match" |
| Respawn delay | 3.0 s | was regen_downtime 1.5 — death should sting; world keeps running |
| Respawn placement | arena `respawn_point` farthest from living enemies | 6 markers in Sector 51 (one per district edge); legacy scenes respawn in place |
| Death cost | slots + ammo KEPT · half the eaten abductees spill · relocated across the map | simplest ruling — respawning unarmed into a no-regen arena risked a stalemate; revisit at 3.5 |
| Kill credit | killing blow's attacker; last aggressor within 4.0 s for wall/terrain deaths | tanks/shotgunners/suicides credit NOBODY (unregistered killers ignored) |

## Diegetic regen — ABUNDANCE economy (3.5 mechanism; 2026-07-24 USER RULING supersedes §8/§9 scarcity)
| Value | Start | Notes |
|---|---|---|
| Ruling | pickups PLENTIFUL + spread evenly — "as soon as I use one, there's another"; NO district division | user playtest call; ECONOMY §8/§9 amended in the spec; district flavor may return only as bias on top of abundance |
| Model | one REGEN SLOT per abductable | eaten → interval (± 40% jitter) → the replacement ENTERS ~30u out and travels to the spot — never pops (§10 stands) |
| Layout | rings (r 45/90/135/180) of PAIRED slots: a human at every point + a cycled jeep/van/cow beside it → **84 slots at 42 points** | mesa arc country rejected (killbox lane stocked instead); building footprints rejected (no invisible loot); seeded by the arena rng |
| Intervals | human 8s · livestock 12s · civilian 15s · military 15s | were 20/30/60/90 — the field stays topped up |
| Entry speeds | human 3.0 u/s · livestock 2.5 · vehicle 12.0 | quick entries; abductable EN ROUTE (catching a van on the drive in is legitimate greed) |
| Walker pathing | straight radial lines (lane-aligned in the maze) | no nav — walkers are ambient props; occasional clip through seeded debris accepted at primitive stage |
| Stock check | `tests/population_probe.tscn` | PERMANENT headless test: PASS only if arena_test holds ≥40 abductables with all three yield kinds (the 3.6 empty-arena class of bug is invisible to error greps) |

## The TRAVEL SOUND — THE FIRST SOUND IN THE GAME (2026-07-28, converged BY EAR over eight A/B rounds; supersedes the bob-synced hum, which the user rejected outright)
> "The ufo needs to have a constant hum, but like driving in a car, it needs to be basically background noise. sometimes more audible sometimes less." · "a bit of a warble" · accents "gently faded out in the background so its not like an alarm, but clearly a secondary ufo sound."

**Retune by EAR via `tests/sound_lab.tscn` + the render tools — never by prose.** The approved reference render is `travel_mix_v4` (Desktop\ufo-hums\travel); `tests/_render_engine.tscn` renders the live engine to WAV so any retune can be measured against it (port verified: bed/warble spectral shares matched to 0.1%, RMS within 2.5%).

| Value | Start | Notes |
|---|---|---|
| Source | `ufo_engine.gd` — an `AudioStreamGenerator` at **22 kHz**, 0.12s buffer, ~15 sines/sample | no files, no import, nothing on the GPU. Player saucer only; rivals wait for 6.4 positional audio. **NO pitch coupling to bob or speed — revs were rejected twice; bob-sync dropped by user** |
| BED | `sound_lab.gd` SPEC **DEEPSUB verbatim**: 84 Hz ×2 voices ±4 cents, partials 1/0.32/0.09, 42 Hz sub 0.22, slow throb 1.3 Hz at `engine_bed_pulse` **0.55**, fast 21 Hz ×0.05, LP 640 Hz, trim 0.1859 | the deep pulsing hum — "hum-HUM-hum", not a steady hummmm. Level `engine_bed_gain` **0.75** |
| WARBLE | 252 Hz pair ±1.7 cents under a **9 Hz vibrato ×0.025**, level `engine_warble_gain` **0.052** | the UFO-ness: pitch movement fast enough to fuse into texture (slow cyclic pitch was pass 1's fatal fault) |
| ACCENTS | PULSE 672 Hz @14 Hz (0.0225, 3.2s) · TRILL 504/672/840 @13 Hz (0.0145, 3.6s) · RISE 504 Hz rising @8/s (0.014, 2.8s) — each hann-gated with its own atk/rel | sparse "ship is alive" moments. Mean periods `engine_pulse_period` **54** / `engine_trill_period` **62** / `engine_rise_period` **44** s, ×`engine_accent_jitter` ±0.3 randomised; master `engine_accent_gain` 1.0 |
| Breathing | every layer's level wanders on two incommensurate slow LFOs (0.013–0.047 Hz), bed 0.72±0.28 | "sometimes more audible sometimes less" — never silent, never repeats |
| Master | `engine_master` **2.55** into a tanh soft ceiling | calibrated so the live engine's RMS matches the approved render; can never crackle |
| **THE ACCENT BUS** | `accent_started(kind, dur)` signal + `accent_env(kind)` live 0..1 | user contract: future antenna lights and hull micro-wobbles read the SAME envelope number as the audio. Wobbles ride the Visual node only — never yaw (facing is aim) |

## Shell / game flow (2026-07-27 user ask — menu → game → results)
| Value | Start | Notes |
|---|---|---|
| Boot scene | `scenes/ui/main_menu.tscn` | START GAME → `GameState.GAME_SCENE` · QUIT. Drawn with primitives (night sky, stars, oversized moon, one saucer) — no textures, no theme resource |
| Results | `match_result.gd` on the player's UI — **PLAY AGAIN** / **RETURN TO MENU** | freezes the arena (`paused = true`), frees the mouse, hides the fight HUD (it was colliding with the verdict), dims the last frame to 0.86 and leaves it visible. Runs at `PROCESS_MODE_ALWAYS`, which is the whole trick |
| Transitions | `GameState.start_game / play_again / go_to_menu` | each unpauses, frees the mouse and **wipes the match books** (`reset()`) — the scoreboard is keyed on saucer nodes the next scene won't contain |

## Combatants
| Player + rivals | 6 total (5 rivals, hand-placed per district in arena_test) | the `rival_count` dial was never wired — deleted 3.6 |

## Saucer roster (PHASE 5 — PROJECT_BRIEF §4: five saucers, STATS ONLY, no specials)
All values are MULTIPLIERS on the shared baselines (movement / health / beam tables above), so retuning a baseline retunes the roster. `beam strength` DIVIDES the ~1s draw-up — a strong beam lands the voomp sooner, which shrinks the swipe steal window (beam speed IS swipe safety). `size` scales visual + collision hitbox. Player profile = `player_saucer` ("classic"; select UI is Phase 7 — `tests/roster_test.tscn` keys 1-5 meanwhile). arena_test's five rivals fly one profile each; the AI's `rival_*` handicaps stack on top.
| Profile | speed | accel | turn (=aim) | durability | beam radius | beam strength | size | Character |
|---|---|---|---|---|---|---|---|---|
| Classic | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | the baseline |
| Mothership | 0.8 | 0.8 | 0.85 | 1.4 (210 hp) | 1.6 | 0.75 (1.33s transit) | 1.3 | slow tank, HUGE beam — the swipe magnet |
| Scout | 1.2 | 1.25 | 1.15 | 0.65 (97 hp) | 0.75 | 1.0 | 0.8 | fast + fragile — picks fights and leaves them |
| Interceptor | 1.05 | 1.1 | 1.3 | 0.85 (127 hp) | 0.9 | 1.0 | 0.95 | the duelist — turn is aim speed |
| Harvester | 0.95 | 1.0 | 0.9 | 1.1 (165 hp) | 1.15 | 1.5 (0.67s transit) | 1.05 | the economy character — safest steal profile |

## Ground forces — **TANKS and FIGHTER JETS CUT 2026-07-27 (user call)**
| Value | Start | Notes |
|---|---|---|
| Shotgunner | grab OR shoot; short-range fire | archetype, silly — the ONLY ground threat left, and an abductable first |
| ~~Tank~~ · ~~Plane~~ | **deleted** | scripts, scenes, Tuning dials and every scene placement removed. Nothing in the arena shoots you but another saucer — which is what makes the identity-colour ruling below legible: every incoming shot has an owner |

## Health (3.4 — NO regeneration of ANY kind)
| Max health 150 (was 100 — generous per ECONOMY_V2 §2: running battles, time to disengage and refill) · explode 1.0s · full health on respawn | health comes ONLY from abducting humans/livestock |
| ~~Auto-heal (1.6): delay 3.0s · 15 hp/s~~ | DEAD at 3.4 — the no-regen ruling |

## Identity colour — ONE colour per combatant, on EVERYTHING it emits (2026-07-27 USER RULING)
| Value | Start | Notes |
|---|---|---|
| The six | azure (**you**) · yellow · violet · orange · silver · lime | `ArtPipeline.IDENTITY_COLORS`, keyed by GameState registration order; the player registers first |
| What wears it | hull lights · **tractor beam** · machine gun tracers + muzzle flash + impact sparks · missile body, trail and explosion · sniper telegraph, flash and burst · radial blast waves and debris · drone lasers · mine beacon and blast · hit flash on the victim · enemy-tag border | so "who is shooting at me?" is answerable **from the projectile alone**, without a nameplate |
| What it supersedes | ART_DIRECTION_SPEC §4.5's reserved acid-green beam (#4DFFC3) and magenta fire (#FF4DD8) | weapons no longer have colours of their own — see DECISIONS |
| How it's wired | bodies cache it at `_ready` (`identity_color()`); FX resolve it LAZILY on first use via `ArtPipeline.body_color(owner)` | a weapon's `_ready` runs BEFORE its owner's TractorBeam registers the owner, so the colour genuinely cannot be resolved earlier |

## Hit feedback — the reward moment (2026-07-27 user call)
| Value | Start | Notes |
|---|---|---|
| The one hook | `GameState.damage_dealt(attacker, victim, amount, lethal)`, emitted from `Health.take_hit` | EVERY point of damage in the game passes through there, so no weapon needs to know FX exist — including ones added later |
| Victim flash | 0.16s (kill: 0.5s) · shell ×1.45 the hull, scaled by roster size | an additive shell in the **ATTACKER'S** colour: it says "YOU hurt that one" to one player and "someone else is on it" to everyone else. A kill blows out toward white |
| Hitmarker | 4 ticks snapping out around the crosshair, 0.22s · "KILL" callout 0.7s | confirmation belongs where your eyes already are |
| Taking damage | red screen-edge wash, 0.3s | says WHEN without stealing the centre; the bar's drain trail already says how much |
| Enemy health tag | floats over anyone you damaged, 4.0s, out to 220u | appears BECAUSE you hurt them, so it reads as feedback on your damage rather than a targeting aid — not a permanent overhead bar (AIMING_SPEC §4 keeps the assist invisible). Border = victim's identity colour; hides on wrecked, cloaked, behind-camera |

## Crash + wipeout (2026-07-27 user call — the Twisted Metal beat)
| Value | Start | Notes |
|---|---|---|
| Living tumble | ram ×5.5/speed-frac · damage ×0.055/pt · wall ×0.09/pt · capped 42° · spring 34, damp 4.0 | **VISUAL ONLY and never around Y**: facing IS the aim (AIMING_SPEC §3), so a knock may pitch and roll the hull but must not swing where the guns point. Damped spring — it rocks and rights itself |
| Death wipeout | 1.2s BEFORE the explosion · spin 240–620°/s rolled per axis · launch +7 u/s · gravity 26 · bounce 0.4 · drag 0.6 | pop, flip on all three axes, fall, skip off the ground (the bounce re-kicks the spin), shed sparks — **then** blow up. `respawn_delay` 3.0s comfortably covers it. `Health.defer_burst` is the hand-off; the body calls `explode()` when the tumble lands |

## ~~Energy gauge / always-on boost + shield~~ — DEAD at 3.3 (brawler pivot ruling)
| The shared heat gauge, overheat stall, LT boost and LB shield ABILITIES are all deleted (2.1 system retired). Boost/shield exist only as slot ITEMS — shield built at 3.3 (table above), speed boost lands at 4.4. The boost camera-sell dials (pullback 0.25 / +12° FOV / ease 4) stay in Tuning, pre-wired for the item. | user ruling 2026-07-24 |

## Pickups + boundaries (crates built at 2.2, REMOVED at 3.1 — no crates anywhere, ECONOMY_V2 §13)
| ~~Missile crate~~ | REMOVED 3.1 (brawler pivot): crate nodes deleted from all scenes, pickup scripts retired — items come from abducting vehicles (3.3, table above) | done |
| Arena: circle radius 220 (test scenes override) · out-of-bounds grace 8s (user playtest retune, was 0.5) → relocate to the rim, 12u inset · rolling restart at 25% speed over 1.0s | pattern lift, geometry new |
| You spawn with BOTH slots empty — everything you fire or deploy was abducted first | 3.3 (supersedes the one-shoot-button gun floor) |

## Collision / ram (LIFTED)
| Graze / thud / shove three-feel · mass 1.0 · ram knockback 12 (speed-scaled) · ram dmg 5 · ram-into-wall dmg 30 (0.6s shove window) · ram needs ≥35% max speed · rammer reaction 50% | lift |

## Rival brawler AI (1.8, economy-aware full brawl since 3.6)
| Speed 85% of player · accel 40 · turn 140°/s · think 5 Hz · engage 45u / disengage 60u · orbit 14u @ 40°/s, weave ±40% rerolled every ~3.5s · gun range 50u, 12° fire cone, 6° aim error, 0.8s burst / 1.2s rest · ram charge every 7s for 1.2s · fight bouts 7s then back to the economy (re-engage cd 6s; being hit re-provokes) · flee < 30 hp until eating brings it ≥ 70 (food ≥25u clear of the threat) · wander ring 40u | new |
| **3.6 economy + brawl:** spawns UNARMED — slot-gated gun/missiles with real ammo (ItemSlots, fed by the shared beam; ~~infinite ammo~~ dead; planes keep theirs) · missile shot every 3s when loaded · banks a shield from vans, pops it when hit below 90 hp · hunt priority: steal (enemy beam mid-transit ≤ 35u) → food when < 80 hp → weapon when dry → defensive when empty → graze · fights the NEAREST saucer, player or rival — rivals kill each other · whisker avoidance, lookahead 14u (1 ray clear / ≤5 cornered — no pathfinding, backs out when boxed) | the mesa-grind fix + "work the economy" |

## Ground forces (1.9; tanks + jets cut 2026-07-27)
| Shotgunner: grab OR shoot (1 hp) · 5 pellets × 2 dmg, 7° spread · range 18u · every 1.5s | new |

## Boundaries (LIFTED)
| Invisible walls + ceiling · out-of-bounds grace 0.5s · relocate ~1.0s | lift |

## Performance
| 60fps integrated GPU · render only around player · cull rest | see PERFORMANCE.md |
