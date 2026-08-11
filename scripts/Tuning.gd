extends Node
## ALL gameplay tuning values, sourced from docs/NUMBERS.md.
## Gameplay scripts read from here — never hard-code these values elsewhere.
## `var` (not const) so values can be tweaked live while tuning feel.
## Sections lifted from the racer donor keep its play-tested numbers unless
## NUMBERS.md overrides them (NUMBERS.md wins).

# ---- Movement (TWIN-STICK, AIMING_SPEC §3: left stick = fwd/back + strafe
# ---- relative to facing; right stick rotates; fixed height, no altitude) ----
var max_move_speed := 20.0               # units/s at full stick, forward/back
var strafe_speed := 20.0                 # FULL speed — circle-strafing is the combat fantasy (§3)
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
# ---- HULL DETAIL (2026-07-31 user model pass — see saucer_hulls.gd) ----
var rim_lamp_count := 24                 # silhouette indicator lamps around the disc's lower outer edge. EVEN, and split A/B into two merged meshes: raise for a tighter belt, but it is geometry — 24 is already 2 draw calls, not 24
var rim_lamp_radius := 0.075             # one lamp's radius. Big enough to read as a dot at range, small enough that the gaps still read
var rim_lamp_flatten := 0.26             # y squash on each lamp (2026-07-31: "flush with the body, like pot lights in a residential ceiling") — 1.0 is the old ball hanging under the rim
var rim_lamp_y := -0.26                  # height of the belt. Tucked up against the skirt's sloped underside so a flattened lamp sits IN the surface, not under it
var landing_light_radius := 0.17         # the four underside lamps — "large landing lights". Squashed to 0.42 of that in height, so a wide lens rather than a ball
var dish_emission := 0.35                # the scanner dish's own emission energy (2026-07-31: "less bright lit and more metallic; still a little lit, but mostly metal"). The rim lamps run 1.6
var flair_beacon_period := 1.6           # s between antenna beacon flashes when the engine is quiet
var flair_beacon_on_s := 0.14            # s each flash lasts — short, like an anti-collision light
var flair_beacon_swell := 1.4            # extra scale on the beacon at a full engine accent (0 = size never changes, only the blink couples)
var flair_dish_spin_deg := 24.0          # °/s the scanner dish sweeps — slow enough to read as scanning, not as spinning
var boost_lamp_blink_hz := 8.0           # alternation rate of the rim belt during star mode (one flip per half-cycle)

# ---- Damage states (2026-08-01, HUD_SPEC §2 — the ship IS the health bar) ----
# Four discrete states off the health FRACTION; each threshold is "at or below".
var damage_light_frac := 0.75            # ≤ this = LIGHT: two landing lights dead + first scorch
var damage_heavy_frac := 0.50            # ≤ this = HEAVY: half the belt dead, beacon dead, ANTENNA BENT, DISH SEIZED + askew, dome cracks, thin smoke
var damage_critical_frac := 0.25         # ≤ this = CRITICAL: dome dark, belt strobing, ANTENNA SNAPPED, DISH DEAD + hanging, heavy smoke, listing flight
var damage_blink_period_s := 1.1         # HEAVY: mean s between the surviving belt's dropout blips
var damage_blink_off_s := 0.12           # HEAVY: mean s each dark blip lasts
var damage_flicker_hz := 11.0            # CRITICAL: base rate of the unstable belt strobe
var damage_flicker_duty := 0.55          # CRITICAL: fraction of each strobe cycle the belt is lit
var damage_mast_bend_deg := 38.0         # HEAVY: how far the antenna mast is knocked over (HUD_SPEC §2's "bent antenna")
var damage_mast_stub := 0.42             # CRITICAL: what fraction of the mast survives once the top snaps off (the beacon ball goes with it)
var damage_dish_askew_deg := 34.0        # HEAVY: extra tilt on the seized scanner dish — a sweep that stopped mid-arc
var damage_dish_droop_deg := 62.0        # CRITICAL: the dish hanging off its post, dead grey
var damage_list_deg := 8.0               # CRITICAL: peak lean of the listing flight (visual only, never yaw)
var damage_list_lerp := 1.6              # /s ease into the list and back out on heal/respawn
var damage_smoke_wisp := 7               # particles in the HEAVY wisp (build-time; potato cap)
var damage_smoke_heavy := 16             # particles in the CRITICAL column
# ---- THE TRAVEL SOUND (2026-07-28, converged BY EAR over eight rounds —
# ---- supersedes the bob-synced hum; see ufo_engine.gd header). Constant
# ---- car-like presence: pulsing deep bed + 252 Hz warble + sparse accents.
# ---- The reference render is travel_mix_v4; retune by EAR via the bench
# ---- (tests/sound_lab.tscn), never by prose. NO pitch coupling to anything.
# ---- BED/WARBLE AT 70/30 — USER VERDICT 2026-08-01 ("i ike the 70-30"), from
# ---- the level-matched A/B/C set rendered by tests/_render_engine_ab.tscn
# ---- after his ask to de-emphasise the low hum and emphasise the medium
# ---- wobble. Supersedes the original 90/10 balance (master 2.55 / bed 0.75 /
# ---- warble 0.052). The recipe underneath is the converged v4, untouched.
var engine_master := 2.59                # overall level into the tanh soft ceiling (recalibrated for 70/30)
var engine_bed_gain := 0.661             # deep hum level within the mix (90/10 value: 0.75)
var engine_bed_pulse := 0.55             # slow-throb depth — the "hum-HUM-hum" (v3: deepened 0.38 → 0.55)
var engine_warble_gain := 0.0905         # the UFO wobble layer (90/10 value: 0.052)
var engine_accent_gain := 1.0            # master on all three accents (v4 set their ratio; halve/boost together)
var engine_pulse_period := 54.0          # s mean between pulse accents (v4: halved occurrence)
var engine_trill_period := 62.0          # s mean between trills
var engine_rise_period := 44.0           # s mean between rises
var engine_accent_jitter := 0.3          # ± fraction randomising every interval — never a tape loop
# ---- THE BOB SWELL (2026-07-28 user ruling, performed on a volume knob: "hold
# ---- it at 20%; as the ufo bobs DOWN raise it to 40%, as it ascends lower it
# ---- back"). The whole travel sound is scaled by this, so the engines audibly
# ---- lean into lifting the saucer as it sinks. LEVEL ONLY — pitch still tracks
# ---- nothing (revs rejected twice); the recipe above is untouched.
var engine_bob_quiet := 0.20             # level at the TOP of the bob (the knob's resting 20%)
var engine_bob_loud := 0.40              # level at the BOTTOM of the bob (the knob's 40%)
# ---- 6.4 EVENT SFX (scripts/sfx.gd — synthesised at boot, no audio files).
# ---- Per-sound balance lives in sfx.gd LEVELS; these are the by-ear dials:
# ---- one master and one gain per family, so "weapons too loud" is one number.
# ⚑ THE PLAYER'S VOLUME KNOB IS SEPARATE FROM THE MIX (7.3 settings, 2026-08-10).
# It is applied to the AudioServer MASTER BUS, not multiplied into the dials
# below, precisely so a player turning the game down can never disturb a
# converged-by-ear recipe: `sfx_master` and `engine_master` are MIX values that
# were settled by listening (the engine's 70/30 especially), and the settings
# screen must not be able to reach them.
var master_volume := 1.0                 # 0-1, player-facing; master bus gain (0 = mute)
var sfx_master := 0.7                    # everything; 0 = silence all event SFX
var sfx_beam_gain := 1.0                 # voomp / gulp / swipe
var sfx_weapon_gain := 1.0               # gun / sniper / torpedo / mine drop / deflect / whoosh
var sfx_boom_gain := 1.0                 # explosions, radial blast, impact ticks
var sfx_voice_gain := 1.0                # the hurt grumble + special-state glass whirr
var sfx_ui_gain := 1.0                   # the shell's voice: match start/end stings + menu cursor and select
var sfx_run_window := 1.8                # s — captures inside this window climb the voomp pitch run
var sfx_beam_pitch_jitter := 0.13         # ± pitch rolled ONCE each time the abduction hum starts (2026-07-31 user ask: a repeated sound reads as monotonous if it is byte-identical every time). NEVER varies within one beam — the roll happens at play(), not per frame
var sfx_unit_size := 12.0                # 3D attenuation knee (bigger = carries further)
var sfx_max_distance := 160.0            # beyond this a positional sound is culled
var sfx_far_distance := 70.0             # beyond this booms/blasts swap to their baked distant variant (rumble, no crack)
var sfx_grumble_min_damage := 4.0        # wall grazes (1-3) don't trigger the hurt voice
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
var cam_beam_zoom_out := 0.0             # OFF (2026-07-27 user call): the beam pullback read as
var cam_beam_blend := 3.0                # SPEEDING UP mid-abduction rather than framing the catch.
                                         # Machinery kept — set this back to 0.35 to restore it.

# ---- Rotation / aim (right stick rotates the saucer, facing IS the aim;
# ---- HORIZONTAL ONLY — there is no vertical aim axis, AIMING_SPEC §3) ----
var turn_rate_deg := 140.0               # full-stick yaw rate — rotating IS aiming
var turn_settle_lerp := 8.0              # /s ease of the turn rate — lower = floatier
var turn_response_exponent := 2.0        # stick curve: small tilt = fine aim
var mouse_turn_deg_per_px := 0.12        # mouse X steers; mouse Y is IGNORED (no vertical aim)
var aim_sensitivity := 1.0               # player-facing multiplier (settings)
var aim_sensitivity_min := 0.4
var aim_sensitivity_max := 2.0
var aim_line_length := 300.0             # units; shot/aim reach (gun range)

