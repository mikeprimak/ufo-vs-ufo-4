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
| Machine gun SPREAD is a RANDOM WALK (2026-07-28 user call) | per shot: step ≤ `gun_spread_step` **0.30** of the cone from the LAST shot's aim · then ×`gun_spread_recentre` **0.90** toward the middle · hard-clamped to the 2.5° cone · settles home at `gun_spread_settle` **5.0**/s once the trigger is up | user: *"each bullet should be moved within the cone from the last bullet's fired aim… like a machinegunner whose barrel moves through the cone bullet by bullet, not one side, fire, the other side, fire."* The old code re-rolled a fresh point in the cone every shot, so consecutive rounds could be on opposite rims — the stream read as a machine teleporting its barrel. Accuracy is unchanged (same cone); only the ORDER the rounds arrive in is. Recentre stops the walk camping the rim; the settle means a fresh burst always opens near the aim line |
| Machine gun BOLT geometry (2026-07-27 user bug + ask) | `gun_muzzle_offset` **2.9u** · bolt mesh offset **forward by half its length** · `gun_tracer_round` true, `gun_tracer_sides` 8 | **the bug:** the 7u bolt mesh was CENTRED on the spawn point, so half of it sat inside the hull and read as a bright bar through your own ship ("they appear in the middle of my ufo"). It now grows forward only, from outside the widest saucer's rim (Mothership 1.82u). **Rounder edges:** capsules instead of boxes — ~70 extra tris per live bolt and **zero extra draw calls**, i.e. free; set `gun_tracer_round` false to revert |
| **Photon torpedoes** (ex-homing missile; SLOT ITEM since 3.3, TNG rework 2026-07-27) | dmg 25 **each** · 55 u/s · turn 90°/s · life 6s (~330u reach) · retarget range 300 · **3 pulls per grant** · cd 0.6s | weak on purpose — easily out-manoeuvred; cover drops the pursuit |
| Torpedo LOOK | `torpedo_radius` 0.40 · `torpedo_glow_scale` 2.3 | a **glowing ball of light** (TNG): near-white core inside an additive halo in the shooter's identity colour. No fins, no fuselage. Rebuilt per pool in code — the scene's mesh is shared across every saucer, so tinting in place would repaint everybody's |
| Torpedo PAIR (`missile_salvo` 2) | **2 torpedoes per pull, ONE round of ammo** · launched `missile_spread` 1.6u apart | TNG always fired two. Ammo economics unchanged — you just get two objects in the air |
| ...the WILD twin — **REWORKED 2026-07-28 (user call)** | fires `missile_wild_delay_s` **0.2s** AFTER its twin, from wherever the ship is then · exits `missile_wild_launch_min_deg`-`missile_wild_launch_max_deg` **5-20°** off the aim line (rolled per shot, either side; was a flat **40°**) · runs BLIND `missile_wild_swoop_s` **0.15s** (was 0.5) · leaves at `missile_wild_speed_start` **0.45×** speed and winds up to full over `missile_wild_speed_up_s` **1.7s** (was 0.9 — user retune 2026-07-29: the wind-up is the tell, and it was over before you could read it) · turns at `missile_wild_turn_mult` **2.0×** | user: *"the second missile fires on too much of an angle — it looks like a faulty gun."* It did, because both torpedoes left the same tube in the same frame and one of them went sideways. It is a SECOND TUBE now: later, barely off the line, slow, and **accelerating as it corrects** — the wind-up IS the course correction, so you still get two arrival angles without either looking like a misfire. Both launchers (player + rival) queue it the same way, and a wreck drops a pending tube rather than firing off a corpse |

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
| Shield LOOK (2026-07-28 user ask: "punch it up, stay low-spec") | **OVAL**: horizontal radius `shield_radius` 2.2, vertical squashed to `shield_height_scale` **0.58** · front-culled additive inner glow at 98% · **two counter-rotating additive bands** (equator + one tilted 34°) at `shield_spin_deg` **22**°/s · opacity breathes at `shield_breath_hz` **0.55** · deflect flash also swells the bubble 7% · tinted with the OWNER'S identity colour | **cost: 4 unshaded meshes, no shader, no texture, no light, no particle** — and only while a shield is actually up. The oval is the user's own suggestion ("more reflective of the ufo shape"); the front-culled shell is a free fresnel (path through the bubble is longest at the rim, which is where a force field should light up) out of geometry rather than a fragment program. Render-tuned: white-lerps kept LOW (shell 0.35, glow 0.18, bands 0.00) because additive layers wash toward white on their own and a pre-whitened bubble read as generic glass instead of YOURS |
| Vehicles placed (Sector 51) | test range 3 military · facility 1 mil + 2 civ · crater 1 + 1 · dry wash 5 livestock + 1 civ · mesa maze none | per-district economy (§8); NO regeneration until 3.5 — stripped stays stripped |

