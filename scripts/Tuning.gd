extends Node
## ALL gameplay tuning values, sourced from docs/NUMBERS.md.
## Gameplay scripts read from here — never hard-code these values elsewhere.
## `var` (not const) so values can be tweaked live while tuning feel.
## Sections lifted from the racer donor keep its play-tested numbers unless
## NUMBERS.md overrides them (NUMBERS.md wins).

# ---- Movement (omnidirectional twin-stick, fixed height, NO facing) ----
var max_move_speed := 20.0               # units/s at full stick, forward/back (user retune: slower)
var strafe_speed := 16.0                 # slightly under forward
var creep_threshold := 0.4               # stick magnitude below this = precise creep
var move_accel := 50.0                   # units/s² — floaty drift-away starts (user call)
var stop_decel := 50.0                   # units/s² linear ease to rest — smooth, no snap
var hover_height := 9.0                  # units above terrain (user retune: +50%) — consistent for auto-beam
var terrain_follow_lerp := 3.0           # /s — gentle swell over hills (user call)
var hover_bob_amplitude := 0.45          # idle bob, units (user retune; contact SFX
var hover_bob_hz := 0.6                  # tempo also rides this — donor call)
# NOTE: no travel tilt/bank — the saucer stays FLAT (user call, DECISIONS.md).
# The occasional wobble below is the one sanctioned exception (also user call).
var wobble_interval_min := 4.0           # s between wobbles (random in range)
var wobble_interval_max := 9.0
var wobble_amp_deg := 4.0                # peak tilt of a wobble — slight, gentle
var wobble_hz := 1.1                     # wobble oscillation speed
var wobble_decay := 1.4                  # /s exponential settle back to flat
var rim_spin_deg := 35.0                 # °/s lazy rim-light spin (idle personality)
var cam_breath_fov_deg := 0.6            # idle camera FOV breathing, barely-there
var cam_breath_hz := 0.06                # one breath ~17 s; fades out in action

# ---- Camera (follow-behind chase cam, LIFTED — swings behind on turns) ----
var cam_distance := 9.0                  # donor's proven framing distance
var cam_height := 2.5
var cam_lag := 0.12                      # s of positional follow lag (the swing-behind)
var cam_lag_rest := 0.05                 # lag when slow/still — settles WITH the saucer
var cam_pitch_clamp_deg := 55.0          # never fully overhead (gimbal safety)
var cam_fov := 75.0
var cam_clip_margin := 0.4               # camera stops this far in front of blocking geometry
var cam_clip_min_dist := 2.0             # never pulled closer to the saucer than this
var combat_zoom_out := 0.15              # up to +15% pullback when action is dense
var cam_beam_zoom_out := 0.35            # +35% pullback while the beam is engaged, so the human
var cam_beam_blend := 3.0                # under you comes into frame WITHOUT tilting the camera
                                         # (zoom only keeps the player's aim/perspective steady — user call)

# ---- Look / aim (dual-stick: facing = aim, center crosshair) ----
var look_yaw_speed_deg := 90.0           # full-stick turn rate (user retune: slower)
var look_pitch_speed_deg := 60.0
var look_settle_lerp := 8.0              # /s ease of the turn rate — lower = floatier
var look_response_exponent := 2.0        # stick curve: small tilt = fine aim
var mouse_look_deg_per_px := 0.12        # mouse sensitivity (before aim_sensitivity)
var look_pitch_min_deg := -45.0          # down — ground targets live below you
var look_pitch_max_deg := 30.0           # up — planes rise to your height
var aim_sensitivity := 1.0               # player-facing multiplier (settings)
var aim_sensitivity_min := 0.4
var aim_sensitivity_max := 2.0
var aim_line_length := 300.0             # units; shot/aim reach (gun range) — matches lock-on reach

# ---- Target highlight + lock-on (Zelda-style — the combat core) ----
var highlight_range := 300.0             # max 3D distance a target can be locked from
var lock_circle_frac := 0.125            # reticle lock-circle radius as a fraction of viewport height; targets whose SCREEN position falls inside it turn red = lockable (direction-aware — behind you can't lock)
var bracket_tighten_time := 0.15         # highlight bracket animation
var lock_orbit_speed_deg := 60.0         # locked left/right circle-strafe rate
var lock_auto_face_deg := 180.0          # snappy-but-not-instant face rate when locked
var lock_break_range := 450.0            # target too far -> auto-release
var lock_switch_flick := 0.6             # stick magnitude that counts as a switch flick
var lock_switch_rearm := 0.35            # stick must settle below this before the next flick
var lock_switch_dir_dot := 0.5           # candidate must sit roughly in the flick direction
var cam_lock_focus_bias := 0.3           # locked camera looks this far toward the target
var cam_lock_blend := 4.0                # /s ease in/out of the locked framing