# ---- Aim assist (invisible + generous, AIMING_SPEC §4 — carries combat feel:
# ---- no lock-on exists; LOS-broken targets get NO assist, cover is real) ----
var highlight_range := 300.0             # assist-mark detection range (matches gun reach)
var assist_cone_deg := 12.0              # bearing window that picks the assist mark (LOS-gated)
var aim_friction := 0.55                 # steering slows this much while the mark is near the bearing
var aim_friction_angle_deg := 10.0       # bearing window where the friction applies
var bullet_magnetism := 0.45             # fraction of the bearing error corrected at launch...
var bullet_magnet_angle_deg := 12.0      # ...hard-capped at this bend; elevation to the mark is
                                         # AUTOMATIC (tanks below / planes above — no pitch stick)
var bullet_magnet_range := 300.0
var hit_capture_radius := 0.9            # generous hitboxes: player tracers capture near-misses
                                         # within this pad, units (enemies keep honest ballistics)
var assist_max_pitch_deg := 35.0         # a target steeper than this off the horizontal can't take
                                         # the mark — stops ground clutter almost underneath you
                                         # from stealing the assist off the saucer you're shooting
var reticle_elevation_lerp := 14.0       # /s — how fast the crosshair's HEIGHT settles onto where
                                         # the shot will actually land (x is always pure facing)
var missile_point_and_shoot := true      # missiles home the assist mark at launch (weak + LOS-loses)

# ---- Machine gun (LIFTED; since 3.3 a regular SLOT ITEM with real ammo) ----
var gun_damage := 2.0                    # low — reward sustained tracking
var gun_fire_rate := 18.0                # shots/s
var gun_spread_deg := 2.5                # the cone (half-angle) the barrel may wander inside
# 2026-07-28 user call: the scatter was per-shot RANDOM — left, right, left, a
# machine that teleports its barrel. It's a RANDOM WALK now: each shot steps the
# aim a little way from where the LAST shot went, so the stream snakes around
# the cone the way a real gunner's barrel climbs and drifts.
var gun_spread_step := 0.30              # fraction of the cone the barrel may move per shot
var gun_spread_recentre := 0.90          # per-shot pull back toward the middle (<1) — stops it living on the rim
var gun_spread_settle := 5.0             # /s the barrel drifts back to centre once you stop firing
var gun_projectile_speed := 480.0        # visible tracers (user retune: was 220 — much faster/snappier)
# Tracer LOOK (2026-07-27 user call: "larger, thicker, longer laser beams").
# A hot white core inside an additive sheath in the SHOOTER'S identity colour —
# two unshaded meshes per tracer, no lights, no textures (PERFORMANCE.md).
var gun_tracer_length := 7.0             # units of visible beam (was a 2.2 dart)
var gun_tracer_width := 0.30             # the hot core's thickness
var gun_tracer_glow_scale := 2.8         # sheath thickness as a multiple of the core
var gun_muzzle_flash_s := 0.05           # s the muzzle pop lives — one shared billboard per gun
# 2026-07-27 user report: "the bullets are visible through my own ufo — they appear
# in the middle of it and then travel forward". The bolt mesh was CENTRED on the
# spawn point, so half its 7u length sat inside the hull. It now grows FORWARD
# from the spawn point, and the spawn point itself clears the widest saucer.
var gun_muzzle_offset := 2.9             # u ahead of the hull centre where a bolt is born (Mothership rim is 1.82)
var gun_tracer_round := true             # capsule bolts instead of rectangular prisms (user ask —
var gun_tracer_sides := 8                # cost is ~70 extra tris per live bolt, zero extra draw calls)

# ---- Homing missile (LIFTED) — a SLOT ITEM since 3.3.
# ---- 2026-07-27 user call: it is a PHOTON TORPEDO now (TNG). A glowing ball of
# ---- light, and — like the show — they come in PAIRS: one trigger pull launches
# ---- TWO for ONE round of ammo. The first flies the normal lazy pursuit; the
# ---- second peels off wide and swoops back onto the same target. ----
var missile_damage := 25.0
var missile_speed := 55.0                # slow enough to watch — protect
var missile_turn_rate_deg := 90.0        # dumb enough to miss
var missile_lifetime := 6.0              # 55 u/s × 6s ≈ 330u reach — carries to lock-on range
var missile_cooldown := 0.6
var missile_salvo := 1                   # ONE torpedo per pull since H6 (HARVEST_SPEC §11.1 —
                                         # the TNG pair is retired; >1 revives the delayed-tube salvo)
var missile_spread := 1.6                # u the pair are separated by at launch (they leave as two)
# ---- THE SECOND TORPEDO (2026-07-28 user rework: 40° off the nose "looked like
# ---- a faulty gun". It is a SECOND TUBE now, not a shotgun barrel: it leaves a
# ---- beat later, barely off the line, slow, and accelerates as it corrects).
# ---- 2026-07-31 user ruling: it is DELIBERATELY THE WORSE TORPEDO — slower top
# ---- speed, lazier turn — "a player that gets hit by the first should still be
# ---- able to outmanoeuvre the second". Supersedes the 2.0 turn multiplier.
var missile_wild_delay_s := 0.2          # s after its twin before the second tube fires
var missile_wild_launch_min_deg := 5.0   # exit angle off the aim line, low end...
var missile_wild_launch_max_deg := 20.0  # ...and high end — rolled per shot, either side
var missile_wild_swoop_s := 0.15         # s of blind run so the offset line is visible before it corrects
var missile_wild_turn_mult := 0.55       # turns LAZIER than its twin (was 2.0 — the intercept is dodgeable now)
var missile_wild_speed_start := 0.45     # fraction of missile_speed it LEAVES at (a slow, heavy launch)
var missile_wild_speed_max := 0.8        # ...and the ceiling it winds up TO — it never reaches its twin's speed
var missile_wild_speed_up_s := 1.7       # s to wind up to that ceiling as it settles onto the target (2026-07-29: the wind-up IS the correction, so it wants longer to read)
var torpedo_radius := 0.40               # the orb itself — a ball of light, no fins, no body
var torpedo_glow_scale := 2.3            # additive halo around it, as a multiple of the core radius
var missile_retarget_cone_deg := 15.0    # nose-cone half-angle for mid-flight pickup
var missile_retarget_range := 300.0
var missile_retarget_bias := 0.7         # new target must be this fraction of current dist
var missile_retarget_interval := 0.25    # s between cone scans (perf: not per-frame)

# ---- Tractor beam / abduction (brawler pivot, ECONOMY_V2 §1/§4: automatic,
# ---- no button, NO DWELL — triggers over abductables at ANY speed) ----
var beam_capture_radius := 4.0           # horizontal vacuum radius, units — greedy: a strafing run sweeps a swathe (was catch 2.5 under the dwell model)
var beam_transit_time := 1.0             # s from capture to inside the hull — LOAD-BEARING: this is the swipe steal window (3.2), uniform for every object type
# (carried_cap and drop_on_wreck_fraction retired at H5 — the hold cap bounds
# what a saucer carries, and a knockdown spills the WHOLE hold, §7)

# ---- THE HARVEST (2026-08-10 pivot — HARVEST_SPEC.md is the authority) ----
var cargo_hold_cap := 6                  # specimens the hold carries; the cap is what forces the bank run — "bank at 3 or push for 6" (§2)
var bank_radius := 12.0                  # u — the column's horizontal deposit radius; generous, the beam IS what you fly into (§3.2)
var bank_upload_interval := 0.5          # s per specimen leaving the hold — 6 cargo ≈ 3s exposed, the greed curve comes free (§3.3)
var bank_drift_speed := 0.05             # lissajous clock rate — peak ground speed ≈ arena_radius·0.62·0.83·this ≈ 5.7 u/s vs a saucer's 20: always crossable
var bank_altitude := 140.0               # u the column reaches — "from orbit" at any camera angle (the strike's proven number)
var harvest_quota := 20                  # banked specimens that end the match (§6) — the hold-cap:quota ratio is LOAD-BEARING (§15): a full hold is ~a third of the win, so stealing one is worth a fight
var bank_heal_per_specimen := 24.0       # hp per uploaded specimen — banking is the ONLY heal (§4, RULED). THE most important dial in the game. Doubled with the 300 pool (2026-08-10 resilience retune) so the ratio held: a sip = 8% of the bar, a full-hold feast = 144 ≈ half
var notch_count := 3                     # notches in the health bar → notch_count+1 segments (§5, RULED: "three notches... divided into four quarters"). Crossing one = a falter; the last segment at zero = eliminated
var notch_clamp := true                  # §5.3 RULED "notches clamp for now": a hit can never carry past a notch. false = the overflow rule (carry the spill into the next segment, never two notches in one hit) — the fix if the sniper feels robbed in playtest
var cargo_drop_lifetime := 25.0          # s a spilled hold stays grabbable at the crash site (§7) — a brief contested pile, blinking out at the end; the scramble is the payoff
# ---- THE SCIENTIST (H7 — HARVEST_SPEC §8; shape RULED, numbers ASSUMED) ----
var scientist_spawns := 3                # contests per match — a single spawn is a coinflip rolled once; three give the match a pulse and the trailing player a next one to plan for
var scientist_values := [3, 5, 7]        # cargo each is worth, escalating — total ≈ 75% of the quota if you take all three; ONE hold slot each (value concentrates, bulk doesn't)
var scientist_spawn_fracs := [0.25, 0.55, 0.85]  # when in the match each appears (fraction elapsed)
var scientist_guards := 2                # shotgunners ringing the site — a careless grab arrives into the fight weaker (§8)

