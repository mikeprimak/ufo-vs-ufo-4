extends Node
## ALL gameplay tuning values, sourced from docs/NUMBERS.md.
## Gameplay scripts read from here — never hard-code these values elsewhere.
## `var` (not const) so values can be tweaked live while tuning feel.
## Sections lifted from the racer donor keep its play-tested numbers unless
## NUMBERS.md overrides them (NUMBERS.md wins).

# ---- Movement (omnidirectional twin-stick, fixed height, NO facing) ----
var max_move_speed := 30.0               # units/s at full stick
var creep_threshold := 0.4               # stick magnitude below this = precise creep
var move_accel := 80.0                   # units/s² — responsive but not instant
var stop_damping := 12.0                 # /s velocity decay at zero input — hover, no drift
var hover_height := 6.0                  # units above terrain — consistent for auto-beam
var terrain_follow_lerp := 5.0           # /s smooth rise/fall over hills
var cosmetic_tilt_max_deg := 15.0        # visual lean into travel; NO functional facing
var hover_bob_amplitude := 0.3           # gentle idle bob, units (cosmetic; contact SFX
var hover_bob_hz := 0.9                  # tempo also rides this — donor call)

# ---- Camera (FIXED orientation — never rotates; angle lifted from racer) ----
var cam_distance := 9.0                  # donor's proven framing distance
var cam_height := 2.5
var cam_lag := 0.15                      # s of positional follow lag (donor value)
var cam_fov := 75.0
var combat_zoom_out := 0.15              # up to +15% pullback when action is dense

# ---- Aim / reticle (LIFTED — the core feel dials, donor values) ----
var reticle_speed_px := 900.0            # most important number in the game; start LOW
var aim_settle_lerp := 12.0              # reticle velocity smoothing/s (kills overshoot)
var aim_response_exponent := 2.0         # stick curve: small tilt = fine aim
var mouse_aim_scale := 1.0               # reticle px per mouse px (before sensitivity)
var reticle_margin_px := 40.0            # reticle can't enter this screen-edge band
var aim_deadzone := 0.15                 # radial, on the stick vector
var aim_sensitivity := 1.0               # player-facing multiplier (settings)
var aim_sensitivity_min := 0.4
var aim_sensitivity_max := 2.0
var near_reticle_t := 0.33               # fraction along aim line (trim to arena needs in 1.2)
var far_reticle_t := 1.0
var far_reticle_size_scale := 0.7
var far_reticle_opacity := 0.6
var aim_line_length := 120.0             # units; shot/aim reach (gun range)
var lock_range := 300.0                  # bracket/missile-lock acquisition — far past gun reach
var lock_radius_px := 55.0               # screen-space bracket trigger
var bracket_tighten_time := 0.15
var tracking_assist := 0.4               # reticle follows fraction of bracketed target motion
var gun_stickiness_bias := 0.15          # assist lean toward bracketed target

# ---- Machine gun (LIFTED; NUMBERS.md values) ----
var gun_damage := 2.0                    # low — reward sustained tracking
var gun_fire_rate := 18.0                # shots/s
var gun_spread_deg := 2.5                # per-shot random cone (half-angle)
var gun_projectile_speed := 220.0        # visible tracers
var gun_start_ammo := 300
var gun_crate_refill := 200
var gun_ammo_cap := 900

# ---- Homing missile (LIFTED; NUMBERS.md values) ----
var missile_damage := 25.0
var missile_speed := 55.0                # slow enough to watch — protect
var missile_turn_rate_deg := 90.0        # dumb enough to miss
var missile_lifetime := 5.0
var missile_start_count := 3
var missile_crate_refill := 2
var missile_cap := 6
var missile_cooldown := 0.6
var missile_retarget_cone_deg := 15.0    # nose-cone half-angle for mid-flight pickup
var missile_retarget_range := 150.0
var missile_retarget_bias := 0.7         # new target must be this fraction of current dist
var missile_retarget_interval := 0.25    # s between cone scans (perf: not per-frame)

# ---- Tractor beam / abduction (the signature verb — automatic, no button) ----
var beam_dwell := 0.6                    # s hovering over a human before the grab; vulnerable window
var carried_cap := 0                     # 0 = uncapped; hoarding risk = drop-on-wreck
var drop_on_wreck_fraction := 0.5        # wrecked UFO spills half its carried humans

# ---- Win / scoring ----
var human_pool_size := 40                # Earth start; tune per arena
var human_respawn_interval := 4.0        # s per respawned human — pool shouldn't starve early
var match_time := 180.0                  # s backstop; match usually ends on pool-empty

# ---- Combatants ----
var rival_count := 5                     # 6 total with the player

# ---- Boost (LIFTED, heat-managed) + shield share one heat gauge ----
var boost_multiplier := 1.6
var heat_gain_per_s := 40.0              # on a 0-100 gauge
var heat_cool_per_s := 25.0
var overheat_threshold := 100.0
var overheat_stall_time := 1.5           # s at reduced speed
var overheat_speed_scale := 0.5
var boost_cam_pullback := 0.25           # camera feedback, donor values
var boost_fov_add_deg := 12.0
var boost_cam_ease := 4.0
var boost_ramp_up := 6.0                 # /s ease of the multiplier upward — quick kick
var boost_ramp_down := 1.5               # /s ease down — boost coasts off (momentum)

# ---- Shield (LIFTED energy bubble) ----
var shield_heat_per_s := 35.0            # a bit cheaper than boost
var shield_reflect_chance := 0.25        # odds a deflected bullet snaps back at the shooter
var shield_reflect_cone_deg := 6.0
var shield_radius := 2.2

# ---- Health / wreck / regen (LIFTED — can't die; all consequences cost TIME) ----
var max_health := 100.0
var crash_anim_time := 1.0               # explosion moment before regen countdown
var regen_downtime := 1.5                # fast + continuous, no fade-to-black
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
var knockback_decay := 3.0               # /s exponential decay of shove velocity
var missile_stagger := 6.0               # units/s impulse on missile hit — never control loss

# ---- Pickups (LIFTED) ----
var infinite_ammo := false               # DEV toggle
var pickup_respawn_s := 6.0
var pickup_trigger_radius := 5.0         # generous grab sphere, units

# ---- Boundaries (pattern LIFTED; arena geometry is new) ----
var oob_grace := 0.5                     # s out of bounds before relocate (NUMBERS.md)
var relocate_time_cost := 1.0            # s to ramp back to full speed after relocate
var relocate_start_speed_scale := 0.25   # rolling start — never a dead stop