# ---- Aim assist (layered so free-fire AND locked-fire feel deadly) ----
var aim_assist_magnetism := 0.25         # look slows over targets (1.4)
var bullet_magnetism := 0.15             # near-misses curve slightly toward the target (1.4)
# Stronger "great QoL" profile used ONLY in dev_no_lock_on mode (manual aim, no
# Z-target) — the assist has to carry the whole combat feel by itself here.
var assist_no_lock_slow := 0.55          # reticle sweeps a target at ~45% speed (sticky-aim friction)
var assist_no_lock_bullet := 0.45        # shots bend generously toward the crosshair target
var assist_no_lock_missile := true       # missiles lock the crosshair-highlighted target (point-and-shoot)

# ---- Machine gun (LIFTED; the DEFAULT weapon — never runs out) ----
var gun_damage := 2.0                    # low — reward sustained tracking
var gun_fire_rate := 18.0                # shots/s
var gun_spread_deg := 2.5                # per-shot random cone (half-angle)
var gun_projectile_speed := 480.0        # visible tracers (user retune: was 220 — much faster/snappier)
var gun_heat_per_shot := 1.2             # the gun's "ammo" IS the energy gauge (~7s of unbroken hosing; bursts are free)

# ---- Homing missile (LIFTED) — now a PICKUP weapon, fired on RT ----
var missile_damage := 25.0
var missile_speed := 55.0                # slow enough to watch — protect
var missile_turn_rate_deg := 90.0        # dumb enough to miss
var missile_lifetime := 6.0              # 55 u/s × 6s ≈ 330u reach — carries to lock-on range
var missile_start_count := 0             # pickup weapon: you start with the gun and nothing else
var missile_crate_refill := 2
var missile_cap := 6
var missile_cooldown := 0.6
var missile_retarget_cone_deg := 15.0    # nose-cone half-angle for mid-flight pickup
var missile_retarget_range := 300.0
var missile_retarget_bias := 0.7         # new target must be this fraction of current dist
var missile_retarget_interval := 0.25    # s between cone scans (perf: not per-frame)

# ---- Tractor beam / abduction (the signature verb — automatic, no button) ----
var beam_dwell := 0.6                    # s hovering over a human before the grab; vulnerable window
var beam_radius := 2.5                   # horizontal catch radius under the saucer, units
var beam_dwell_decay := 2.0              # charge-seconds lost per s when you slip off — forgiving creep
var beam_rise_time := 0.5                # s ramp of the pull — human accelerates up, voomp at the mouth
var carried_cap := 0                     # 0 = uncapped; hoarding risk = drop-on-wreck
var drop_on_wreck_fraction := 0.5        # wrecked UFO spills half its carried humans

# ---- Win / scoring ----
var human_pool_size := 40                # Earth start; the whole match's shared reserve; tune per arena
var human_field_cap := 16                # max humans ON the field at once — the rest are reserve the respawn trickles in
var human_respawn_interval := 4.0        # s per respawned human — pool shouldn't starve early
var match_time := 180.0                  # s backstop; match usually ends on pool-empty

# ---- Combatants ----
var rival_count := 5                     # 6 total with the player

# ---- Rival brawler AI (1.8 — moderate skill, beatable, imperfect on purpose) ----
var rival_speed_scale := 0.85            # of max_move_speed — the player can outrun them
var rival_accel := 40.0                  # units/s² — a little softer than the player
var rival_turn_deg := 140.0              # °/s facing turn (slower than player look)
var rival_think_interval := 0.2          # s between brain ticks (perf: 5 Hz, not per-frame)
var rival_engage_range := 45.0           # player inside this = FIGHT...
var rival_disengage_range := 60.0        # ...outside this = back to hunting (hysteresis)
var rival_orbit_dist := 14.0             # preferred dueling distance
var rival_orbit_deg := 40.0              # °/s strafe around the player while dueling
var rival_gun_range := 50.0
var rival_fire_cone_deg := 12.0          # must roughly face you to shoot
var rival_aim_error_deg := 6.0           # deliberate scatter — misses often (GAME_SPEC §14)
var rival_gun_burst_s := 0.8             # fires in bursts, not a constant hose
var rival_gun_rest_s := 1.2
var rival_ram_interval := 7.0            # s between ram charges while fighting
var rival_ram_charge_s := 1.2            # full-speed lunge duration
var rival_fight_commit_s := 7.0          # fight bout length — then it remembers the score and hunts
var rival_reengage_cd := 6.0             # s after breaking off before proximity alone re-engages
var rival_orbit_jitter := 0.4            # ± fraction of orbit_dist rerolled on each weave
var rival_orbit_flip_s := 3.5            # ~s between orbit reversals/weaves (randomized ±50%)
var rival_flee_health := 30.0            # below this → run...
var rival_recover_health := 70.0         # ...until auto-heal brings it back here
var rival_wander_radius := 40.0          # loiter ring when no humans are left