# ---- Yields + the two item slots (3.3 — ECONOMY_V2 §5/§7: humans/livestock →
# ---- health · military vehicles → offensive · civilian vehicles → defensive;
# ---- RB fires offensive, LB deploys defensive, empty = nothing).
# ---- RANDOM YIELD INTO AN EMPTY SLOT ONLY (2026-08-10 user ruling,
# ---- HARVEST_SPEC §11.4 — the refill half of the 2026-08-01 economy is
# ---- REMOVED): an occupied slot is a LOCKED slot — the beam leaves the
# ---- vehicle parked at any ammo level. Empty your slot to reroll it
# ---- (tractor_beam.gd rolls). Every item still carries ≥2 rounds. ----
var yield_health_human := 15.0           # DORMANT since H1 (humans are cargo, not health) — kept as the revert dial
var yield_health_livestock := 30.0       # DORMANT since H1 — ditto
var item_mg_rounds := 100                # machine-gun grant: ~5.5s of unbroken hosing at 18/s (2026-08-10 retune: was 150)
var item_missile_rounds := 3             # torpedo grant (H6, §11.1): 3 rounds, EXACTLY ONE of them
                                         # the lesser missile — shuffled per grant, never a per-shot roll
var item_defensive_charges := 2          # FALLBACK only since the 2026-08-10 per-item pass — the sidelined
                                         # defensives (decoy / gravity well / plasma trail) still grant this many.
                                         # The five live ones each declare their own count below.

# ---- PER-ITEM MAGAZINES (2026-08-10 user retune — supersedes both the flat
# ---- `item_defensive_charges` 2 and the 2026-08-01 "every item carries ≥2"
# ---- rule). Ammo is how an item is PRICED now, not a uniform floor: the
# ---- swing-the-fight items (shield · turbo · mine · EMP · sniper) are ONE
# ---- use, and the ones you spend to stay in a scrap carry more. Emptying the
# ---- slot is the whole economy (§11.4), so a one-shot item is also the
# ---- fastest reroll you can buy. ----
var item_shield_charges := 1
var item_boost_charges := 1              # "turbo" — star mode
var item_cloak_charges := 2
var item_mine_charges := 1
var item_emp_charges := 1

# ---- ⚡ ITEMS ARE ENERGY-BASED (2026-08-11 user experiment — an A/B MODE
# ---- against the whole pickup economy above, toggled on the MAIN MENU and
# ---- persisted as the "energy_items" setting; ENERGY_ITEMS_SPEC.md).
# ---- One battery, like an EV: FIVE always-available functions — machine gun ·
# ---- photon torpedo · shield · cloak · turbo — all draw from the ONE meter.
# ---- NO vehicle pickups (the beam leaves jeeps/vans parked), no sniper, no
# ---- radial, no mine/EMP/scatter/drones in this mode. Cargo/banking untouched.
# ---- Nothing below is read while the flag is false — the pickup game is
# ---- byte-identical with the toggle off.
var items_energy_based := false          # THE A/B SWITCH — false = the shipping pickup economy
var energy_max := 100.0                  # the battery. One number, both player and rivals
var energy_regen := 4.0                  # /s trickle recharge — a drained battery is ~25s to full
                                         # (⚠ ASSUMED: the user spec says functions drain, not how
                                         # it refills; passive regen is the simplest loop that keeps
                                         # "unlimited use" true. 0 = never refills — the revert dial)
var energy_gun_shot := 0.6               # per round: ~10.8/s at the 18/s rate — a full battery is
                                         # ~9s of unbroken hosing, and an empty one sputters at the
                                         # regen rate instead of going silent
var energy_torpedo_cost := 20.0          # per torpedo — five from a full charge
var energy_shield_drain := 8.0           # /s while the bubble is up (a missile hit still pops it)
var energy_cloak_drain := 5.0            # /s while invisible (firing still breaks it, as ever)
var energy_boost_drain := 12.0           # /s while the turbo is HELD — the thirstiest function
var energy_min_activate := 10.0          # a toggle needs this much to switch ON — stops shield/cloak
                                         # flickering on-off around an empty battery


## THE one id → full-magazine map — BOTH slots since 2026-08-10. The beam's
## grant (offensive and defensive alike) and the HUD's pip denominator read it,
## so a retune can never desync them.
## Unknown/empty id = 1 (the HUD's single-use fallback).
func item_full_ammo(id: String) -> int:
	match id:
		# offensive
		"machine_gun": return item_mg_rounds
		"missile": return item_missile_rounds
		"radial": return item_radial_charges
		"drone_swarm": return item_drone_charges
		"sniper": return item_sniper_rounds
		"scatter": return item_scatter_rounds
		# "mothership" dropped at H2 — the strike is cancelled, it is the bank
		# defensive (the live 5)
		"shield": return item_shield_charges
		"boost": return item_boost_charges
		"mine": return item_mine_charges
		"cloak": return item_cloak_charges
		"emp": return item_emp_charges
		# defensive (SIDELINED — Tuning.legacy_defensives_sidelined); they keep
		# the old flat count so un-sidelining them changes nothing else
		"decoy", "gravity_well", "plasma_trail": return item_defensive_charges
	return 1


## THE RAM CURVE (2026-08-01 user ask: "add ram damage and animations"). `frac`
## is the rammer's speed as a fraction of ITS OWN max, so a slow profile hitting
## flat out still lands a full ram — the test is commitment, not raw velocity.
## Contact below ram_min_speed_frac is a nudge and never reaches here, so the
## curve starts AT the threshold: 0 = you barely qualified, 1 = flat out.
## One function, both bodies (player_ufo and rival_ufo call it) — the flat
## number they each hard-read before was the same value twice by coincidence.
func ram_damage_for(frac: float, boosting: bool) -> float:
	var k: float = clampf((frac - ram_min_speed_frac)
			/ maxf(1.0 - ram_min_speed_frac, 0.001), 0.0, 1.0)
	if boosting:
		return lerpf(boost_ram_damage, boost_ram_damage_max, k)
	return lerpf(ram_damage, ram_damage_max, k)

# ---- Radial blast (4.2 — WEAPONS_SPEC §2.4: the panic button. Instant,
# ---- no aim — damages + propels outward every saucer in the ring; the whole
# ---- skill is WHEN. LOS-gated per target: a wall between you blocks it) ----
var radial_radius := 24.0                # blast reach, units (2026-07-31 round 4: "50% bigger" — was 16)
var radial_damage := 30.0                # per saucer caught AT THE CENTRE — a missile-class hit
var radial_falloff_min := 0.4            # ...falling linearly to this fraction at the rim (round 4: "less damage the further out")
var radial_knockback := 40.0             # outward shove, u/s — a STRONG push (user retune: was 26), the escape half of the weapon
var radial_cooldown := 0.8               # s between charges — both charges can't land in one frame
var item_radial_charges := 2             # per grant (2026-08-10 retune: was 3)
# FX shape (2026-07-27 user call): the VERTICAL half is gone — no shock sphere,
# no spherical debris. What's left is a fat horizontal slab that spreads along
# the ground plane: thicker band, wider reach, deeper vertical bite.
var radial_ring_thickness := 6.0         # vertical scale of the ring tube — the "deeper" read
var radial_ring_reach := 1.15            # ring grows to this fraction past the damage radius (it should over-run the hit)

# ---- Drone swarm (4.2 — WEAPONS_SPEC §2.3: mini-copies of the OWNER's
# ---- saucer that buzz around it chaotically, lase nearby enemies, and die
# ---- to ONE hit, ONE ram, or their own empty magazine (2026-07-24 user
# ---- retune: the ~15s lifetime is DEAD — the shot budget bounds them now).
# ---- Still the most expensive weapon on integrated graphics — the global
# ---- holder cap + the shot budget are the two entity controls) ----
var item_drone_charges := 2              # deploys per grant (2026-08-01 random-yield economy: was 1 — every item carries ≥2)
var drone_count := 4                     # per swarm (§2.3)
var drone_lifetime_s := 6.0              # 2026-07-31 user ruling: drones die 6s after release — a lifetime is
                                         # BACK (partially supersedes the 2026-07-24 "shot budget bounds them"
                                         # call: the budget and fragility still apply, this is just a fourth exit)
var drone_cap := 2                       # GLOBAL owner cap: holding unfired OR flying a live swarm counts; at cap the vehicle yields its machine gun instead
## ⚑ DRONES ARE SIDELINED (H6, HARVEST_SPEC §11.2 — user: "drones are sidelined
## for now. I don't like the current iteration of them and I'm not sure what to
## do"). SIDELINED, NOT DELETED — exactly the saucer_hull_override pattern:
## drone.gd/drone_swarm.gd are untouched, the roll (tractor_beam) just skips the
## swarm while this is true. Flip to false to restore the item wholesale.
var drone_sidelined := true
## The 2026-07-31 defensive experiments leave the pool too (H6 — HARVEST_SPEC
## §11.3's roster is a clean 5/5, and §10.1 gives colours to exactly five
## defensive items). Scripts and saucer nodes stay intact; flip to restore.
## ⚠ ASSUMED from §11.3's arithmetic — flagged for Mike in HANDOFF.
var legacy_defensives_sidelined := true  # decoy / gravity_well / plasma_trail
var drone_scale := 0.22                  # of the owner's Visual (user retune: was 0.35 — smaller)
var drone_shot_budget := 10              # lasers per drone — the 10th shot is its last (replaces the lifetime)
var drone_release_interval := 0.3        # s between drones leaving the hull — they come out the bottom ONE BY ONE
# drone_seek_range DELETED 2026-07-31 (user: "drones should not hover around me,
# they should go hunting") — the hunt has no range cap now, and with no enemy
# alive a drone prowls outward from wherever it is instead of escorting the hull.
var drone_muster_s := 1.2                # s each drone lingers at the owner after release before flowing to its prey (user retune — the send-off should read)
var drone_speed := 18.0                  # u/s cruise cap (user retune — they zipped; slower than a saucer so the flight is WATCHABLE and outrunnable)
var drone_standoff := 10.0               # buzz ring around the HUNTED enemy — inside laser range, outside its ram reach
var drone_wander_radius := 5.0           # buzz distance in owner-escort fallback — chaotic, not a formation
var drone_wander_interval := 1.2         # ~s between each drone re-rolling its buzz point (±50%)
var drone_hover_lift := 2.0              # center of the height jitter above the owner's plane — its own fire passes under
var drone_follow_lerp := 4.0             # /s exponential chase of the buzz point — they trail, not teleport
var drone_laser_range := 30.0            # u — must bring the swarm to bear (damage travels with you)
var drone_laser_damage := 2.0            # per beam, chip-tier
var drone_laser_interval := 0.9          # s per drone between shots (desynced)
var drone_ram_radius := 2.2              # enemy saucer inside this = the drone dies (the ram counter)