## Phase 4 defensive set (4.4 — WEAPONS_SPEC §3; LB deploys, slot empties on deploy §3.1; vans cycle all six)
| Value | Start | Notes |
|---|---|---|
| Speed boost — **STAR MODE (reworked 2026-07-27)** | ×1.35 speed · **×1.7 accel · ×1.35 turn** for **8.0s** · boosted CONTACT deals **30** (normal ram 5) | §3.2 no longer a mushroom: a sustained lift to speed AND handling (turn is aim, so it out-aims too), long enough to PLAY inside. Halo RING tell at the hull rim in the owner's colour — a bubble hid your own ship. The 2.1 boost camera-sell dials still light it (chase_camera reads `cam_sell()`) |
| Mine | 3 live per owner (4th recycles oldest) · arm 1.0s · **trigger 9u · blast 14u** (both ~doubled 2026-07-27) · dmg 40, shove 20 | §3.3 deliberately VISIBLE (blinking beacon, now in the owner's identity colour); **NO owner immunity since 2026-07-27 — going near your own mine sets it off and hurts you**; arm time is the only grace; missile-class vs shields (absorb + pop); a self-kill credits nobody |
| Cloak — **20s CLOCK, AND DAMAGE NO LONGER REVEALS** (2026-07-28, second pass — supersedes the timerless version) | `cloak_s` **20.0** · ends early ONLY when you **FIRE** (the consume_offensive chokepoint calls notify_fire) — or wreck. `cloak_fire_reveal_s` stays deleted (firing uncloaks outright, no half-visible beat) · **own hull is a ghost at `cloak_self_alpha` 0.18 per surface** | user: *"cloak should not disappear when you take damage. It should last 20 sec, or disappear when you first fire."* So the `GameState.damage_dealt` hook is GONE: flying through a stream of fire you couldn't see coming still hurts, it just doesn't switch the lights on. What it buys is a hiding place you can be shot inside of — 20 seconds to be somewhere else, and the only thing that spends it early is choosing to shoot. §3.4 invisible = render AND senses: rivals/drones/aim-assist/missile-acquire/shotgunners all skip `is_cloaked()`; blob shadow hides; already-locked missiles keep chasing; ends on wreck. **REBUILT 2026-07-27**: the old version drove `GeometryInstance3D.transparency`, which has NO EFFECT in the Compatibility renderer this project ships — the player's ghost was a silent no-op. Now a real ghost material via `material_override`, which also kills the 6.1 floating-outline bug. Alpha is per-surface and low because a hull is ~6 overlapping primitives and the alpha stacks |
| ~~Chaff~~ | **CUT 2026-07-27 (user call)** | §3.5 deleted outright — script, nodes, dials, HUD icon, district cycles, and missile.gd's lock-breaking path. Cover and the cloak are what beat a missile now; there is no dedicated anti-missile item |
| Decoy | one per owner (re-deploy refreshes) · 60 hp · ~25s patrol · rival-speed wander around its drop point, one whisker | §3.6 full-scale copy of the owner's Visual; in "targets" (absorbs missiles/sniper/assist attention); never fires, never abducts; dies LOUD to damage, expires QUIET at end of life; does not fool rival AI yet (combatant-scans only) — noted for later |
| Rival use | hurt below 90 hp → pops banked shield/cloak/decoy (a second shield stays banked while one is up) · boost + mine wait for FLEE (boost the run / seed the pursuit lane) | same economy — and star mode lifts a rival's accel/turn exactly as it does yours |

## Phase 4 weapons (4.2 radial blast + drone swarm · 4.3 sniper laser — WEAPONS_SPEC §2; player AND rivals)
| Value | Start | Notes |
|---|---|---|
| Radial blast | radius 16u · dmg 30 · shove **40** u/s (user retune, was 26 — a STRONG push) · cd 0.8s · **2 charges per grant** | instant, no aim — the panic button; LOS-gated per target (a wall blocks the wave); a shield absorbs the DAMAGE (missile-class → bubble pops) but the shove is mass and still lands. **FX HORIZONTAL ONLY since 2026-07-27** (user call): shock sphere deleted, debris pinned flat (`flatness = 1`), replaced by TWO fat torus waves — fast leading edge + slow trailing one — with vertical bite `radial_ring_thickness` 6.0 and reach ×`radial_ring_reach` 1.15. Alpha deliberately low (0.40): a 16u wave fills the screen from a 9u camera |
| Drone swarm | 4 drones, released ONE BY ONE from the hull bottom (0.3s apart), each **musters at the hull 1.2s** then cruises out at **18 u/s** (capped — watchable, outrunnable) · **HUNT the nearest enemy saucer within 60u** (standoff ring 10u; bearings ROTATE ±1.2 rad on re-roll ~1.2s, so the buzz orbits the prey instead of cutting through its ram radius; no enemy in range → escort the owner) · **NO lifetime** — each dies to 1 weapon hit, 1 enemy-saucer contact (≤2.2u, free), or its own **10-shot magazine** · laser: range 30u, dmg 2, every 0.9s/drone (LOS-gated, deflected by shields) · **1 deploy per grant** | 2026-07-24 playtest retunes (spec §2.3 amended ×2): mini-copies of the OWNER's saucer (Visual duplicated at **0.22×**); every death EXPLODES (wreck burst language); owner's aim/tracers/missiles ignore AND fly through its own drones (they swarm the owner's target now); swarm dies with a wrecked owner |
| Drone GLOBAL cap | **2 owners** — holding unfired OR flying a live swarm counts | §2.3 both budgets load-bearing; at cap the abducted vehicle yields its **machine gun** instead of nothing (an empty grant would punish the abduction); replace-on-abduct never blocks an existing owner |
| Sniper laser **(REWORKED 2026-07-27, user spec)** | dmg **50 = 33% of a pool** (was 150) · range 300 · charge **2.0s** (was 3.0) · move ×0.4 while charging · **reticle cone 1.6°** (was 8, and 10 before that — see the scope row) · **1 round per grant** | tap RB to start, tap to cancel (weapon retained); telegraph beam paints the target the whole charge (brightens over the last second, splashes visibly on cover); fires AUTOMATICALLY at zero; a shield absorbs the hit AND pops (missile-class rule); consume on FIRE, not on start. **150 deleted a full-health saucer from across the map — 50 makes it the heaviest single hit rather than an execution** |
| **THE SCOPE** (`sniper_scope.gd`) — **CUT 80% ON 2026-07-28 (user call)** | `sniper_hold_cone_deg` **8.0 → 1.6**, i.e. 80% off the RADIUS of the circle you see: **~189px across → ~38px** at 720p and the 30° zoom FOV. Circle reticle + centre dot · **blackout outside it at `sniper_scope_dim` 0.78** · circular countdown bar around it · TARGET word on anyone inside | **the circle IS the hit test**: its pixel radius is DERIVED from the cone and the camera's live FOV (`(vp.y/2)·tan(cone)/tan(fov/2)`), so what you see is exactly what the weapon tests — which means this one dial moved the weapon and the HUD together, as designed. Two drawing numbers now RIDE the radius instead of being fixed pixels (they were tuned when the circle was 190px): tick length = 45% of radius, and the **corner brackets are deleted below a 60px radius** — a render caught that at 38px a bracket box is the same size as the reticle and reads as a smudge; the whole circle going red is the louder signal anyway — inside it the shot lands, outside it MISSES. Rides the live FOV, so the circle visibly OPENS as the 0.2s zoom blends in. The target is re-evaluated **live every tick**, not captured at start; cover cancels it outright; a cloaked saucer isn't in the scope at all. The 3-2-1 numeral is deleted — the ring is the timer |
| **THE SCOPE RETICLE RIDES UP AND DOWN** (2026-07-29 user ruling) | the tall SLOT and its rails are **DELETED**; the aperture is a circle again (blackout back to one fat ring) and its CENTRE tracks the height the shot lands at, smoothed by `reticle_elevation_lerp` **14.0** — the same dial and the same contract as the machine gun's crosshair. X is still pure facing | user: *"the sniper rifle visual is not what I want — it shows a large bar. Do not show that. Make the reticle travel up/down vertically on the screen as you go left/right if there is a target, like the machine gun reticle does."* The slot was drawing the 10° elevation window as geometry, and 10° at a 30° FOV is most of the screen's height — so an honest statement ("height is taken care of") arrived as a bar across your view. Same information, better channel: if a target above you is reachable, **the reticle is on it**. `weapon_elev_cone_deg` is unchanged and no longer drawn — it decides whether the reticle can reach, and the reticle reaching is the readout |
| **THE ZOOM OUTLIVES THE SHOT** (2026-07-29 user report) | `sniper_shot_hold_s` **0.6** — s the scope camera stays down the barrel AFTER firing · `sniper_flash_s` **0.4** (was a hard-coded 0.25) — s the fired beam is drawn | user: *"when I use it I do not see the shot very well because it fires as my camera is switching from zoomed sniper mode back to normal."* Literally true: `_fire()` dropped `is_charging()` in the same frame it drew the beam, so the 0.2s blend-out and the 0.25s flash ran together and the thing you spent two seconds buying was smeared across a moving camera. The camera now reads a separate `camera_hold()`; **`is_charging()` still ends at the trigger, so your speed and turn rate come back instantly** — this is a follow-through, not a longer commitment. A CANCEL snaps back immediately (there was no shot to watch) |
| **ELEVATION IS FREE ON FORWARD WEAPONS** (2026-07-28 user ruling) | `weapon_elev_cone_deg` **10.0** — the sniper tests BEARING against the 1.6° circle and ELEVATION against this, separately. ~~The scope draws both: the small circle plus two faint vertical RAILS, and the blackout is a tall SLOT rather than a disc~~ **[the drawing is SUPERSEDED 2026-07-29 — see the row above; the two-axis hit test itself is unchanged]** | user: *"the sniper should flow up/down to meet targets that are not on your exact horizontal aim line — the machine gun already does this; all similar forward projectile weapons should work like this."* AIMING_SPEC §4 has always said elevation to the mark is automatic (facing has no vertical axis to aim WITH); the sniper was the one weapon testing height as if the player could do something about it, so a dead-centre shot at a rival hovering slightly low simply missed for no visible reason. **Horizontal aim is untouched — that is still the whole skill test**, and "what you see is the hit test" survives because the drawn aperture is the tested window in both axes. The machine gun (bullet magnetism, elevation fully automatic) and the rival gun (aims in 3-D) already behaved this way |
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
| **Kill credit is SHARED** (2026-07-28, third pass — supersedes both killing-blow AND most-damage credit) | every saucer keeps a per-life ledger of who has hurt it. On death the kill goes to the **finisher** AND to every other attacker who dealt at least `kill_credit_share` **0.25** of that life's damage. An attacker's entry expires `damage_credit_memory_s` **10.0 s** after their last hit | two user reports, same swap: *"I did 80% of the damage, then another ufo killed it and got credit"* and then *"I laser-snipered a ufo to kill it, felt great, and at the end of the match saw I didn't get credit."* Killing-blow credit produces the first; most-damage credit produces the second; **there is no way to order ONE winner that doesn't rob somebody who genuinely earned it**, so nobody is ordered any more. Kills stay the ONE number on the board (this is not an assist currency) — the board just stops taking a kill off one player to give it to another. Chip damage still buys nothing (25% of a life is a real fight) and the ledger has already forgotten anyone who left it 10s ago. Still SUBSUMES the old `kill_credit_window` (deleted): shove someone into a mesa and the terrain credits nobody, but your entry is on the books, so the shove still scores. Wiped on respawn. Shotgunners/suicides credit NOBODY (unregistered killers ignored) |
| Kill credit FEEDBACK | `GameState.kill_scored(killer, victim)` — now emitted ONCE PER CREDITED KILLER — drives the crosshair callout: **KILL** when YOU are credited, quieter **ASSIST** when you had damaged a saucer and did not clear the share | credit no longer follows the killing blow, so the callout can't hang off `damage_dealt`'s `lethal` flag any more — the HUD and the board would disagree. ASSIST exists so the new rule reads as a rule rather than as the game eating your kills |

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
| **THE BOB SWELL** (2026-07-28 user ruling) | the whole mix is scaled by a level riding `player_ufo.bob_norm()`: `engine_bob_quiet` **0.20** at the TOP of the bob → `engine_bob_loud` **0.40** at the BOTTOM. Interpolated per sample across the buffer | the user performed this rather than describing it: *"I held my hand on the speaker volume knob at 20%. As the ufo bobbed DOWN I raised it to 40%, as it ascended I lowered it back — as though the ufo sinking makes the engines thrum up a bit to lift it again."* **This is NOT pass 1's bob hum returning**: that moved PITCH cyclically, which is what made it an event you had to endure. This moves LEVEL only — literally what a volume knob does. Pitch still tracks nothing; revs stay rejected twice over. The recipe above is byte-untouched underneath. NB the bob flattens with speed, so travelling flat out settles at a steady 30% |
| **THE ACCENT BUS** | `accent_started(kind, dur)` signal + `accent_env(kind)` live 0..1 | user contract: future antenna lights and hull micro-wobbles read the SAME envelope number as the audio. Wobbles ride the Visual node only — never yaw (facing is aim) |

## 6.4 EVENT SFX — every other sound in the game (2026-07-31 first pass, ⏳ awaiting Mike's ear)
**All synthesised at boot** (`scripts/sfx.gd`, autoload `Sfx` — ~130 ms once, before the menu shows; no audio files, licence-clean). Judged from `Desktop\ufo-hums\sfx\` samplers rendered by `tests/_render_sfx.tscn` through the SAME static synth funcs the game bakes — bench and game cannot disagree. Per-sound balance is `sfx.gd LEVELS`; the dials below are the by-ear handles.

| Value | Start | Notes |
|---|---|---|
| `sfx_master` | **0.7** | everything; 0 = kill switch for all event SFX |
| `sfx_beam_gain` | 1.0 | the sustained beam-loop hum (runs while abducting — 2026-07-31 ruling) / completion voomp / swipe |
| `sfx_weapon_gain` | 1.0 | gun zap / sniper / torpedo / mine drop / deflect / missile whoosh |
| `sfx_boom_gain` | 1.0 | wreck + missile + mine booms, radial blast, impact ticks |
| `sfx_voice_gain` | 1.0 | the hurt GRUMBLE + special-state glass whirr |
| `sfx_run_window` | **1.8 s** | THE VOOMP RUN (ECONOMY_V2 §11 "musical hoovering"): captures **completing** for the same beam inside this window climb a minor-pentatonic ladder (0/3/5/7/10/12/15/17 semitones), reset on lapse; per-owner. The grab itself is the sustained hum, not a one-shot (2026-07-31) |
| `sfx_unit_size` / `sfx_max_distance` | 12 / 160 | 3D attenuation knee / cull range for positional sounds |
| `sfx_grumble_min_damage` | **4** | wall grazes (1–3 dmg) never trigger the hurt voice |
| Playback | 12 pooled `AudioStreamPlayer3D` + 4 flat, oldest stolen | impact ticks rate-limited 80 ms; grumble 1.4 s |
| Banked sounds SPENT (as reserved) | GRUMBLE (round-6 "sounds like taking damage") = player hurt voice · GLASS WHIRR ("reserved for special states") = shield 1.0 / cloak 0.85 / boost 1.15 activation pitch | hit tick + grumble hang off the ONE `GameState.damage_dealt` signal, per CLAUDE.md |
| Doppler | missile flight whoosh loop (`Sfx.attach_loop`, physics-step tracking) + chase camera listener | the only doppler pair; free otherwise |
| Still open in 6.4 | ambience + music | next change set; sniper charge tick and drone-swarm chatter deliberately unbuilt until the first verdicts land |

## Shell / game flow (2026-07-27 user ask — menu → game → results)
| Value | Start | Notes |
|---|---|---|
| Boot scene | `scenes/ui/main_menu.tscn` | START GAME → `GameState.GAME_SCENE` · QUIT. Drawn with primitives (night sky, stars, oversized moon, one saucer) — no textures, no theme resource |
| Results | `match_result.gd` on the player's UI — **PLAY AGAIN** / **RETURN TO MENU** | freezes the arena (`paused = true`), frees the mouse, hides the fight HUD (it was colliding with the verdict), dims the last frame to 0.86 and leaves it visible. Runs at `PROCESS_MODE_ALWAYS`, which is the whole trick |
| Transitions | `GameState.start_game / play_again / go_to_menu` | each unpauses, frees the mouse and **wipes the match books** (`reset()`) — the scoreboard is keyed on saucer nodes the next scene won't contain |
| **GAMEPAD ON BOTH MENUS** (2026-07-28 user ask) | `scripts/menu_nav.gd`, one node per menu, handed that menu's buttons in order. Left stick (re-arm below 0.35, move above 0.60 — one push, one move) · D-pad / `ui_up`+`ui_down` · `ui_accept` presses · `ui_cancel` = RETURN TO MENU on the results screen · hover focuses, so mouse and pad never disagree | Godot's default UI actions already include the pad, and the viewport's GUI consumes what it handles, so this node **never sees** an event the engine already dealt with — it is a fallback, and the two cannot double-fire. What it actually fixes: **lost focus** (one click on the background and every pad press after it goes nowhere — any nav press now re-grabs), **the left stick** (the defaults lean on the D-pad), and hover/pad disagreement. A hidden menu is deaf — the results screen sits invisible for the whole match and must not eat input while you fly. Buttons on BOTH screens now draw a lit **plate** on the selection, not just a font-colour swap: on a pad the selection is the only cursor there is |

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

### ⚑ HULL VARIETY IS SIDELINED (2026-07-28 user call) — the table above is STATS ONLY now
"All UFOs should share the same shape as the current user UFO. Sideline the UFO variety — **do not delete the backend code, we will rework and re-implement it later.**" So every saucer builds the **classic** hull whatever profile it flies. One flag does it: **`Tuning.saucer_hull_override`** (`"classic"`; set to `""` to restore per-profile silhouettes with no other edit anywhere). `saucer_hulls.gd` is untouched below a one-line diversion at its single chokepoint — all five hull builders are intact and still reachable.

**This is SHAPE only.** Every number in the table above still applies: a Mothership is the same silhouette, 1.3× bigger and 1.4× tougher. Written into `ART_DIRECTION_SPEC_BLUE_WORLD.md` §3.1 as a palette rule too, because it is one there: with one shape, **colour is the only identity channel** and the player is never asked to read two at once.

## The BLUE WORLD palette (ART_DIRECTION_SPEC_BLUE_WORLD.md — a SECOND scheme, not a replacement)
The spec is explicit that it supersedes the §4 night palette *for its own test world only*, so the two can be compared. It lives in `ArtPipeline` as a **mode**, and every arena declares which one it is built in (`ArtPipeline.declare_palette`) in `_enter_tree`, before anything paints itself. Night behaviour is unchanged.
| Value | Start | Notes |
|---|---|---|
| Three colour classes, and nothing crosses over | **world** = one desaturated blue hue, value + silhouette only · **saucers** = whole-body vivid saturated · **pickups** = uniform warm white `#ffe6bf` | that separation is simultaneously the aesthetic and the readability system — they are the same thing (spec §1) |
| Player hues | green (**you**) · yellow · orange · red · pink · purple — `ArtPipeline.BLUE_IDENTITY_COLORS` | **none is blue**: blue is the world, so a blue saucer would camouflage. Nearest player hue is 50° off the world's 220° (measured). The spec offered six candidates for five slots and asked for one to be dropped — this game fields **six** combatants, so all six are used and spec open #1 resolves itself |
| **Saucer paint — THREE MATERIAL CLASSES** (2026-07-29 user ruling) | one hue, three finishes, all scaling off `blue_saucer_emission` **0.45**: **HULL = green metal** — `blue_saucer_metallic` **0.85**, `blue_saucer_roughness` **0.22**, Schlick-GGX specular, emission ×0.55 (the lowest — emission is what survives at range, but too much of it flattens the shading that makes it read as metal) · **DOME = green glass** — alpha `blue_glass_alpha` **0.5**, roughness 0.04, rim 0.85, emission ×0.7, **no outline pass** (an opaque inverted hull behind alpha reads as a smear, and the disc under it still carries the silhouette) · **LIGHTS = green lights** — nose + rim lamps at `blue_light_emission_mult` **3.0**× and albedo 60% toward white | user: *"I want it all green but refined to look more material accurate — the body should look like green metal, the dome green glass, the lights green lights."* It was two classes, and the dome was lumped in with the rim lights because both were authored emissive; `saucer_hulls.gd` now stamps a `part_class` tag on every mesh so the three are separable. **The classic hull's Dome is tagged glass without changing the material it ships with** — night paints from the material and must stay byte-identical, so the blue-only reclassification has to travel out of band. Hue never varies between the three: this is finish and VALUE, which is what keeps the one-colour identity rule intact and the forward tell readable |
| ~~Saucer paint (two classes)~~ | whole hull in the identity hue, **LIT** (roughness 1, specular off) + emissive `blue_saucer_emission` 0.45, inverted-hull outline, **accents (nose/canopy/rim lights) at ×2.6 emission and albedo half-way to white** | **SUPERSEDED 2026-07-29 by the row above.** UNSHADED until 2026-07-28 — user: *"the ufo in the blue world looks too flat; eliminate the flat art element and make the world just low poly 3D."* With no light on it a saucer is its own silhouette and nothing more. It takes the moon now, so dome, rim and underside separate and the hull reads as an object; the emission underneath is what still makes it visible at any distance and feeds the bloom. **The hot accents are load-bearing, not decoration**: a completely flat saucer passed the palette's readability test and failed a different one a render caught at once — you could not tell which way it was pointing, and facing IS the aim. They survive the lighting change because they are a difference in BRIGHTNESS, which shading scales rather than erases |
| Pickup paint | ONE shared **lit** warm-white material at `blue_pickup_emission` 0.60, outlined, on **every** mesh of every abductable | same hue, same brightness, by rule — spec §4 rejects brightness tiers outright; silhouette does all the categorising. Being literally one material is also the cheapest possible answer for ~90 abductables. Lit since 2026-07-28 for the same reason as the saucers: silhouette does the categorising, but a cow still has to look like an object rather than a cow-shaped hole full of light |
| **World shading — LOW-POLY LIT, NOT BANDED** (2026-07-28 user ruling) | in `PALETTE_BLUE`: `toonify` is a no-op (outlines only), `terrain_material()` returns a plain lit `StandardMaterial3D` reading the district vertex colours, and every arena surface is specular-off matte. Ambient raised to `#5261 85` at `blue_ambient_energy` **1.0** | a low-poly mesh lit by one moon shades face by face — the geometry does the work, not a shader, which is what "just low poly 3D" means. **The ambient raise is not cosmetic:** the toon shader GUARANTEED a visible shadow band (lit × 0.55) and real lambert doesn't, so at the old 0.055 every face turned away from the moon went to black. It now lands the shadow side at roughly a third of the lit side. `blue_ambient_energy` is the dial if the world reads washed. **NIGHT (Sector 51, the Crucible) is byte-identical to before — the toon look there is approved and this ruling was about the other world** |
| Bloom | `blue_glow_strength` 0.55 · `blue_glow_bloom` 0.10 · `blue_glow_hdr_threshold` 0.9 · **glow levels 1-2 only** | emissive + a TIGHT bloom is the whole trick (spec §5), and it is one full-screen pass, not per-object cost. Tight because turned up it smears silhouettes into mush and silhouette is what tells a cow from a tractor. **`blue_glow_strength = 0.0` turns it off outright — the first dial to reach for if integrated graphics dips.** NB `Environment.set_glow_level` is 0-indexed (0..6); passing 7 is the `MAX_GLOW_LEVELS` error |
| The moon | one real directional light, and it is **COLD** (`#b9cdea`) | resolves spec open #5. A warm moon would put warm light somewhere other than the loot, and "warm = grabbable" is the third class's entire job |
| Nothing in the world is emissive | no glow strips, no lit kerbs, no lamps | Sector 51 and the Crucible light their scenery with cold blue glow; Kansas deliberately does not, so the only glowing things in the world are the saucers and the loot (spec §4: *the world glows warmest where the loot is*) |

## ARENA 03 — KANSAS FARMLAND (KANSAS_ARENA_SPEC.md; `tests/kansas_test.tscn`)
A drop-in third arena on the same contract as Sector 51 and the Crucible (`ground_height` · static `district_at` · the `arena_obstacle`/`respawn_point` groups · a fed `DistrictRegen` · `free_spawn`), so the test scene is `arena_test.tscn` with one node swapped and any difference you feel is the LEVEL and the PALETTE.
| Value | Start | Notes |
|---|---|---|
| Shape: **CENTER-AND-RING** (spec §2) | open middle to r **92** · cover ring **98 → 206** · four gates on the cardinals, ±11° | the contrast IS the arena: "I need to fight safely" sends you to the ring, "I need the best loot" drags you into the open. Four gates, deliberately few, so entering the middle is a visible committing act |
| Terrain | flat plains: swells of ±1.7u, measured steepest slope **0.10 (≈6°)** | Kansas is flat by spec §3 — the contour is gameplay-irrelevant and exists only so the ground isn't a mathematical plane. The probe bounds this at 0.25, much tighter than the Crucible's 1.1: a hill here would be a bug, not a design choice |
| Cover | 10 farmsteads (barn 18u + paired 30u silos + 16u farmhouse), 2 grain-elevator stacks flanking the east gate (34u bins), 2 water towers, a centre windmill. **Measured min cover clearance 15u vs hover 9** | a cluster is what makes an ambush corner; a lone building is something you fly around. The farmhouse was 13u until the probe called it — cover that only just clears the hover ray looks like it should work and doesn't |
| Everything shorter is **DECOR WITH NO COLLIDER** | fences, hay bales, troughs, crop rows, roofs, the water tower's tank, the windmill's blades | not a shortcut: a 2u fence collider is read as *ground* by the hover ray and would lift saucers onto it. Same rule as the Crucible's fly-under spans |
| Loot geography (spec §6) | 46 points / **92 slots**, held near Sector 51's density on purpose · centre **3.6× denser per unit area** than the ring (44 vs 48 objects over a quarter of the area) | the open middle must be worth crossing for. The probe asserts the ratio stays above 1.8 — if it ever inverts, the arena's central premise is silently gone |
| Districts | `center` (best of both pools) · `barnyard` N (close/area gear, **no sniper**) · `elevators` E (the sniper's home) · `fields` S (pursuit gear, boost, mines) · `yard` W (everything) | the mil/civ/livestock cycle runs **per district**, not globally — the ring sectors only get 4-5 points each, and a global counter left the barnyard with no offensive loot at all (probe-caught) |
| Military yield in farm country | **the National Guard responds to the invasion** — spec §5.1's recommended option 1 | pure farmland has no military hardware, so offensive yield arrives as vehicles that DRIVE IN along the section roads. Keeps the yield taxonomy intact and gives the farm a reason to fight back |
| Diegetic regen entries (spec §5.3) | farmers walk out of **farmhouse/barn doorways** · cows wander in off **pasture gates** · tractors and the Guard drive in along the **section roads** | three entry pools, nearest-match per slot |
| Respawn | **8**, on the eight compass bearings at r 190, margin-relaxed off cover | none is in the middle: you come back at the edge and have to choose to cross, which is the arena's question asked again on every death |
| The section grid | 52u quarter-section road grid · hashed field patchwork · **center-pivot irrigation circles inscribed in the squares** | reads unmistakably as farmland from the air and costs one `length()` per vertex. The gate approaches are painted as fixed-width ROADS, not as the angular wedge structures are kept out of — a ±11° wedge fans to ~70u at the rim and rendered as a searchlight lying on the ground |
| Audit | **`tests/kansas_probe.tscn`** (permanent, arena-only) | asserts the palette declared itself, population + §5 bias, cover clearance vs hover, respawn clearance, plains slope, the centre-density ratio, the open middle staying open, **and that all four gates are actually flyable** — the failure this arena invents. Currently PASS |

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
| **WALLS BARELY HURT (2026-07-28 user ruling)** — `hard_hit_damage` **10 → 1** (45-70° impact) · `crash_impact_damage` **35 → 3** (≥70°) | user: *"flying into walls should do much less damage — only between 1 and 3 hp per wall hit."* Geometry is a SPEED and CONTROL tax now, not a health tax: the crush (`wall_hit_speed_floor` 0.2), the rebound (`hard_hit_bounce` 6) and the tumble are all untouched, so a wall still costs you the fight you were in — it just can't kill you. Saucers do that. **`tumble_wall_kick` was RESCALED 0.09 → 1.6** in the same breath: the crash rock is priced per point of damage, so leaving it alone would have quietly deleted the play-tested wipeout feel along with the damage (same ~5 rad/s out of a perpendicular slam). Ram-into-wall kills still work — the damage ledger keeps the shover's entry |

## Rival brawler AI (1.8, economy-aware full brawl since 3.6)
| Speed 85% of player · accel 40 · turn 140°/s · think 5 Hz · engage 45u / disengage 60u · orbit 14u @ 40°/s, weave ±40% rerolled every ~3.5s · gun range 50u, 12° fire cone, 6° aim error, 0.8s burst / 1.2s rest · ram charge every 7s for 1.2s · fight bouts 7s then back to the economy (re-engage cd 6s; being hit re-provokes) · flee < 30 hp until eating brings it ≥ 70 (food ≥25u clear of the threat) · wander ring 40u | new |
| **3.6 economy + brawl:** spawns UNARMED — slot-gated gun/missiles with real ammo (ItemSlots, fed by the shared beam; ~~infinite ammo~~ dead; planes keep theirs) · missile shot every 3s when loaded · banks a shield from vans, pops it when hit below 90 hp · hunt priority: steal (enemy beam mid-transit ≤ 35u) → food when < 80 hp → weapon when dry → defensive when empty → graze · fights the NEAREST saucer, player or rival — rivals kill each other · whisker avoidance, lookahead 14u (1 ray clear / ≤5 cornered — no pathfinding, backs out when boxed) | the mesa-grind fix + "work the economy" |

## Ground forces (1.9; tanks + jets cut 2026-07-27)
| Shotgunner: grab OR shoot (1 hp) · 5 pellets × 2 dmg, 7° spread · range 18u · every 1.5s | new |

## Boundaries (LIFTED)
| Invisible walls + ceiling · out-of-bounds grace 0.5s · relocate ~1.0s | lift |

## Performance
| 60fps integrated GPU · render only around player · cull rest | see PERFORMANCE.md |