# ---- Ground forces (1.9 — below-you threats: don't score, threaten farming) ----
var tank_health := 60.0                  # tough — rewards missiles (25) over gun chip
var tank_range := 60.0
var tank_fire_interval := 2.5
var tank_shell_speed := 30.0             # slow enough to SEE coming and dodge
var tank_shell_damage := 15.0
var tank_turret_deg := 60.0              # °/s turret slew — orbiting it outruns the aim
var tank_fire_cone_deg := 8.0            # turret must be this close to on-target to fire
var shotgunner_pellets := 5              # one volley = a cone of pellets
var shotgunner_pellet_damage := 2.0
var shotgunner_spread_deg := 7.0
var shotgunner_range := 18.0             # close-range threat — hovering low over them is the risk
var shotgunner_fire_interval := 1.5
var plane_health := 20.0                 # fragile — dies to a short burst or one missile
var plane_speed := 24.0                  # faster than the player: track it, don't outrun it
var plane_turn_deg := 70.0
var plane_gun_range := 40.0
var plane_fire_cone_deg := 15.0
var plane_overshoot := 25.0              # strafing pass: flies this far past before banking back
var plane_wake_range := 70.0             # parked until a saucer comes this close, then rises

# ---- Boost (LIFTED, heat-managed) + shield share one heat gauge ----
var boost_multiplier := 1.6
var heat_gain_per_s := 40.0              # on a 0-100 gauge
var heat_cool_per_s := 25.0
var overheat_threshold := 150.0          # gauge capacity (user retune: was 100 — the gun shares it now)
var overheat_stall_time := 1.5           # s at reduced speed
var overheat_speed_scale := 0.5
var boost_cam_pullback := 0.25           # camera feedback, donor values
var boost_fov_add_deg := 12.0
var boost_cam_ease := 4.0
var boost_ramp_up := 6.0                 # /s ease of the multiplier upward — quick kick
var boost_ramp_down := 1.5               # /s ease down — boost coasts off (momentum)

# ---- Shield (LIFTED energy bubble) ----
var shield_heat_per_s := 35.0            # a bit cheaper than boost
var shield_reflect_chance := 0.75        # odds a deflected bullet snaps back at the shooter (user retune: was 0.25 — shield should punish shooters)
var shield_reflect_cone_deg := 6.0
var shield_radius := 2.2

# ---- Health / wreck / regen (LIFTED — can't die; all consequences cost TIME) ----
var max_health := 100.0
var crash_anim_time := 1.0               # explosion moment before regen countdown
var regen_downtime := 1.5                # fast + continuous, no fade-to-black
var heal_delay := 3.0                    # s without damage before auto-heal starts (built at 1.6)
var heal_rate := 15.0                    # hp/s once healing
var weapon_hit_speed_penalty := 0.12     # decaying penalty SHAPE lifted; re-decide the
var speed_penalty_recovery := 1.2        # effect per system (LIFT_MAP §1 caveat)

# ---- Collision / ram (LIFTED three-feel: graze / thud / shove) ----
var hard_hit_angle_deg := 45.0           # steeper than this = thud: speed crushed + rebound
var crash_impact_angle_deg := 70.0       # near-perpendicular — the big-damage tier
var hard_hit_damage := 10.0              # per FRESH 45-70° impact
var crash_impact_damage := 35.0          # per FRESH ≥70° impact; destroy only at zero health
var hard_hit_bounce := 6.0               # units/s rebound along the surface normal
var wall_hit_speed_floor := 0.2          # speed crushed to this ramp floor on a thud
var wall_scrape_speed_loss := 0.08
var scrape_tax_cooldown := 0.3           # s between repeated contact taxes while grinding
var saucer_mass := 1.0                   # equal v1; exposed for future
var ram_knockback := 12.0                # units/s impulse
var ram_damage := 5.0                    # direct; kills come from wall/ground shoves
var ram_wall_damage := 30.0              # to the rammed rival
var ram_cooldown := 0.5                  # s between saucer-bump events
var ram_kill_window := 0.6               # s after a shove in which wall contact = rammed kill
var ram_min_speed_frac := 0.35           # below this fraction of max speed, contact = nudge, not ram
var ram_reaction_frac := 0.5             # rammer's share of the knockback (equal mass v1)
var knockback_decay := 3.0               # /s exponential decay of shove velocity
var missile_stagger := 6.0               # units/s impulse on missile hit — never control loss

# ---- DEV toggles (not shipped; convenience for playtesting) ----
var dev_no_bounds := true                # true = turn-back / relocate zones OFF (fly anywhere)
var dev_unlimited_energy := true         # true = gun/shield/boost never drain the heat gauge, never overheat
var dev_no_lock_on := true               # true = NO lock-on; aim is pure manual right-stick + strong aim assist

# ---- Pickups (LIFTED) ----
var infinite_ammo := false               # DEV toggle
var pickup_respawn_s := 6.0
var pickup_trigger_radius := 5.0         # generous grab sphere, units

# ---- Boundaries (pattern LIFTED; arena geometry is new) ----
var arena_radius := 220.0                # playable circle, units — invisible, no ceiling needed
var relocate_inset := 12.0               # put you back this far INSIDE the rim, not on it
var oob_grace := 8.0                     # s out of bounds before relocate (user playtest: 0.5 yanked too fast — give a real chance to turn back)
var relocate_time_cost := 1.0            # s to ramp back to full speed after relocate
var relocate_start_speed_scale := 0.25   # rolling start — never a dead stop