# ---- Sniper laser (4.3 — WEAPONS_SPEC §2.5: the commitment test. Tap to
# ---- start, tap to cancel; 3-2-1 while a telegraph beam paints the target
# ---- for everyone to see; fires AUTOMATICALLY at zero — and if the target
# ---- broke the reticle or LOS it fires anyway and MISSES. The zoom charge
# ---- view is the game's ONE approved camera exception) ----
## 2026-07-27 USER REWORK. The scope is now a real scope: a big circle reticle
## with a dot in the middle, everything outside it blacked out, a circular bar
## counting the charge down, and anything inside the circle reads as TARGETED.
## The circle IS the hit test — inside it the shot lands, outside it misses.
## And it no longer deletes you: 33% of a pool, not 100%.
var sniper_damage := 50.0                # 33% of the 150 pool (was 150 = an instant delete)
var sniper_range := 300.0                # aim-line reach, same as the gun
var sniper_charge_s := 2.0               # was 3.0 (user call) — the countdown ring shows it
var sniper_charge_speed_scale := 0.4     # movement while charging (§2.5: full speed too safe, frozen a death sentence)
# ---- ELEVATION IS FREE ON EVERY FORWARD WEAPON (2026-07-28 user ruling: "the
# ---- sniper should flow up/down to meet targets that are not on your exact
# ---- horizontal aim line — the machine gun already does this; all similar
# ---- forward projectile weapons should work like this"). AIMING_SPEC §4 always
# ---- said elevation to the mark is automatic (facing has no vertical axis);
# ---- the sniper was the one weapon testing it as if it were a manual axis.
# ---- HORIZONTAL aim is still the whole skill test — this dial never widens it.
var weapon_elev_cone_deg := 10.0         # half-angle of the vertical window forward weapons reach into
var sniper_hold_cone_deg := 2.0          # THE RETICLE: half-angle of the scope circle; the HUD derives its
                                         # pixel radius from this + the zoom FOV, so what you see is the hit test.
                                         # 2026-07-28 user call: "make the sniper targeted area much smaller,
                                         # about 80% smaller" — 8.0 → 1.6 was 80% off the RADIUS. 2026-07-31
                                         # user call: "make the reticle circle slightly larger" — 1.6 → 2.0.
var sniper_acquire_slack := 1.0          # 2026-07-31 user call: "if a ufo is just a bit inside ur reticle it is
                                         # acquired" — a target counts as IN the circle when its EDGE overlaps it,
                                         # not only its centre. This is the fraction of the hull's angular radius
                                         # credited toward the cone test (1.0 = rim touching rim acquires).
var sniper_zoom_fov := 30.0              # the zoomed forward view (normal cam 75)
var sniper_cam_blend_s := 0.2            # camera transition — fast but visibly HAPPENING to you (§2.5)
var sniper_shot_hold_s := 0.6            # s the ZOOM stays after the shot (2026-07-29 user report: the beam fired while the camera was already blending out, so you never saw your own shot). Control returns instantly; only the camera waits
var sniper_flash_s := 0.4                # s the fired beam is drawn — must outlive nothing, but it has to still be there when you're looking at it
var sniper_zoom_turn_scale := 0.7        # aim rate while zoomed (2026-07-31 user report: "seems to start slow
                                         # when i move left/right" — 0.5 → 0.7, paired with the faster settle below)
var sniper_turn_settle := 20.0           # /s ease of the turn rate WHILE SCOPED (normal turn_settle_lerp is 8) —
                                         # the scope wants the turn to ANSWER, not wind up; this is the "starts
                                         # slow" fix's other half
var sniper_scope_dim := 0.78             # opacity of the blackout outside the scope circle
var item_sniper_rounds := 1              # shots per grant — ONE shot, the purest commitment weapon in the
                                         # game (2026-08-10 retune: back to 1; the ≥2 floor is retired)

# ---- Defensive set (4.4 — WEAPONS_SPEC §3: LB deploys, slot empties on
# ---- deploy (§3.1), vans cycle the whole set. Shield built at 3.3) ----
# SPEED BOOST reworked 2026-07-27 (user call): NOT a mushroom any more — this
# is Mario Kart STAR mode. A long, sustained lift to speed AND handling (accel
# + turn, and turn is aim), and contact hurts for the whole run.
var item_boost_s := 8.0                  # was 3.0 — you get to PLAY with it, not just escape once
var boost_speed_mult := 1.35             # was 1.6 — lower peak, far longer (a sustained edge, not a launch)
var boost_accel_mult := 1.7              # the handling half: you reach that speed and change it much faster
var boost_turn_mult := 1.35              # turn IS aim (§3), so star mode out-aims as well as out-runs
var boost_ram_damage := 30.0             # boosted CONTACT floor, at ram_min_speed_frac (§3.2 — escape or ram, your choice)
var boost_ram_damage_max := 55.0         # ...and at full speed. Star mode keeps its own, harder curve — see ram_damage_for
# ⚑ STAR MODE ALSO MAKES YOUR CATCH UNSTEALABLE (2026-08-01 user ruling: "if I
# have item 'speed boost' on, no one can steal an abduction from me. I can still
# steal from others"). One-way, on purpose: the swipe (WEAPONS_SPEC §4) is the
# signature mechanic and a boosted saucer already out-runs and out-turns
# everyone, so the buff that lets you HOLD loot must not also be the buff that
# lets you take it more easily — that would make one item the whole economy.
# Enforced victim-side in tractor_beam.gd, which is where the steal is resolved.
var mine_pool := 3                       # live mines per owner — a 4th deploy recycles the oldest
# MINE IS A TIMED BOMB NOW (2026-07-31 user rework — supersedes the proximity
# model outright: no arm delay, no trigger radius). Dropped as a glowing ball in
# the owner's identity colour, it PULSES faster and bigger as the fuse burns,
# then explodes at mine_fuse_s with a VISIBLE blast ring out to mine_radius —
# damaging every saucer inside it, the owner included.
var mine_fuse_s := 3.0                   # s from drop to detonation — always, proximity plays no part
var mine_radius := 40.0                  # blast reach (2026-07-31 round 5: "twice as big" — was 20, was 14)
var mine_damage := 40.0                  # AT THE CENTRE — see mine_falloff_min
var mine_falloff_min := 0.25             # ...and this fraction of it at the rim, linear between (round 5: "further from it should hurt less"). Knockback scales the same way
var mine_knockback := 20.0
# CLOAK: A CLOCK **OR** THE FIRST SHOT (2026-07-28 user call, second pass:
# "cloak should not disappear when you take damage. It should last 20 sec, or
# disappear when you first fire."). So the timer is BACK and the damage-reveal is
# gone — which makes it a hiding place you can actually be shot inside of: flying
# through a stream of fire hurts, but it does not switch the lights on. Firing
# still ends it outright (no half-visible beat — `cloak_fire_reveal_s` stays
# deleted); wrecking still ends it.
var cloak_s := 20.0                      # s a cloak lasts if you never pull the trigger
var cloak_self_alpha := 0.18            # PER-SURFACE opacity of your OWN cloaked hull. Low because a
                                         # saucer is ~6 overlapping primitives and the alpha stacks —
                                         # 0.18 per surface renders as a readable ghost (screenshot-tuned)
var decoy_health := 60.0                 # §3.6: absorbs missiles/sniper fire, dies loudly
var decoy_lifetime := 25.0               # then blinks quietly out (no fake death explosion)
var decoy_speed_scale := 0.85            # patrols at rival speed — must read as a live saucer

# ---- 2026-07-31 NEW WEAPONS (user spec — three defensive, two offensive) ----
# GRAVITY WELL (defensive): lobbed ~20 saucer-lengths ahead, stops, and for
# gravity_well_s drags every OTHER saucer + every abductable toward its point
# like a black hole — they aggregate in a ball. The owner is exempt.
var gravity_well_range := 70.0           # u the lob travels before stopping (~20 hull lengths at classic size)
var gravity_well_lob_s := 0.9            # s the ball is in flight (a visible lob, not a teleport)
var gravity_well_s := 5.0                # s the pull runs once parked (2026-07-31 round 3: "a bit longer" — was 3.5)
var gravity_well_radius := 25.0          # u — anything inside is caught in the pull
var gravity_well_pull := 26.0            # UNUSED since the yank landed — the old shove-channel acceleration
# 2026-07-31 round 5 (user: "make the gravity well much stronger — it should yank
# objects to its centre, including UFOs; they should not be able to resist, only
# to change their orientation, but not to pull away until it is over").
var gravity_well_saucer_yank := 30.0     # u/s positional drag on saucers. MUST STAY ABOVE max_move_speed (20) — that inequality IS "cannot resist"
# ...and the props orbit in rather than sliding in (same round: "they should
# gradually orbit the centre; they should spiral inwards, like a real object").
var gravity_well_prop_pull := 5.0        # u/s INWARD on humans/cows/vehicles — slow on purpose (was 14: too fast to complete even a quarter turn)
var gravity_well_orbit := 26.0           # tangential u/s — angular rate is this ÷ radius, so the spin winds UP as they close in
var gravity_well_orbit_max := 3.5        # rad/s ceiling — without it the last two units are a strobe
# PLASMA TRAIL (defensive): a crop-duster cloud out the back of the saucer as it
# flies. ANY saucer inside the cloud takes tick damage — the OWNER INCLUDED
# (2026-07-31 user ruling: "even the user should take damage if they fly
# through plasma cloud" — supersedes the same-day owner-immunity call).
var plasma_emit_s := 5.0                 # s the trail pours out after deploy
var plasma_emit_interval := 0.18         # s between puffs (~28 puffs per deploy — the pool is sized to this)
var plasma_puff_s := 5.0                 # s each puff lives (fade is its last second)
var plasma_puff_radius := 2.8            # u damage radius per puff
var plasma_tick_damage := 5.0            # per tick to a saucer inside the cloud...
var plasma_tick_interval := 0.3          # ...at this cadence (≈17 dps — real pain, not instant delete)
# EMP (defensive): the radial blast's shape with a DISABLE payload instead of
# damage. Every OTHER saucer in radius is shut down — floats, can't move, can't
# shoot — for emp_stun_s; drones in radius fall out of the sky and die.
var emp_radius := 18.0                   # a shade past the radial blast's 16 — it answers the same pressure
var emp_stun_s := 1.5                    # s a struck saucer is dead in the air
# What being shut down LOOKS like (2026-07-31 user spec): "their lights and dome
# light should turn off, so they look grey, and the ufo should tilt to one side
# and sink a few units of vertical height, until the EMP wears off, then it
# should light back up, up to level and flat."
var emp_tilt_deg := 24.0                 # ° the dead craft keels over onto one side (axis rolled per pulse)
var emp_sink := 3.5                      # u of hover height it loses while dead (hover_height is 9)
var emp_droop_lerp := 3.5                # /s ease into the lean+sink and back out of it — a power cut, not a snap
# SCATTER BEAM (offensive): a shotgun of lasers — scatter_count individual
# short-range bolts thrown across a cone in one blast; close range, multi-target.
var scatter_count := 25                  # bolts per blast (user spec: "about 25 lasers")
var scatter_cone_deg := 12.0             # half-angle of the cone they scatter across
var scatter_range := 90.0                # u a bolt reaches (2026-07-31 retunes: 30 → 60 "double" → 90 "50% further")
var scatter_pellet_damage := 3.0         # per bolt that connects (a full point-blank wall is 75)
var scatter_cooldown := 0.45             # s between blasts (2026-07-31 retune: "shorter reload" — was 0.9)
var item_scatter_rounds := 2             # blasts per military-vehicle grant (2026-08-10 retune: was 3)
# MOTHERSHIP STRIKE (offensive): a wide continuous beam from orbit onto the
# point you were aiming at, telegraphed, then it burns for strike_s while
# CREEPING along your aim line — everyone must run from it, you included.
var strike_radius := 10.0                # u — the beam column's damage radius (2026-07-31 retune: "wider" — was 6)
var strike_aim_dist := 50.0              # u AHEAD OF THE HULL the strike lands (round 3 made it a fixed
                                         # close-in drop you walk onto people; round 4 DOUBLED the reach — was 25)
var strike_windup_s := 0.8               # s the target ring glows on the ground before the beam lands (the warning)
var strike_s := 5.0                      # s the beam burns once it lands
var strike_creep := 8.0                  # u/s it crawls along the firer's aim line (round 3: "a bit faster" — was 6)
var strike_tick_damage := 7.0            # per tick standing in it...
var strike_tick_interval := 0.2          # ...at this cadence (35 dps — outrunnable, lethal to campers)
var item_strike_rounds := 2              # call-downs per grant (2026-08-01 random-yield economy: was 1 — every item carries ≥2)

# ---- Abduction swipe (3.2 — WEAPONS_SPEC §4: the signature steal. A saucer
# ---- passing under a mid-transit saucer takes the in-transit catch) ----
var swipe_engage_range := 12.0           # a closing saucer starts its dive-under this far out (anticipation — user retune: the 3u bump-trigger read as a collision)
var swipe_min_closing := 4.0             # u/s the gap must be shrinking to count as an inbound swipe run (parked/drifting saucers never engage)
var swipe_radius := 3.0                  # horizontal distance where the underpass actually takes the loot
var swipe_height_window := 3.0           # vertical band for ENGAGING (terraced saucers aren't in the same space); the diving thief steals from below
var swipe_dive_min_s := 0.9              # dive arc duration is fitted to the pass (2·distance/closing), clamped here...
var swipe_dive_max_s := 2.2              # ...so slow approaches get a long glide and fast runs still trough under the victim
var swipe_dive_depth := 4.5              # units below hover height at the trough of the dive (user retune: was 3.0 — deeper = clearer steal)
var swipe_dive_lerp := 12.0              # /s hover follow during the dive — tracks the arc (terrain_follow_lerp is 3.0)

# ---- Match (THE HARVEST since H3 — quota / wreck the field / time up) ----
var match_time := 180.0                  # s — raised from the 2026-08-01 120s round (Mike 2026-08-10:
                                         # "ya u cn make the match time longer"): 120 can't fit ~3.5
                                         # harvest→bank cycles. First guess; RE-TIME once H5 is playable
                                         # by measuring one real cycle and setting the match to ~4 of them.
                                         # The start card reads this, so it announces the length itself
var respawn_delay := 3.0                 # s wrecked before respawning (was regen_downtime 1.5 — death should sting)
# ---- THE RECOVERY BEAM (2026-08-10 user ruling: "it should not respawn in a
# ---- cut scene… it should be regenerated by a mothership or something and
# ---- transported in a beam to the new respawn"). The arrival is CARVED OUT of
# ---- respawn_delay, never added to it — the downtime is unchanged, the last
# ---- stretch of it is just visible now. Control returns at the bottom of the
# ---- beam, which is also when the saucer becomes targetable again, so the ride
# ---- down is a free moment of safety, not a helpless one. ----
var recovery_beam_s := 1.5               # s of the respawn delay spent riding the beam down (must stay
                                         # under respawn_delay - wreck_tumble_s, or the wreck is still
                                         # tumbling when its replacement forms)
var recovery_beam_height := 70.0         # u above the recovery point the saucer forms at — the column's
                                         # reach. Short of the bank's 140: this is a lift, not a landmark
var recovery_settle_pow := 2.2           # >1 = falls fast, eases into the hover (the beam setting it down)
# ---- THE TWO MATCH BEATS (2026-08-01 — JUICE_SPEC §5's last row, the one row
# ---- on that table with nothing built against it). Both are PRESENTATION ONLY:
# ---- the intro card blocks nothing (the match runs from frame one — a real 3-2-1
# ---- would need a start-lock on the player AND every rival brain, i.e. a new
# ---- gameplay system to announce an existing one), and the results screen's
# ---- buttons are live throughout its animation.
var match_intro_s := 4.2                 # s the start card lives — it counts 3·2·1·GO now (2026-08-01 user
                                         # spec), so it is a real countdown's length rather than a title card's.
                                         # ⚑ the match_start SFX's riser is built to resolve where GO lands
                                         # (match_intro.gd GO) — retune one, retune the other
var match_clock_hold_s := 3.55           # s the match CLOCK is held at full before it starts draining — the
                                         # countdown would otherwise be counting you in to a round already
                                         # underway. Set to where GO lands. Movement and fire are NOT gated
                                         # (see match_intro.gd): everyone spawns unarmed and districts apart
var match_end_anim_s := 1.05             # s for the results screen to assemble (wash → headline → verdict → board → buttons)
# ⚑ THE FINAL COUNTDOWN (2026-08-01 user ask: "game end should have a warning
# 'ten seconds left!' or a timer starts getting bigger or something"). Both,
# because they are the same beat at two intensities and neither works alone: a
# one-shot banner at 10s is gone by the time it matters, and a clock that merely
# swells is easy to miss when you are looking at a saucer. So the LAST TEN
# SECONDS heat and grow the HUD clock continuously, the banner fires once at the
# top of them, and the LAST FIVE get the start card's own 3-2-1 numerals back —
# the same grammar closing the round that opened it.
var match_warn_s := 10.0                 # s left when the warning fires and the clock starts growing
var match_warn_count_s := 5.0            # s left when the big centred numerals take over (≤ match_warn_s)
var match_warn_clock_swell := 0.45       # extra scale on the HUD clock at 0:00 (0.45 = 145% of its normal face)
# ---- ONBOARDING (ROADMAP 7.6 — ONBOARDING_SPEC.md; teach-by-design, NO tutorial)
# Six one-shot lines posted through the H7 event banner at the moment each rule
# first bites. No modal, no gate, no control prompts, and never a second time.
var coach_enabled := true                # false = the game explains nothing, ever
var coach_once_ever := true              # true = once per SAVE (the shipping behaviour: a returning player is
                                         # never narrated). false = once per MATCH — ⚑ THE PLAYTEST SETTING,
                                         # and how to re-see every line without deleting user://save.cfg
var coach_max_per_match := 2             # lessons one match may post (§3) — six teaches exist, but a first
                                         # match that narrates itself is the tutorial this step exists to avoid;
                                         # the rest keep, because they are one-shot EVER, not one-shot per match
var coach_hurt_frac := 0.5               # how far DOWN THE CURRENT SEGMENT "no repairs out here" fires — only for a
                                         # player who has never banked, since banking IS the answer. ⚑ a fraction of
                                         # the SEGMENT's span, not of the bar: damage clamps at the notch (§5.3), so
                                         # health inside a segment never falls below 3/4 of its top and a "half your
                                         # health" threshold could never be reached at all
# KILL CREDIT IS **SHARED** (2026-07-28, third pass — both halves of the unfair
# feeling reported, one rule that answers them together). Whoever a saucer's
# damage ledger says did real work on it gets a kill: the finisher ALWAYS, and
# every other attacker who cleared kill_credit_share of the damage that killed
# it. Nobody's kill is taken away to give to somebody else, in either direction —
# that swap was the whole complaint, twice. Ledger is per-life; an attacker's
# entry expires this long after their last hit, so a chip from a minute ago can
# never buy a kill off a fight it wasn't in. Shove someone into a mesa and the
# terrain credits nobody, but your entry is still on the books, so it scores.
var damage_credit_memory_s := 10.0       # s an attacker's damage stays on the victim's ledger
var kill_credit_share := 0.25            # fraction of the life's damage that earns a NON-finisher the kill too

# ---- Diegetic regen (3.5 mechanism, ABUNDANCE retune 2026-07-24 — user
# ---- playtest ruling: weapons and health PLENTIFUL, spread everywhere; "as
# ---- soon as I use one, there's another". Replacements still WALK/DRIVE IN
# ---- from ~30u out — never pop (§10 stands; §8/§9 scarcity superseded) ----
var regen_human_s := 8.0                 # was 20 — the field stays topped up
var regen_livestock_s := 12.0            # was 30
var regen_civilian_s := 15.0             # was 60
var regen_military_s := 15.0             # was 90 — weapons are everywhere now, by ruling
var regen_jitter := 0.4                  # ± fraction on every interval so refills never come in a wave
var human_walk_speed := 3.0              # u/s — quick entries keep the shelf stocked
var livestock_walk_speed := 2.5
var vehicle_drive_speed := 12.0

# ---- Rival brawler AI (1.8, economy-aware since 3.6 — moderate skill,
# ---- beatable, imperfect on purpose; 5 rivals + the player in arena_test) ----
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
var rival_flee_health := 30.0            # below this → run for humans to eat (no auto-heal since 3.4)...
var rival_recover_health := 70.0         # ...back to hunting once eating brings it here
var rival_wander_radius := 40.0          # loiter ring when no humans are left
var rival_avoid_lookahead := 14.0        # u of forward whisker ray — steer around walls instead of grinding (3.6 nav fix)
var rival_swipe_seek_range := 35.0       # sees an enemy beam mid-transit inside this → flies through it (deliberate steal, 3.6)
var rival_food_health := 80.0            # below this, eating outranks arming on the hunt list
var rival_shield_health := 90.0          # hit while below this with a shield banked → pops it
var rival_missile_interval := 3.0        # s between AI missile shots — dangerous, not a turret
# ---- H8: THE RIVALS PLAY THE HARVEST (HARVEST_SPEC §12) ----
var rival_bank_hurt_frac := 0.45         # below this fraction of the CURRENT segment top, a rival with cargo runs for the bank — banking is the only heal, a rival that never banks simply dies
var rival_bank_clock_s := 25.0           # match seconds left under which any cargo aboard gets run to the column — never die holding score
var rival_bank_defend_range := 25.0      # chased inside this on a bank run → pop whatever the defensive slot holds (§11.5: five answers to "how do I get my cargo home")
var rival_cargo_lust := 0.5              # target weighting: an enemy's sq-distance is divided by (1 + this × cargo aboard) — a 6-hold saucer reads ~half the distance away; what makes the hull tell matter in both directions
var rival_prize_lust := 4.0              # extra cargo-equivalents of lust for the scientist's carrier — the whole lobby knows, including the AI

# ---- Ground forces (1.9 — below-you threats: don't score, threaten farming).
# ---- TANKS and FIGHTER JETS were CUT 2026-07-27 (user call): the only ground
# ---- threat left is the shotgunner, which is an abductable human first and a
# ---- threat second. Nothing in the arena shoots you but other saucers. ----
var shotgunner_pellets := 5              # one volley = a cone of pellets
var shotgunner_pellet_damage := 2.0
var shotgunner_spread_deg := 7.0
var shotgunner_range := 18.0             # close-range threat — hovering low over them is the risk
var shotgunner_fire_interval := 1.5

# ---- Boost camera sell (the heat-boost SYSTEM died at 3.3; these camera
# ---- dials stay pre-wired for the Speed Boost defensive ITEM, 4.4) ----
var boost_cam_pullback := 0.25           # camera feedback, donor values
var boost_fov_add_deg := 12.0
var boost_cam_ease := 4.0

# ---- Shield (a defensive slot ITEM since 3.3 — no gauge, no drain: deployed
# ---- on LB, persists until it eats a missile-class hit) ----
var shield_reflect_chance := 0.75        # odds a deflected bullet snaps back at the shooter (user retune: was 0.25 — shield should punish shooters)
var shield_reflect_cone_deg := 6.0
var shield_radius := 2.2                 # HORIZONTAL radius — clears the widest saucer rim (1.82)
# LOOK (2026-07-28 user call: "punch up the shield visuals, still low-spec — one
# easy one is make it an oval reflecting the ufo shape"). Three unshaded meshes
# total, no shader, no texture, no light: squashed shell + a front-culled inner
# glow + an equator band. See shield_item.gd.
var shield_height_scale := 0.58          # vertical squash — a saucer-shaped bubble, not a beach ball
var shield_spin_deg := 22.0              # °/s lazy counter-rotation of the band vs the shell — it reads as ENERGY
var shield_breath_hz := 0.55             # slow opacity breath so a resting bubble is never a dead decal

# ---- Health (3.4 — NO regeneration of ANY kind: health comes ONLY from
# ---- abducting humans/livestock, ECONOMY_V2 §2; pool generous so fights are
# ---- running battles, not instant kills) ----
var max_health := 300.0                  # DOUBLED 2026-08-10 playtest ("i need to be way more resilient — i am dying
                                         # very quickly at the quarter notches"): the notches split the pool into four
                                         # knockdowns, so the old 150 meant faltering 4x faster than the deathmatch
                                         # died. One dial, symmetric (roster durability multiplies it): a segment is
                                         # 75 hp now — half the old FULL pool per knockdown. Weapon damage untouched
var crash_anim_time := 1.0               # explosion moment before the respawn countdown
var weapon_hit_speed_penalty := 0.12     # decaying penalty SHAPE lifted; re-decide the
var speed_penalty_recovery := 1.2        # effect per system (LIFT_MAP §1 caveat)

# ---- HIT FEEDBACK (2026-07-27 user call: "much more obvious when your shot
# ---- connects — this is a reward moment"). Three layers, all cheap: the
# ---- VICTIM flashes in the attacker's colour, the ATTACKER gets a hitmarker
# ---- on the crosshair, and a health tag appears over anyone you're hurting.
var hit_flash_s := 0.16                  # s the victim's hull flash lives
var hit_flash_scale := 1.45               # flash size at hit_flash_full_damage — "a full ufo sized splatch"
var hit_flash_kill_s := 0.5              # a KILLING blow flashes longer and harder
# THE SPLATCH IS SIZED BY THE HIT (2026-07-31 user spec, and it replaces the red
# screen border outright): "if a purple drone shoots me, it's a small purple
# localized splatch; if purple daddy ufo hits me with a homing missile it's a
# full ufo sized splatch". So the flash scales linearly from min → full over the
# damage number. Anything at or above full damage draws the full splatch.
var hit_flash_min_scale := 0.35          # size of a 0-damage graze — the floor, so chip hits still register
var hit_flash_full_damage := 25.0        # damage that draws the FULL splatch (= missile_damage, deliberately)
var hitmarker_s := 0.22                  # s the crosshair hit tick lives
var hitmarker_kill_s := 0.7              # s the KILL callout lives
# (`damage_screen_flash_s` is DELETED, 2026-07-31: the red screen-edge wash it
# timed is gone — the damage-scaled hull splatch above is the whole tell now.)
var enemy_tag_s := 4.0                   # s an enemy's floating health bar stays up after you hurt it
var enemy_tag_range := 220.0             # u — beyond this the tag is unreadable anyway, so it hides

# ---- JUICE: CAMERA SHAKE + HIT-STOP (2026-08-01, JUICE_SPEC §4.2/§4.3 — the
# ---- two items on that spec's list the game had none of). Both are governed by
# ---- §2, "clarity wins": these numbers are deliberately at the quiet end, and
# ---- the two enable flags are the low-spec/accessibility off switches §7.5 asks
# ---- for. Shake is trauma-based — events ADD trauma, the applied angle is
# ---- trauma SQUARED — so one decay number keeps chip hits as twitches.
var shake_enabled := true                # master off switch (also the "makes me queasy" setting)
var shake_max_deg := 6.0                 # ceiling on the pitch/yaw offset at trauma 1.0 (never reached —
                                         # see the measured ladder below). RESTRAINT LIVES HERE
var shake_decay := 2.4                   # trauma lost per second — a full bump is gone in ~0.4s
var shake_freq := 24.0                   # noise clock speed: a rattle, not a sway
var shake_falloff_range := 90.0          # u — a boom this far away contributes nothing
# The trauma numbers read low because they are SQUARED before they become an
# angle, and because the noise only rarely samples near its own extreme. So they
# were set by MEASURING the result, not by arithmetic — the peak swings below
# came off tests/_probe_juice, which prints the whole ladder in degrees. A graze
# is deliberately almost nothing (the hull splatch already reports chip damage;
# §2 says don't say it twice) and a wreck at your hull is the biggest camera
# move in the game, ~4 times a hit and gone in 0.4s.
var shake_hit_min_trauma := 0.16         # a graze (a 2-damage drone laser) — peaks ~0.05°
var shake_hit_trauma := 0.55             # a full-damage hit taken — peaks ~0.8°
var shake_hit_full_damage := 25.0        # damage that reaches shake_hit_trauma (= hit_flash_full_damage)
var shake_death_trauma := 0.95           # a saucer exploding, AT the wreck — peaks ~2.9°, falls off with range
var shake_boom_trauma := 0.70            # mine / radial blast at the epicentre — peaks ~1.1°
var shake_sniper_trauma := 0.40          # YOUR sniper shot — recoil, the one weapon-fire kick there is (~0.5°)
# HIT-STOP fires on exactly two events (a kill you finished, your own death).
# Real-time, not scaled time, and audio is never time-scaled in Godot, so the
# bang plays at full speed across the frozen frame — that IS the punch.
var hit_stop_enabled := true
var hit_stop_s := 0.09                   # real seconds of freeze — ~5 frames at 60
var hit_stop_scale := 0.05               # Engine.time_scale during it (not 0: a hard 0 can stall audio buses)

# ---- CRASH + WIPEOUT (2026-07-27 user call — the Twisted Metal beat: saucers
# ---- should TUMBLE and FLIP on contact and when they die). VISUAL ONLY while
# ---- alive: the tilt rides the Visual node, never the body's yaw, because
# ---- facing IS the aim (AIMING_SPEC §3) and a rolling aim is unplayable.
# ---- On DEATH the gloves come off: full 3-axis spin, ballistic fall, bounce.
var tumble_ram_kick := 5.5               # rad/s of spin per unit of ram speed fraction
var tumble_hit_kick := 0.055             # rad/s of spin per point of weapon damage
var tumble_wall_kick := 1.6              # rad/s per point of crash damage — walls hit hardest. RESCALED
                                         # 2026-07-28 (0.09 → 1.6) when wall damage went 35 → 3: the rock is
                                         # priced in damage points, so leaving it alone would have quietly
                                         # deleted the crash FEEL along with the crash damage. Same ~5 rad/s
                                         # kick out of a perpendicular slam as the play-tested version.
var tumble_max_deg := 42.0               # hard cap on how far off level a LIVING saucer can be knocked
var tumble_spring := 34.0                # /s² pull back to level — the righting reflex
var tumble_damp := 4.0                   # /s decay of the spin itself
var wreck_tumble_s := 1.2                # s of dead-saucer wipeout BEFORE the explosion (respawn_delay covers it)
var wreck_spin_min_deg := 240.0          # °/s of death spin, per axis, low end...
var wreck_spin_max_deg := 620.0          # ...and high end — rolled per axis, so no two wipeouts match
var wreck_launch_up := 7.0               # u/s of pop the moment it dies — the flip needs air
var wreck_gravity := 26.0                # u/s² pulling the wreck down
var wreck_bounce := 0.4                  # fraction of vertical speed kept on a ground bounce
var wreck_drag := 0.6                    # /s horizontal drag on the tumbling hull

# ---- Saucer roster (PHASE 5 — PROJECT_BRIEF §4: five saucers, STATS ONLY,
# ---- the Mario Kart model, no specials). Every entry is a MULTIPLIER on the
# ---- shared baselines above, so retuning a baseline retunes the whole roster.
# ---- Axes: speed (move+strafe) · accel · turn (= aim speed) · durability
# ---- (max health) · beam_radius (vacuum swathe) · beam_strength (DIVIDES the
# ---- draw-up time — a strong beam lands the voomp sooner, which SHRINKS the
# ---- swipe steal window: beam speed IS swipe safety) · size (visual + hitbox
# ---- — bigger is easier to hit and easier to fly through for the steal) ----
var player_saucer := "classic"           # profile the player flies (select UI is Phase 7; roster_test keys 1-5 cycle it)
# ⚑ HULL VARIETY SIDELINED (2026-07-28 user call: "all ufos should share the
# same shape as the current user ufo; sideline the ufo variety — do NOT delete
# the backend code, we will rework and re-implement it later"). Every saucer
# builds THIS hull whatever profile it flies; set to "" to restore per-profile
# silhouettes. `saucer_hulls.gd` is untouched below its one-line diversion, and
# the stats below still vary per profile — this is SHAPE only.
var saucer_hull_override := "classic"    # "" = per-profile hulls (the sidelined system)
var saucer_profiles := {
	"classic": {"name": "Classic", "speed": 1.0, "accel": 1.0, "turn": 1.0,
			"durability": 1.0, "beam_radius": 1.0, "beam_strength": 1.0, "size": 1.0},
	# slow, tanky, HUGE beam — and the roster's swipe magnet: big hull, weak
	# (slow) beam = the longest, easiest-to-rob transit in the game
	"mothership": {"name": "Mothership", "speed": 0.8, "accel": 0.8, "turn": 0.85,
			"durability": 1.4, "beam_radius": 1.6, "beam_strength": 0.75, "size": 1.3},
	# fast, fragile, small beam — wins by picking fights and leaving them
	"scout": {"name": "Scout", "speed": 1.2, "accel": 1.25, "turn": 1.15,
			"durability": 0.65, "beam_radius": 0.75, "beam_strength": 1.0, "size": 0.8},
	# the duelist: turn rate is aim speed, so this is the gunfighter profile
	"interceptor": {"name": "Interceptor", "speed": 1.05, "accel": 1.1, "turn": 1.3,
			"durability": 0.85, "beam_radius": 0.9, "beam_strength": 1.0, "size": 0.95},
	# the economy character: strong FAST beam (0.67s transit — the safest
	# steal profile), sturdy, slightly under-gunned in speed and aim
	"harvester": {"name": "Harvester", "speed": 0.95, "accel": 1.0, "turn": 0.9,
			"durability": 1.1, "beam_radius": 1.15, "beam_strength": 1.5, "size": 1.05},
}


func saucer_profile(id: String) -> Dictionary:
	return saucer_profiles.get(id, saucer_profiles["classic"])


# ---- Collision / ram (LIFTED three-feel: graze / thud / shove) ----
var hard_hit_angle_deg := 45.0           # steeper than this = thud: speed crushed + rebound
var crash_impact_angle_deg := 70.0       # near-perpendicular — the big-damage tier
# WALLS BARELY HURT (2026-07-28 user ruling: "flying into walls should do much
# less damage — only between 1 and 3 hp per wall hit"). Geometry is a SPEED and
# CONTROL tax now, not a health tax: the crush, the rebound and the tumble are
# all untouched, so a wall still costs you the fight you were in — it just can't
# kill you any more. Saucers do that. NOTE the ram/shove kill still works: the
# damage credit ledger keeps the shover's entry, so slamming someone into a mesa
# still scores even though the mesa itself now deals almost nothing.
var hard_hit_damage := 1.0               # per FRESH 45-70° impact (was 10)
var crash_impact_damage := 3.0           # per FRESH ≥70° impact (was 35); destroy only at zero health
var hard_hit_bounce := 6.0               # units/s rebound along the surface normal
var wall_hit_speed_floor := 0.2          # speed crushed to this ramp floor on a thud
var wall_scrape_speed_loss := 0.08
var scrape_tax_cooldown := 0.3           # s between repeated contact taxes while grinding
var saucer_mass := 1.0                   # equal v1; exposed for future
var ram_knockback := 12.0                # units/s impulse
# ⚑ RAM DAMAGE SCALES WITH THE IMPACT (2026-08-01 user ask: "add ram damage and
# animations"). It was a FLAT 5 for every contact above the threshold, which
# made charging someone strictly worse than shooting them and made a full-speed
# broadside feel identical to a scrape. Now a ram at the threshold is a bump and
# a ram at full speed is a weapon; the curve is in ram_damage_for() below so the
# player and the rival cannot drift apart. Kills still mostly come from the
# wall/ground shove — this just stops the hit itself reading as nothing.
var ram_damage := 8.0                    # at ram_min_speed_frac — the bump floor (was a flat 5)
var ram_damage_max := 24.0               # at FULL speed, the same hit as a heavy weapon round
var ram_wall_damage := 30.0              # to the rammed rival
var ram_cooldown := 0.5                  # s between saucer-bump events
var ram_kill_window := 0.6               # s after a shove in which wall contact = rammed kill
var ram_min_speed_frac := 0.35           # below this fraction of max speed, contact = nudge, not ram
var ram_reaction_frac := 0.5             # rammer's share of the knockback (equal mass v1)
var shake_ram_trauma := 0.45             # camera kick the RAMMER feels landing a full-speed ram (the victim's
                                         # shake already comes off damage_dealt — this is the other half)
var knockback_decay := 3.0               # /s exponential decay of shove velocity
var missile_stagger := 6.0               # units/s impulse on missile hit — never control loss

# ---- BLUE WORLD (ART_DIRECTION_SPEC_BLUE_WORLD.md — the palette scheme the
# ---- Kansas arena is built in; Sector 51 and the Crucible keep the §4 night
# ---- palette, and the two are meant to be compared). Three colour classes:
# ---- world = one desaturated blue hue · saucers = whole-body vivid saturated
# ---- · pickups = uniform warm white. Nothing crosses over. ----
# The blue world is LIT LOW-POLY since 2026-07-28 (user: "it looks too flat —
# eliminate the flat art element"). Unshaded saucers/pickups and the banded
# world/terrain shaders are all off in this palette; these dials now balance
# self-lit glow against the moon that models the shapes.
var blue_ambient_energy := 1.0           # fill on the moon's shadow side — 0 puts every unlit face in black
var blue_saucer_emission := 0.45         # emission UNDER the lighting — enough to bloom, low enough that the moon still shows form. The three saucer classes scale off it: hull ×0.55, glass ×0.7, lights ×blue_light_emission_mult
# The saucer's three MATERIALS (2026-07-29 user ruling — "green metal / green
# glass / green lights"). Hue never varies; these are finish and value only.
var blue_saucer_metallic := 0.85         # hull: metal enough for the moon to strike a highlight off a facet
var blue_saucer_roughness := 0.22        # ...and tight enough that the highlight is a glint, not a sheen. Up = duller paint, down = chrome
var blue_glass_alpha := 0.5              # UNUSED since the dome went opaque (2026-07-31) — kept as the one dial that would bring see-through glass back
# 2026-07-31 user look pass ("more metallic in colour — mostly metal with some of
# the player's theme colour as a tint" / "opaque, but with the look of tinted
# coloured glass"). Both are BLENDS toward the identity hue, so the one-colour
# ruling is intact: nothing else about who owns the craft changed.
var saucer_body_tint := 0.30             # 0 = bare metal (identity unreadable on the body), 1 = the old fully-painted hull
var saucer_glass_tint := 0.62            # how far the dome is pulled toward BLACK — up = darker limo tint, down = a bright coloured cap
var saucer_dome_emission := 0.85         # dome emission as a multiple of blue_saucer_emission (2026-07-31: "make the dome look like it is a bit lit as well"). Was a hard-coded 0.30. Still WELL under the lamps' ×3 — a canopy with something on inside, not a light source. BLUE/REAL only: the NIGHT palette paints the dome from `SaucerHulls._glass()`'s own 0.45, which lands within ~15% of what this dial produces — same look, different pipeline (night paints from materials, blue from the part_class tag)
var blue_light_emission_mult := 3.0      # nose + rim lamps, as a multiple of blue_saucer_emission — these are the only parts meant to read as a light SOURCE
var blue_pickup_emission := 0.60         # pickups read hotter than saucers: they are the warm light in a cold world (also under lighting now)
var blue_glow_strength := 0.0            # the §5 bloom — OFF (2026-07-31 playtest: the F4 A/B convicted glow of the Kansas lag on target hardware; performance beats graphics, user ruling). Was 0.55; >0 restores the full-screen pass
var blue_glow_bloom := 0.10              # keep TIGHT (§5): turned up, everything smears into mush and the silhouettes go, and silhouette is load-bearing here
var blue_glow_hdr_threshold := 0.9       # only the emissive classes (saucers, pickups) clear this — the world never blooms

# ---- POTATO PERFORMANCE (2026-07-31 user doctrine: "performance over graphics,
# ---- the very top priority" — willing to change art/mechanics/design for it.
# ---- The target machine is the dev's iGPU laptop; F3 = metrics, PERFORMANCE.md) ----
var render_scale := 0.60                 # 3D buffer scale, bilinear upscale — the HUD stays crisp (2D is unscaled). F5 cycles it live for A/B; 1.0 = native. 0.70 -> 0.60 on 2026-07-31 (PERFORMANCE_AUDIT item 2): 36% of native pixel work at 1080p instead of 49%
var blue_pickup_outline := false         # the inverted-hull second pass on every abductable mesh — OFF: ~90 pickups drew TWICE for an outline that warm-white-on-dark-blue doesn't need. Night keeps its outlines (that world performs)
# 2026-07-31 USER RULING: "remove the solid black outline effect I have on my UFOs
# and other objects in the env — we added that to add visual pop, but I want to
# revert to simple low poly 3D." One gate over every outline in the game
# (art_pipeline._shared_outline); true restores the whole §3.2 effect unchanged.
# Also the single biggest potato win available: an outlined mesh is DRAWN TWICE.
var outline_enabled := false
var decor_cull_distance := 240.0         # small yard charm (wells, coops) stops rendering past this — 3u props are invisible at that range anyway, so the cull can't be seen happening
var camera_far := 1000.0                 # chase-cam far plane (PERFORMANCE_AUDIT item 5). Engine default is 4000 against a ~905u arena diagonal, so nothing was ever frustum-culled by distance; 1000 still sees corner-to-corner from anywhere. Sky is BG_SKY, unaffected

# ---- DEV toggles (not shipped; convenience for playtesting) ----
var dev_no_bounds := true                # true = turn-back / relocate zones OFF (fly anywhere)
# 2026-07-31 user ask: "remove enemies, and make the pickups infinite" — then
# corrected same day: enemies OFF was meant for the weapons bench ONLY, so
# dev_no_rivals defaults FALSE and weapons4_test simply ships without rivals.
# BOTH ARE OFF AGAIN (2026-07-31 later: "it's set on unlimited ammo right now —
# remove that, that was a dev setting"). The sandbox did its job for the weapons
# rounds; the real abduction economy (spend before you can refill) is the game.
var dev_no_rivals := false               # true = rival saucers remove themselves at spawn — nothing shoots back anywhere
var dev_infinite_items := false          # true = ammo never depletes, deploys don't empty the slot, grants
                                         # REPLACE (fly over any jeep/van to swap — the full-slot lock is off),
                                         # and eaten pickups regrow in ~1s at their spot (diegesis waived)

# ---- Boundaries (pattern LIFTED; arena geometry is new) ----
var arena_radius := 220.0                # playable circle, units — invisible, no ceiling needed
var relocate_inset := 12.0               # put you back this far INSIDE the rim, not on it
var oob_grace := 8.0                     # s out of bounds before relocate (user playtest: 0.5 yanked too fast — give a real chance to turn back)
var relocate_time_cost := 1.0            # s to ramp back to full speed after relocate
var relocate_start_speed_scale := 0.25   # rolling start — never a dead stop

# ---- THE CROWD (2026-08-10, Mike's session ask: "make them walk around so they
# ---- look more realistic… scream and throw their hands in the air and run away")
# The arena carries 80-108 abductables. That number is the whole design
# constraint here: everything below is written so an ambient crowd costs about
# what a field of statues cost, because PERFORMANCE.md's budget did not grow.
# Two levers do the work — walkers past walker_active_range from the camera stop
# thinking entirely (they are background props; nobody can see them), and the
# ground raycast that keeps a walker on the terrain is spread over
# walker_snap_cycle frames instead of running every frame for every walker.
var crowd_walks := true                  # false = the 2026-08-09 behaviour (everyone a statue) — the revert dial
var walker_wander_radius := 7.0          # u a person strays from the spot its slot gave it. Small ON PURPOSE: the district_regen slot table is what spreads loot evenly across the map (2026-07-24 abundance ruling), and a wide wander would silently re-cluster it
var walker_speed := 1.1                  # u/s ambling. Slower than human_walk_speed (3.0) — that one is the diegetic ENTRANCE and wants to be brisk; this is loitering
var walker_pause_min := 1.2              # s standing still between strolls…
var walker_pause_max := 5.0              # …to this. Wide, so a crowd never pulses in unison
var walker_bob_hz := 2.2                 # steps/s of the vertical bob — THE trick that makes a static posed mesh read as walking
var walker_bob_amp := 0.045              # u of that bob. Bigger looks like hopping; this is a footfall
var walker_lean := 0.05                  # rad of roll into the step — sells weight for free
var walker_active_range := 90.0          # u from the camera beyond which a walker freezes solid. Well past the range a person is more than four pixels tall
var walker_snap_cycle := 6               # frames between a walker's ground raycast (staggered per instance, so ~1/6th of the crowd rays on any frame). At walker_speed that is ~2cm of travel between snaps — invisible
var livestock_wander_radius := 5.0       # animals graze in a tighter circle than people walk
var livestock_speed := 0.6               # u/s — a grazing cow barely moves
var livestock_pause_min := 2.5           # …and stands about a lot more than a person does
var livestock_pause_max := 9.0

# ---- THE PANIC (same ask). A beam taking someone is the trigger; everyone
# ---- inside panic_radius freezes, screams, then runs. The freeze is the whole
# ---- reason it reads: a crowd that simply scatters looks like physics, a crowd
# ---- that STOPS DEAD and looks up first looks like it understood what it saw.
var panic_radius := 22.0                 # u from an abduction that panics a bystander
var panic_freeze_s := 0.45               # s of hands-up staring before the legs work
var panic_run_s := 5.0                   # s of running away, then back to wandering
var panic_run_speed := 4.5               # u/s fleeing — faster than the player expects a prop to move, which is the joke
var panic_livestock_speed := 3.4         # u/s stampede
var panic_bob_hz := 4.4                  # the bob doubles when running (same trick, faster feet)
var panic_chatter_chance := 0.3          # chance a panicking BYSTANDER also shouts a line. Not 1.0: twenty people yelling at once is noise, and the abductee's line is the one that must land
var panic_max_voices := 3                # hard cap on bystander lines per abduction, nearest first — the mix's protection against a crowd out-shouting the guns
var abductee_speaks := true              # false = the specimen rides up silently (no line, no scream)

# ---- THE SPEECH BUBBLE (the funny line, on screen). Recorded voice is the
# ---- shipping plan (DECISIONS.md 2026-08-10) but the TEXT ships regardless:
# ---- it is what makes the joke land at 40 units over engine noise, and it is
# ---- what carries every line Mike has not recorded yet.
var speech_bubbles := true               # false = voice only, no text
var speech_bubble_s := 2.0               # s a line stays up (fades over the last third)
var speech_bubble_max := 5               # concurrent labels in the world, oldest retired. Label3D is a mesh per line — five is texture, twenty is a wall
var speech_bubble_size := 0.5            # Label3D font world-size
var speech_bubble_height := 1.95         # u above the specimen's FEET — the label anchors at
                                         # its own centre and ModelLib.HUMAN_HEIGHT is 1.5, so
                                         # anything under ~1.7 lands on the chest and the text
                                         # tangles with the bodies behind it (caught in the
                                         # _shot_crowd look-check, first render)
var speech_bubble_range := 70.0          # u from the camera beyond which a line is not worth a label at all
