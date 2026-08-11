# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

> # ⚡ 2026-08-11 — **"ITEMS ARE ENERGY-BASED": the A/B mode is BUILT, unplayed.**
>
> Mike's ask, built same-day: a second item model to playtest against the pickup
> economy — **one EV-style battery, five always-available functions (machine gun ·
> photon torpedo · shield · cloak · turbo), each draining the meter; no vehicle
> pickups, no sniper, no area blast.** Spec: **`ENERGY_ITEMS_SPEC.md`** (root,
> status EXPERIMENT). Decision log has the full implementation rationale.
>
> **The A/B switch: main menu, third entry — `ITEMS: PICKUPS ⇄ ENERGY`** —
> persisted as SaveData `energy_items` → `Tuning.items_energy_based`. Applies to
> the next match. **Toggle off = the pickup game byte-identical.**
>
> Controls in energy mode: LMB/RB gun · **RMB/RT torpedo** · E/LB shield toggle ·
> **Q/X cloak toggle** · **SHIFT/LT turbo (hold)**. The menu hint line rewords
> itself per mode.
>
> Shape (don't fight it, reuse it): the mode lives at the **slot layer** —
> `item_slots`/`rival_slots` answer the old ammo questions from the new
> `EnergySystem` sibling, so engines/beam/rival-brain/coach/HUD run unmodified.
> Every branch is marked ⚡; grep `items_energy_based`.
>
> Green: `tests/_probe_energy.tscn` 20/20 · `shell_probe` 41/41 · crucible smoke.
> Numbers are all first guesses (NUMBERS.md ⚡ table); the refill model (trickle
> regen 4/s) is the biggest 〔ASSUMED〕 — open questions at the spec's end, incl.
> the ⚠ swipe-proof turbo hold.
>
> **PLAYTEST QUEUE (now FOUR):** 7.6 onboarding · the 2026-08-10 four-part
> retune · THE CROWD · **the energy-mode A/B**.

> # 🗓 2026-08-11 — **WHAT COMES AFTER THE HARVEST: a design conversation, no code.**
>
> Mike asked how a 12-mission campaign should be structured, and what brings a
> player back after twenty years. The session produced **two new root specs and two
> new ROADMAP phases. Nothing was built and nothing existing changed.**
>
> | File | What it is | Status |
> |---|---|---|
> | **`CAMPAIGN_SPEC.md`** | the missions, three acts of four | CONVERSATION — one ruling landed |
> | **`DAILY_RUN_SPEC.md`** | the seeded daily run, the global leaderboard, run recording | CONVERSATION — fourth pass |
>
> **Mike's ruling: "campaign is on ramp."** The campaign is not the product — the
> **seeded daily run** is. Five consequences in `CAMPAIGN_SPEC` §1.1: nothing may be
> locked behind the campaign · twelve missions is now under real pressure (an
> on-ramp wants to be short) · Act 3 is a showroom for free-play parameters, not a
> difficulty climax · the last mission ends on a door, not credits · completion is
> no longer the success metric. It does **not** license under-building it.
>
> **The daily run:** one arena, one seed, five minutes, one number. The world is a
> pure function of the UTC date, so **everyone on Earth flies the identical run with
> no server involved** — arithmetic agrees, not infrastructure. Mike then asked for
> a **global leaderboard** (reversing the spec's own §9 rejection, worked through in
> §12) and for the **leader's run to be watchable** (§13).
>
> **The three things a future session must not get wrong:**
>
> 1. **Per-stream RNGs, not one global seed** (§3). A single shared generator's
>    sequence depends on how many times each system has drawn, which depends on
>    play — so a pilot who fires more bullets gets different item rolls. It looks
>    like it works, passes a casual test, and is wrong. `tests/daily_probe.tscn`
>    exists to catch exactly this, because it rots *silently*.
> 2. **Record a tape, not inputs** (§13.1). Input replay needs the deterministic sim
>    `DAILY_RUN_SPEC` §2 explicitly declines to build; a desynced replay is fiction
>    claiming to be evidence. Transforms at 20 Hz can't desync — nothing is running.
> 3. **The seed only reproduces a world within one build** (§5.2). Stamp the build
>    everywhere. **A balance patch invalidates every score ever set** — which is why
>    Phase 10 is gated behind the unplayed playtest batch rather than started now.
>
> ✅ **STEAM CONFIRMED (Mike, 2026-08-11)** — §11 Q7 answered, and it settles three
> problems at once: the leaderboard's hosting/identity/moderation (§12.1), and
> **tape hosting too**, since Steam attaches UGC files to leaderboard entries
> natively. Two consequences to carry forward: GodotSteam ships per-platform
> binaries so **7.7's export step grows**, and **the HTML5 demo gets local bests
> only** — a browser build can't reach Steamworks, and a parallel backend for the
> demo reintroduces every cost §9 rejected.
>
> **Next action is still not code.** Both specs remain conversation status with open
> questions at their ends (twelve missions or eight · best-attempt or first-attempt
> board · the coach reconciliation). And the playtest queue — 7.6 onboarding · the
> four-part retune · THE CROWD — gates everything in Phase 10 regardless.

> # 🛸 2026-08-10 — **THE GAME PIVOTED. READ THIS BEFORE ANYTHING ELSE.**
>
> **The deathmatch is over.** After a long design conversation Mike pivoted the
> game from *timed deathmatch, highest kills wins* to **THE HARVEST** — an
> objective mode where you abduct specimens, carry them in a hold, and bank them
> at a roving mothership. Kills stop being the score and become the best *means*.
>
> **The two documents that matter, and they are self-contained:**
>
> | File | What it is |
> |---|---|
> | **`HARVEST_SPEC.md`** (repo root) | the design authority — every ruling, with the reasoning, and every assumption marked |
> | **`docs/HARVEST_PLAN.md`** | the ordered build: H0 → H9, files touched, acceptance tests, commit + tag per step |
>
> **Where the tree is:**
> ```
> branch  harvest         ← all new work happens here (pushed to origin)
> main    25a7f6a         ← untouched: the deathmatch game
> tag     deathmatch-v1   ← the restore point (pushed)
> ```
> **To abandon the whole direction: `git checkout main`.** Do not merge harvest
> into main until Mike has played it and said so.
>
> **NOTHING IS BUILT YET.** The 2026-08-10 session that produced this wrote the
> specs, tagged the restore point and cut the branch — no gameplay code changed.
> Start at **H0** in the plan (removing the refill mechanic — tiny, independent,
> instantly playable), then H1 onward.
>
> **⚑ Build order is load-bearing, not a suggestion.** H1–H5 are the loop and
> there is a **PLAYTEST GATE after H5**. Rival harvest AI (H8) is the largest
> single cost in the direction and must not be built before the loop has been
> judged with the dumb deathmatch AI still in place.
>
> **⚑ Four open questions are waiting on Mike** (listed at the end of both docs).
> All have assumptions in place per his instruction — *"anything I didn't answer
> just make assumptions for now, I'll correct you later if it matters"* — so none
> of them block, and none is urgent.
>
> **`match_time` is settled: the match may run longer than the 2026-08-01
> 2-minute round** (Mike, 2026-08-10). 180s is the plan's first guess; **re-time
> it once H5 is playable** by measuring one real harvest→bank cycle and setting
> the match to about four of them.
>
> **Everything below this banner describes the deathmatch game** and is history
> where it conflicts. It is still accurate about systems the pivot does not touch
> — controls, aim assist, the swipe, the art pipeline, audio, the shell.

> # 🗺️ IN FLIGHT — LEVEL DESIGN FROM MAP IMAGES (2026-08-10, evening)
>
> **Mike is drawing a map by hand tomorrow (2026-08-11). Pick this up when he says
> the file is ready.** Nothing is built and nothing shipping was touched — this is
> a new authoring pipeline growing alongside the five procedural arena builders,
> all of which keep working untouched.
>
> **The idea:** a colour-keyed PNG *is* the level file — not a picture to be
> interpreted by eye, but a data file parsed exactly. Mike draws a top-down plan
> in a paint program; a builder extrudes it into a playable arena.
>
> | File | What it is |
> |---|---|
> | **`LEVEL_MAP_SPEC.md`** (repo root) | the authoring contract + how-to. **Read it first.** Status DRAFT — the parser does not exist yet |
> | `levels/_template_640.png` | the canvas Mike draws on (guides in pink, ignored by the parser) |
> | `levels/_legend.png` | reference sheet: swatch, hex, meaning, height |
> | `levels/_make_template.py` | generator for those two PNGs — `python levels/_make_template.py`; re-run if the legend changes |
>
> **Contract in one line:** 640×640 PNG, **1 px = 1 world unit**, centre pixel =
> origin, up = north, play area = the 220 px-radius circle. Nine legend colours —
> five ground fills, four building tiers, one ignored pink for guides.
>
> **The insight that makes it work:** building height is COSMETIC. Saucers fly at a
> fixed `hover_height` 9 with no manual altitude, so a building is a wall you go
> *around*, never fly over, and anything clearing ~14 u blocks LOS equally. So the
> four tiers are skyline; the **footprint** is the gameplay, and the plan view Mike
> draws *is* the maze the fight happens in. No hidden third dimension.
>
> **Deliberately NOT drawn** (the builder derives them from the geography):
> abductable spots, item placement, respawn pads, the bank, scientist sites, decor,
> fine contour. That is most of a level's tedium and none of its design, and
> deriving it keeps the MultiMesh draw-call batching intact (PERFORMANCE.md).
> Add a marker colour only when a playtest says a derived thing lands wrong.
>
> **When Mike hands over the PNG:** parse it programmatically (Python + Pillow are
> both available) rather than eyeballing it — exact beats interpreted, and it costs
> about the same. Then write the arena builder that consumes the parse. It must
> satisfy the SAME contract every arena does: `ground_height(x,z)` ·
> `district_at(p)` [static] · groups `arena_obstacle` / `respawn_point` · a
> `DistrictRegen` child fed a slot table · `free_spawn(want)` · `_add_harvest()` ·
> and `ArtPipeline.declare_palette(...)` first thing in `_enter_tree`.
>
> **Told Mike:** draw a ROUGH one first — five minutes, blocky. The first map's job
> is to test whether the legend has the right colours and whether 440 px feels like
> enough room, not to be a good level.
>
> Open questions are listed at the end of `LEVEL_MAP_SPEC.md` (topography as a
> second greyscale PNG? building yaw from oriented bounding boxes? where the legend
> lives so it is never declared twice). None blocks the first map.

> # 🔨 HARVEST BUILD STATE (update this table per step)
>
> | Step | Tag | State |
> |---|---|---|
> | H0 — refill removed, occupied slot locked | `h0-no-refill` | **done — approved** |
> | H1 — cargo hold | `h1-cargo` | **done — approved** |
> | H2 — the bank | `h2-bank` | **done — approved** |
> | H3 — score/heal/win | `h3-score` | **done — approved** |
> | H4 — notched health | `h4-notches` | **done — approved** |
> | H5 — dropped cargo → ⛳ playtest gate | `h5-drops` | **done — approved (gate flight)** |
> | H6 — weapon colours + torpedo shuffle | `h6-colour` | **done — approved** |
> | H7 — the scientist | `h7-scientist` | **done — approved** |
> | H8 — rival harvest AI | `h8-ai` | **done — approved** |
> | H9 — all arenas + spec reconciliation | `h9-shell` | **done — approved. THE PLAN IS COMPLETE AND PLAYTESTED** |
>
> ## 🆕 UNPLAYED SINCE THE APPROVAL (2026-08-10, after the third flight)
>
> Three batches sit on top of the approved build and have **not** been flown:
>
> 1. **7.6 the coach** (onboarding). Set `Tuning.coach_once_ever = false` to see
>    it — it is one-shot and PERSISTED, so a save that has already seen a line
>    will never show it again.
> 2. **Four retunes from Mike's four-part note** (this commit):
>    - **Per-item magazines** — torpedo 3 · MG 100 · sniper 1 · shotgun 2 ·
>      area blast 2 · shield 1 · turbo 1 · cloak 2 · mine 1 · EMP 1.
>      **The "every item carries ≥2" floor is RETIRED**, and
>      `Tuning.item_full_ammo(id)` is now the one map for BOTH slots (the
>      grant and the HUD pip denominator read it). `item_defensive_charges`
>      survives only as the fallback for the three sidelined defensives.
>      ⚠ **Watch for:** whether a one-shot shield/turbo/mine/EMP feels like a
>      real item or like litter. The counter-argument on the page is that
>      §11.4 makes a one-shot the fastest reroll you can buy — that is the
>      thing to feel for.
>    - **The sniper keeps its focus through damage** — the 2026-08-01 interrupt
>      is deleted, not disabled. The charge now ends only on your own trigger,
>      an EMP, the slot emptying, or death.
>    - **The respawn is a recovery beam** (HARVEST_SPEC §5.5) — `Health` gained
>      a `recovering` signal that fires `recovery_beam_s` **1.5 s before**
>      `regenerated`, **carved OUT of the 3 s `respawn_delay`, not added to
>      it**, so a falter costs exactly what it did. The body forms 70 u up
>      inside an identity-coloured column (`scripts/recovery_beam.gd`) and
>      eases down; the camera cuts there via `chase_camera.snap_behind()`.
>      Rivals get the same treatment. ⚠ **Watch for:** whether the ride reads
>      as a beam or as a fall, and whether the camera cut is jarring.
>    - **The bank column stands on the LAND** — it was raycasting and climbing
>      onto rooftops (up to 29 u of float in Kansas). It now samples the
>      arena's `ground_height` at the centre + 8 rim points and takes the
>      lowest, so buildings stand *inside* the light.
>
>    Acceptance: **`tests/_probe_recovery.tscn`** (27 checks — magazines,
>    sniper focus, the beam's timing/landing/cleanup, and the column base
>    against real rooftops). Run it against any arena:
>    `--headless tests/_probe_recovery.tscn -- res://tests/kansas_test.tscn`.
>    PASS on Sector 51 and Kansas; `shell_probe` 41/41; `_probe_coach`,
>    `_probe_cargo`, `_probe_damage`, `_probe_harvest_ai` all still PASS.
>
> 3. **THE CROWD** — the abductables walk, panic and scream (`_probe_crowd`
>    17/17). Mike's ask: *"make them walk around… scream and throw their hands
>    in the air and run away when a UFO [abducts] someone near them."*
>    - **People stroll** around their slot spot, pause, stroll again; **cows
>      graze**; **vehicles stay parked** (ECONOMY_V2 §3.3). Posed static meshes
>      + a step BOB — no rigged animation, no new draw calls.
>    - **A beam taking anyone panics everyone within 22 u**: freeze with hands
>      up (0.45 s) → scream → run away (5 s) → calm down. The **shotgunner
>      never flees** and the **scientist never moves**, both on purpose.
>    - ⚑ **RECORDED VOICE IS NOW A THING IN THIS GAME** — Mike's ruling, the one
>      exception to the synth-only bank. **45 lines in
>      `scripts/abductee_lines.gd`; the recording pack is
>      `audio/voice/README.md`.** Drop `audio/voice/<id>.wav` in, open the
>      editor once, and that line speaks — no code change. Unrecorded lines
>      play a synthesised scream and show their text, so **nothing is blocked
>      and any subset can be recorded in any order**.
>    - ⚠ **Watch for:** whether the wander is too slow/fast to read; whether
>      the labels clutter (`speech_bubble_max` 5, `_s` 2.0); whether three
>      bystander voices per abduction is too many or too few
>      (`panic_max_voices` / `panic_chatter_chance`). Judge the placeholder
>      screams from **sampler slots 26–30 + `crowd_demo.wav`**, and judge them
>      as *"does the field read as a frightened crowd"* — not as *"is that a
>      person"*, which is the entire reason for the recording session.
>    - 🔜 **NOT DONE, deliberately: the mothership risers still fly up as white
>      spheres.** `cargo_hold`'s manifest is `Array[int]` (worth only), so by
>      upload time *what* you abducted is gone. Deferred because
>      `mothership_bank.gd` was open in a concurrent session. **The same change
>      fixes a live bug:** `tractor_beam._on_died` spills every worth-1 entry as
>      `HUMAN_SCENE`, so abduct a cow, take a falter, and a *person* falls out
>      of the wreck.
>
> ## ✅ THE WHOLE HARVEST IS APPROVED (2026-08-10, third flight)
>
> Mike flew the H6–H9 batch and closed the day: **"i tested. this is good."**
> Blanket verdict on the entire mode — the loop (approved at the gate), the
> weapon colours + torpedo shuffle, the scientist, the rival harvest AI, and
> the mode across all five arenas. As always, a later contradicting note is a
> RETUNE, not a reversal.
>
> **Still open after the approval (nothing blocks):**
> - `main` is still the preserved deathmatch — merging `harvest` into it is
>   MIKE'S call to make explicitly; approval to play is not approval to merge.
> - The ⚠ ASSUMED sideline of decoy/gravity well/plasma trail
>   (`Tuning.legacy_defensives_sidelined`) rode in approved — flag it again
>   only if Mike asks where those items went.
> - Re-time `match_time` (180) against a measured harvest→bank cycle; watch
>   whether the 4th notch is ever approached (§6.3).
> - Parked: saucer identity colour · hull variety · drones rework · the
>   mission wrapper (HARVEST_SPEC §14).
>
> ## ⛳ THE GATE CLEARED (2026-08-10, second flight)
>
> First flight: *"i need to be way more resilient — dying very quickly at the
> quarter notches."* → one-dial retune (`max_health` 150 → **300**,
> `bank_heal_per_specimen` 12 → **24** so the heal's bar-fraction held).
> Second flight, on the retune: **"ok tested and good. keep building."** The
> loop (H0–H5) is APPROVED as a blanket verdict; later contradicting notes
> are retunes, not reversals. Building continues H6 → H7 → H8 → H9.
>
> **Still owed from the gate list (carry to the next playtest):** time one
> full harvest→bank cycle and set `match_time` to ~4 of them; watch whether
> the 4th notch is ever approached (§6.3 — if never seen, shorten the bar or
> lengthen the match).
>
> **H6 notes (2026-08-10):** colour answers WHAT now. `ArtPipeline` owns
> `WEAPON_COLORS` + `weapon_color()` / `scatter_color()` — three consumers:
> projectile FX (torpedo red · MG green · sniper purple · scatter rainbow ·
> radial yellow · mine black-with-red, plus the defensive world FX: shield
> blue, boost gold, cloak white, EMP cyan), HUD ammo icons (filled = solid
> weapon colour, spent = hollow same colour; panel frames keep the red/amber
> ROLE colours), and the hull splatch — `take_hit` gained `weapon := ""`,
> `damage_dealt` carries it, `hit_feedback` colours by it (ram falls back to
> rammer identity, terrain stays hot red, scatter cycles the rainbow).
> Torpedo: `missile_salvo` 1 (pair retired, machinery dormant as revive
> path), `item_missile_rounds` 3, **one lesser (wild) missile per grant in a
> random position** — shuffle rolled on the first round of a fresh magazine
> in both launchers; the lesser round's launch thump is pitched down.
> Drones sidelined (`Tuning.drone_sidelined`, §11.2). **⚠ ASSUMED, flag for
> Mike: decoy / gravity well / plasma trail also sidelined**
> (`Tuning.legacy_defensives_sidelined`) to match §11.3's clean 5/5 roster —
> scripts + nodes intact, one flag restores them. Saucer identity colour
> (hull, tractor beam, scoreboard, kill feed) deliberately untouched — §10
> parks it.
>
> **H7 notes (2026-08-10):** the scientist is CARGO, not score (§8's
> load-bearing call). `cargo_hold.gd` carries a per-specimen WORTH manifest
> now — `add(worth)` is ONE specimen, `take_one()` returns its worth (FIFO up
> the beam), `dump()` returns the manifest and the beam spills a worth>1
> entry back out AS a scientist (`scenes/ground/scientist.tscn`, 25s drop
> clock like everything else); `has_prize()` feeds the carrier tell. The bank
> pays `record_bank(s, worth)` and heals `bank_heal_per_specimen × worth`.
> `scripts/scientist_director.gd` (instanced by the arena, fed candidate
> sites like district_regen's slots): 3 spawns at 25/55/85%, worths 3/5/7,
> site UNSEEDED and never repeated back-to-back, 2 shotgunner guards ringed
> around the grab, a WARM beacon column at the site (dies when the scientist
> leaves ~30u), a warm pulsing tell over the carrier's hull, and a banner via
> `match_intro.announce()` (new one-shot event-banner API on the card node —
> "SCIENTIST SPOTTED · TEST RANGE · WORTH 5"). Sector 51 sites: facility
> apron / test range / dry wash / crater rim / north lane.
> `tests/_probe_cargo.tscn` (17 checks) covers the manifest + a forced
> director spawn. No announce STING yet — the banner + beacon carry it;
> flag if it needs audio.
>
> **H8 notes (2026-08-10):** the rivals play the Harvest. `rival_ufo.gd`'s
> brain gains **HARVEST** (default life: steal > arm-when-dry > specimens;
> falls back to the 3.6 need list) and **BANK** (run for the column, group
> "bank"): entered on full hold, on hurt-with-cargo (below
> `rival_bank_hurt_frac` 0.45 of the CURRENT segment top — banking is the
> only heal), or on short clock with cargo (`rival_bank_clock_s` 25).
> Chased on a bank run inside `rival_bank_defend_range` it pops whatever its
> defensive slot holds; the radial panic-button fires on a pursuer in the
> wave. `_nearest_enemy` is CARGO-WEIGHTED (`rival_cargo_lust` 0.5 divides
> sq-distance by 1+lust×cargo; `rival_prize_lust` +4 for the scientist's
> carrier), so loaded saucers get hunted exactly as the hull tell promises.
> FLEE chains into BANK: grab the nearest safe specimen, then run it home.
> Fight engagement/commit/disengage rules are UNTOUCHED (3.6) — fights still
> interrupt harvesting, because killing a loaded rival IS harvesting.
> Acceptance: `tests/_probe_harvest_ai.tscn` loads the real arena headless
> with the player idle and passes when a rival banks.
>
> **H9 notes (2026-08-10):** the Harvest runs in ALL FIVE arenas — each of
> crucible/kansas/farmland/nevada gained `_add_harvest()` (the bank + a
> scientist director whose sites DERIVE from that arena's respawn pads,
> labelled by its `district_at`; Sector 51 keeps its hand-authored sites).
> The kill feed picks an honest verb: **DOWNED** for a falter, **DESTROYED**
> only for an elimination. `shell_probe` grew to 38/38 (exactly one bank per
> loaded arena). ROADMAP gained PHASE 9 — THE HARVEST. Spec reconciliation:
> CLAUDE.md's load-bearing lines rewritten per HARVEST_PLAN's table (the
> Harvest bullet replaces the deathmatch bullet; weapon colours replace the
> one-identity-colour rule; refill removed; splatch = weapon colour), and
> ⚑ Harvest banners added to WEAPONS_SPEC / ABDUCTION_ECONOMY_SPEC_V2 /
> HUD_SPEC / GAME_SPEC. HARVEST_SPEC's status banner now reads BUILT.
>
> **THE PLAN IS COMPLETE (H0–H9).** Next actions belong to Mike: fly the
> H6–H9 batch (weapon colours + torpedo shuffle · the scientist · rival
> harvest AI · the other four arenas), judge, and rule on the open
> questions — most urgently the ⚠ ASSUMED sideline of decoy/gravity
> well/plasma trail. After the verdict: re-time `match_time` against a
> measured harvest→bank cycle, and the parked items (saucer identity colour,
> hull variety, drones rework, mission wrapper).
>
> **H5 notes (2026-08-10):** the spill moved from Health to the beam:
> `tractor_beam._on_died` dumps the WHOLE `CargoHold` (died fires on falters
> AND eliminations since H4, so one connection covers both) and scatters the
> specimens with the existing DROP_RING/begin_drop machinery. `human.gd`
> drops carry `cargo_drop_lifetime` (25s), blink for the last ~1.4s, then
> free; re-abduction clears the clock. The legacy `carried` counter,
> `drop_on_wreck_fraction` and `carried_cap` are DELETED (the hold cap bounds
> carrying now). wreck_test's print rewritten for the notch flow.
>
> **H4 notes (2026-08-10):** `health.gd` owns the notch ladder:
> `notches_broken`/`eliminated`, `segment_top/bottom()` on `_seg_frac()` =
> 1/(notch_count+1), `max_health` stays the ORIGINAL pool. `take_hit` clamps at
> the segment bottom (`notch_clamp`; false = overflow rule, carried via
> `_carry` and taken off the respawn top). `_die` became `_knockdown` — one
> path, two exits: falter (notch++, `faltered` + `died`, respawn at the
> shorter top) or elimination (no respawn ever; `GameState.notify_elimination`
> holds the end ~wreck_tumble_s+1s so the final crash plays, then WRECKED /
> LAST SAUCER). The hold dumps in `_knockdown` for now — H5 moves the spill to
> the beam. Kills credit per KNOCKDOWN (§6.2 — combat pays incrementally).
> `saucer_damage` ladders on `notches_broken` (1:1 states↔segments, one-way
> free; `damage_*_frac` dials dormant). HUD bar: 3 notch ticks, lost quarters
> charred dark-red, denominator shrinks to segment top (HP_PER_TICK ticks
> replaced). `set_max_health` resets the ladder (fresh profile = fresh ship).
> Bodies untouched — the tumble/respawn machinery runs off died/regenerated
> as before, an eliminated corpse just never regens. **`_probe_damage`
> REWRITTEN for notches (44 checks, PASS)**; `_shot_damage` sets
> `notches_broken` directly.
>
> **H3 notes (2026-08-10):** `GameState._scores` IS banked cargo now;
> `score_of()` keeps its name so every consumer followed without rewiring, and
> a new `_kills`/`kills_of()` keeps the tallies for callouts. `record_bank`
> checks the quota (`_end_match("QUOTA")`); `record_kill` fires `kill_scored`
> but no longer moves the board. `rivals_remaining()` duck-types
> `Health.eliminated` (H4 will set it). The bank's `_upload_one` pays
> `record_bank(s,1)` + `heal(bank_heal_per_specimen)` — the ONLY heal.
> HUD: "BANKED n/20 · RIVALS n" line under the clock; intro card says "THE
> HARVEST · BANK 20 TO WIN · 3 MIN"; results board column is BANKED;
> scoreboard tabs sort on banked. SaveData key `"kills"` → `"banked"` (old
> deathmatch bests read as never-flown — different metric, no migration);
> arena_select reads the new key; shell_probe's best-results block updated.
> `match_time` 120 → **180** (RULED longer, value assumed — re-time after H5).
> Screenshot seeds (`_shot_beats`/`_shot_hud`) bank for the board and still
> kill for the feed.
>
> **H2 notes (2026-08-10):** `scripts/mothership_bank.gd` +
> `scenes/arena/mothership_bank.tscn` (group "bank"), instanced by
> `sector51_arena._enter_tree` (Sector 51 only until H9). Column FX lifted from
> the strike (sheath/core/ring, neutral pale `NEUTRAL`, permanent beam_loop hum
> at 0.6 pitch); slow lissajous drift (`bank_drift_speed`, extent 0.62·arena
> radius); per-saucer upload timers — one `take_one()` per
> `bank_upload_interval`, each spawning an additive riser mote that climbs the
> column and fades, `Sfx.voomp(saucer, …)` so a full unload is a rising run.
> Leaving keeps the remainder. Uploads bank NOTHING yet — score + heal is H3.
> The STRIKE ITEM IS CANCELLED: out of `OFFENSIVE_POOL`, out of
> `item_full_ammo`, out of the HUD names/icon router; `mothership_strike.gd`
> and its `_icon_strike` stay as the donor/revive path, and district item
> cycles still park mothership MODELS (dressing + sandbox picker only).
>
> **H1 notes (2026-08-10):** `scripts/cargo_hold.gd` (count/cap/add/take_one/
> dump, `changed` signal) is a sibling of ItemSlots on BOTH saucer scenes.
> `tractor_beam` routes the old health yield to `_cargo.add(1)` — nothing heals
> on abduction any more; `_wants` gates humans/livestock on `has_room()` (full
> hold leaves them parked, decoys grab everything as before). The HUD's big
> bottom-left number is now the CARGO count (`_draw_cargo_block`, "/6 CARGO",
> full-hold throb + "CARGO FULL"); kills left the HUD entirely — the board
> itself changes at H3. The legacy `carried` counter still feeds the old
> drop-on-wreck spill until H5 replaces it. `yield_health_*` dials are dormant,
> kept as the revert path.
>
> **H0 notes (2026-08-10):** `refill_offensive/defensive` and `slot_wants` are
> DELETED from both `item_slots.gd` and `rival_slots.gd` — `slot_free` is the
> beam's pickup gate again (`tractor_beam._wants`). The `slot_free` re-check in
> `_on_abducted` stays: it guards the in-transit race where a swipe hands a
> vehicle to a thief whose slot is full (eaten for nothing — the price of the
> steal). Sandbox (`dev_infinite_items`) behaviour unchanged: beam grabs
> everything, grants replace, vehicles stay a deterministic weapon picker.

> # 🎓 2026-08-10 — **7.6 ONBOARDING BUILT (⏳ UNPLAYED).** The last Phase-7 design step.
>
> **New spec: `ONBOARDING_SPEC.md` (repo root).** New script: `scripts/coach.gd`,
> at `AimSystem/UI/Coach` beside the banner it posts through. New probe:
> `tests/_probe_coach.tscn` (18/18). `shell_probe` is **41/41** — it now checks
> the coach is wired in the REAL player scene on every arena load.
>
> **What it is: six one-shot sentences, and that is the entire teaching surface.**
> The deathmatch honoured `PROJECT_BRIEF` pillar 1 ("no tutorial required") for
> free — shoot the saucer, get a point. THE HARVEST does not: a capped hold, a
> roving bank, banking as the only heal, notch falters that spill everything, and
> an item economy whose central rule is a *refusal*. None of it was ever taught,
> because it was built for the person who designed it.
>
> Each line is posted through `match_intro.announce()` — the H7 event banner —
> the first time its situation arises, and **never shown to that player again**,
> persisted in `user://save.cfg` under `[coach]`:
>
> | id | fires when | line |
> |---|---|---|
> | `first_cargo` | first specimen ever aboard | SPECIMEN ABOARD · SEND IT TO THE MOTHERSHIP |
> | `item_taken` | first item ever fills a slot | WEAPON PICKED UP / DEFENSIVE ITEM PICKED UP |
> | `hold_full` | **EVERY TIME** the hold fills | CARGO HOLD FULL · RETURN TO MOTHERSHIP BEAM |
> | `first_bank` | first specimen ever sent up | SENT TO THE MOTHERSHIP · THE ONLY HEAL IN THE GAME |
> | `hurt_no_heal` | hurt, having never sent any up | SEND ABDUCTED ITEMS TO THE MOTHERSHIP TO HEAL YOUR UFO |
> | `first_falter` | your first knockdown | PERMANENT DAMAGE TAKEN · YOUR CARGO IS LOST |
>
> **⚑ MIKE RULED THE WORDING (2026-08-10), and three of those are LANGUAGE RULES
> that bind the whole game, not just the coach:**
> - **"BANK IT" is not to be used anywhere.** The action is **SEND IT TO THE
>   MOTHERSHIP**, one verb everywhere it is named. **The intro card changed with
>   it** — `THE HARVEST · BANK 20 TO WIN` is now `SEND %d TO THE MOTHERSHIP`,
>   because the card is the first words of the match and the coach's lines are
>   the next ones; two verbs for one action four seconds apart is exactly the
>   confusion 7.6 exists to remove. (The header now steps its face size down to
>   fit, so the longer string is safe on a narrow window.) **⚠ STILL SAYING
>   BANKED, awaiting a call:** the HUD's `BANKED n/20`, the results board column,
>   and the `banked` save key — those are the score NOUN, not the verb.
> - **The item line does not say LOCKED**, it says what you picked up. ⚠ Worth
>   knowing this was a trade: the LOCK rule (an occupied slot refuses loot at any
>   ammo level) is now **unstated**, and it is the one rule in the game that
>   reads as a bug. Smallest fix if it wants it back: a second clause in
>   `coach.gd`'s `ITEM_LINES`.
> - **"NOTCH" is not a player-facing word.** The knockdown line names its costs.
>
> **⚑ THE FULL HOLD IS AN ALERT, NOT A LESSON** (Mike: *"it should say that every
> time your hold is full, not just the very first time"*). It is the only line
> outside the one-shot system: never written to the save, and it does NOT spend
> the per-match lesson cap — one greedy run would otherwise eat a first-timer's
> whole budget of real teaching.
>
> **⚑ HOW TO PLAYTEST IT.** The flags are saved, so a second run teaches nothing.
> Set **`Tuning.coach_once_ever = false`** to make every lesson fire once per
> MATCH instead of once per save — that is the playtest setting. (`SaveData.
> forget_teaching()` is the other way; deleting `user://save.cfg` also drops your
> settings and arena bests.) Note `_probe_coach` calls `forget_teaching()` on the
> way out, so running it clears the flags on this machine too.
>
> **Dials:** `coach_enabled` · `coach_once_ever` · `coach_max_per_match` (2 —
> six lessons exist, but a first match that narrates itself is the tutorial this
> step avoids; a withheld lesson is NOT marked taught, so it keeps for next time)
> · `coach_hurt_frac`.
>
> **A bug the build found and fixed:** "below half your health" is UNREACHABLE.
> Damage clamps at the notch, so health inside a segment only ever falls from its
> top to 3/4 of it — `coach_hurt_frac` is a fraction of the SEGMENT's span. Worth
> remembering for any future rule phrased as a fraction of the bar.
>
> **Deliberately NOT built** (flagged, not forgotten): **HARVEST_SPEC §9's leader
> hull marker** — *"the match leader carries a marker on the hull"* 〔ASSUMED,
> proposed and unopposed〕 — was never built and is the natural next step; it is
> legibility, not onboarding (veterans ask "who do I stop" too), and the
> scientist's carrier tell is the pattern to copy. And **a pause menu**:
> `player_ufo.gd:252` still reads *"until a real pause menu exists, Esc frees the
> mouse"* — a 7.7 shipping gap.
>
> **Also struck:** the arena intro text still said rivals *"run the dumb
> deathmatch brain until H8 and never bank"*, three steps after H8 taught them to.

> # 📒 SESSION INDEX — 2026-08-10 (one sitting, six commits)
>
> Everything below in one list, newest last. Each item has its own banner further down and its own DECISIONS entry.
>
> | # | Commit | What | State |
> |---|---|---|---|
> | 1 | `1e7d6df` | **The repo got a remote** — private `github.com/mikeprimak/ufo-vs-ufo-4`. main + all 39 tags + the parked `ship-as-hud` branch pushed. Closes a deferral open since 2026-07-31 | done |
> | 2 | `f89f29d` | **"played. all approved"** — the playtest queue emptied; asked directly, Mike also closed the SOUND fork, which finishes ROADMAP 6.4 and retires both alternatives (organic demos, real foley) | done |
> | 3 | `f89f29d` | **A false caveat struck** — "the dev box is not the target laptop" was never true. One machine, and it IS the potato. Every audit number was always on-target | correction |
> | 4 | `4fa6f77` | **7.3 SETTINGS** — volume · aim sensitivity · screen shake · render scale · fullscreen. `SaveData` became real (ConfigFile; Tuning owns defaults, file holds overrides) | ⏳ unplayed |
> | 5 | `1e96259` | **7.4 SAVE** — best kills per arena, written at match end, shown as a results badge and on arena select | ⏳ unplayed |
> | 6 | `50c16b1` | **7.5 PERFORMANCE** — measured, changed nothing. Found every past number was vsync-capped; game runs at 6.6-8.4 ms/frame (~2x headroom); audit tracker fully closed | done |
>
> **Two things I got wrong mid-session and corrected in place, both worth knowing about:** I reported a performance REGRESSION that did not exist (the old baseline number doesn't reproduce — see the 7.5 banner), and I built a first-use stall probe that was measuring machine noise and deleted it rather than keep a tool that lies.
>
> **Where the project stands: Phases 0-6 complete, Phase 7 has ONE step left (7.6 onboarding), then 7.7 ship.** Unplayed: 7.3 and 7.4.
>
> *(Superseded later the same day: PHASE 9 — THE HARVEST was built and approved in full, and **7.6 onboarding is now built too** — see the banners above. **Phase 7's only remaining step is 7.7 SHIP.**)*

---

> # ✅ 2026-08-10 — **THE PLAYTEST QUEUE IS EMPTY. "played. all approved."**
>
> Mike flew the `3da0f02` bundle and everything behind it. **Approved: the four damage states · the eight-note batch (sniper interrupt, final-10s countdown, results polish, centred start card, swipe-proof star mode, ram damage + FX, the antenna ball, UFOs-only targeting) · HUD round 3 · the SFX punch-up bank · the RANDOM YIELD + REFILL economy.** Asked specifically about sound, he closed that fork too (below). **Nothing is pending a verdict. There is no unplayed work in this tree.**
>
> **⚑ Read this the way the 2026-08-01 banner asks to be read: it is BLANKET, not item-by-item.** Nothing was singled out for praise. A later note contradicting any one of these is a normal retune, not the reversal of a considered verdict — do **not** cite this as "Mike specifically approved X".
>
> **⚑ The ONE thing this does NOT settle: the economy is still Mike's own "temporary".** He approved it *in play*, but his ruling shipped with *"mark this as a temporary test, we may change the ammo system yet again"* — a passing trial, not a permanent design. Keep the ⚠ ON TRIAL flags in ECONOMY §7 / NUMBERS / CLAUDE.md standing; don't defend it as settled.
>
> **🔧 A STANDING CAVEAT WAS FALSE ALL ALONG — CORRECTED 2026-08-10 (Mike: "the dev machine is the shitty laptop. same box").** Months of notes hedged that "the dev box is not the target laptop". **It is.** There is one machine, and it is the potato. Therefore **every measurement in `PERFORMANCE_AUDIT.md` is already an on-target measurement**, and `render_scale` **0.60 is measured, approved and shipping** — audit item 2 needs nothing further. Historical banners further down this file still contain the old hedge; they are the record of what was believed at the time, not a live caveat. **Do not re-raise "needs an A/B on the real laptop" for anything already benched.**
>
> Also closed this session: **the repo now has a private remote** (banner below), and **7.3 SETTINGS is built** (banner immediately below).

---

## ⚑ CURRENT (2026-08-10) — **ROADMAP 7.5: THE PERFORMANCE PASS — TARGET MET WITH ~2x HEADROOM, AND THE INSTRUMENT WAS THE PROBLEM**

No gameplay or art changed. This pass measured, and what it found was that **every performance number this project has ever recorded was taken through a capped instrument.**

### The finding
**VSYNC WAS ON FOR EVERY MEASUREMENT.** Capped, a frame cheaper than the budget reads as exactly 16.7 ms — so *any* optimisation cheaper than the cap measures as **zero** — and a frame that misses the deadline waits for the next interval, so a true 19 ms frame is reported as **33 or 50**. That one fact explains both of the project's confusing results: why `render_scale` "measured nothing" (item 2), and why worst-frame spikes looked catastrophic.

### What the game actually costs (uncapped, target machine, 1280x720, six-saucer stress)
Kansas **8.0-8.4 ms** · Groom Lake **7.6-8.3** · Green River **7.8-8.2** · Sector 51 **6.6-7.1** · Crucible **7.3-7.9** — i.e. **119-151 fps in the worst case the game can produce**, ~2x headroom against 60. **7.5's goal is met, and met the way the doctrine asks** ("design for well below the threshold").

### Three questions closed
- **Item 2 (`render_scale`) — answered at last.** Uncapped A/B: 1.0 vs 0.6 vs 0.5 differ by less than noise at **720p AND 1080p**. **This machine is CPU/draw-submission bound, not fill-rate bound.** 0.60 still ships on Mike's eye, but it is a **look/compatibility dial, never a frame-rate win** — aim future optimisation at batching and script cost, not pixels.
- **Item 7 — CLOSED on measurement, not deferred.** `tests/_probe_fx_cost.tscn` (new) holds each effect continuously against a 4.79 ms idle baseline: mothership strike **+0.29 ms**, plasma trail's 28 additive puffs **+0.23**, shield bubble **+0.07**, gravity well and radial blast **below noise**. All three untrimmed candidates are things the player looks at; spending a weapon's appearance for ~1.5% of a frame is a bad trade. **The whole audit tracker is now closed.**
- **A "regression" that wasn't.** The 30-60 ms spikes I first read as one were vsync amplification. Re-running the identical bench against the identical commit the old parity table was written for (`25d5574`, via worktree) gives **worse** numbers than HEAD (55-145 ms). **That table does not reproduce and must not be quoted** — a vsync-capped WORST frame is not a stable statistic.

### Tools (kept)
`tests/stress_test.tscn` gained **`-- <n> uncapped`** (vsync off; `avg` becomes true frame cost) and **`scale=<f>`** (scriptable render-scale A/B). New `tests/_probe_fx_cost.tscn` prices any effect against an idle baseline — so reopening item 7 is a re-run, not an argument. A first-use "stall probe" was written, found to be measuring machine noise (±10-15 ms, rows coming back negative), and **deleted rather than kept as a misleading tool**.

### How to playtest
Nothing to look at — this pass changed no gameplay, art or audio. If you want to see it: `Godot_console --path . --resolution 1280x720 tests/stress_test.tscn --quit-after 1500 -- 0 uncapped`.

### Suggested commit message
`7.5 Performance pass: measure uncapped - ~2x headroom on target; render_scale is a look dial not a perf dial; audit item 7 closed on measurement`

---

## ⚑ PREVIOUS (2026-08-10) — **ROADMAP 7.4: BEST RESULTS** ⏳ UNPLAYED

Built straight after 7.3 on "untested. just keep building". The ConfigFile plumbing already existed, so this is only the two questions 7.4 actually asks: **what a match records, and where you see it.**

### What changed
- **`SaveData.record_match(arena_id, kills, rank)`** — `best_results[<arena scene path>] = {kills, rank, date}`. **Kills are the record because kills are the ONE score**; rank is stored *alongside* the best run as context, never ranked separately, because "1st with 4" vs "2nd with 7" needs a tie-break rule nobody asked for. The arena's id is its **scene path**, which exists however the arena was entered — including a test scene launched from the editor — so nothing has to remember to set an id.
- **Written once, by the results screen**, in `_record_best()`: it is the one moment that already has the kills and the finishing position, and it only fires on a match that ENDED. Quitting mid-fight records nothing, which is correct — an abandoned match is not a result.
- **Seen in two places.** A **NEW ARENA BEST** badge on the results screen (its own late beat, after the standings settle), and a per-row **BEST 9 · 1ST** on arena select — blank, not "BEST 0", for an arena never flown.
- **Deliberately NOT built:** totals, streaks, unlocks, a career. Personal best per arena and nothing else — a save file is exactly where the deliberately-cut economy would sneak back in (PROJECT_BRIEF §5).

### Two placements the renders corrected
The badge was centred under the verdict, straight through the **FINAL STANDINGS** header. Moved over the portrait column — then it still clipped the verdict's first glyph, because the verdict is centred on the SCREEN and its reach depends on aspect ratio and on how long "YOU TIED 2ND!" happens to be. It is **left-anchored to the portrait column** now, the one placement that cannot collide.

### Verified
- `shell_probe` **35/35** (was 24/24): first result stores · a 0-kill first match stores but is NOT celebrated · an improvement is · a worse result neither overwrites nor announces · an **equal** result is not a record (or every replay would claim one) · rank rides along · no player = no record · absence survives a reload.
- `arena_test` headless 400 frames clean. Pixels: new `tests/_shot_select.tscn` (seeded records incl. a two-digit one and an arena never flown), and `_shot_beats` now clears the arena's record before the results run so the badge is actually in those shots.
- Every harness that touches the save **captures and restores the dev's real `save.cfg`**.

### How to playtest
Play a match through to TIME UP and win some kills — the badge should appear on the results screen. Back to menu → START GAME and your record should be on that arena's row. Play it again and do worse: no badge, and the row should not change. Quit the game and reopen it: still there.

### Suggested commit message
`7.4 Save: best kills per arena, recorded at match end, shown on the results screen and arena select`

---

## ⚑ PREVIOUS (2026-08-10) — **ROADMAP 7.3: THE SETTINGS SCREEN** ⏳ UNPLAYED

Built on "ok keep going" after the approval. `scenes/ui/settings.tscn` + `scripts/settings_menu.gd`, reached from the main menu's new middle button, ESC/B back.

### What changed
- **`SaveData.gd` is real** (it was a two-`pass` stub). ConfigFile at `user://save.cfg`. **Tuning owns the defaults, the file owns only the overrides** — captured at `_ready` BEFORE anything is applied, so NUMBERS.md stays the source of shipping values and a player who never opens the screen still tracks them. Every key is re-validated and clamped on read (a save file is a text file the player can edit). `best_results` round-trips already so 7.4 is a caller, not a format change.
- **Five rows, five EXISTING dials, none invented**: VOLUME (`master_volume`, new — on the **master bus**, deliberately out of reach of the by-ear mix values) · AIM SENSITIVITY (`aim_sensitivity`, whose comment has said "player-facing multiplier (settings)" since Phase 1) · SCREEN SHAKE (`shake_enabled`, JUICE §7.5's queasy switch) · RENDER SCALE (`render_scale`, **the same five stops F5 cycles**) · FULLSCREEN. Plus RESET TO DEFAULTS and BACK.
- **Every option is a LIST, not a slider** — one model for a volume, a multiplier, a ladder and a toggle; nothing can land on a value that isn't offered, and it works identically on a pad. **Direction keys CLAMP, pressing CYCLES** (see below). Applied live and saved on every change: no APPLY button to forget.
- `GameState.go_to_settings()`; main menu gained a third button (its one-departure guard covers it).

### Two bugs the harness caught before a human could
- **LEFT at zero volume wrapped to 100%** — a faceful of noise for a keypress meaning "quieter". Direction keys now clamp; only a press cycles.
- **Boolean rows disagreed about direction** — SCREEN SHAKE was ON-first while FULLSCREEN was OFF-first, so LEFT was a dead key on one of them. **All boolean rows are OFF then ON**, so LEFT always means less.

### Verified
- `shell_probe` **24/24** (was 14/14): the menu→settings→back path, a change reaching Tuning AND surviving a reload from disk, a clamped out-of-range value, and **every Tuning default is an offered value** — asserted per row, because the screen snaps an unknown value to the nearest option, which is right for a hand-edited save and a silent disaster for a default that isn't in its own ladder.
- `arena_test` headless 400 frames clean. Pixels: `tests/_shot_settings.tscn` (new, kept) renders rest / shake-off / muted / render-scale states.
- The probe and the shot harness both **capture and restore the dev's real `save.cfg`** — they mutate the actual file.

### How to playtest
Menu → SETTINGS. Arrow/stick LEFT-RIGHT on each row, and press a row to cycle it. Turn the volume down and listen to the cursor tick change as you move. Set render scale to 100%, back out, start a match, and see whether the potato notices. Sensitivity and shake want a match to judge. Quit the game entirely and reopen it — your choices should still be there.

### Suggested commit message
`7.3 Settings: volume, aim sensitivity, screen shake, render scale, fullscreen; SaveData ConfigFile with Tuning-owned defaults; shell_probe 24/24`

> **✅ PLAYED & APPROVED 2026-08-10 (see the top banner) — THE FOUR DAMAGE STATES (2026-08-01, `saucer_damage.gd` + the `_shot_damage` / `_probe_damage` pair).** Lifted from the parked `ship-as-hud` branch **minus its hardpoint half** on Mike's call ("i didnt want those but i want the four health based looks"), so the branch's greeble cull did NOT come with it — the mast and dish stay and now carry the silhouette change themselves, per the same message's "add anything to the antannane and dish in terms of damage graphics". Ladder at 0.75 / 0.50 / 0.25 of health: **LIGHT** = two landing lights dead + first scorch · **HEAVY** = half the belt dead and blipping, beacon dead, **antenna bent 38°**, **dish seized mid-sweep and knocked askew**, dome cracks, thin wisp · **CRITICAL** = all landing lights dead, belt strobing, dome AND dish dead-grey, **antenna snapped to a 42% stub** (the beacon ball goes with it), heavy smoke, listing flight. Player and rivals both.
>
> **How to look at it:** `Godot_console --path . tests/_shot_damage.tscn -- <outdir> [res://tests/kansas_test.tscn]` renders all four states near + far in whichever arena you pass (defaults to Sector 51 / night). Logic side: `--headless --path . tests/_probe_damage.tscn` → 47/47, covering the heal, hull-rebuild and respawn restores. In game, just take damage — the states are on the same `health_changed` signal as everything else.
>
> **⚑ COMMITTED AS PART OF A THREE-SESSION BUNDLE (`3da0f02`), on Mike's instruction.** Three change sets landed in one working copy — these damage states, the eight-note batch, and the SFX punch-up + engine 70/30 — sharing `saucer_hulls.gd`, `saucer_flair.gd`, `Tuning.gd` and the four docs, so they could not be untangled after the fact and went in together. **That commit is not one change set**; its message reads them as three. If you are bisecting or reverting, expect all three to move as one.

> **✅ THE PLAYTEST BACKLOG IS CLEARED (2026-08-01, Mike's blanket verdict: "assume everything from the backlog is tested and good").** Every banner below that said ⏳ UNPLAYED now says PLAYED & APPROVED — rounds 5, 6 and 7, the weapons batch and its three feedback rounds, Green River + Groom Lake, perf audit items 1-3, the HUD buildout, HUD round 2 and the juice pass. **Treat all of it as shipped and approved, not as pending.** The 6.4 event-SFX WAVs are covered by the same verdict; the four sounds added in the thirty-second sitting (17-20) are the only ones that have never been heard.
>
> **⚑ What this does NOT mean:** it is a blanket approval, not an item-by-item one. Nothing below was singled out for praise, so a future note that contradicts one of these batches is a normal retune, not a reversal of a considered verdict. Do not cite this banner as "the user specifically approved X".
>
> **Three perf-audit rulings landed in the same message** (tracker updated, `docs/PERFORMANCE_AUDIT.md`): **`render_scale` 0.60 is good** — item 2 closed, the on-target laptop A/B is no longer outstanding; **abductables must NOT pop at range** — item 6 DECLINED ("leave as is for now"), and the pop was the entire cost of that item; **fog stays out** — item 8 DECLINED for now, which also resolves that file's standing spec conflict in the art spec's favour. **Item 4 (batch the Sector 51 / Crucible decor) is now the only open line on that tracker**, plus three unfinished sub-items of 7.

> **✅ CLOSED (2026-08-01, Mike's playtest): "kansas is fine."** The 2026-07-31 "kansas is still feeling unpleasant" thread is resolved — after the surface-merge perf pass (audit items 1-3) and Round 7 landed, Mike flew it and called it fine. The measurement half had already shown stress-bench parity with Sector 51 (worst 16.7–24.9 ms / 60 fps on both — numbers in PERFORMANCE_AUDIT.md), so both hypotheses are dead: not smoothness, and the look/arena survived. Standing caveat only: the dev box is not the target laptop — `render_scale` 0.60 (audit item 2) still wants its on-target A/B someday.
>
> Minor, noted at commit: the final headless `shell_probe` run PASSed 11/11 but printed NEW exit-time RID-leak ERRORs (300 dummy meshes/instances, 225 materials) that earlier runs of the same command didn't — they appeared with the weapons batch's last edits (pools not freed at quit?). Exit-cleanup only, not a runtime break; worth a look when the weapons batch is playtested.

> **✅ RESOLVED (2026-08-10): THE REPO HAS A REMOTE — `origin` → `https://github.com/mikeprimak/ufo-vs-ufo-4`, PRIVATE.** Mike said "git now" and made both calls explicitly (private · keep the `ufo-vs-ufo-4` name). Pushed: `main` (tracking `origin/main`), **all 39 tags** — the tag-per-step record is the point — and the parked **`ship-as-hud`** branch, so the rejected pass and its clean cherry-pick (SaucerHulls.build preserving ShieldBubble/GhostShell) survive off this machine. `.gitignore` verified: `.godot/` excluded and never tracked; 15.4 MiB of objects. The 2026-07-31 deferral is closed.
>
> **⚑ Visibility is still a live decision, not a settled one.** The reason it went private — the game ships commercially and publishing source is a one-way door even when private — has not changed. **Never flip it public, or mirror the source anywhere outward-facing, without asking Mike.** Routine `git push` needs no ask.

## ⚑ CURRENT (2026-08-01, parallel window) — **THE EIGHT-NOTE BATCH: sniper interrupt · final countdown · results polish · centred start card · swipe immunity · ram damage + FX · the antenna ball · UFOs-only targeting**

⚠ **Three sessions were live in this tree at once** (this one, a SOUND pass, and a saucer damage-states pass). Files were kept apart on purpose; the one overlap was `saucer_hulls.gd` / `saucer_flair.gd`, where the damage-states session built ON TOP of the new two-ball beacon rather than against it. Nothing here touches `sfx.gd`, `machine_gun.gd`, `rival_gun.gd` or the arena spawn tables.

**Mike's list, verbatim intent** — sniper focus should break on damage · the match end wants a warning ("what do u recommend") · results screen: stop the background action, smaller + brighter UFO with no clipping, bigger standings, KILLS as a column header · start card should be centred, not near the bottom · speed boost should make your abduction unstealable (you can still steal) · add ram damage and animations · the antenna ball is invisible when unlit · homing missiles must stop locking onto ground targets.

### What changed
- **Sniper interrupt** (`sniper_laser.gd`) — any damage cancels the charge, weapon retained. Subscribes to `GameState.damage_dealt`, the one hit-feedback chokepoint.
- **The final countdown** (`match_intro.gd` + `combat_hud.gd`, dials `match_warn_s` 10 / `match_warn_count_s` 5 / `match_warn_clock_swell` 0.45). Recommendation was *all three at once*: HUD clock heats and GROWS continuously through the last ten seconds, a one-shot **"10 SECONDS LEFT!"** banner at the top of them, and the start card's own numerals back for the last five. It lives in the start card's node — the round closes the way it opened, and that card was idle for the middle 110 s.
- **Results screen** (`match_result.gd`) — `_silence_arena()` stops every AudioStreamPlayer inside `current_scene` (the tree was ALREADY paused; the "action" that survived was sound); the portrait camera distance is **fitted to the hull's bounding sphere** × 1.35 so no profile clips; three brighter lamps; the plinth rebuilt as 24 discs drawn **outside-in** at constant alpha (the old 6 were drawn inside-out, which covered the bright core — flat and banded at once); standings rows 50→62 px with 34/42 px type; **KILLS once as a column header**.
- **Start card centred** — `HEAD_Y` 0.605→0.40, `COUNT_Y` 0.875→0.60. (This is why `tests/_shot_saucer.gd` now warms up 340 frames instead of 60: the card used to be out of its way.)
- **Star mode is swipe-proof** (`tractor_beam.gd`) — one-way; the thief half is untouched.
- **Ram damage + FX** — `Tuning.ram_damage_for(frac, boosting)` 8→24 (boosted 30→55), plus new `scripts/ram_impact.gd`: chips + an additive shock ring at the contact point in the rammer's colour, the bang pitched down, `shake_ram_trauma` for the rammer. No hit-stop (JUICE §4.3).
- **The antenna ball** — new `TipOff` hull-class sphere swaps with the `Tip` lamp, so the mast never ends in nothing. Geometry, not materials — see NUMBERS for why an in-place dim fights the paint pipeline.
- **UFOs-only targeting** — new **`ufo_targets`** group (owned by `health.gd`, plus `drone.gd` / `decoy.gd`) scanned by `aim_system`, `gun_tracer`'s magnetism, `missile`'s homing + retarget and `sniper_laser`'s reticle. `targets` still means "can be hit", so a shotgunner still dies to a round that arrives.

### Verified
- Headless clean (no SCRIPT ERROR / ERROR) on `arena_test` over 4000 frames — long enough for rivals to ram each other and fire the new FX path.
- `shell_probe` **14/14 PASS** · `crucible_probe` PASS · `population_probe` PASS · `_probe_items` PASS.
- A throwaway `_probe_rules` harness (run, then deleted) asserted **15/15**: every shotgunner hittable-but-not-acquirable, all 6 saucers acquirable and nothing else in the group, the sniper charge starting and then breaking on 1 damage with the weapon retained, a thief committing to the pass unboosted and being refused while boosting, and the four points of the ram curve.
- Pixels: `tests/_shot_beats.tscn` extended with a `warn_*` set (it now shoots the final countdown as well as the intro and the results assembly) — start card centred, banner + numeral + swollen red clock correct, results portrait fitted with air around it and the pool smooth. `_shot_saucer` re-run in NIGHT and BLUE for the beacon ball.

### How to playtest
- **Sniper:** start a charge in the open with a rival on you — one hit should drop you out of the scope with the round still in the slot.
- **Last ten seconds:** let a round run out. Clock should grow and burn from 0:10, the banner fires once, and 5·4·3·2·1 land centre-screen with a rising chime.
- **End screen:** the arena should go SILENT as well as still; your saucer should sit clear of every edge with air around it, on a bright smooth pool; standings bigger with KILLS at the top of the column only.
- **Boost:** grab something, hold LB boost, and fly through a rival that dives for it — it should get nothing. Then do it to them without boost, and take theirs.
- **Ram:** hit a rival at a crawl (bump, ~8) then flat out (~24, sparks + ring + thump + a camera kick). Boosted is 55 at speed — a real kill route.
- **Targeting:** stand near a shotgunner and fire torpedoes at a saucer past it. Nothing should ever swap onto the man; shooting him directly should still kill him.

### Suggested commit message
`Sniper focus breaks on damage; final-10s countdown; results screen polish (silenced, fitted portrait, bigger board, KILLS header); centred start card; star mode blocks the swipe; speed-scaled ram damage + impact FX; antenna ball visible unlit; weapons acquire UFOs only`

---

## ⚑ PREVIOUS (2026-08-01, sound-consultant sitting) — **THE SFX PUNCH-UP + ENGINE BED/WARBLE TRIAL — ✅ APPROVED 2026-08-10, FORK CLOSED (WAVs were in `Desktop\ufo_sfx_round5\`)**

**Mike's brief, verbatim intent:** *"punch up the sounds. add depth. multiple sounds per effect. beginnings, ends, variations. make it all sound cohesive, like it all comes from the same world… less MIDI 1980 beep boop, and more deep, real sounding."* Mid-sitting he added the engine: *"de emphasis the low end and emphasize the medium wobble. as a test/iteration."*

### The diagnosis (why it read as beep-boop)
1. 22 kHz bank + grit = nothing above ~5.5 kHz, where real "crack" lives; 2. every playback byte-identical (fixed seed, one buffer per sound); 3. clean sine stacks only — no resonance, no inharmonic metal; 4. sounds stopped dead — no world reply; 5. continuous actions had no beginnings or ends.

### What changed (`scripts/sfx.gd` rebuilt; machine_gun/rival_gun/health wiring; Tuning; bench)
- **44.1 kHz bank, grit preserved**: `GRIT` hold 4 at 44.1 kHz = the exact 11 kHz staircase the approved hold 2 made at 22 kHz — but it now applies to BODIES only. Every one-shot finishes as `_finish(body, air, drive, hold)`: crunch below, clean full-band AIR above (clicks, resonant `_bandpass` snaps, sparkle). Boot bake is menu-sounds-sync + worker thread for the rest (`play()` guards the sub-second window).
- **VARIANTS** (`sfx.gd VARIANTS`): gun/hit ×4, deflect/voomp/boom/scatter ×3, sniper/torpedo/mine_drop/blast ×2 — seeded takes, drawn never-twice-running, ±1 dB level jitter in `play()`. Signatures (swipe, kill sting, shell sounds) deliberately single-take. Approved recipes kept their gestures; variants jitter seeds/detail only.
- **BAKED SPACE** (`_slap`): outdoor bangs carry the arena's reply in their tails — delayed low-passed copies of the FRONT (sniper = rifle-in-a-valley triple slap; boom/blast/scatter/torpedo lighter). Zero runtime DSP, no reverb bus (potato doctrine).
- **BEGINNINGS/ENDS**: `gun_start` (spin-up under the first round) + `gun_tail` (wind-down + last burst echoing back) — wired in machine_gun AND rival_gun via a stream timeout, so release/dry/stun/wreck all close the stream; `wreck_fall` (dying 84 Hz travel-bed sputter, decelerating stutter — wired in `health._die` under `defer_burst`): crash now reads engine failure → fall → BANG.
- **DISTANCE**: `boom`/`blast` beyond `Tuning.sfx_far_distance` (70, NUMBERS) swap to baked `boom_far`/`blast_far` — no transient, rolling-thunder tails. Distant fights are weather, not clicks.
- **Deflect rebuilt as modal metal** (inharmonic partials ×1/2.32/3.01/4.25, highs dying first) — the old clean detuned pairs read as an organ chord. Mine drop gains a clean two-blip arming chirp.
- **THE WORLD DNA is documented in sfx.gd's header**: one grit chain, 42 Hz machinery vibrato as the saucer-tech signature, one 22–60 Hz sub language, one echo room, kill sting still the mix's only clean upward interval. The user-directed grammars (sustained abduction hum + voomp run, countdown-reads-the-card, banked grumble/whirr voices, slots 17-20) are untouched beyond the rate.
- **ENGINE — ✅ SETTLED SAME SITTING**: Mike picked **70/30** from the level-matched candidates ("i ike the 70-30"). Live Tuning = `engine_master` 2.59 / `engine_bed_gain` 0.661 / `engine_warble_gain` 0.0905, superseding the original 90/10 (2.55 / 0.75 / 0.052). Recipe untouched; `tests/_render_engine_ab.tscn` kept for future rebalance asks.

### Verified
- `_render_sfx` + `_render_engine_ab` headless exit 0, zero ERROR lines; `arena_test`, `shell_probe` (14/14), `wreck_test`, `weapons_test` all exit 0.

### ✅ UNPARKED AND CLOSED (2026-08-10, Mike's playtest: "played. all approved", confirmed to include the sound bank — *"sound approved too — fork closed"*)
**SUPERSEDES the "computer gamey" direction note.** After flying the punch-up on 2026-08-01 Mike's verdict was *"it all still sounds very computer gamey"* and he parked sound with a two-way fork open. On 2026-08-10 he flew it again and approved the bank as it stands. **The fork is closed — do not reopen either path without a fresh ask:**
1. ~~Struck-wire synthesis demos~~ **RETIRED.** `organic_blaster` / `organic_ricochet` / `organic_sniper` / `organic_debris_boom` (`tests/_render_organic_demo.tscn`, standalone, never wired in) were rendered and never needed. The harness can stay on disk; nothing reads it.
2. ~~The Ben Burtt / real-foley path~~ **RETIRED.** No foley recording, no CC0 file drop. **`sfx.gd`'s "no audio files, synthesise everything" choice therefore STANDS** — it was licence hygiene and it is now also the shipping architecture. Reintroducing sample files would be a new decision, not a resumption of this one.

**This closes ROADMAP 6.4 (audio).** The engine 70/30 verdict stands as it always did. Slot-by-number verdicts on the bank are no longer owed — the blanket approval covers them, with the usual caveat: it is blanket, so a later "that one sound is wrong" is a normal retune, not a reversal.

### How to judge (the by-ear workflow, verdicts by number)
`Desktop\ufo_sfx_round5\`: **engine_current_90_10 / A_70_30 / B_50_50 / C_30_70** (30 s each, level-matched — pick the wobble balance; B is live in-game) · **sfx_sampler** (slots 1-20 unchanged numbering, 21 gun_start · 22 gun_tail · 23 wreck_fall · 24 boom_far · 25 blast_far) · **sfx_variants** (each multi-take sound's takes back to back — same weapon, different shot?) · **combat_demo** (the ONE-WORLD listen: a scripted skirmish at in-game balance) · sfx_mix_balance · voomp_run_demo. In game: hold RB and release (spin-up/wind-down), kill a saucer (sputter → bang), watch a far fight (rumble).

### Suggested commit message
`Sound punch-up: 44.1k bank with air-over-grit, per-sound variants, baked arena echoes, gun stream start/end, wreck sputter, far-boom variants; engine bed/warble 50/50 trial (candidate B live)`

---

## ⚑ PREVIOUS (2026-08-01) — **HUD ROUND 3: CENTRAL BAND, ITEMS AT THE BOTTOM, THE AMMO COUNTER IS THE ITEM'S SHAPE**

**Mike's spec, verbatim intent:** everything more central, ≤50% screen width; item type easier to see by moving it central + bottom (def bottom-left, off bottom-right, health top); health bar smaller; ammo as 2-3 very large bars that go border-only when spent — then amended to: *the ammo counter IS the shape of the item; remove the larger item icon and use it as the counter.*

### What changed (`scripts/combat_hud.gd` only — presentation constants, no Tuning)
- **The whole HUD lives in a central band** `HUD_FRAC` 0.5 of screen width. Health bar top-centre, slimmed (`BAR_FRAC` 0.62 of the band × `BAR_H` 46 — was the full 164-tall strip); clock still directly below it. Item panels moved to the **bottom** of the screen at the band's corners: LB DEFENSIVE bottom-left, RB OFFENSIVE bottom-right, `PANEL_H` 150.
- **Big icon + pip row are merged into the icon-ammo row**: one large drawn item icon per charge (three missiles = three missiles), spent charges stay as a hollow ghost — icon under panel-dark glass with a thin accent frame ("just border, no bg"). Deep magazines (only the MG) draw **one little vertical laser bar per round, stacked in `BAR_ROWS` 2 half-height rows** (Mike's follow-ups: 100 bars, then "150 bars each half ish height so its two rows"), plus a small numeric count on the name line. `_draw_pips` deleted; `_draw_slot`'s `mirror` arg deleted.
- Kill count (bottom-left screen) and kill feed untouched; drones-out readout unchanged, now renders as a row of little saucers.

### Verified
- Headless `arena_test` exit 0. Windowed `_shot_hud` harness: all four PNGs render — empty slots, MG at 97/150 (4 lit + 1 hollow + count), mothership 1/2 (one lit, one hollow — correct under the refill economy's 2-round magazine), gravity well 2/2. Panels clear of the kill count, start card and callouts.

### How to playtest
- Any arena. Eyes: health slim top-centre, items bottom-centre-corners, nothing outside the middle half of the screen. Spend charges and watch icons hollow out one by one; MG keeps its number. `HUD_FRAC` / `BAR_FRAC` / `BAR_H` / `PANEL_H` / `CELL_MAX` at the top of `combat_hud.gd` are the retune dials.

### Suggested commit message
`HUD round 3: central band (max half screen), items bottom L/R, slim health bar top; ammo counter is the item's shape — one icon per charge, hollow when spent`

---

## ⚑ PREVIOUS (2026-08-01, parallel window) — **⚠ RANDOM YIELD + REFILL ECONOMY (user ruling — EXPLICITLY ON TRIAL: "mark this as a temporary test, we may change the ammo system yet again")**

**Mike changed the item economy** (his words: *"weapons pickups should now be random. any tank can give the player any weapon… if a player has depleted their ammo, abducting a new tank gives them a random weapon. If they have not depleted their ammo, it refills their ammo for the current weapon. same with defensive items and civilian vehicles… it forces the player to choose to shoot more and take a random assortment, or be conservative and keep the items they like"*). Supersedes the 2026-07-27 full-slot lock AND vehicle-decides-the-item. **Treat every part of this as provisional** — docs are amended (ECONOMY §7, NUMBERS, CLAUDE.md) but flagged ⚠ ON TRIAL throughout.

### What changed
- **`tractor_beam.gd`** is the one grant site (player AND rivals): empty slot → random roll from `OFFENSIVE_POOL` (7 weapons) / `DEFENSIVE_POOL` (8 items); occupied slot → `refill_*` tops the HELD item back to full. `_wants` now uses `slot_wants` — the beam still skips a vehicle only when the slot is full AND topped up (never destroy loot for nothing). Drone cap now just drops drones from the roll (the machine-gun fallback is gone). Sandbox (`dev_infinite_items`) keeps deterministic fly-over-to-choose via the vehicle's `item_id`.
- **`item_slots.gd` / `rival_slots.gd`**: the defensive slot has AMMO now (`defensive_ammo`) — one paid per LB press, slot empties on the LAST (supersedes empty-on-deploy). New `refill_offensive/refill_defensive/slot_wants`. *(⚠ HISTORY: `refill_*`/`slot_wants` died with the refill on 2026-08-10; the flat `item_defensive_charges` **2** died with the per-item magazines the same day — see the UNPLAYED block at the top.)*
- **`Tuning.gd`**: missile 3→**2** · radial 2→**3** · drones 1→**2** · sniper 1→**2** · mothership 1→**2** · MG 150 and scatter 3 unchanged · new `item_defensive_charges` 2 · new `item_full_ammo(id)` — THE id→magazine map (beam grant, beam refill and HUD pips all read it). *(⚠ HISTORY: every number in this line was superseded on 2026-08-10 by the per-item magazines — torpedo 3 · MG 100 · sniper 1 · scatter 2 · radial 2 · shield/turbo/mine/EMP 1 · cloak 2. `item_full_ammo` survives and now answers for BOTH slots.)*
- **`combat_hud.gd`**: LB panel shows the defensive count + pip row like RB (was permanent READY); `_ammo_max` delegates to `item_full_ammo`.
- **`abductable_vehicle.gd`**: `item_ammo()` deleted (the roll decides); `item_id` survives as model dressing + sandbox picker. Arena spawn tables untouched — district item cycles now only pick which MODEL parks where.

### Verified
- `slots_test` headless exit 0 (intro print updated to describe the new economy). Mike declined further headless runs (parallel window busy) — `rival_test` + `_probe_items` unrun this session.

### How to playtest
- Any arena. Empty RB → hoover a tank: random weapon, full magazine. Fire once (not dry) → hoover another tank: SAME weapon, ammo back to full. Run it dry → next tank rolls something new. Same dance with vans on LB — every defensive item now deploys TWICE. With slots full and topped up, the beam should fly straight over vehicles (and still grab cows/humans).
- The question this trial asks: does spend-to-reroll vs hoard-to-keep create a real choice?

### Suggested commit message
`Economy experiment (ON TRIAL): random item yields + refill-on-abduct; defensive slots get 2 charges; ammo retuned so every item carries >=2`

---

## ⚑ PREVIOUS (2026-08-01, thirty-fifth sitting) — **PERF-AUDIT ITEM 4: THE NIGHT ARENAS GET THEIR BATCHER (decor merge, render-A/B'd)**

**Mike closed the HUD thread ("ignore the hud spec. we tried it and didnt like it move onto the next thng") and the next thing was the last open perf-audit line.** Sector 51 and the Crucible were the only arenas without a decor batcher — every mesa, rock, column, blast wall and lamp its own draw call (~150 / ~275 pre-cull).

### What changed
- **`scripts/decor_merge.gd`** — NOT a port of Kansas's MultiMesh `_batch`, which needs shared meshes: these arenas randomise every mesh's dimensions (seeded rng), so almost nothing repeats. Instead every obstacle/decor visual accumulates per MATERIAL and flushes into one baked `ArrayMesh` each (`SurfaceTool.append_from` bakes the rotate+translate transforms into verts and normals exactly — identical pixels, not just similar). **Sector 51: 131 meshes → 9 draws. Crucible: 274 → 6.** Collision bodies, `arena_obstacle` groups and the Crucible footprint table are untouched; the trade is the same per-instance-frustum-culling one the Kansas batcher accepted.
- **`_collider()` bodies now carry `set_meta("invisible_collider")`** in both arenas, and `tests/crucible_probe.gd` exempts on that meta instead of on "has no MeshInstance child" — post-merge NO obstacle body has a mesh child, so the old test would have silently exempted every obstacle from the cover-height audit (a probe that passes by checking nothing).
- **`tests/_shot_night.gd/.tscn`** — new kept screenshot harness for the two NIGHT arenas (the pair `_shot_arenas` doesn't cover): 7 framings each, arena scenes alone, PNGs to the dir in the first user arg.

### Verified
- **Render A/B, 14 framings before/after** (the audit demanded this — item 4 touches the approved night look): the two pure-decor framings (S51 mountain ring, Crucible containment wall) are **byte-identical**; every other frame's delta (mean ≤0.36/255, isolated worst pixels) is the unseeded per-spawn model variety on abductables — same noise, same interpretation as the 2026-07-31 surface-merge A/B. Eyeballed the worst pair: mesas/terrain/sky identical, an orange coupe became a taxi.
- **Probes**: `shell_probe` 14/14 PASS · `crucible_probe` PASS (min_cover_clearance 12.5 — the check still measures real cover) · `population_probe` PASS.
- **Stress bench** (dev box, windowed, 1280×720, merge confirmed in-log): both arenas hold ~60 fps avg, steady-state worst 23.3–34.9 ms (S51) / 25.6–34.6 ms (Crucible); draws S51 185–309, Crucible 190–321 (vs 286–416 unmerged the same hour). The bench canNOT isolate the decor win cleanly — its unseeded ordnance rotation swings draw counts ±100 per window — so the tracker cites the exact arithmetic instead (decor now 9 + 6 draws every frame, any view). PERFORMANCE_AUDIT.md item 4 closed; **only the three sub-items of 7 remain** (plasma puffs, strike layers, well sheet).
- ⚠ **A SECOND SESSION WAS EDITING THE REPO WHILE THIS LANDED** (`item_slots.gd`, `tractor_beam.gd`, `rival_slots.gd`, `combat_hud.gd`, `abductable_vehicle.gd`, `Tuning.gd` — a random-yield/refill economy change this session never touched). This commit adds ONLY the decor-merge files; the other session's working files were left uncommitted for it to own.

### How to playtest
- Fly Sector 51 and the Crucible and confirm the night look is untouched — it should be literally impossible to tell (that's the whole claim). If anything looks different, that's a bug, not a retune.
- The win shows on the TARGET laptop, not the dev box: fewer draw submissions per frame in exactly the arenas that had none of the batching.

### Suggested commit message
`Perf audit item 4: Sector 51 + Crucible decor merged to one draw per material (render-A/B'd byte-identical; probes updated for mesh-less obstacle bodies; night-arena shot harness added)`

---

## PREVIOUS (2026-08-01, thirty-fourth sitting) — **SHIP-AS-HUD PASS REJECTED IN PLAYTEST → PARKED ON BRANCH `ship-as-hud`, MAIN REVERTED**

Mike asked for HUD_SPEC §2/§3 built (hardpoint visuals + four health damage states), authorized deleting the mast/dish greebles mid-build to make room, flew the result and ruled: **"tested. I don't really like this. save the work on a branch to put to the side. then revert it all from the main branch."** So:

- **The whole change set lives on branch `ship-as-hud`** (commit `7491e5c` — hardpoint mounts + item silhouettes, the four damage states, the flair rework, `_probe_ship` 38/38 + `_shot_ship` render tool, full docs). Nothing is lost; the branch is the parts donor if any of it is ever wanted back.
- **`main` is reset to `a475a53`** (the thirty-third sitting). The mast + scanner dish are BACK, the forward tell is the greebles again, `HUD_SPEC.md` stays in the tree (Mike's spec, untracked as before). Headless smoke exit 0 post-revert.
- **Do not rebuild this unprompted.** The verdict was on the whole direction, without item-by-item notes — if diegetic health/loadout comes back, expect a fresh spec or fresh notes from Mike first. The one non-look item WAS cherry-picked back on Mike's ask (`d7ea38d`): `SaucerHulls.build` preserving ShieldBubble/GhostShell, fixing the live-profile-rebuild crash `_probe_ship` found.
- The thirty-third-sitting batch below is still the newest UNPLAYED work on main.

---

## PREVIOUS (2026-08-01, thirty-third sitting) — **2-MINUTE ROUNDS · THE COUNTDOWN CARD · THE PODIUM RESULTS SCREEN** — ⏳ UNPLAYED

**Four user notes on the beats built an hour earlier.** Same sitting, so the banner below is the first half of the same work; this is Mike's pass over it.

### What changed
- **THE ROUND IS 2 MINUTES** (*"make the round 2 mins instead of 3"*). `Tuning.match_time` 180 → **120**. The start card reads that number for its "2 MIN" line, so the round length is still one edit.
- **THE START CARD COUNTS YOU IN** (*"make the start card say 'Most Kills Wins - 2 Min - 3,2,1 - Go!' make this font much larger. remove word 'deathmatch'"*). The single FIGHT beat is gone; it is a real **3 · 2 · 1 · GO!** at 132/150 px under a 46 px header, over 4.2 s. **What the count actually holds is the CLOCK, not the players**: new `Tuning.match_clock_hold_s` **3.55 s** (= where GO lands) keeps `match_time_left` at full, so the countdown is not counting you in to a round that has already been running. Movement and fire are deliberately NOT gated — that needs a start-lock on the player and every rival brain, and in practice buys nothing, since every saucer spawns with empty slots districts apart. **If the count should freeze the saucers too, that is a design call — say so and it is a small change.**
- **THE COUNTDOWN SOUND IS ONE BUFFER FOR THE WHOLE COUNT, AND IT READS THE CARD'S CONSTANTS.** `_match_start` now places three pips and the hit at `MatchIntro.COUNT_AT` / `GO_AT` × `match_intro_s` — the sound cannot drift out of step with the numbers on screen, because there is one clock and the card owns it. Retiming the card retimes the sound with no second edit.
- **THE RESULTS SCREEN IS A PODIUM** (*"in the left half show a large 3d rendering of my ufo, facing semi forward, so u can see it's 'face'. on the right half, show the rankings… larger and more polished"*). LEFT: a real 3D portrait in a `SubViewport` with its own world — a **duplicate of your live hull**, sanitised the way the decoy and drones do it (shield bubble and ghost shell dropped, every part re-shown, EMP overrides cleared, a wipeout's tumble reset), so it wears your palette, identity colour and profile size with no second art path. **A LOW three-quarter, not a high one**: the identity colour lives on the rim-lamp belt, the landing lenses and the dome, and a top-down angle shows none of them. RIGHT: the standings as drawn rows — rank, identity plate, name, kills — arriving top-first, YOUR row framed and lit. Buttons moved under the portrait.
- **THE HEADLINE IS ABOUT YOU** (*"'You Came 2nd!' not 'rival 2 wins'"*). `YOU WIN!` / `YOU CAME 2ND!` / `YOU TIED 3RD!`, green for 1st, **amber for 2nd–3rd** (a podium is not a defeat), red below. Who won is one line down on the board in that saucer's own colour. `GameState.match_ended` still carries the winner's name and is untouched — the screen just stopped leading with it.

### Verified
- **Looked at, not assumed, five render rounds deep — the pixels caught everything.** `tests/_shot_beats.tscn` convicted, in order: the standings overflowing off the bottom of the screen; RETURN TO MENU half off-screen (a VBox that is too short does not clip, it overflows DOWNWARD); the buttons centred at the bottom running straight through the last two rows; the verdict colliding with the FINAL STANDINGS header; the portrait's backing pool drawn in the VERDICT's colour instead of the player's; and **the night hull vanishing entirely on a near-black wash** — lights cannot fix an unshaded material, so the fix went behind the craft (an identity-coloured pool lightened toward white) rather than on it.
- **A regression the probe caught, not me**: `_probe_juice`'s "shake reaches the camera" started failing against a working shake, because the results screen now puts a SECOND `Camera3D` in the tree (the portrait's) and the probe took the first one it found. It identifies the chase camera by script now. **`shell_probe._count` likewise no longer descends into SubViewports** — its "exactly one sun in the arena" rule is about one viewport's world, and the portrait's key + fill would have read as three suns in every arena.
- `shell_probe` **14/14 PASS** · `_probe_juice` **11/11 PASS** · headless exit 0, zero ERROR lines across all twelve arena/weapon/bench scenes.
- SFX bank re-rendered — **slot 17 is now the whole countdown cue**, not a one-shot fanfare.

### How to playtest
- **Start a match and watch the count.** Does GO land with the sound's hit? Does the clock hold at 2:00 until GO (it should not start draining during the count)? Is the type big enough now?
- **Play the 2-minute round** and say whether it is the right length — it is one number.
- **Lose on purpose, then win.** The headline should say where YOU finished; check the amber-for-2nd-and-3rd call reads as "podium" rather than as a warning.
- **Look at your saucer on the results screen.** Is the three-quarter angle showing the craft off well? It is your actual hull in your actual palette — try it in Kansas (blue) and Green River (real) too, where the materials are lit rather than toon.
- **Sound**: `sfx_sampler.wav` slot **17** is the countdown, **18** the ending, **19/20** the menu cursor and select.

### Suggested commit message
`2-minute rounds; start card counts 3-2-1-GO (clock held until GO, cue built from the card's own beat times); results screen becomes a podium — 3D saucer portrait, drawn standings, position-based headline`

---

## PREVIOUS (2026-08-01, thirty-second sitting) — **THE MATCH BEATS: START CARD + RESULTS ASSEMBLY + THE SHELL'S FOUR SOUNDS** — superseded by the pass above

**Mike picked this off a menu of next steps.** JUICE_SPEC §5's table has one row that had nothing at all built against it — *"Match start / end | S + UI anticipation/overshoot animation"* — and §3's minimum sound list named "UI: menu clicks, selection, match start/end", all four of which were silent. Before this the match simply began (the clock was already counting when the arena finished loading) and the results screen appeared whole in a single frame.

### What changed
- **A START CARD** (new `scripts/match_intro.gd` + `MatchIntro` node on the player's UI layer, new `GameState.match_started` signal). **It blocks nothing** — no countdown, nothing frozen, no input swallowed; the match runs from frame one and this is pure presentation over the top. That is the deliberate simple choice: a real 3-2-1 would need a start-lock on the player AND every rival brain, i.e. a new gameplay system built to announce an existing one. **It also does not name the arena** — you picked it ten seconds ago; what a new player doesn't know is the mode, the clock and the win condition, which is what it says. §4.4 grammar throughout: DEATHMATCH and the rules line fly in from opposite sides and OVERSHOOT, then FIGHT punches in oversized, cools white-hot → your identity colour, and grows as it leaves.
- **THE RESULTS SCREEN ASSEMBLES** (`match_result.gd`): the wash fades up over the last frame of the fight instead of slamming to 86% dim, the headline drops in, the VERDICT punches in oversized and cools to its colour, the two rules sweep out from centre, the board fades under it and the buttons rise last — the eye is walked down to the choice. Counted in REAL milliseconds, not delta: the tree is paused AND a hit-stop from a kill in the final second can still be in flight, which would otherwise play the whole ending in slow motion. Focus is grabbed on frame one and both buttons are live throughout, so it is skippable.
- **FOUR NEW SOUNDS** (`sfx.gd`, new `ui` family + `Tuning.sfx_ui_gain`): **match_start** — a riser that TIGHTENS (sweep steepens, tremolo accelerates 7→26 Hz) into a transient + sub kick + open fifth stack, no third, so it reads as a call to attention rather than a mood; **match_end** — deliberately the inverse of the kill sting, falling a fifth, because 16 is the mix's ONE clean upward interval and the ending has to work over a win AND a loss; **ui_move** (55 ms, the smallest sound in the game) and **ui_select**, which rises where move falls so the pair separates with your eyes on the screen rather than the cursor.
- **⚑ The match_start riser is built to resolve at 0.42 × `match_intro_s`, which is exactly where FIGHT lands.** The sound and the word are ONE event on one clock, not two timers that happen to agree — the travel-sound lesson applied to a UI beat. **Retune one, retune the other.**
- **MENU SOUND IS WIRED IN ONE PLACE** (`menu_nav.gd`): off `focus_entered` and `pressed`, not off each menu's navigation. Mouse hover, arrow keys, D-pad and stick all end in a focus change — that IS the event "the cursor moved" describes. Same argument as the `damage_dealt` hook. A menu OPENING is not a cursor move, so the rising edge of "the menu is showing" is recorded and focus changes on that frame are silent (otherwise the results screen would tick straight over its own sting).

### Verified
- **Looked at, not assumed — and the pixels caught two real bugs.** New kept tool `tests/_shot_beats.tscn` (windowed; headless never calls `_draw`) renders six frames across the start card and five across the results assembly. It convicted: (1) **the first intro layout collided with the entire HUD** — DEATHMATCH across the health bar, the subline over the match clock, FIGHT covering both; the card moved to the lower-centre band, which is the only region the HUD does not already own, and the rule moved above the block after it landed inside FIGHT's cap height; (2) **animating `position` on anchored Controls threw the headline and the button box to the top-left corner** the moment their beat completed — `position` overrides anchor/offset layout rather than nudging it, so both now animate their offsets. Neither was reachable by reasoning about the code.
- `shell_probe` **14/14 PASS** · `_probe_juice` **PASS** · headless exit 0 with zero ERROR lines: `arena_test`, `kansas_test`, `nevada_test`, `farmland_test`, `crucible_test`, `weapons4_test`, `wreck_test`, `rival_test`, `roster_test`, `slots_test`, `abduct_test`, `ground_test`.
- SFX bench re-rendered to `Desktop\ufo-hums\sfx\` — **slots 17-20 are the new sounds** and are the one thing in this change set never heard.

### How to playtest
- **Start a match from the menu**, not from a test scene, and watch the first three seconds: does the card land as a beat, or is it noise over a fight you are already in? It does not block, so check specifically whether being shot during it is annoying — if so, the answer is a shorter card, not a countdown (see above).
- **Listen to the start**: the riser should resolve exactly as FIGHT lands. If the word and the hit are out of step, say which one is early.
- **Play a match to TIME UP** and watch the results screen assemble. Then immediately mash a button during the animation — it should take the press.
- **The menus now click**: move up and down, hover with the mouse, select. The cursor tick is deliberately the quietest thing in the game; say if it is too quiet or too busy.
- **Sound verdicts by number**: `sfx_sampler.wav` slots **17 match_start · 18 match_end · 19 ui_move · 20 ui_select**.

### Suggested commit message
`Match beats: non-blocking start card (DEATHMATCH/FIGHT, overshoot grammar) + results screen assembly animation; four shell sounds (match start/end, UI move/select) in a new ui family; match_started signal; _shot_beats render tool`

---

## PREVIOUS (2026-08-01, thirty-first sitting) — **RESTRAINED JUICE: CAMERA SHAKE + HIT-STOP** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**One user ask: "look at JUICE_SPEC and add some restrained juice."** Reading that spec against the code, most of its technique list is already built — hit flash (§4.1), particles (§4.5), pulsing pickups and telegraphs (§4.6), the boost/beam camera (§4.7), sound on everything (§3). **Exactly two items had no implementation at all: screen shake (§4.2) and hit-stop (§4.3).** Both are free on a potato — no draw calls, no fill, no per-frame allocation — so they are the whole pass, and nothing else on the list was touched. Full reasoning in DECISIONS (top entry).

### What changed
- **NEW `Juice` AUTOLOAD** (`scripts/juice.gd`, registered after `Sfx`). Trauma-based shake + hit-stop, subscribed to `GameState.damage_dealt` and `GameState.kill_scored` — **no weapon is wired to juice**, same discipline as the hit-feedback hook. The four explicit call sites exist only for the two things no signal reports: **an explosion that MISSED you** (`Health.explode`, `radial_blast`, `mine_item._detonate`) and **your own muzzle** (`sniper_laser._fire`, the one weapon that gets a recoil kick).
- **THE RESTRAINT IS IN WHAT MAY ASK, not just in the numbers** (§2: juice punctuates, it does not fill). Shake fires on damage **you take** (sized off `hit_flash_full_damage`, the same curve the hull splatch uses, so the two agree about how hard you were hit), on explosions near you (**attenuated to nothing at 90u**), and on your own sniper shot. **Damage you DEAL gets nothing** — the splatch and the hitmarker already report it, and a camera twitching on every MG tick is the failure §2 names by name.
- **HIT-STOP FIRES ON TWO EVENTS IN THE WHOLE GAME**: a kill **you finished**, and **your own death**. 0.09s real at `time_scale` 0.05. **Contribution kills are excluded on purpose** — freezing for a wreck you may not have been watching reads as a hitch, not a punch. Counted in `Time.get_ticks_msec` (a freeze counted in `delta` would count its own slowdown); Godot never time-scales audio, so the bang plays at full speed across the frozen frame, which is the entire effect.
- **PITCH AND YAW ONLY, NEVER ROLL**, applied last in `chase_camera._physics_process` — pitch about the camera's own X, yaw about world UP. The camera's standing contract is a flat horizon and §2 agrees with it. **Rotation only, never position**, and after `_clip_to_geometry` — nudging the position post-clip is how a shake posts the camera through a mesa.
- **`GameState._leave_match` now calls `Juice.reset()`.** `Engine.time_scale` is global and survives a scene change, and kills land in the last second of a match — a hit-stop straddling TIME UP would hand the results screen a world at 5%. Third instance of the same reason that file already wipes the scoreboard and the material caches.
- **Off switches**: `shake_enabled` / `hit_stop_enabled` (JUICE §7.5's low-spec scaling, and the answer to "this makes me queasy"). Docs: NUMBERS gained a juice table; JUICE_SPEC §7 opens **2 and 3 are answered in place**, and §5's "screen-edge flash/vignette" row is amended to **do not reintroduce** (that effect was built and deleted by user ruling).

### Verified
- **Measured, not asserted.** The trauma-squared curve plus noise that rarely samples near its extreme means the arithmetic ceiling is never reached, so the dials were set **backwards from a measured ladder**: graze **~0.08°** · full 25-damage hit **~0.7-1.0°** · your sniper shot **~0.6°** · mine/radial **~1.1°** · a saucer exploding at your hull **~2.2-2.7°**, everything settled inside 0.4s. (The ranges are real: where in the noise a short burst lands varies run to run — read the shape of the ladder, not one figure.)
- **New kept harness `tests/_probe_juice.tscn`** (headless, prints PASS/FAIL + that ladder in degrees — it IS the retune tool for any "too strong / too weak" note). Asserts: a graze shakes far less than a full hit · the shake actually reaches the **camera's basis** · **roll stays zero** (horizon flat) · trauma decays to nothing · a boom 500u away contributes exactly nothing while the same boom at the ear does · `time_scale` drops, and **restores in real time** (79-101ms for a 90ms freeze) · `reset()` unfreezes mid-stop. **11/11 ok.**
- **`shell_probe` grew a 14th assertion** — `hit_stop_cleared_by_transition` — and it was **proven to fail** (13/14, `time_scale=0.050`) with `Juice.reset()` commented out of `_leave_match`, then restored. **14/14 PASS.**
- Headless exit 0, zero ERROR lines: `arena_test`, `kansas_test`, `nevada_test`, `farmland_test`, `crucible_test`, `weapons4_test`, `wreck_test`, `rival_test`, `roster_test`, `slots_test`, `abduct_test`, `ground_test`. (The exit-time ObjectDB leak warning is the pre-existing one.)

### How to playtest
- **Take a hit, then take a big one.** A drone laser should barely move the camera; a torpedo should bump it. If chip damage is now noisy, that is the dial to say so about (`shake_hit_min_trauma`).
- **Stand next to a mine you failed to escape, then next to one you DID escape.** The near miss is the whole reason explosions shake independently of damage — does dodging one feel like dodging something?
- **Score a kill.** The freeze is ~5 frames and should land like a punch under the KILL callout and the sting. Then get a **contribution kill** and confirm it does NOT freeze — that asymmetry is deliberate, say if it feels inconsistent instead of intentional.
- **Die.** Your own death freezes too, then the tumble starts.
- **Fire the sniper.** There should be a small kick on the shot — the only weapon-fire shake in the game.
- **Watch the horizon** through all of it. It must never tilt. And if any of this reads as queasy rather than punchy, `shake_enabled` / `hit_stop_enabled` are one-line offs — but the magnitudes are the more likely fix.

### Suggested commit message
`Restrained juice: trauma camera shake (hits taken, nearby explosions, sniper recoil) + hit-stop on finisher kills and your own death; Juice autoload wired through the existing damage/kill hubs; time_scale cleared on transition (shell_probe 14/14)`

---

## PREVIOUS (2026-08-01, thirtieth sitting) — **HUD ROUND 2 + KILL FEED + KILL STING** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Mike's verdicts on the buildout came back as nine notes; all nine are in.** Full reasoning in DECISIONS (top entry). The short list:
- **Icons ×4, on each panel's INNER edge** (off = left of its panel, def = right — both face screen centre). Panels grew 104 → 164px tall to fit.
- **Ammo is VISUAL**: pip rows in the key colour under every count — MG = 50 small bars (3 rounds each), missiles = 3 large bars, single-use = one full bar under READY. Maxes read live from the same Tuning vars the beam grants from.
- **Health bar full strip height, clock moved BELOW it, traditional green** (`42d152`).
- **Leaderboard = identity-colour TABS half off screen**, poking in from the left edge; leader taller + pokes 30px further + dark crown. Pinned under the strip (centring collided with the def panel — caught by render).
- **KILL FEED** (new `scripts/kill_feed.gd` + `KillFeed` node in player_ufo.tscn + match_result hide list): deaths only, top-right — "KILLER DESTROYED VICTIM" in identity colours, 5 lines × 6s, finisher emission only. No damage lines (spam that buries kills), no pickup lines (panel flash already reports those).
- **KILL STING** (`sfx.gd` `kill`, sampler slot 16): sub thump + D5→G5 detuned confirm with octave sparkle — the mix's only clean upward interval. Plays FLAT when YOU are credited (any credit kind — hangs off `kill_scored`, so ear and board agree); rival kills silent. ⏳ Awaiting by-ear WAV verdict like the rest of 6.4.
- **KILL / CONTRIBUTION KILL 56/36px** (was 34/24) and moved BELOW the crosshair (the big face collided with the taller bar; below is where the wreck is).
- **Kill counter boxless, 192px, ITALIC** (baseline shear, no new font), "KILLS" under its right end.

### Verified (this round)
- `arena_test` headless exit 0 · `shell_probe` **13/13 PASS** (both run AFTER the KillFeed node landed in the scene).
- **Looked at, not assumed**: `tests/_shot_hud.tscn` re-rendered all four states (now grants a part-spent MACHINE GUN for the 50-pip row, then swaps to MOTHERSHIP STRIKE for the name-fit/READY state; kills carry victims so the feed prints). Caught and fixed by pixels: leaderboard tab overlapping the def panel, white crown invisible on bright tabs, dark-green HEALTH label on green fill, KILL colliding with the taller bar.
- Kill-sting WAVs re-rendered through the unchanged bench (`tests/_render_sfx.tscn`, ORDER + slot 16).

### How to playtest (this round)
- **MG pip row**: grab a machine gun, hold the trigger — bars should peel off right-to-left, roughly one per 3 rounds. Missiles: three fat bars.
- **Tabs**: do they read as tabs poking in? Is YOU findable fast? Leader crown + poke-out on a rival.
- **Score a kill**: sting (flat, short ta-DA) + big KILL under the crosshair + feed line top-right + italic number pop bottom-left — say if the moment is now rewarding or overcooked.
- **Sound verdict by number**: `sfx_sampler.wav` slot 16 (last sound) is the sting, judged like the rest of 6.4.

### Suggested commit message
`HUD round 2: 2x inner-edge icons + ammo pip rows, full-height green health bar with clock below, off-screen identity tabs leaderboard, boxless italic 192px kill counter, KILL 56px below crosshair; kill feed (deaths only); kill sting SFX (sampler slot 16)`

---

## PREVIOUS (2026-08-01, twenty-ninth sitting) — **THE HUD BUILDOUT** — verdicts received, superseded by round 2 above

**One user spec: the in-match HUD to a professional standard — "slick, stylish, shippable… clarity, ease of readability, visual accessibility are the key parameters; imagine you are designing for an old person whose hard of seeing."** Everything is still immediate-mode 2D: no textures, no new nodes, no per-frame allocations (one shared StyleBoxFlat + one FontVariation embolden). Zero cost to the 3D budget.

### What changed
- **THE TOP STRIP FILLS THE UPPER SCREEN** (`combat_hud.gd` reworked): DEFENSIVE panel left / health bar centre (under the clock) / OFFENSIVE panel right, spanning edge to edge. **One key colour per meter, matching the pickups' own §4.3 markers**: RED offensive = the jeep's RunningLight, AMBER defensive = the van's Beacon, GREEN-CYAN health. Each panel has a permanent role band (LB DEFENSIVE / RB OFFENSIVE), the drawn icon, the **full item name** (auto-fitted — MOTHERSHIP STRIKE steps down, everything else reads at 21px), and a **44px ammo count** under an AMMO label; single-use defensives read READY; empty slots show a dim dash + EMPTY with the role band still lit. Drones-out readout preserved.
- **LIVE LEADERBOARD, LEFT EDGE** (`scoreboard.gd` rewritten from a Label into drawn rows; node renamed `ScoreLabel` → `Leaderboard` in player_ufo.tscn + match_result's hide list): sorted most-kills-first with stable ties, one row per combatant with a mini-saucer marker in its identity colour. The LEADER's row is taller, wider, framed in its own colour and wears a crown — "a blue marker at the top because blue has 3 kills" is exactly what draws. Needs ≥2 combatants (test scenes with a lone saucer show nothing). New accessor `GameState.name_of()`.
- **THE KILL COUNTER IS A BIG BOTTOM-LEFT BLOCK** (was top-right 62px; now a 172×158 panel with a 96px bold number). It climbs a **heat-ramp colour ladder** — silver → white → gold → orange → red, one rung per kill, top rung throbs — and on every score it **PUNCHES oversized, flashes white, and throws an expanding ring + eight spokes** as it settles (0.6s).
- **THE KILL CALLOUT IS POLISHED** (`target_hud.gd`): 34px bold (was 26 plain), punch-in oversized settling fast, white-hot cooling to the kill red, side rules sliding out from the word's ends, 4-direction outline (the round-7 shadow-under-core rule applied to type). CONTRIBUTION KILL gets the same treatment at 24px. **ASSIST keeps the old plain look on purpose** — it must never read as the reward.
- **NOT built, awaiting Mike's call — the pickup-marker gap**: military red ✓ and civilian amber ✓ already match their meters, but the human/shotgunner Ember is warm amber (rhymes with the defensive key) and livestock have no accent. Completing the triad = green-cyan embers on health pickups; it edits the approved night look, so it's flagged, not taken.

### Verified
- `arena_test` + `kansas_test` headless exit 0, `shell_probe` **13/13 PASS** (covers the renamed node through the menu flow).
- **Looked at, not assumed**: new kept tool `tests/_shot_hud.tscn` (windowed — headless never calls `_draw`) rendered four forced states over the live Sector 51 match: empty slots / GRAVITY WELL + MOTHERSHIP STRIKE loaded with the bar chewed to 90/150 / the kill-pop frame (ring + spokes + KILL callout + sorted board with a crowned yellow leader on 3) / settled. All four read clean at 1280×720.
- Known pre-existing exit-time leak warnings only (ObjectDB / GL texture — the noted cleanup family, not runtime).

### How to playtest
- **Read the top strip at speed**: is "what's my health, what do my bumpers do, how many shots left" a glance mid-fight? The full names + role bands are the accessibility ask — say if anything is still too small.
- **Fight near the leaderboard**: does the crowned leader row make "who to gang up on" instant? Watch it re-sort as kills land.
- **Score kills**: the bottom-left number should pop, burst, and change colour every kill; the KILL word at the crosshair should punch in and fade. Get a contribution kill and check the longer word still fits.
- **Colour matching**: red meter ↔ jeep light, amber meter ↔ van beacon. The health-green pickup marker is the open question (above).

### Suggested commit message
`HUD buildout: full-width top strip (keyed panels + big health bar), left-edge sorted leaderboard with crowned leader, bottom-left kill counter with colour ladder + score pop, polished KILL callout; ScoreLabel → Leaderboard; _shot_hud render tool`

---

## PREVIOUS (2026-08-01, twenty-eighth sitting) — **ROUND 7 COMMITTED · KANSAS SMOOTHNESS TRIAGE · AUDIT ITEMS 5 + 7(first) · ITEM 9 DECLINED**

Session opened on "pick up where we left off". Four things, none of them a new system:
- **Round 7 committed as `0c850ef`** — it was fully verified in the tree but never committed before the last session closed. Still ✅ PLAYED & APPROVED (2026-08-01 blanket verdict); its checklist is in the PREVIOUS banner below.
- **The Kansas smoothness hypothesis is dead on the dev box** (open thread above): stress bench parity with Sector 51. The bench also grew a **command-line arena arg** (`-- <n>` after the scene path) so A/Bs are scriptable without keypresses.
- **Audit item 5** (`Tuning.camera_far` 1000 on the chase cam) and **the floodlight-cone half of item 7** (CULL_BACK + alpha ×2 = same picture, half the transparent fill — proven by render A/B, wedge delta ≤0.25/255, control-noise-calibrated against untouched Green River shots). Both zero-look-risk by measurement, not assertion.
- **Audit item 9 DECLINED with reason**: the "dead" glow path in `kansas_arena.gd` is the documented one-dial bloom restore (NUMBERS §Bloom promises "any value >0 restores it"). Deleting it would break a documented affordance to save 10 lines that never execute.
- Items **4** (S51/Crucible batcher — touches the approved byte-identical night look), **6** (abductables vanishing at range — a look call) and **8** (fog — Mike's ruling by name) were deliberately NOT taken solo.
- Verified: `nevada_test` / `kansas_test` / `arena_test` headless clean, `shell_probe` **13/13 PASS**. Noted in passing: S51 windowed quit printed two exit-time texture-leak ERRORs — same exit-cleanup family as the RID-leak note above, not a runtime break.

### ⚑ ROUND-7 PLAYTEST VERDICTS (same sitting, Mike flew it)
Two verdicts came back, both good news:
- **"remove the peak. its fine witout it"** — the forward-pushed canopy brow (round 7's replacement forward tell, flagged as the batch's one deliberate risk) is confirmed unnecessary: the **`Canopy` part is deleted** from the classic hull (commit `46f7f91`), and the forward tell now rests entirely on the back-quarter greebles (mast left, dish right — front smooth, back cluttered), which the playtest confirms is enough. CLAUDE.md's forward-tell rule amended in place: **the flair placement is now the ONLY forward tell.** Verified: `_shot_saucer` renders (dome sits clean, no bump, greebles read), `arena_test`/`kansas_test`/`roster_test` headless clean, `shell_probe` 13/13.
- **"kansas is fine"** — the open thread at the top of this file is closed (see the ✅ banner).
- **No other complaints were raised** about the round-7 batch in this pass (reticle, EMP droop, damage splatch, contribution kill, beam pitch) — but Mike wasn't asked item-by-item either, so treat those as *not objected to* rather than approved. Retune on any future note.

### WHERE THE NEXT SESSION STARTS
1. **Playtest debt is the queue** (see memory + the stacked PREVIOUS banners): everything from `26c7017` (2026-07-28) through Round 7 is committed and flown only once, lightly. The 6.4 **event-SFX WAV verdicts** (`Desktop\ufo-hums\sfx\`, judged by number) are still the explicitly-awaited batch.
2. **Perf audit remainder needs user rulings, not code**: item 4 (batch S51/Crucible decor — touches the approved night look), item 6 (`visibility_range_end` on abductables — they'd visibly vanish at range), item 8 (fog in night arenas — art decision, Mike's by name). Item 2's `render_scale` 0.60 still wants its A/B on the target laptop.
3. **The git-remote decision is still pending** (📌 banner below) — ask repo name + private/public, check `.gitignore` for `.godot/`, before any push.
4. Exit-time leak ERRORs (RID + texture) in headless/windowed quits are noted, cleanup-only, unfixed.

### Suggested commit message
`Kansas triage: stress-bench parity with S51 (not smoothness); camera_far 1000 (audit 5); floodlight cones half-fill via CULL_BACK+alpha×2 (audit 7, render-proven); scriptable stress-bench arena arg; item 9 declined (documented restore path)`

---

## ⚑ PARALLEL WORKSTREAM (2026-07-31) — **PERFORMANCE AUDIT, items 1-3 landed** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

Ran alongside the round-6 body-model work below; the two touched different files. **Full findings, the deferred list and the how-to-measure notes live in `docs/PERFORMANCE_AUDIT.md` — that file is the tracker, tick items there.**

**Headline: the bottleneck was draw calls, not polygons and not fill rate.** Godot's OBJ importer makes one surface per material and each surface is its own draw call, so the Quaternius packs (cars 12 surfaces, tanks 10) were costing **≈650 draw calls from abductables alone** in every arena. `ModelLib.merged_mesh()` collapses each model to one surface with the colours baked onto the vertices.

**Measured, `tests/stress_test.tscn` on Kansas, windowed:**

| | Draw calls | Worst frame |
|---|---|---|
| Before | 562-570 | 60-69 ms |
| Merge only (same resolution) | **409-413** | **26-30 ms** |

- **Visually free, and verified rather than claimed.** NIGHT: every unmerged surface byte-identical, merged pickups exact in the lit band and ~6/255 off in the shadow band. REAL: whole-image mean delta 0.05-0.42/255. **Two colour-space traps were hit and are documented in the shader itself — do not "fix" `ALBEDO = COLOR.rgb` in `toon_world.gdshader` without sampling a pixel first** (a plausible-looking sRGB decode there renders every pickup pure black).
- **`Tuning.render_scale` 0.70 → 0.60**, F5 ladder now 1.0/0.85/0.7/0.6/0.5. **This measured nothing on the dev box** — that machine isn't fill-rate bound — so it is explicitly the item that **needs an A/B on the actual laptop**.
- **`tests/stress_test.tscn` is new**: six saucers converged over the densest loot, pools saturated, heavy ordnance rotating. Keys `1`-`5` swap arena, SPACE pauses the automation. **Run it WINDOWED** — headless zeroes every rendering counter, and the bench says so on screen. Reports **worst frame first**, because headroom is the doctrine, not average FPS (vsync pins that at 60 regardless).

**Next on this thread:** audit items 4-9, all deferred by Mike. Cheapest first: floodlight cones are `CULL_DISABLED` (one-line 50% cut), camera `far` is still the engine default 4000 against a ~905u arena, and Sector 51 + the Crucible have no decor batcher at all. **Item 8 (fog in the night arenas) is an art decision and is Mike's to make, not one to take quietly.**

## PREVIOUS (2026-07-31, twenty-seventh sitting) — **ROUND 7: RETICLE, KILL WORDING, BODY ×3, EMP DROOP, DAMAGE SPLATCHES, ABDUCTION PITCH** — committed `0c850ef` 2026-08-01 — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Seven user notes in one message, and three of them delete something.** Nothing here adds a system; it is all legibility. Two full-screen/always-on things came OUT (the red damage border, the machine gun's centre dot) and nothing replaced them.

### What changed
- **THE RETICLE POPS** (`aim_hud.gd`, *"it is a critical piece of gameplay UI and should pop as much as the ship and projectiles"*). Every stroke is drawn **twice** — a near-black shadow at width + 2.4px under a **near-white** core — and every stroke got thicker (MG ring 1.8 → 2.4, iron-sight post 2.2 → 3.0, sniper hairs 1.0 → 1.6). The old 1.5px pale cyan was invisible over a lit saucer, a muzzle flash or a daylight wheat field, which is exactly where you look when it matters. White rather than a hue on purpose: a saturated crosshair competes with the six identity colours. Everything routes through `_line`/`_arc`/`_dot`; nothing draws raw any more. **The machine gun's centre dot is deleted** — it sat on top of the one thing the ring exists to frame.
- **"CONTRIBUTION KILL"** (`GameState` / `health.gd` / `target_hud.gd`). `kill_scored` now carries a **`finisher`** flag, set by `Health._credited` as `c == killer`; a credited non-finisher reads **CONTRIBUTION KILL** (20px) instead of **KILL** (26px). Same colour, same weight, same one point — shared credit hands you a kill for a wreck you may not have been watching, and the word is the explanation, not a demotion (ASSIST is already the demotion).
- **THREE BODY NOTES** (`saucer_hulls.gd` + Tuning):
  - **NO NOSE.** ⚠ It was the FORWARD TELL (rule 1: facing IS the aim), so the job moved rather than vanishing — the **Canopy** is pushed forward (z −0.22 → **−0.30**) so it breaks the dome's outline as a brow instead of sitting concentric inside it, and round 6's back-quarter mast + dish give the topside a legible BACK. Front smooth, back cluttered. **This is the thing in the batch most worth a verdict.** The cloak's ghost shell lost its nose append too and is a pure lathe again — the ideal case for that trick.
  - **RIM LAMPS ARE POT LIGHTS**: squashed by `rim_lamp_flatten` **0.26** and lifted to `rim_lamp_y` **−0.26**, so they bed into the skirt's sloped underside instead of hanging off it as beads. Same 24 lamps, same two draw calls, same A/B split for the boost chase. Renders confirm the belt reads perfectly from below and as a dashed line at the rim from the side.
  - **THE DISH IS METAL WITH A STANDBY LAMP**: new `_dish()` material — grey albedo, metallic 0.9, roughness 0.28, `dish_emission` **0.35** against the lamps' 1.6 — and a new `part_class` **`"dish"`** that is deliberately unknown to `ArtPipeline._saucer_material`, so it falls through to the hull/metal branch (that IS the ask) while `SaucerHulls.blackout` still treats it as a light.
- **THE EMP LOOKS LIKE A POWER CUT** (`player_ufo.gd` + `rival_ufo.gd`, identical code both sides). Lights, dome and dish take a shared **dead-grey `material_override`** on a switch; the hull keels `emp_tilt_deg` **24°** onto a random per-pulse axis and sinks `emp_sink` **3.5**u of its 9u hover; both ride ONE eased 0..1 number at `emp_droop_lerp` **3.5**/s, so *"then it should light back up, up to level and flat"* is the same curve run backwards with no second code path. The lights are the one part that is a switch rather than a ramp — a light fading back up is a dimmer, not a reboot. Restoring **clears the overrides and then repaints** (under BLUE/REAL the identity colour IS a `material_override` — the cloak-restore trap from 2026-07-29), and `repaint_hull` re-asserts a blackout that is still running, so ending a cloak mid-EMP can't switch you back on. `_on_died` clears the stun outright — the clock doesn't tick while wrecked, so a corpse would otherwise respawn grey.
- **THE RED SCREEN BORDER IS GONE** (`combat_hud.gd`), and **the hull splatch is sized by the hit** (`hit_feedback.gd`): linear from `hit_flash_min_scale` **0.35** to `hit_flash_scale` **1.45** over `hit_flash_full_damage` **25** (= `missile_damage`), clamped above. A 2-damage drone laser draws 0.44; a torpedo draws the full 1.45; mine (40) and sniper (50) share the top. `damage_screen_flash_s` is deleted. The splatch already carried the attacker's colour, so this turns one effect into a whole sentence — who, how hard, and where they are — and it retires the one full-screen pass PERFORMANCE.md bans by name.
- **THE ABDUCTION HUM ROLLS A PITCH PER BEAM** (`tractor_beam.gd`): ±`sfx_beam_pitch_jitter` **0.13**, rolled ONCE when the hum starts, gated on the beam's own `_hum_pitch` flag rather than on `AudioStreamPlayer3D.playing` so it fires exactly once per beam whatever the mixer reports. A hoovered row keeps ONE pitch — the hum never drops out between the cows, so that is the same event continuing, and a hum that wobbled mid-abduction would read as a machine straining.

### Verified
- **All 19 test scenes + 4 probes + both menu scenes headless, exit 0, zero ERROR / SCRIPT ERROR lines** · `shell_probe` **13/13 PASS** · kansas/population/crucible probes PASS.
- **A throwaway probe force-ran every new path and asserted the behaviour, then was deleted** (a boot proves nothing here — most of this only happens on an event): no `Nose` part on the hull · lamp-belt AABB height matches `2 · radius · flatten` · dish tagged `"dish"` with metallic 0.9 / emission 0.35 · ghost shell still commits one surface · EMP blacks out **10/10** lit parts, keels 23-24°, sinks 1.7u by the half-second mark, and restores **10/10** lights + 0.2° tilt + full height · a two-attacker ledger credits the contributor with `finisher=false` and the finisher with `true` · the flash sizes 0.44 / 1.45 / 1.45 at 2 / 25 / 50 damage and reaches the mesh · the beam pitch varies across six beams (0.945-1.076), stays in band, and **never moves while a beam is lit**.
- **Looked at, not assumed**: `tests/_shot_saucer.tscn` at five angles in NIGHT (`arena_test`) and BLUE (`kansas_test`), plus a throwaway before/during/after EMP render. The pot lights read exactly like pot lights from below; the EMP'd craft is unmistakably grey, keeled and low, and comes back clean.

### How to playtest
- **Look at the nose first.** Fly, turn, and check you can still tell which way you are pointing — from behind, from above, and at range. If the brow + back-greeble read isn't enough, say so; that is the one deliberate risk in this batch.
- **The reticle**: switch weapons over the brightest ground you can find (Groom Lake's lit runway, Green River in daylight). Every reticle should stay readable. The MG ring should feel cleaner with the dot gone.
- **EMP**: pop one next to a rival and watch them — grey, keeled, sinking — then watch them come back. Then get EMP'd yourself and see whether your own craft going dark reads as "you are shut down" or just as confusing.
- **Damage**: get shot by a drone, then eat a torpedo. The splatch should be obviously different sizes. Check that losing the red border doesn't cost you the "I'm being hit" read — if it does, that is worth knowing before anything else gets tuned.
- **Contribution kills**: grind a rival down and let someone else finish them. You should still score, and it should say why.
- **Abduction**: hoover several separate pickups with a gap between them and listen for the pitch differing beam to beam — then hoover a ROW and confirm the pitch holds steady across the run.

### Suggested commit message
`Round 7: high-contrast two-pass reticle (no MG centre dot), CONTRIBUTION KILL callout, nose removed + pot-light rim lamps + metallic dish, EMP power-cut droop (grey/keel/sink), damage-scaled hull splatch replaces the red screen border, per-beam abduction pitch`

---

## PREVIOUS (2026-07-31, twenty-sixth sitting) — **ROUND 6: THE UFO BODY MODEL** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Five user notes, all about the craft itself.** Round 5 gave the saucer its materials; this is its geometry, its flair, and the two effects that hang off the hull (cloak and boost). A performance audit was running in a parallel window — nothing here touches the renderer, and every change is net-neutral or cheaper in draw calls.

### What changed
- **THE FLAT COLLAR IS GONE** (*"there is a flattened part between the topside slope and the dome — remove the flattened area, make the slope meet the dome"*). The disc's top radius was 0.9; the dome is only ~0.59 wide where it crosses that face, so the hull wore a 0.3-wide flat ring around the canopy. Top radius → **0.58** — just under the dome at that height, so the cone runs straight into the sphere and the dome overhangs by a hair.
- **THE RIM STRIP IS NOW RIM LAMPS** (*"instead of the solid ring of light… closely spaced circular lights on the lower side of the ufo, at its outer edge — silhouette indicator lights"*). Round 5's torus is deleted; **24 lamps** at radius 1.30, y −0.30, sitting proud of the lower edge. Built as **two interleaved MERGED meshes** (`RimLampsA`/`RimLampsB`): 24 nodes would be 24 draw calls per saucer, merged the whole belt is **two** — and alternate lamps living in separate meshes is exactly what the boost blink needs.
- **BIG LANDING LIGHTS** (*"make the four underside lights large in diameter — think of them like large landing lights"*): 0.06 → **0.17**, squashed to 0.42 in height. A lens, not a bauble. Still in the spinning `Lights` node, so they still sweep.
- **THE DOME IS A BIT LIT, IN EVERY PALETTE** (*"without actual light of course — minimal visual reqs at all time"*, then *"I want dome lit in all scenarios"*): `saucer_dome_emission` **0.85** × base for blue/real, replacing a hard-coded 0.30 — emission brightens the canopy and illuminates nothing, so no light is added to the scene. **Second pass extended it to NIGHT**, which had been excluded on purpose: the Dome was tagged glass while shipping the plain *hull* material so the night look could stay byte-identical, which left the lit canopy in only two of the four arenas. It carries `_glass()` outright now (energy 0.45 vs the rim lamps' 1.6 — a lit canopy, never a lamp), and `_part`'s `kind_override` argument is deleted with its only caller. At night this also gives the craft a second identity channel at range. **CLAUDE.md's "night stays byte-identical" clause is amended in place** — this is the one sanctioned edit to it.
- **TWO BITS OF FLAIR** (new `scripts/saucer_flair.gd`, built by `saucer_hulls.gd` so it lands on the player, every rival, and any copied hull with no scene edits):
  - **Antenna, back-left, with a tiny beacon on top.** Two channels: a short flash on a slow period, **plus hold-lit + swell driven by `UfoEngine.accent_env()`** — the accent bus the travel sound has published since 2026-07-28 for exactly this. The sound's flare and the light's flare are the same event, not two timers that agree. Phase randomised per craft.
  - **Scanner dish, back-right, sweeping** (my pick for the "open to suggestions" half). A tall thin mast on one back quarter and a low wide dish on the other give the symmetric hull a legible left and right. Accent-class (as hull metal it rendered a dark wart from above) and at the BACK — front-right put it beside the nose, competing with the forward tell.
- **THE CLOAK IS ONE UNIFIED SHELL** (*"you can see the nose through the back of the dome — how do you make it look unified even when transparent?"*). You can't fix that with alpha: blending composites every surface a ray crosses, and a hull is nine overlapping primitives, so a per-part ghost is an x-ray of its own parts list by construction. Cloaking now **hides the hull** and draws **one lathe of its outer silhouette**, back-face culled, writing depth — one surface per pixel, so the alpha you asked for is the alpha you see. Nose appended into the same surface after the lathe, so its buried root is depth-rejected. **One draw call instead of nine.**
- **BOOST KEEPS ONLY THE PARTICLES** (*"remove the shadow light effect from boost"*): the five world-space afterimage discs are deleted (five transparent draw calls + a per-frame fade on five materials). The sparkle stays, and **the rim lamps now chase** during star mode — alternate lamps blinking at `boost_lamp_blink_hz` 8, which is two `visible` flags and zero cost.

### Verified
`shell_probe`, `arena_test`, `kansas_test`, `weapons4_test`, `wreck_test`, `roster_test`, `nevada_test` — headless, exit 0, no ERROR lines (the exit-time ObjectDB warning is pre-existing; identical on stashed HEAD). Look checked with `tests/_shot_saucer.tscn` at five angles. A throwaway probe confirmed at runtime: the boost blink reaches both A/B states, the dish turns, the beacon runs a ~9% duty cycle, cloak hides the hull and shows the shell with `DEPTH_DRAW_ALWAYS` + `CULL_BACK`, and uncloak restores **every** part plus the palette's paint.

### How to playtest
- **Look at the craft first**: the dome should sit straight on the slope with no flat shelf and glow gently **in every arena, Sector 51 and the Crucible included**; a belt of separate dots around the lower edge; four fat lenses underneath; a mast with a blinking tip at back-left and a slowly turning dish at back-right.
- **Listen while you look**: every minute or so the engine flares (pulse/trill/rise) — the antenna tip should hold lit and swell on the same beat.
- **Cloak**: pop it and look at yourself. It should be one flat translucent saucer, not a see-through parts diagram.
- **Boost**: pop it and watch the rim — the lamps should chase. No ghost discs behind you, sparkle only.

---

## PREVIOUS (2026-07-31, twenty-fifth sitting) — **ROUND 5: THE SAUCER'S OWN LOOK + FIVE ITEM FIXES** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Ten user notes in one message.** Half of it is the craft itself (which had never had a look pass of its own — every previous art round was about the WORLD it sits in); the rest is item feel, plus one real bug.

### What changed
- **UNLIMITED AMMO OFF.** `Tuning.dev_infinite_items` **true → false** ("that was a dev setting"). The abduction economy is live again everywhere: spend an item before its slot can refill, and the beam won't lift a vehicle into a full slot.
- **THE SAUCER IS A MACHINE NOW** (`art_pipeline.gd` + `saucer_hulls.gd` + Tuning), four notes at once:
  - **Dome is OPAQUE tinted glass** — deep hue (`saucer_glass_tint` 0.62 toward black), roughness 0.05, metallic 0.55, hot rim. See-through was costing the craft its most readable landmark: you read the hull's own outline *through* the canopy, so the dome had no shape of its own. It reflects the sky now instead of transmitting the disc behind it. `blue_glass_alpha` is dead (kept as the one dial that would undo this).
  - **Hull is METAL FIRST** — `SAUCER_METAL` lerped `saucer_body_tint` **0.30** toward the owner's colour, hull emission ×0.55 → **×0.25** (a self-lit body washes out the very shading that reads as metal).
  - **Lights moved UNDERNEATH and shrank** — 0.12 → **0.06**, y +0.12 → **−0.52**, inboard at radius 0.78: landing lights.
  - **New rim light strip** belting the disc's widest point (torus 1.38/1.47 at y −0.25). **Static on the hull, not in the spinning `Lights` node** — a symmetric strip spinning is a strip standing still.
  - Identity survives the neutral body because the strip, lamps, dome and everything the craft FIRES carry full hue — and for the same reason the LIGHT class's white-wash came **0.6 → 0.25** (with the body neutral the lamps carry the identity read, and a lamp 60% lerped to white is a white lamp).
- **ALL BLACK OUTLINES GONE.** `Tuning.outline_enabled` **false** gates `ArtPipeline._shared_outline()` to null — exactly "no outline" at every call site, one dial to bring the whole §3.2 effect back. Biggest potato win left in the renderer: an outlined mesh is **drawn twice**.
- **MOTHERSHIP STRIKE HUNTS** (`mothership_strike.gd`): the creep re-aims at the nearest non-owner saucer every tick instead of walking a line fixed at fire time. One sidestep used to buy you five seconds of beam over empty ground. Still beaten with your feet — `strike_creep` 8 is under half a saucer's top speed — and the owner is excluded from the *chase* only (they still burn if they stand in it).
- **GRAVITY WELL, THREE FIXES** (`gravity_well_item.gd`):
  - **🐞 The release bug Mike reported** (*"cars… are not falling back to earth when it wears off"*) was an ORDERING bug: `_release_props()` guards on `_root.visible` meaning "was a well ever open here", and the expiry path cleared that flag **first**. So every well that ended naturally released nothing; only the recycle path worked. One line moved.
  - **Saucers are YANKED, not shoved** — positional drag at `gravity_well_saucer_yank` **30**, deliberately above `max_move_speed` 20 so "cannot resist" is an inequality, through `move_and_collide` so it can't post anyone through a mesa. **Yaw is never written** — that's the exception Mike named: you keep your facing (= your aim), you just can't leave. It makes the well the only weapon that creates a forced engagement.
  - **Props SPIRAL in** — inward 14 → **5** (the old rate crossed the whole radius before a prop finished a quarter turn) plus a tangential rotation at fixed linear speed, so the angular rate winds up as it closes. One direction per well: mixed reads as debris, one reads as a whirlpool.
- **MINE PUNCH-UP** (`mine_item.gd` + Tuning): radius **20 → 40**; **distance falloff** to `mine_falloff_min` **0.25** at the rim (knockback too); a **fireball** inside the ring (a ring alone drew the blast's edge and left its middle empty); heavier arcing debris; and **the fuse TICKS** — one click per pulse, rising in pitch and level with the burn, so you can read the clock on a bomb you can't see. Bang is layered boom-octave-down + blast-crack.
- **BOOST SPARKLE 0.22 → 0.09.** At the old size the chips read as debris off a *damaged* craft — wrong verb for a buff.
- **HIT FLASH IS A SPIKE BURST** (`hit_feedback.gd`): 14 shards in one ArrayMesh (still one draw call), random directions/lengths, squashed toward the saucer's plane, fresh random orientation per hit. The shield's vocabulary is a closed even shell meaning "nothing gets through" — reusing it for damage said the opposite of what happened. Footprint deliberately matches the old shell: the read changed, not the loudness.
- **DECOY EMERGES FROM BENEATH** (`decoy.gd` / `decoy_item.gd`): 0.45s sinking out of the hull with collision OFF and the owner's exact facing, then 26u out to a rolled side. Beside was visible but it was a *spawn* — two saucers that were never one. This is a launch. It also retires the `SIDE_OFFSET` hack, which existed only to dodge the spawn-inside-your-own-collider ram.

### Verified
`weapons4_test`, `kansas_test`, `nevada_test`, `farmland_test`, `ground_test`, `rival_test`, `roster_test`, `slots_test`, `arena_test`, `crucible_test`, `abduct_test`, `shell_probe` — headless, exit 0, zero SCRIPT ERROR / ERROR lines. (The exit-time ObjectDB leak warning is pre-existing and actually *smaller* than on stashed HEAD — 1 vs 3 on `nevada_test`.)

**Three new harnesses, kept — the pixels and the assertions both earn their keep:**
- `tests/_shot_saucer.tscn` — windowed craft close-ups (five angles incl. from below). `-- <outdir> [scene]`. This is what convicted the first rim strip of washing out to white.
- `tests/_shot_fx.tscn` — windowed: shield bubble and hit flash back to back (the A/B Mike's note is about), plus the mine's fuse / fireball / ring. `-- <outdir>`.
- `tests/_probe_items.tscn` — **headless behaviour assertions**, prints PASS/FAIL. Props orbit ≥0.25 rad, lift off the ground, and **fall back**; a rival shoved outward at full `max_move_speed` every single frame still gets dragged 24u → 9u; the decoy dips below its owner, stays under the hull while emerging, then runs out. `-- res://tests/farmland_test.tscn` for the yank probe (weapons4_test ships without rivals).

### How to playtest
- **Look first, before anything else:** fly around and just look at your saucer. Metal body with a tint of your colour, dark tinted dome, glowing ring around the rim, small lights underneath. No black outlines anywhere — on you, on the cows, on the world.
- **Mine** (van row): drop one and fly away slowly — the ticking should tell you when to stop running. Then stand at the edge of the blast and check it hurts noticeably less than standing on it.
- **Gravity well**: throw it into a crowd — the cows should *orbit* in, not slide in, and **fall when it dies**. Then fly into your own well and try to leave. You shouldn't be able to; you should still be able to aim and shoot the whole time.
- **Mothership strike**: call it and then watch it walk after whoever's nearest.
- **Decoy**: deploy while looking straight ahead — it should drop out from under you and peel off to one side.
- **Hit flash vs shield**: shoot someone, then pop your own shield. They should no longer look like the same effect.

---

## (2026-07-31, twenty-fourth sitting) — **WEAPONS ROUND 4: SCATTER LOOK+VOICE, BOOST TELL, DECOY MATERIALISE, WELL BLOOM, RADIAL FALLOFF** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Seven user notes from one message, all feel/legibility rather than mechanics.** Nothing here changes what a weapon DOES except the radial blast (bigger, and now falls off with distance) and the mothership strike's reach.

### What changed
- **SCATTER RETICLE = THREE ARCS** (`aim_hud.gd`): top / bottom-right / bottom-left, 46° each, at the same FOV-derived true-cone radius. The two side gaps are the point — a full circle at screen centre was a hoop you looked *through* at the fight, sitting on top of the very thing you need to see (a saucer crossing your cone laterally).
- **SCATTER BOLTS REBUILT** (`scatter_beam.gd`): life **0.14 → 0.42 s** with per-bolt jitter (×0.8–1.25), **tail-first retract** (head pinned at the impact, tail runs forward as u² — the user's "degrade from posterior to front"), per-bolt width jitter thinning as it dies, **additive** blending, a **muzzle flash**, and impact sparks **1 node → 4** round-robin. The "1980s video game" read was 25 identical sticks on one shared clock — no travel, no variation. No new draw calls.
- **SCATTER HAS ITS OWN VOICE** (`sfx.gd` `_scatter`, in the bank + the render bench): 20 micro-zaps (own pitch/length/level each) scattered across 70 ms into one ragged RIP, sub kick, barrel crack, dispersal wash. It had been borrowing the radial blast pitched ×1.8 plus a machine-gun round, which is why 25 beams sounded like one thump. **`scatter_solo.wav` rendered to `Desktop\ufo_sfx_round4\` — verdict needed.**
- **MOTHERSHIP STRIKE REACHES TWICE AS FAR**: `strike_aim_dist` **25 → 50u**.
- **GRAVITY WELL UNROLLS FROM THE CORE** (`gravity_well_item.gd`): the sheet scales 0.05 → 1.0 over **0.2 s** on an ease-out with its alpha riding along; the funnel deepens as it widens (the sag is baked into the vertices) and the mass stays at the bottom of the dip throughout. It used to switch on at full 25u, which is the one thing a warp cannot do.
- **DECOY DEPLOYS BESIDE YOU AND MATERIALISES** (`decoy_item.gd` / `decoy.gd`): 6u to a side rolled per deploy (behind was the one place the chase camera can't see — the item you paid for happened off screen), fading in over **0.3 s**. The fade is a per-decoy GHOST material through `material_override`: `GeometryInstance3D.transparency` is a **no-op in Compatibility** (the trap the cloak rebuild already hit) and the real hull materials are SHARED out of ArtPipeline's caches, so fading one would fade every saucer of that colour. Real paint restored through the pipeline when it lands.
- **BOOST STOPS LOOKING LIKE A SHIELD** (`speed_boost_item.gd`): the halo torus is DELETED. Star mode is now **5 pooled afterimage discs** left in world space (dropped on time AND on 1.6u of travel, so parking doesn't smear them) plus **20 sparkle chips** shed into the air. Motion instead of enclosure — a shape wrapped around your hull is the shield's whole vocabulary, and it also said the wrong thing (enclosure reads as protection; star mode protects nothing).
- **RADIAL BLAST: 50% BIGGER, AND IT FALLS OFF** (`radial_blast.gd` + Tuning): radius **16 → 24u**; damage 30 at the hull falling linearly to `radial_falloff_min` **0.4** (= 12) at the rim. **The shove deliberately stays flat** — knockback is the escape half of the weapon and would fail exactly when you need the space. Ring alpha 0.40 → 0.30 to hold screen coverage at the new radius.

### Verified
`weapons4_test`, `slots_test`, `shell_probe` (13/13), `arena_test`, `kansas_test` headless exit 0, no SCRIPT ERROR / ERROR lines · `_render_sfx` renders 15 sounds clean. **Every new path was also FORCE-RUN**, not just compiled: a throwaway driver over `weapons4_test` granted and fired scatter / boost / decoy / gravity well / radial / strike in sequence and let their clocks run — a boot alone proves nothing here, because all six only ever build their FX on the deploy frame (an enum or property typo in `_build_fx` would have sat silent until Mike pressed LB). Clean, harness deleted. (The exit-time ObjectDB leak warning reproduces on unmodified arena scenes — pre-existing, see the open thread above.)

### How to playtest
- **Scatter** (`weapons4_test`, S jeep row): fire into a wall — do the bolts read as *thrown* now, and does the rip sound like 25 beams? Watch a blast in the open for the tail-chase. Reticle: are three arcs enough to judge the cone?
- **Boost** (van row): deploy and fly — is it unmistakably not-a-shield? Then sit still: sparkle only, no disc smear.
- **Decoy**: deploy while looking straight ahead — you should see it arrive in frame, not find it later.
- **Gravity well**: watch the park frame specifically. **Mothership strike**: the ground ring should now sit a comfortable drive ahead.
- **Radial**: pop it at the rim of a rival's orbit vs. shoved right into them — the difference should be felt (12 vs 30).

### Suggested commit message
`Weapons round 4: three-arc scatter reticle, retracting scatter bolts + dedicated rip SFX, boost afterimage trail, decoy materialises beside you, gravity well blooms from centre, radial falloff + 50% radius, strike reach doubled`

---

## PREVIOUS (2026-07-31, twenty-third sitting, part 5 — parallel window) — **ARENA SELECT + TWO REAL-PALETTE ARENAS: GREEN RIVER (day farm) & GROOM LAKE (Nevada night)** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**User spec, built whole in a second window while the weapons window ran.** Top rule per the ask: low-spec playability governs every choice; no existing art spec followed — realistic colours, imported models shown AS SHIPPED.

### What changed
- **ARENA SELECT** (`scenes/ui/arena_select.tscn` + `scripts/arena_select.gd`): START GAME → choose SECTOR 51 / KANSAS / GREEN RIVER / GROOM LAKE (+ BACK, ESC/B works). Same primitive night-sky look as the menu; MenuNav wired (any non-D-pad button selects); one choice per screen, deferred presses, the LOADING beat lives on the select press now. `GameState.selected_arena` (autoload var) → PLAY AGAIN restarts the same arena. `shell_probe` grew `start_opens_arena_select` + `select_press_loads_arena` — **13/13 PASS**.
- **PALETTE_REAL** in ArtPipeline: pickups/world keep imported MTL materials (no-ops), saucers whole-body identity (metal/glass/lights recipe, NIGHT colour pool — azure player), terrain = lit vertex colours. NIGHT and BLUE byte-untouched.
- **GREEN RIVER** (`scripts/farmland_arena.gd`, play at `tests/farmland_test.tscn`): daytime valley — ProceduralSky sun, light aerial fog. VERTICALITY: two 13-16u hills (hilltop farm = king-of-the-hill), river carved 7u down (a trench lane, gorges through the rim), **two bridges: deck IS a collider on purpose — fly UNDER along the river, ride OVER when crossing**, orchard of tree obstacles NE, mountainside west with boulder foothills. 8 farmsteads (colliders primitive, Quaternius shells as-shipped), wheat/corn/pine/fence decor batched: 509 instances in 13 draws. 80 slots/5 districts.
- **GROOM LAKE** (`scripts/nevada_arena.gd`, play at `tests/nevada_test.tscn`): Nevada night — retuned night_sky (small hard moon, more stars), generous ambient. Fenced floodlit BASE (hangars, barracks with glowing window strips, control tower, guard towers, parked tank/car models; fence = decor under hover, **every light is an emissive mesh + additive cone — zero light nodes**), 20u CANYON west, playa + lit runway east (sniper country), container BONEYARD south (14u stacks = real cover), rocky RIDGE north. 436 decor instances in 32 draws. 80 slots/5 districts.
- **Assets**: Ultimate Nature Pack (Quaternius, CC0 — licence shipped) → 27 models in `assets/models/nature/` (trees, rocks, cacti, wheat, corn, bushes). `tests/_shot_arenas.tscn` kept as the render tool for both (NOT yet run — Mike was using the machine; renders of the new arenas are an easy first check next sitting).
- **Tuning.gd untouched** (parallel-window discipline): arena numbers are builder consts, same as the other arenas.

### Verified
`farmland_test` + `nevada_test` headless exit 0, zero errors (Green River 738ms build, 81 obstacles; Groom Lake 553ms, 36) · `shell_probe` **13/13** · kansas/population/crucible probes PASS · `arena_test`, `kansas_test`, both menu scenes exit 0 clean.

### How to playtest
- Menu → START → pick each arena once; pad-only pass; BACK and ESC.
- **Green River:** run the river under a bridge while a rival crosses over it; fight around the hilltop farm (does terrain-as-cover read?); weave the orchard; check the models look right in daylight (they've only ever been seen repainted).
- **Groom Lake:** does the base read as THE hot zone (lit target, best loot)? Drop into the canyon mid-fight — does vanishing work? Sniper on the playa. F3 in both — these are the first REAL-palette worlds, watch draw calls vs Kansas.

### Suggested commit message
`Arena select screen + two REAL-palette arenas: Green River (day farm valley, river/bridges/hills) and Groom Lake (Nevada night, floodlit base + canyon); PALETTE_REAL mode; Quaternius nature pack`

---

## PREVIOUS (2026-07-31, twenty-third sitting, part 4 — parallel window) — **WEAPONS BATCH: 5 NEW ITEMS + MINE/CLOAK/SNIPER REWORKS** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**All user-specced, one message.** (Built in a second Claude window alongside part 3's perf work — the shared files touched were the three arenas' district pool tables, `combat_hud.gd` and `Tuning.gd`; both change sets merged cleanly.)

### What changed
- **SNIPER FEEL PASS** (`sniper_laser.gd` / `sniper_scope.gd` / `player_ufo.gd`): scoped turn answers instantly (`sniper_zoom_turn_scale` 0.5→0.7 + new scoped-only `sniper_turn_settle` 20/s — the "starts slow left/right" complaint was wind-up, not rate) · reticle 1.6→2.0° · **edge-overlap acquire** (`sniper_acquire_slack` — a UFO "just a bit inside" the circle is TARGETED; the hull's angular radius counts toward the cone) · **countdown is a circle inside the reticle shrinking onto the centre dot** over the 2s (the outer ring is deleted) · **"HIT!"** flashes in the scope during the 0.6s post-shot hold when the beam connected.
- **CLOAK BEATS HOMING** (`missile.gd` + launcher): a torpedo DROPS its target the frame it cloaks (per-frame, not scan-cadence); decloaking doesn't resume the chase; a pending second tube launches blind if its mark cloaked between tubes.
- **MINE = TIMED BOMB** (`mine_item.gd` rewritten): glowing identity-colour ball, pulses faster/bigger as the **3s fuse** burns (1.5→7 Hz — the pulse IS the countdown), then a **visible snap-out ring at exactly `mine_radius`** + 40 dmg to everyone inside, owner included. No arm, no trigger radius (both dials deleted from Tuning/NUMBERS).
- **NEW DEFENSIVE ×3** (nodes on both saucer scenes, `DEFENSIVE_NODES` + rival deploy/AI): **Gravity Well** (`gravity_well_item.gd` — lobbed 70u over 0.9s, 3.5s pull: saucers dragged via apply_shove at 26 u/s², props drawn into a floating ball then dropped diegetically; owner exempt) · **Plasma Trail** (`plasma_trail_item.gd` — 5s crop-duster cloud, 32-puff pool, ~17 dps to other saucers, owner-immune) · **EMP** (`emp_item.gd` — 18u pulse, ZERO damage: every other saucer shut down 1.5s via new `apply_emp`/`is_stunned` on both bodies — dead stick/aim/trigger/LB/beam, hover stays on — and every drone in radius, anyone's, falls ballistically and dies, `drone.emp_fall`).
- **NEW OFFENSIVE ×2** (nodes on both scenes, rival brain wired): **Scatter Beam** (`scatter_beam.gd` — 25 hitscan laser pellets across a 12° cone, 30u range, 3 dmg each; shields deflect without popping; cone centreline pitches to the assist mark; 3 blasts/grant) · **Mothership Strike** (`mothership_strike.gd` — orbital beam at the aim line's landing point: 0.8s throbbing ground-ring telegraph, 5s burn creeping 6 u/s along the aim line, 35 dps ticked, hurts the owner too; vertical, so cover doesn't block it — area denial in the mine's family; 1/grant).
- **EMP stun gates** on every fire path (machine gun, both launchers, radial, drones, sniper start+mid-charge cancel, scatter, strike), both LB deploy paths, and the tractor beam.
- **Wiring:** district pools in all 3 arenas (scatter→close cover, mothership→open ground, defensives sprinkled) · `item_ammo` + tank-model keys for the new ids · HUD names + icons for all five (mine icon redrawn to the glowing ball) · `weapons4_test.tscn` has a labelled jeep/van per new item.
- **Docs:** WEAPONS_SPEC §2.6/§2.7/§3.3/§3.8–§3.10 (+ §6 plasma-supersession note, §7 anti-camping resolved by the strike), NUMBERS (new-weapons table + mine/cloak/sniper rows), DECISIONS.
- **Perf note (part 3's doctrine respected):** everything pooled/unshaded/no-lights — the strike is 3 meshes + one audio loop, the well 3 meshes, the trail a hard 32-mesh cap, scatter 25 pooled flashes; damage is distance checks at slow cadences, no physics areas.

### ⚑ ROUND 2 (same sitting, user feedback on round 1 before playtest)
- **Per-weapon reticles** (`aim_hud.gd` rewritten): MG = gapped circle + iron-sight post · scatter = TRUE pellet cone through the live FOV (a big circle) · sniper = fine scope hairs · missile = lock diamond · drones = 3 tiny saucers · **radial = no reticle** (recommended, taken) · **mothership = ground circle at the strike point, true beam radius** (`_update_aim_ring` in mothership_strike.gd; screen crosshair = bare dot). Empty slot keeps the old dot+ticks.
- **Retunes:** scatter range 30→**60**, cooldown 0.9→**0.45** · strike radius 6→**10** · mine blast 14→**20u** + inward-filling washer ring · **plasma burns the owner too** (puffs spawn 4u back so laying is safe) · **drones die at 6s** (`drone_lifetime_s`).
- **EMP FX = electricity** (strobing thin ring + per-frame lightning spokes, zero debris) — can't be mistaken for the radial's fat waves any more.
- **Gravity well FX = the rubber-sheet demo**: one ArrayMesh line grid at hover height sagging into a funnel, black mass in the dip, single draw call; ball flies the lob, sheet unrolls on park. Lifted props still fall home when it dies.
- **Drone/decoy copies sanitized** (`_sanitize_copy` in both): no inherited shield bubble, no cloak ghost, always repainted clean.
- Verified: `weapons4_test` + `shell_probe` (11/11) headless clean after all rewrites.
- Suggested commit: `Weapons round 2: per-weapon reticles + mothership ground ring, electric EMP, rubber-sheet gravity well, plasma burns owner, 6s drones, bigger mine, longer/faster scatter, clean drone/decoy copies`

### ⚑ ROUND 3 (same sitting, user feedback)
- **Wild torpedo = the worse one:** turn ×0.55 (was 2.0), speed capped at 0.8× via new `missile_wild_speed_max` — dodgeable after the first connects.
- **Mothership strike drops 25u ahead of the hull** (`strike_aim_dist`, supersedes far-point aiming; the ground ring teaches the distance) · creep 6→**8**.
- **Decoy spawns 6u behind you** — it was spawning inside your collider and the contact read as a ram (the tilt/wobble report).
- **Gravity well:** grid clipped to a CIRCLE + rim ring · lasts **5s** (was 3.5) · **catches the owner too** if you fly in · lob ball now identity-coloured (was near-black).
- **Scatter:** range **90u**, bolts 0.24u thick, reticle = plain circle (no ticks) whose segments SKIP your own hull on screen.
- **Drones:** no seek range — hunt the nearest enemy map-wide; with no enemy they prowl outward, never escort. `drone_seek_range` deleted.
- **weapons4_test restocks**: authored pickups respawn at their spots 2s after being eaten, forever.
- Verified: `weapons4_test` + `shell_probe` (11/11) headless clean.
- Suggested commit: `Weapons round 3: dodgeable second torpedo, 25u close-drop strike, circular owner-hostile gravity well, thicker/longer scatter + hull-clear reticle, roaming drones, offset decoy spawn, restocking test bench`

### ⚑ SANDBOX MODE (user ask: "remove enemies, and make the pickups infinite" — enemies half CORRECTED same day: bench-only)
Two DEV toggles in `Tuning.gd`:
- **`dev_no_rivals`** — now defaults **false** (user: "turn back on enemies. i only wanted them off for that one weapons test level"). The rivals are back in every arena; `weapons4_test` is enemy-free by simply not authoring rivals in the scene any more (deploy a DECOY as a target dummy there). The toggle stays available for a global enemy-free mode.
- **`dev_infinite_items`** — still **true** everywhere: ammo never depletes, LB re-deploys without emptying the slot, grants REPLACE (fly over any jeep/van to swap), eaten pickups regrow at their spot in ~1s (walk-in diegesis waived). `weapons4_test` additionally restocks its authored pickups itself (see round 3).
Both are dev conveniences, not design changes — the live-economy rules are all still in the code behind the flags.

### Verified
`weapons4_test` headless exit 0, zero SCRIPT ERROR · `shell_probe` **11/11 PASS** (new ids visible in the §5 distribution dump; re-run green with both sandbox toggles ON) · `kansas_probe` PASS · `arena_test` headless clean with rivals removed.

### How to playtest (`tests/weapons4_test.tscn`, or any arena)
- Jeep rows near spawn: SW pair = **SCATTER** (RB close to a rival — the pellet spray should rake it and any drones) · SE pair = **STRIKE** (aim, RB, watch the ground ring throb, then RUN — it creeps your way if you fired toward yourself-adjacent ground). Van row behind: **GRAV | PLASMA | EMP**, labelled. Mine: LB, watch the pulse accelerate, eat your own blast once on purpose. Cloak: get a torpedo pair chasing you, LB — both should go stupid instantly. Sniper: turn feel first, then the shrinking countdown circle, then "HIT!".

### Suggested commit message
`Weapons batch: scatter beam + mothership strike, gravity well + plasma trail + EMP, timed pulsing mine, cloak breaks homing, sniper feel pass (faster scoped turn, bigger inclusive reticle, shrinking countdown, HIT!)`

---

## PREVIOUS (2026-07-31, twenty-third sitting, part 3) — **THE POTATO DOCTRINE: GLOW REMOVED + FOUR OPTIMIZATIONS** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**The lag hunt, resolved into doctrine.** Mike's reports, in order: jank in the BLUE world only, predating the 6.2 models → F3 metrics HUD + F4 glow A/B built → **his A/B verdict: "glow had an impact. remove it."** → *"the very top priority for this game is performance over graphics"* → *"I don't want to be optimizing at the threshold of performance, I want to design for well below the threshold… if I ask you to do something that may compromise this, tell me."* **PERFORMANCE.md now opens with the doctrine** (headroom by design; full-screen post banned; push back on requests that spend headroom — including his).

### The five changes (all landed, all probes green)
1. **Glow OFF permanently** — `blue_glow_strength` 0.0. The one full-screen pass the blue world had is gone; the warm-loot read survives on the emissive materials.
2. **Kansas decor batched: 316 instances → 5 draw calls** (`_batch`/`_flush_batches` in kansas_arena.gd) — every fence section, hay bale and outskirts silhouette was its own node/draw; now one MultiMesh per (mesh, material) group. Identical pixels, colliders untouched.
3. **3D render scale 0.70** (`Tuning.render_scale`, applied at boot by debug_overlay) — ~half the pixel work; bilinear upscale; HUD/menus stay native-crisp. **F5 cycles 1.0/0.85/0.7/0.55 live** (`debug_scale`, new input action).
4. **Blue pickup outlines OFF** (`Tuning.blue_pickup_outline` false) — the inverted-hull next_pass drew every abductable mesh twice. Saucers keep theirs (six heroes ≠ ninety props). Night palette untouched, byte-identical.
5. **Visibility ranges on sub-pixel charm** (`Tuning.decor_cull_distance` 240) — wells and coops stop rendering where they'd be sub-pixel anyway.

### How to playtest
Kansas with F3 up: draw calls should be **hundreds lower** than last time and frame ms well under Sector 51 parity. F5 through the scale ladder to pick the sharpness/speed trade — if 0.85 is smooth **with headroom**, we can raise the default; if only 0.55 is, say so. Check the blue world still *reads*: pickups without outlines, no bloom halo, 70% render scale — art-style verdicts welcome, the doctrine says perf wins.

### Verified
`kansas_test` headless exit 0 (log line: `decor batched: 316 instances in 5 draws`) · `kansas_probe` PASS (92 slots, layout/loot/gates identical — colliders untouched) · `shell_probe` **11/11 PASS**.

### Suggested commit message
`Potato doctrine: glow removed, Kansas decor 316→5 draws (MultiMesh), 0.7 render scale + F5 ladder, blue pickup outlines off, sub-pixel decor culled`

---

## PREVIOUS (2026-07-31, twenty-third sitting, part 2) — **ROADMAP 6.2: REAL MODELS, VIA QUATERNIUS CC0** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**The Synty import, without Synty.** Mike dropped a zip library into `3d-low-poly-assets/` (now `.gdignore`d so the editor never crawls it) and named six packs: Farm Buildings, Tank Pack, Realistic Car Pack, Posed Background Characters, Buildings pack, Farm Animals. **All CC0 1.0 public domain** (verified per-pack; the Buildings zip ships no licence file — flagged in `assets/models/buildings/LICENSE_NOTE.txt`). 45 OBJ models copied to `assets/models/{farm,buildings,tanks,cars,people,animals}` with licences beside them.

### The two mechanisms (`scripts/model_lib.gd`)
- **Pickups swap their primitives for models at `_ready`, BEFORE the palette paints** (`ModelLib.dress_pickup`, called from `human.gd` / `abductable_vehicle.gd`): humans = 12 posed characters (standing/walking/running/looking-up/covering-eyes — random per instance) · military = the four tanks, **keyed to the item yielded** (a missile carrier always looks like one) · civilian = 7 cars, varied · livestock = cow/horse/pig/sheep/llama at per-species heights. The Ember/Beacon/RunningLight emissive accents survive the swap. **Both palettes verified by render:** blue = uniform warm white (unchanged rule), night = toonified MTL colours + outlines — the cop car and posed farmers at night genuinely look like a game now.
- **Kansas scenery: colliders NEVER change** — the probe-verified obstacle masses stay primitive; imported models are stretch-fitted decor shells built a shade larger (no z-fighting), luminance-laddered onto the blue value ramp (`_ladder_dress`). Barns (Barn/BigBarn alternating), silos + grain-elevator bins (ladders and all), farmhouses (5 House variants), the slim farm Windmill at centre, Quaternius fence sections on every fence line, wells + chicken coops as new yard charm.

### Two things a render caught (the pixels keep earning their keep)
- **`TowerWindmill` is a building-wide Dutch mill** — gorgeous, and a lie over the 1.1u pole collider at the map's busiest point. Swapped for the slim farm `Windmill`; the Dutch mill stays imported for a future arena.
- **MTL Kd is LINEAR-space**: laddering raw values sent every mid-brown to W_DARK — the chicken coop rendered as a black blob at the fence line. `_ladder_dress` converts `linear_to_srgb()` first.

### Verified
All 4 probes PASS (Kansas layout/loot/gates unchanged — colliders untouched) · all 20 playable scenes + menu headless exit 0, zero ERROR lines · a paint audit walked all 174 abductable meshes in Kansas: 0 unpainted · 9 windowed renders across both palettes (kept tool: `tests/_shot_kansas.tscn`).

### How to playtest
- **Kansas first — it's transformed.** Barns/silos/houses/fences in the blue ladder; tanks, cars, people, animals as warm-white silhouettes. Is category-by-silhouette (ECONOMY §5) *better* now? Can you still tell loot from scenery instantly?
- **Sector 51 for the night look:** toon-banded cars and posed people with ember glows. Check nothing reads as clutter.
- **Fly INTO things**: collision must feel identical to before (colliders are byte-identical) — call out anywhere a visual overhangs its collider badly (the water towers deliberately kept their primitive look this pass; the model's legs wouldn't have matched the fly-under colliders).
- **Perf (F3) matters**: real meshes cost more than boxes. Kansas is the heavy one.

### Suggested commit message
`6.2 via Quaternius CC0: real models for Kansas farms + all pickups (posed people, item-keyed tanks, cars, animals), luminance-laddered blue dressing, licences shipped`

---

## PREVIOUS (2026-07-31, twenty-third sitting, part 1) — **ROADMAP 6.4 FIRST HALF: EVENT SFX, ROUND 2** — ⏳ ROUND-2 SAMPLERS ON DESKTOP

**Back on the main pathway.** 6.2 (Synty POLYGON import) is BLOCKED — Mike doesn't have the packs on disk; he chose to skip to **6.4 audio**. The travel hum was the only sound in the game (every weapon deliberately silent since the racer — "all audio waits for the audio phase"). This is the audio phase.

### ⚑ ROUND 2 — his round-1 verdicts, same day ("ok good fiurst run"), both built:
- **"Crunchier. juicier. right now theyre fairly one dimensional."** Every one-shot re-layered on one grammar: click/crack transient on the front + sub layer under the body + `_sat` tanh drive (the crunch) + `_decim` sample-hold grit — the two juice knobs, per recipe. Booms grew growl tails and more crackle; the gun a knuckle and a thump; the sniper a chest punch; the voomp a wet pop, a sub thump and an end-flick "gulp!".
- **"The abducting sound is a likke brrrp. it should be a sustained sound that runs while u are abducting."** The per-grab one-shot is GONE. A **looping beam hum** (`beam_loop`, 0.5s, exactly periodic + crossfaded air) runs while anything is in transit — `tractor_beam._update_hum` fades it in/out; every saucer's beam hums, positionally, so a lit beam across the map SOUNDS lit too. **The pentatonic run moved onto the completion voomps** (`_on_abducted` — where "the voomp lands" always pointed), so §11's musical hoovering survives: hum underneath, climbing voomps on top. The separate "gulp" is deleted; completion IS the voomp.

### WHAT LANDED: fourteen synthesised event sounds, wired everywhere
`scripts/sfx.gd` (new autoload `Sfx`, registered after GameState): every sound baked ONCE at boot (~130 ms, measured) into 16-bit PCM `AudioStreamWAV`s — **no audio files anywhere**, so licence is a non-issue and playback costs the mixer only. 12 pooled `AudioStreamPlayer3D` + 4 flat players, oldest-stolen.

- **THE ABDUCTION GRAMMAR (round 2)**: the sustained `beam_loop` hum while anything is in transit + a completion **voomp** per landed capture; completions inside `sfx_run_window` 1.8s climb a minor-pentatonic ladder (0/3/5/7/10/12/15/17 semitones), reset on lapse, per owner. Hear `voomp_run_demo.wav` — it plays the whole grammar (hum under, run on top) in one listen.
- **The SWIPE cue** (WEAPONS_SPEC §4.4 "distinct sound cue" — the last unbuilt readability requirement of the signature move): a rising whoosh with a bright two-note "got it". Nothing else in the mix rises like it.
- **Weapons**: gun zap per round (±6% pitch jitter, 10/s), sniper crack-and-fall, a torpedo thump **per tube on its own beat** (the delayed second launch is audible as a second launch), mine drop thunk, drone lasers = the gun zap up a third and quiet.
- **Booms**: ONE explosion voice — `Health.explode()` plays it straight (covers every wreck at the end of the tumble, `defer_burst` timing for free); missiles (1.3×, impact ≠ fizzle), mines (1.1×) and drone pops (1.8×, small) reuse it pitched. Radial blast has its own pressure-wave boom with a ring-mod "energy" mid.
- **Hit feedback stayed on the ONE signal** (CLAUDE.md rule): `Sfx` subscribes to `GameState.damage_dealt` — an 80ms-rate-limited tick at the victim, and the player's hurt voice when YOU take ≥ `sfx_grumble_min_damage` (4 — wall grazes at 1-3 stay silent).
- **Two banked sounds spent exactly as reserved**: the round-6 droid **GRUMBLE** ("this sounds like taking damage") is the hurt voice; the **GLASS WHIRR** ("reserved for SPECIAL STATES — shield up, cloak, or boost") activates exactly those three, pitch-named: shield 1.0 · cloak 0.85 (vanishing) · boost 1.15 (surging).
- **Doppler** (the roadmap item): a seamless-looping whoosh on every missile (`Sfx.attach_loop`, physics-step tracking) + the chase camera as the listener half. That's the only doppler pair; it's free otherwise.

### THE BENCH RULE HOLDS — judge from the Desktop, not from prose
`tests/_render_sfx.tscn` renders through the **same static synth funcs** the game bakes (fixed noise seeds — byte-equal). On the Desktop at **`Desktop\ufo-hums\sfx\`**:
- `sfx_sampler.wav` — all 14, numbered order, each twice, peak-matched (character on trial): **1 beam_loop (2.2s of the sustained abduction hum) · 2 voomp** · 3 swipe · 4 gun · 5 sniper · 6 torpedo · 7 mine_drop · 8 deflect · 9 blast · 10 boom · 11 hit · 12 grumble · 13 special · 14 whoosh
- `sfx_mix_balance.wav` — same order once at in-game relative levels (balance on trial)
- `voomp_run_demo.wav` — the abduction grammar: hum underneath, a six-capture run climbing the ladder, then the reset

**Dials** (Tuning, + NUMBERS.md table): `sfx_master` 0.7 (0 = kill switch) · `sfx_beam_gain` / `sfx_weapon_gain` / `sfx_boom_gain` / `sfx_voice_gain` · `sfx_run_window` · `sfx_unit_size` 12 / `sfx_max_distance` 160 · `sfx_grumble_min_damage` 4. Per-sound balance = `sfx.gd LEVELS`.

### Verified
Throwaway harness (deleted) **39/39** — all 14 baked with sane durations · whoosh loop seam ≤ the largest in-signal step · the run ladder climbing, per-owner, resetting on lapse · `sfx_master` 0 silencing · `attach_loop` parented with doppler on · a 1-damage wall graze NOT grumbling and a 10-damage hit grumbling · full bank re-synth timed at 130 ms. · **All 4 probes PASS** (shell 11/11, kansas, population, crucible) · **all 17 playable test scenes + the menu headless exit 0, zero ERROR/SCRIPT ERROR** · the render tool wrote all three WAVs clean.

### How to playtest this batch
- **Listen to the three WAVs first** (`Desktop\ufo-hums\sfx\`) and verdict by number — retunes happen in `sfx.gd`'s recipes and re-render byte-identically.
- **Then fly.** Hoover a row of humans: does the climbing voomp run feel musical? Fight: can you tell shot/hit/deflect/boom apart with your eyes shut? Get swiped: does the cue read instantly?
- **Watch the mix against the travel hum** — events should sit clearly above the bed without startling. `sfx_master` is the one knob; family gains next.
- **A torpedo passing close should doppler.** Subtle by design.
- **Deliberately NOT built yet** (awaiting your verdicts first): ambience, music, sniper charge tick, drone swarm chatter.

### Suggested commit message
`6.4 first half round 2: layered/driven event SFX (crunch+grit grammar), sustained abduction beam hum with completion-voomp pitch runs, swipe cue, hurt grumble, special-state whirr, missile doppler`

---

## PREVIOUS (2026-07-29, twenty-second sitting) — **SIX-ITEM USER BATCH: DRONES, SNIPER ×2, START SCREEN, SAUCER MATERIALS, TORPEDO** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Six asks, all built and verified — plus four bugs the investigation turned up that Mike did not report, one of which has been shipping wrong.** Note the previous three batches are ALSO still unplayed; their checklists stand.

### 1. HOW DRONES WORK — answered, and the HUD now answers it too
The mechanic is unchanged (WEAPONS_SPEC §2.3). RB releases `drone_count` **4** mini-copies of your own hull out of the underside **one at a time** (`drone_release_interval` 0.3s), each lingers at the ship for `drone_muster_s` **1.2s**, then **hunts the nearest enemy saucer** within `drone_seek_range` **60u** — attack dogs, not escorts — orbiting it at `drone_standoff` **10u** and firing hitscan lasers (`drone_laser_damage` **2**, range **30u**, LOS-gated). Each drone dies three ways: **one hit of anything · one enemy saucer touching it · its own tenth shot.** No lifetime. Global cap of two owners.

**Why it read as unclear: the slot went blank the moment you pressed, and nothing on screen ever mentioned drones again** — so the ~4 seconds of release-plus-muster before anything engages looked like the button had done nothing. The RB square now keeps reporting a live swarm, dimmed, with the count (`OUT 4` → `OUT 1`), off the new `DroneSwarm.live_count()`. **It is a readout, not a loaded slot** — the trigger really is empty and the dim edge says so. No mechanic changed; if it still reads badly, the mechanic is what to change next, not the HUD.

### 2. THE SNIPER'S FOLLOW-THROUGH
*"It fires as my camera is switching from zoomed sniper mode back to normal."* Literally what the code did: `_fire()` dropped `is_charging()` in the same frame it drew the beam, so the 0.2s blend-out and the 0.25s flash ran on top of each other. Split into two questions: **`is_charging()`** still ends at the trigger (speed and turn rate come back instantly — the commitment is not longer) and **`camera_hold()`** keeps the zoom for `sniper_shot_hold_s` **0.6s** after. Beam flash 0.25 → `sniper_flash_s` **0.4**. A CANCEL snaps back immediately — there was no shot to watch.

### 3. THE SCOPE: NO BAR, THE RETICLE MOVES
*"It shows a large bar — do not show that. Make the reticle travel up/down as you go left/right if there is a target, like the machine gun reticle does."* The tall SLOT and its rails are deleted; the blackout is one fat ring around a circle again. **The circle's centre now rides the height the shot lands at** — the sniper exposes `aim_point()` (free: the telegraph already cast that ray) and the scope eases onto it with `reticle_elevation_lerp`, the same dial and the same contract the machine gun's crosshair has had since 2026-07-26. X is still pure facing. `weapon_elev_cone_deg` **10** is untouched and simply no longer drawn: it decides whether the reticle can reach a target, and the reticle reaching it is the readout.

### 4. ⚑ THE START SCREEN — three separate faults, only one of them the one reported
- **Every pad button selects.** The old fix listed five SDL indices, and a list is exactly what keeps being wrong on a pad Godot has no mapping for. Inverted: **only the four D-pad directions do not select.**
- **⚑ Menu buttons were changing scene from inside input dispatch**, tearing the menu — and `MenuNav` itself — out of the tree mid-event. It threw `Cannot call method 'set_input_as_handled' on a null value` **on every single pad select** and nobody had noticed. Presses are deferred now; `match_result` routes both choices through one `_choose()` that also enforces one choice per screen.
- **⚑ SECTOR 51 HAS BEEN RENDERING UNDER A LEFTOVER DAYTIME ENVIRONMENT.** `sector51.tscn` still ships the pre-6.1 `WorldEnvironment` (blue sky, tan horizon, fog) and a `Sun` as its own children; `_build_night` scanned only `get_parent()`, found neither, and added a SECOND of each. **Two environments in one viewport is undefined and load-order dependent** — the arena was rolling a die between its night sky and a stale day one, and being double-lit either way. A render taken today came out in **full daylight**. Fixed by scanning `self` too and by ASSIGNING rather than skipping (which is what Kansas and the Crucible already did).
- **Plus a LOADING beat.** Building Sector 51 blocks the thread ~350ms here and longer on the low-spec target; the menu used to change scene in the same breath as the press, so the last thing on screen was a menu that had stopped responding — and the reasonable response to that is to press it again.

**⚠ Honest limit: I could not reproduce a literally black screen** across 3×16 button presses and 3 full menu→arena rounds. What I found instead were two nondeterministic faults on that exact path plus a hard error on every press, all fixed. **If it still goes black, say so and say which arena** — the next place to look is the low-spec GL driver, which I cannot see from here.

### 5. THE SAUCER: GREEN METAL, GREEN GLASS, GREEN LIGHTS — and the silver respawn was a cloak bug
The blue-world saucer had **two** material classes, and the dome was lumped in with the rim lights because both were authored emissive. Now three, with `saucer_hulls.gd` stamping a `part_class` tag so they are separable: **hull = metal** (`blue_saucer_metallic` 0.85 / `blue_saucer_roughness` 0.22, Schlick-GGX, lowest emission so the moon still models it) · **dome = glass** (`blue_glass_alpha` 0.5, roughness 0.04, rim 0.85, no outline pass) · **lights = lights** (`blue_light_emission_mult` 3.0×). Hue never varies — finish and value only, so the one-colour identity rule and the forward tell both survive. **The classic Dome is tagged glass WITHOUT changing the material it ships with**, because night paints from the material and had to stay byte-identical (verified: it is).

**⚑ The "respawns silver with green lights" half was a real bug and not about materials at all.** `cloak_item` restored by setting `material_override = null` across the Visual. That IS the correct restore under NIGHT, where identity lives in per-surface overrides — but the BLUE palette paints the hull THROUGH `material_override`, so ending a cloak stripped the saucer back to the raw `#1A1A24` hull the builder ships, with the emissive lamps surviving underneath. **Ending a cloak includes dying** (`is_wrecked` zeroes the clock), which is why it presented as a respawn bug. Saucers expose `repaint_hull()` now. Repainting a *live* saucer also made a second latent bug reachable — `shield_item` parents its bubble under `Visual`, so `paint_saucer` now skips `ShieldBubble`, or a shield would become a solid green shell.

### 6. THE SECOND TORPEDO WINDS UP OVER 1.7s
`missile_wild_speed_up_s` 0.9 → **1.7**. The wind-up IS the course correction and it was over before you could read it as one. Costs ~12u of its ~316u reach.

### Also fixed, unreported: the ArtPipeline material cache was keyed on an RID
`_cache` is a static outliving every scene change, keyed on `str(material.get_rid())`. **RIDs are indices into a free list** — free one world's materials and the next world's get the same numbers back, so a lookup could return the toon material built for something else entirely. Keyed on the `Material` object now (a Dictionary key holds a reference, so the RID cannot be recycled underneath us), split by variant, and dropped by `ArtPipeline.clear_caches()` from `GameState._leave_match` on every transition.

### Verified
**`tests/shell_probe.tscn` is PERMANENT and PASSES** — 16/16 windowed, 11/11 headless. It walks all 16 pad indices (asserting the D-pad still navigates), asserts no engine error on a press, asserts **exactly one WorldEnvironment and one DirectionalLight** in the loaded arena, and asserts three consecutive loads render the same non-black frame. That path had no test at all and broke twice. · Throwaway harness (deleted) **22/22**: the wind-up reaching full at 1.7s · the camera hold outliving the shot while `is_charging()` does not, and expiring on the dial · `aim_point()` live · **a cloak ending and the hull coming back painted** (the bug, caught) · three distinct materials with metal/glass/lights ordered right, one hue across all three, the shield bubble untouched, and **night still leaving `material_override` clear** · drones counted through the staggered release without double counting. · **All 19 playable scenes + both arena probes + the menu headless exit 0**, zero SCRIPT/engine ERROR (the known 1-ObjectDB-leak warning only); `kansas_probe` and `population_probe` still PASS. · **Renders:** the saucer from five angles in both palettes (night unchanged), the scope with a target level/above/below and with none, the post-shot follow-through, and the drone HUD loaded/deployed/late.

### How to playtest this batch
- **The start menu, pad only.** Every button should press the selection on both screens; the D-pad must still move it. Watch for the LOADING label. **If it still loads black, tell me which arena and whether it was the first start of the session or a later one.**
- **Sector 51, and just look at it.** It should be the dark violet toon night, not a blue-sky desert. If it has been reading wrong to you all along, this is why.
- **Snipe someone above or below you.** The reticle should slide up/down onto them and go red; no bar anywhere. Then watch what happens when it fires — you should see the beam and the impact before the camera comes back. Dials: `sniper_shot_hold_s` 0.6, `sniper_flash_s` 0.4.
  - *Noticed while rendering, PRE-EXISTING, deliberately not changed:* taking a hit WHILE scoped washes the whole screen in the attacker's colour, because the zoom camera sits inside your own hit-flash shell. It is more noticeable now the zoom lasts longer. Say the word if it bothers you.
- **Kansas, and look at your own hull.** Metal body / glass dome / lit lamps, all one green. Dials: `blue_saucer_metallic` 0.85, `blue_saucer_roughness` 0.22, `blue_glass_alpha` 0.5, `blue_light_emission_mult` 3.0.
- **Then cloak, let it end, and die.** The hull must come back green both times — that was the silver bug.
- **Drones: press RB and watch the RB square.** Does `OUT 4` counting down tell you what you needed, or is the confusion about what the drones DO once out (they hunt the nearest enemy, they do not escort you)?
- **Torpedoes:** does the second tube read as a second tube now the wind-up lasts 1.7s?

### Suggested commit message
`Sniper follow-through + moving scope reticle, green metal/glass/light saucer, one Sector 51 environment, any-pad-button menus, drone HUD readout, 1.7s torpedo wind-up`

---

## PREVIOUS (2026-07-28, twenty-first sitting) — **EIGHT-ITEM USER BATCH: FLAT ART, TORPEDOES, PAD, SOUND, CLOAK, SNIPER, KILL CREDIT, WALLS** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Mike sent eight asks in one message; all eight are built, verified and documented.** Nothing here has been played — and note that the Kansas/blue-world batch and the six-item batch below it are ALSO still unplayed. Their checklists stand.

### 1. THE BLUE WORLD IS LIT LOW-POLY, NOT FLAT
*“The ufo in the blue world spec looks too flat. Eliminate the flat art spec element and make the world just low poly 3d.”* **Three** separate things were producing that, all lifted in `PALETTE_BLUE` only: saucers and pickups were `SHADING_MODE_UNSHADED` (a solid colour from every angle — the craft was its own silhouette and nothing more), the world ran the banded toon shader, and the terrain ran the banded terrain shader over its vertex colours. Now one moon, ordinary lambert, specular off, roughness 1, **emission kept underneath** — emissive and lit are not alternatives: emission is still what makes a saucer visible at range and what feeds the bloom, the moon is what gives it form. **A low-poly mesh lit that way shades face by face, so the geometry does the work the shader was faking.** The colour system (three classes, nothing borrows) is untouched. **NIGHT is byte-identical** — that look is approved and this was about the other world.

**The one thing that needed a second decision:** the banded shader *guaranteed* a visible shadow band (lit × 0.55); real lambert doesn't. At the old ambient every face turned away from the moon went black, so it came up to land the shadow side at about a third of the lit side. **`Tuning.blue_ambient_energy` is the dial and it is the one number here still wanting an eye** — too low is black walls, too high is a washed world.

### 2. THE SECOND TORPEDO IS A SECOND TUBE
*“Too much of an angle — it looks like a faulty gun.”* It did: both torpedoes left the same muzzle in the same frame with one 40° off the nose. Now it fires **200 ms later** (from wherever the ship is by then), only **5-20°** off the line rolled per shot, and **slow — 45% speed winding up to full over 0.9s as it corrects**. The wind-up *is* the correction. Both launchers queue it identically; a wreck drops a pending tube rather than firing off a corpse.

### 3. EVERY FACE BUTTON SELECTS ON BOTH MENUS
Only `ui_accept` (A on the stock SDL index) was bound, so a pad reporting its face buttons elsewhere had nothing. A/B/X/Y/START are read raw in **`_input`**, ahead of the focused Control — the only place a button the engine has no binding for can be seen at all — and the event is marked handled so the stock A path can't also fire. **Accepted cost:** the results screen loses B-as-RETURN-TO-MENU; “they should all work to select” and “B cancels” are the same button. ESC still backs out.

### 4. THE BOB SWELL — built from the knob, not from prose
Mike performed it: hand on the volume knob at 20%, up to 40% as the saucer sinks, back to 20% as it rises. Implemented literally — the whole converged mix is scaled between `engine_bob_quiet` 0.20 and `engine_bob_loud` 0.40 off `bob_norm()`, the same one number that positions the hull, **interpolated per sample** across the buffer (a level that steps once a frame is a zipper, not a swell). **This is not pass 1 returning:** pass 1 moved PITCH cyclically, which is what made it an event you had to endure. Level is what a knob does. The eight-round recipe underneath is byte-untouched.

### 5. CLOAK: 20s CLOCK, AND DAMAGE NO LONGER REVEALS
Reverses part of the same day's earlier call. `cloak_s` is back at 20; the `damage_dealt` hook is gone; firing still ends it outright. **Why it matters in play:** the timerless version was worthless in traffic — one stray tracer you couldn't see coming switched the lights on, so it only worked where nothing was happening. It is now a hiding place you can be *shot inside of*, and the clock is what stops that being free.

### 6. THE SNIPER REACHES UP AND DOWN — and so the scope had to change shape
*“It should flow up/down to meet targets that are not on your exact horizontal aim line. The machine gun already does this. All similar forward projectile weapons should work like this.”* AIMING_SPEC §4 always said elevation to the mark is automatic — facing has no vertical axis to aim WITH — but the sniper tested the **full 3-D angle** against one cone, so cutting that cone to 1.6° started demanding vertical precision the controls cannot express. Split in two: **bearing** vs `sniper_hold_cone_deg` (unchanged — still the whole skill test) and **elevation** vs the new `weapon_elev_cone_deg` (10°). **The scope moved with it or the “what you see is the hit test” contract would have become a lie in the vertical:** the aperture is a tall SLOT now — the same small circle plus two faint vertical rails, blackout as four rects instead of one fat ring. The machine gun (magnetism) and the rival gun (aims in 3-D) already behaved correctly and are untouched.

### 7. ⚑ KILL CREDIT IS NOW **SHARED** — the third rule, and the reason for it
His second report is the mirror of the first: *“I laser-snipered a ufo to kill it, felt great, but at the end of match saw I didn't get credit.”* Killing-blow credit produced complaint #1 (you grind someone down, a stranger finishes, they score). Most-damage credit produced complaint #2 (you land the killing shot, someone else's earlier chipping outvotes you). **There is no ordering of one winner that doesn't rob a player who genuinely earned it, because in both cases both players did.** So the kill isn't awarded any more — it is shared: **the finisher always scores, and so does every other attacker who dealt ≥ `kill_credit_share` (25%) of that life's damage.**

**This is not an assist currency and CLAUDE.md §5 still holds** — the board is one number; what changed is that it stopped taking a kill off one player to hand it to another. Chip damage still buys nothing, and the ledger has already forgotten anyone who left the fight 10s ago. **Accepted cost, and the thing to watch in play:** a rival who lands a 1-damage finisher on a saucer you nearly killed now *also* scores. That is the deliberate price of never taking anything away — `kill_credit_share` is the dial if it reads as too generous, and “finisher always scores” is a one-line change if the steal itself is the problem.

### 8. WALLS BARELY HURT
`hard_hit_damage` 10 → **1**, `crash_impact_damage` 35 → **3**. Geometry is a speed and control tax now, not a health tax: the crush, the rebound and the tumble are untouched, so a wall still costs you the fight and can't kill you — saucers do that. **The non-obvious half:** the crash *rock* is priced per point of damage, so cutting the damage 12× would have quietly deleted the play-tested wipeout feel with it. `tumble_wall_kick` was rescaled 0.09 → **1.6** in the same edit to hold the same ~5 rad/s out of a perpendicular slam. Ram-into-wall kills still score — the ledger keeps the shover's entry.

### Verified
Throwaway harness (deleted) **48/48** — the 80% damager AND the finisher both scoring, chip damage scoring nothing, a wall kill crediting the shover, a suicide crediting nobody, stale damage buying nothing · a cloak surviving a damage event, running the full 20s, and dying to a shot · wall damage inside 1-3 with the rock preserved · the bob mapping (sinking = loud) · blue-world materials lit rather than unshaded, outlines kept, blue terrain plain and **night terrain still banded** · one pull launching one torpedo with the second queued, not arriving early, arriving on time, inside 5-20°, leaving slow and reaching full speed · the sniper reaching 12u above and below the aim line at 100u, still missing beyond the window, still missing 12u to the SIDE — **plus a negative control that closes the elevation window and confirms the old miss comes back**, so that test is testing the dial and not just an easy dummy. **All 20 playable scenes + both probes + the menu headless exit 0**, zero SCRIPT/engine ERROR (the known 1-ObjectDB-leak warning only); `kansas_probe` and `population_probe` still PASS. **Plus five renders of Kansas** — which is how the ambient problem in item 1 was found and fixed.

### How to playtest this batch
- **Kansas first, and just look at it.** Does it read as low-poly 3D now rather than flat? Check three things in particular: your own hull (dome vs rim vs underside should separate), a barn or silo in the ring (roof planes and cylinder shading), and whether any wall has gone to solid black. `Tuning.blue_ambient_energy` up if it's too dark, down if it's washed.
- **Then check nothing regressed in the night world:** `tests/arena_test.tscn` must still be the banded toon look with dark hulls and identity strips.
- **Fire torpedoes and WATCH the second one.** Does it read as a second tube — dropping out, swinging onto line and accelerating — or still as a misfire? Dials: `missile_wild_delay_s` 0.2 · `missile_wild_launch_min/max_deg` 5/20 · `missile_wild_speed_start` 0.45 · `missile_wild_speed_up_s` 0.9.
- **Both menus with the pad only.** Every face button should press the selection on both screens. Remember B no longer returns to menu from results — that was the trade.
- **The sound: hover still and listen.** It should be much quieter overall (average ~30% of what it was) and breathe with the bob — louder as you sink, quieter as you rise. Is 20–40% the right window, or does it want to be louder/wider? Then fly fast: the bob flattens with speed, so the swell flattens too and it settles at a steady 30%. **Is that right, or should travelling keep the swell?**
- **Cloak in a real fight now.** Pop it in traffic and see whether being shootable-but-hidden feels good for 20s.
- **The sniper is the one to feel.** Take a shot at someone clearly above or below you — it should connect. Does the slot aperture read, or is it strange to look through? `weapon_elev_cone_deg` (10) is the height of it.
- **Kill credit: try to be robbed.** Grind a rival down and let someone finish — you should get KILL, not ASSIST. Then finish someone you barely touched — you should get KILL too. **The question for you is whether shared kills make the board feel inflated.**
- **Fly into walls on purpose.** 1-3 hp should feel like nothing while the crash still rocks and slows you. Watch whether rivals now suicide into geometry with impunity.
- **Perf (F3):** the blue world now lights every surface instead of banding it — cheaper if anything, but measure it.

### Suggested commit message
`Lit low-poly blue world, second-tube torpedoes, shared kill credit, bob-swelled travel sound, 20s cloak, sniper elevation, pad face buttons, soft walls`

---

## ⚑ PREVIOUS (2026-07-28, twentieth sitting, part 2) — **KANSAS + THE BLUE WORLD, AND EVERY SAUCER IS ONE SHAPE** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

Two new root specs landed (`ART_DIRECTION_SPEC_BLUE_WORLD.md`, `KANSAS_ARENA_SPEC.md`) and both are built, plus the shared-hull ruling. **Play it at `tests/kansas_test.tscn`.** Nothing existing was replaced — Sector 51 is still the default arena and still renders in the night palette, verified by render.

### THE BLUE WORLD IS A MODE, NOT AN EDIT
The spec's own header says it supersedes the §4 palette **for its test world only, so the two can be compared** — so it is a palette *mode* in `ArtPipeline`, and **every arena now declares which one it is built in** (`declare_palette`, first thing in `_enter_tree`). Sector 51 and the Crucible declare NIGHT; Kansas declares BLUE. Everything that isn't scenery paints itself through two new entry points, `paint_saucer` / `paint_pickup`, so the three-class rule is enforced in one place instead of at every call site.

- **The world** is one desaturated blue hue, value and silhouette only — a six-step ladder, and **nothing in the world is emissive.** Sector 51 and the Crucible light their scenery with cold blue glow strips; Kansas deliberately doesn't, so the only glowing things are the saucers and the loot.
- **Saucers** are whole-body vivid saturated: green (you) · yellow · orange · red · pink · purple. **None is blue** — blue is the world. The spec offered six candidates for five players and asked for one to be dropped; we field six combatants, so all six are used and spec open #1 resolves itself.
- **Pickups** are one shared uniform warm-white emissive material on every mesh of every abductable — same hue, same brightness, by rule. Categories read by silhouette only.
- **Bloom** is on and deliberately tight (glow levels 1-2). `Tuning.blue_glow_strength = 0.0` kills it outright — first dial to reach for if the frame rate dips.

### ⚑ A render caught the one thing the palette spec doesn't cover
Painted literally flat, per §3, **you cannot tell which way a saucer is pointing** — and facing IS the aim. So the accent parts (nose, canopy, rim lights) burn ×2.6 hotter with albedo half-way to white. That's not a second colour: it's **value** variety inside one hue, which is exactly the technique the spec prescribes for the world. Written back into the spec as new §3.2.

### EVERY SAUCER IS THE SAME SHAPE — sidelined, not deleted
All UFOs build your classic hull. `Tuning.saucer_hull_override` is the whole mechanism; `saucer_hulls.gd` keeps all five builders intact behind a one-line diversion, and setting the flag to `""` restores per-profile silhouettes with no other edit anywhere (there's a test asserting that restore still works, so the sidelined system can't rot). **Shape only** — stats and the size multiplier still vary, so a Mothership is the same silhouette, bigger and tougher.

### KANSAS — center-and-ring
Ten farmsteads (barn + paired silos + farmhouse), two grain-elevator stacks flanking the east gate, water towers, a centre windmill, all in a cover ring from r98 to r206 around an **open middle** with the densest and best loot and nowhere to hide. Four cardinal gates are the only ways in. Painted on the Kansas quarter-section grid with centre-pivot irrigation circles. Military yield is spec §5.1's recommended option 1 — **the National Guard driving in along the roads**. Regen is diegetic per §5.3: farmers out of doorways, cows off pasture gates, vehicles down the roads. **Everything shorter than hover height is decor with no collider** — a 2u fence collider is read as *ground* by the hover ray and would lift saucers onto it.

### Verified
**`tests/kansas_probe.tscn` is permanent and PASSES** — it audits the palette declaration, population + §5 bias, cover clearance (min 15u vs hover 9), respawn clearance, plains slope (0.10 ≈ 6°), the centre being 3.6× denser per unit area than the ring, the open middle *staying* open, and **all four gates being flyable**. Throwaway harness (deleted) **23/23**. All 19 scenes + the menu headless exit 0, zero SCRIPT/engine ERROR. **Plus seven renders** — and looking caught five things exit codes couldn't: the missing forward tell (above), gate approaches painted as angular wedges that fanned into searchlights on the ground, dark roofs making the ring read as a hole from the air, a pre-whitened bubble... and the probe caught four more before a screenshot could (a grain elevator parked in a doorway, the barnyard drawing no offensive loot at all, a farmhouse clearing hover by exactly 3u, a respawn point falling back onto a barn).

### ⚑ And a real bug that was quietly breaking identity colour everywhere
`GameState._combatants` never dropped freed entries, and identity colour is `combatants().find(body)` — `Array.find()` across a freed element throws and returns -1, so **every saucer got the player's colour**. Hidden in normal play because `reset()` runs on scene transitions. `register()` prunes now — and the prune had to be written with **untyped locals**, because `for c in _combatants` types the loop variable and a typed read of a freed node throws *before* the validity guard, so the first version of the fix silently did nothing. Third time this trap has bitten: **`is_instance_valid` before `as`, and never iterate a typed array of possibly-freed nodes.**

### How to playtest Kansas
- **The palette is the test.** Fly the middle: can you track five rivals by colour alone, at range, against the blue? Can you tell a cow from a tractor from a farmer by silhouette alone now that they are all the same warm white? (Spec §4's fallback — a muted warm tint per category — is deliberately NOT applied; it's only for categories that actually confuse in play.)
- **Can you tell which way you and other saucers are pointing?** That's the §3.2 addition. If the hot nose still isn't enough, say so — it's the one place I departed from the spec text.
- **Does center-and-ring work?** Sit in the ring and fight; then cross into the middle for the good loot and see whether it feels like a commitment or just like a walk. Dials: `CENTER_R` 92, four gates at ±11°.
- **Is the loot balance right?** The middle is 3.6× denser on purpose (spec §6). Too greedy, or not tempting enough?
- **Perf (F3) matters more here than usual** — glow is a new full-screen pass, and this arena has 57 obstacles plus a lot of decor. If integrated graphics dips, `blue_glow_strength = 0.0` first.
- **Then check nothing regressed:** `tests/arena_test.tscn` must still be the night look with dark hulls and identity strips.

### Open, and deliberately so
- **No arena-select UI** — Kansas is a test scene, exactly like the Crucible. START GAME still loads Sector 51.
- **`arena_test` still renders in DAYLIGHT** (the carried 6.1 bug below). Kansas owns its own environment, so it isn't affected.
- The blue spec's §4 muted-warm-tint fallback is unapplied by instruction; spec opens #2/#3/#6 are first-pass values to be tuned by eye.

### Suggested commit message
`Kansas farmland arena in the new blue-world palette; all saucers share one hull (variety sidelined)`

---

## ⚑ PREVIOUS (2026-07-28, twentieth sitting, part 1) — **SIX-ITEM USER BATCH: KILL CREDIT, GAMEPAD MENUS, GUN SPREAD, SHIELD LOOK, CLOAK, SNIPER RETICLE** — ✅ PLAYED & APPROVED (2026-08-01 blanket verdict)

**Mike sent six asks in one message; all six are built, verified and documented. Nothing here has been played.** Note the *previous* six-item batch and the travel sound are ALSO still unplayed — see the sitting below; that checklist stands.

### 1. KILL CREDIT NOW FOLLOWS DAMAGE — the fairness fix
His report: *"I did 80% of the damage, then another ufo killed it and got credit. It felt unfair."* Every saucer now keeps a **per-life damage ledger**; the kill goes to **whoever did the most**, and the killing blow only breaks **ties**. An attacker's entry expires 10s after their last hit (`damage_credit_memory_s`), so old chip damage can never out-vote the saucer you actually just fought, and it's wiped on respawn.

**I considered separate assist scoring and rejected it** — the board is one number ("most kills wins", CLAUDE.md §5), and a second currency needs columns, a results line and a rule about what an assist is worth, to answer a question one number already answers. But the *feedback* had to move: since credit no longer follows the last shot, the crosshair KILL callout can't hang off the `lethal` flag or the HUD would claim kills the board didn't give you. New `GameState.kill_scored(killer, victim)` drives it, plus a **quieter ASSIST callout** when someone else was credited for a saucer you'd been hurting — without it the new rule reads as the game eating your kills. **Deleted:** `kill_credit_window` (the ledger does shove-into-a-wall credit strictly better).

### 2. GAMEPAD ON BOTH MENUS
`scripts/menu_nav.gd`, one node per menu. **Left stick** (one push = one move, with a re-arm threshold), D-pad, A to press, **B on the results screen = RETURN TO MENU**, and hovering focuses so mouse and pad never disagree. It's a **fallback, not a re-binding** — Godot's defaults already cover the pad and the viewport consumes what it handles, so this node only sees what the engine didn't and the two can't double-fire. What it actually fixes: focus lost to a stray background click (any nav press re-grabs), the left stick (defaults lean on the D-pad), and hover/pad disagreement. Both screens now draw a **lit plate on the selection** instead of just recolouring the word — on a pad the selection is the only cursor there is.

### 3. THE MACHINE GUN BARREL WALKS
*"Each bullet should be moved within the cone from the last bullet's fired aim… not one side, fire, the other side, fire."* Exactly that: each shot steps ≤30% of the cone from where the last one went, with a gentle pull back toward the aim line so it can't camp the rim, still hard-clamped to the same 2.5° cone. **Accuracy is unchanged — only the order the rounds arrive in.** Between bursts the barrel settles home, so a fresh pull opens near centre.

### 4. THE SHIELD IS AN OVAL, AND THREE MORE FREE THINGS
Your suggestion (squashed to a saucer shape, 0.58) plus: a **front-culled additive copy of the shell** — you're seeing its far inner wall, and the path through the bubble is longest at the rim, so the silhouette lights up on its own (a fresnel out of geometry, not a shader); **two counter-rotating bands** (motion is what makes it read as energy rather than a decal); a slow opacity breath; and a 7% swell on every deflect. **Cost: four unshaded meshes, no shader, no texture, no light, no particle — and only while a shield is up.** It wears your identity colour.

### 5. CLOAK HAS NO CLOCK
Lasts until you **fire** or **take damage** (or wreck) — `cloak_s` and `cloak_fire_reveal_s` are deleted, and firing now uncloaks outright instead of showing you at 50% for a beat. Damage hooks the same `damage_dealt` chokepoint everything else uses, so a bullet you happened to fly into still finds you and switching the lights on is the price. It's a positioning tool with an honest cost now: you can't shoot from inside it, and no clock bails you out of a bad hiding place.

### 6. THE SNIPER RETICLE IS 80% SMALLER
`sniper_hold_cone_deg` **8.0 → 1.6** — 80% off the radius of the circle you see: **~189px across → ~38px**. Because the circle *is* the hit test, one dial moved the weapon and the HUD together. Two drawing numbers stopped being fixed pixels, and **a render caught why that mattered**: at 38px the TARGET corner brackets were the same size as the reticle and read as a smudge, so they're deleted below a 60px radius — the whole circle turning red says it louder anyway.

### Plus one latent crash, found by this batch's harness
`player_ufo._probe_excludes` and `GameState.respawn_point_for` both did a **typed cast before their validity guard** on the combatants list, which keeps entries for freed saucers — "Trying to cast a freed object" once per saucer per physics frame on teardown. Same shape as the fifteenth sitting's assist-mark fix. Both fixed. Standing rule: **`is_instance_valid` before `as`, never after.**

### Verified
Throwaway harness (deleted) **34/34** — the 80% damager beating the finisher, ties going to the finisher, stale damage losing, a wall kill still crediting the shover, a suicide crediting nobody · the barrel's worst step inside its budget over 400 rounds while never leaving the cone, and settling home · a cloak surviving 60 simulated seconds then dying to a shot and to a hit, with the hull genuinely un-ghosted after · the shield's four unshaded meshes, the oval, the front-culled glow, identity tint, counter-rotation · the cone at 1.6° and the derived pixel radius · pad nav moving, wrapping, refusing to scroll on a held stick, re-grabbing lost focus, and staying deaf while hidden. **All 17 playable scenes + the menu headless exit 0, zero SCRIPT/engine ERROR** (the known 1-ObjectDB-leak warning only). **Plus five rendered PNGs** — and looking caught the bracket problem above and a shield that had been pre-whitened into generic glass. Both fixed and re-shot.

### How to playtest this batch
- **Kill credit is the one to feel.** Grind a rival down, let another one steal the finish, and check the board: the kill should be yours, and the other player should see ASSIST. Then do it the other way — finish someone you barely touched and confirm you get ASSIST, not KILL. **Is 10s the right memory?** (`damage_credit_memory_s`.) Too long and a fight you left still counts; too short and a running battle loses its history.
- **Menus with the pad only — put the mouse down.** Title → START → play → results → PLAY AGAIN → results → B → menu. Never touch the keyboard. Then click the background on the menu with the mouse and try the pad again: it must recover.
- **Hold the machine gun on a strafing rival at range.** The stream should now snake rather than jitter. Dials: `gun_spread_step` (0.30) · `gun_spread_recentre` (0.90) · `gun_spread_settle` (5.0). If it feels *too* smooth (a laser hose), raise the step.
- **Pop a shield and look at it** from the chase cam, in the night arena rather than these grey test renders — the additive layers are tuned to read against dark. Too busy? `shield_spin_deg` 0 kills the motion; `BAND_ALPHA` in the script kills the bands.
- **Cloak, then try to play a fight with it.** Is "can't fire" too steep a price now that there's no clock, or is hiding-and-repositioning a real option? **Watch the rivals especially** — their AI pops a cloak when hurt and then keeps hunting, so they may uncloak themselves within a second. If it looks silly, the fix is in `rival_ufo`'s defensive judgement, not in the item.
- **The sniper is the risky one.** 1.6° is a real scope. Can you actually hold a moving saucer in it for two seconds? If it's now impossible rather than demanding, **3.6° is "80% smaller by AREA"** and is the obvious second reading of your ask — one dial, `sniper_hold_cone_deg`. Also watch whether rivals ever land one (their fire cone is 12°, far wider than the reticle they now have to satisfy).
- **Perf (F3):** four extra transparent surfaces per live shield is the only new cost. Integrated graphics must still hold ~60.

### Suggested commit message
`Kill credit by damage, gamepad menus, walking gun spread, oval shield, timerless cloak, 80% smaller sniper reticle`

---

## ⚑ PREVIOUS (2026-07-28, nineteenth sitting, close) — **✅ THE TRAVEL SOUND IS CONVERGED AND PORTED INTO THE GAME**

**travel_mix_v4 was approved ("ok this is good. proceed") and `scripts/ufo_engine.gd` is fully rewritten** — the rejected pass-1 bob-hum is gone from the game. The engine now synthesises the converged recipe live: DEEPSUB pulsing bed + 9 Hz warble + sparse randomised accents (pulse ~54s / trill ~62s / rise ~44s, ±30% jitter), all levels breathing on slow LFOs, tanh soft ceiling, wreck fade. **The ACCENT BUS is in:** every accent fires `accent_started(kind, dur)` and `accent_env(kind)` returns the live 0..1 envelope — the contract for future antenna lights + hull micro-wobbles (Visual node only, never yaw; note `Tuning.wobble_*` already exists as reusable machinery).

**Verified, measured not guessed:** `tests/_render_engine.tscn` (new, permanent) renders the live engine to WAV; against approved `travel_mix_v4`: bed share 90.0% vs 90.0%, warble 9.9% vs 9.9%, RMS 0.173 vs 0.169 (engine_master calibrated 2.55), floor 0.08 (never silent), ~6 accents/100s on the randomised schedule. `arena_test` + `sound_lab` headless exit 0 (known ObjectDB warning only).

**Docs all updated:** Tuning `engine_hum_*` → `engine_*` block (9 dials) · NUMBERS.md travel-sound table rewritten · **CLAUDE.md's bob-sync load-bearing bullet replaced** (bob-sync was user-dropped) · DECISIONS.md entry with the full convergence story + banked-for-later list (phrases 2/6/7/8 = comms/personality · phrase 3 grumble = damage-sound candidate · glass whirr = shield/cloak/boost · accent bus).

**COMMITTED (2026-07-28, Mike: "doc. then commit. im done work for today"):** `e6a80dd` = the six-item gameplay batch (STILL UNPLAYED — its checklist below stands) + the rewritten `ufo_engine.gd` + Tuning; the follow-up commit = the sound bench (`sound_lab` v4 voicings, `_calibrate_hums`, all four `_render_*` tools, `_analyse_refs.py`, `audio/candidates`) + CLAUDE/NUMBERS/DECISIONS/this file. **Deliberately NOT committed: `pasted_files/`** — freesound reference clips, licences unchecked (CC-BY-NC can't ship); they were measurement targets only. **Playtest ask next session:** fly with sound on — does the in-game engine feel like travel_mix_v4? Perf check F3 (~15 sines/sample is new). **Then:** the six-item batch checklist above + roadmap 6.2.

---

## ⚑ EARLIER THIS SITTING (2026-07-27) — **PURE VARIATIONS RENDERED, AWAITING MIKE'S EAR** — superseded by the convergence above

Mike asked for variations on the chosen PURE base ("perhaps one that is deeper") and for layering advice (his TNG-transporter idea). Six candidates are rendered, level-matched (RMS 0.159–0.161) and on his Desktop at **`Desktop\ufo-hums\pure-variations\`** (Explorer opened there):

| # | name | one idea varied |
|---|---|---|
| 1 | PURE | the chosen base, **bit-identical** to `audio/candidates/ufo_2_pure_loop.wav` (hash-verified) — the anchor |
| 2 | DEEP | same voice a fourth down (84 Hz), 2nd partial nudged up for laptop-speaker body |
| 3 | DEEPER | 70 Hz, strong 2nd/3rd at 140/210 Hz carry the presence (centroid measured 179 Hz — still inside the 143–476 reference band, not the pass-1 fridge) |
| 4 | SUB | PURE + quiet 56 Hz sub-octave (8% of energy) — depth **without** moving the approved pitch |
| 5 | GLASS | PURE + an independent 560 Hz detuned shimmer pair with its own 0.7 Hz breath — **layering demo** (mixed post-filter, a separate track over the bed) |
| 6 | BLOOP | PURE + a soft sonar droplet every 5 s alternating two pitches — **event-layer demo** (verified: 5× the bed in its band, envelope ~zero at the wrap so the loop holds) |

Both deep voicings keep the fast warble at ~¼ of the fundamental (21/17 Hz, not 26) — same AM rate on a lower carrier would push sidebands into one critical band, the pass-4 roughness trap.

**Mechanically:** `tests/sound_lab.gd` SPEC/NAMES/TRIM replaced (keys 1–6 now), with two new optional spec keys — `layer` (post-filter detuned pair + own AM) and `drop` (periodic droplet, closed-form phase so `exp()` only runs 0.6 s per event). TRIM recalibrated. All renders seamless (seam < largest in-signal step). Lab scene headless exit 0 (known ObjectDB warning only). **Nothing committed; the envelope (see previous sitting) is still the remaining build item once a variation is picked.**

### ROUND 3 (same sitting) — Mike's verdicts on the set above, and what got built from them
Verbatim rulings: **DEEP (84 Hz) is the base tone now** ("i like 2 as a base tone. can i hear it with a sub loop") · GLASS liked **but must be its own track**, independently controllable · BLOOP concept liked, that droplet rejected — *"too cartoony. i am imagining a variety of bips and boops, think a droid in star wars"* · the base must **NOT be constant** — *"come in and out. maybe randomly, maybe very sparsely, like in BOTW music… maybe to do with speed… i dont want to overstimulate the player. there will be other sounds, like lasers and explosions."* (This confirms the eighteenth-sitting envelope spec, now with BOTW as the reference feel.)

Delivered to **`Desktop\ufo-hums\deep-and-sparse\`** (all level-matched, loops seamless):
- `ufo_1_deep_loop.wav` — the chosen base, bit-identical to round 2's file (hash-verified anchor)
- `ufo_2_deepsub_loop.wav` — DEEP + 42 Hz sub-octave (7.7% of energy; only differs on speakers with bass)
- `ufo_3_glasstem_loop.wav` — the shimmer ALONE as its own stem, retuned 560 → **504 Hz** (6th harmonic of 84) so it stays consonant over the new base
- `droid_bips_sampler.wav` — **ten numbered droid bips, each played twice** (weep-up · weep-down · boo-weep · trill · double-blip · boop · wheep-hold · three-step-down · quizzical · purr). Pure-sine whistles with exponential pitch glides — droid character is pitch GESTURE, not timbre, so they sit in the hum's family. Mike picks numbers; specs are the `BIPS` table in `tests/_render_sparse.gd`.
- `sparse_travel_demo.wav` — 64 s of the intended BEHAVIOUR: DEEPSUB bed swelling in/out on raised-cosine bumps with real silence between (measured 55% near-silent), five soft bips mostly in the air between swells, one glass drift. Demo of the autonomous half only; in-game, motion (speed/accel) adds swells on top.

**Bench state:** `sound_lab.gd` SPEC is now 4 voicings (1 DEEP · 2 DEEPSUB · 3 GLASSTEM · 4 PURE-reference), TRIM recalibrated (GLASSTEM trims UP ×2.25 — it's a whisper raw). New permanent-ish tool **`tests/_render_sparse.tscn`** renders the sampler + demo (same `-- "out/dir"` convention); it drives sound_lab instances for bed/glass so files and bench can't disagree. Droplet machinery in the lab is now unused but kept. Still nothing committed; `ufo_engine.gd` still ships rejected pass 1. **Next: Mike's verdicts on sub / glass level / which bips / demo pacing → then build the real envelope + engine.**

### ROUND 4 (same sitting) — SPARSE IS DEAD, THE SHIP MUST SOUND LIKE A SHIP. Full brainstorm delivered.
Round-3 verdicts, verbatim where it matters:
- **Droid bips: "all too long. the need to be shorter, sharper."** Redone at 25–50 ms (were 120–300).
- **Sparse travel demo REJECTED.** *"the ufo needs to have a constant hum, but like driving in a car, it needs to be basically background noise. sometimes more audible sometimes less."* → the eighteenth-sitting "real silence between events" envelope model is DEAD. New model: constant bed, level wandering on two incommensurate slow LFOs (~0.72 ± 0.28), never zero.
- **The deeper problem:** *"this sound has the right tone and warmth and feel, but its just a tone, not a ufo sound… a bit of a warble, some vents exhausting every now and then, a beep as a bay door opens, the ping of a communications device."* Asked for a step-back brainstorm with options.
- **Mid-round he named THE reference: the SNES F-Zero pit-strip recharge sound** (health beaming down from the overhead recharger). That sound = bright tone + FAST periodic flutter (~8–14 Hz pulse/trill/rising micro-sweep). Fast periodicity fuses into texture — it does NOT re-trigger pass 1's fault (that was 0.6 Hz, trackable as events); pass 3's verdict ("the WARBLE is the sound type I want") already pointed here.

**The brainstorm decomposition** (the stereotype = four stackable elements): ① constant warm bed (have it — DEEPSUB) ② PITCH movement/warble — the movie trope is FM and the approved tone had none, only AM ③ a second register above the bed (one register = tone, two = machine) ④ diegetic events (vents/beeps/pings = an inhabited ship).

Delivered to **`Desktop\ufo-hums\scapes\`** (all scapes RMS-matched at 0.169–0.170, none ever silent — verified):
| file | what it argues |
|---|---|
| `scape_1_classic.wav` | bed + prominent 6 Hz warble on a 336 Hz pair (4th harmonic) — the 1950s saucer, no events |
| `scape_2_cruiser.wav` | bed + faint vent-air hiss + 2 vents/1 ping in 40 s — the understated daily-driver |
| `scape_3_retro.wav` | bed + faster shallower warble (252 Hz, 9 Hz) + soft ping every 6.5 s — B-movie panel |
| `scape_4_alive.wav` | bed + glass drift + full event vocabulary at irregular times — TNG inhabited bridge |
| `scape_5_beam_pulse.wav` | **F-Zero direction:** 672 Hz pair pulsing at 14 Hz over the bed |
| `scape_6_beam_trill.wav` | **F-Zero direction:** rapid 3-note trill on harmonics 6/8/10 of 84 — the "dililili", closest to the SNES grammar |
| `scape_7_beam_rise.wav` | **F-Zero direction:** 504 Hz micro-glisses rising/resetting 8×/s — energy streaming upward |
| `ufo_events_sampler.wav` | ten numbered parts, each twice: 1 bip-up · 2 bip-down · 3 tick · 4 double-tick · 5 chirp · 6 boop · 7 comms ping w/ echo · 8 bay two-tone beep · 9 vent psshh · 10 door thunk |

**Tool:** `tests/_render_scapes.tscn` (+`.gd`) — bed/glass from sound_lab instances, warble/flutter/hiss/events synthesised in-script, every scape normalised to one RMS. Config dicts at the top of `_ready` are the whole recipe per scape. Seed-fixed RNG for the noise events. **Next: Mike picks a scape direction (or a combination) + event numbers → build it into `ufo_engine.gd` with the constant-wander level model.**

### ROUND 5 (2026-07-28) — RETRO WINS. The travel sound has converged; first full assembly rendered.
Round-4 verdicts:
- **RETRO is the pick** — *"really like… a really nice wobble, in addition to the hum up and down"* — **minus the pings**. CLASSIC "goodish but with much less of the high pitched part" (re-rendered at 40% warble level as `scape_1b_classic_soft.wav`).
- **All pings/events rejected again**: *"sound like airline attendant buttons. i want star trek droid talk. robotic. blips. whrrrrs"* and *"too singular. they need to be patterns of sounds, like blip-blop-blop-blip. also these sounds are very 1990 video game sounds."* → new **droid PHRASES** bank: multi-syllable legato utterances (phase never resets → connected speech, no per-note attack), portamento on every syllable, WHIRR syllables (deep 42 Hz vibrato), 2nd+3rd harmonic body.
- **Pulse/trill/rise ARE the wanted "blips and bloops"** — but as occasional gently-faded bursts: *"a very quiet trill every 30 sec… 1 sec of rise every [20-45] sec, gently faded out in the background so its not like an alarm, but clearly a secondary ufo sound."* Implemented as hann-gated `flutters` (period/dur/t0 per burst).
- **⚑ NOTED FOR LATER (user): the ALIVE whirr-type sound (the glass/shimmer drift layer) is reserved for SPECIAL STATES — shield up, cloak, or boost.** Do not spend it on travel.

Delivered to **`Desktop\ufo-hums\travel\`**:
- **`travel_mix_v1.wav` — the first full assembly, 100 s**: DEEPSUB bed (wandering 0.72±0.28) + retro warble (252 Hz pair, 9 Hz vibrato, level 0.040) + pulse burst 2.5 s every 27 s + quiet trill burst 2 s every 31 s + rise burst 1.2 s every 22 s (staggered t0s so they interleave) + two droid phrases at 44/83 s. Verified: bursts land on schedule, bed never below 0.10 env, RMS 0.169.
- `scape_1b_classic_soft.wav` — the classic-warble comparison at 40% level.
- `droid_phrases_sampler.wav` — eight numbered phrases, each twice: 1 blip-blop-blop-blip · 2 quizzical (rise, then a doubtful whirr) · 3 grumble · 4 chatter · 5 call-and-fall · 6 purr-blip · 7 whirr-up-down · 8 double-take.

**Next:** verdicts on travel_mix_v1 (burst spacing/level, phrase numbers, warble level) → then port the winning recipe into `ufo_engine.gd`: constant synthesis with the wander model, burst timers with randomised periods, phrases as occasional colour; promote numbers to Tuning/NUMBERS. The CLAUDE.md bob-sync bullet must be rewritten when that lands.

### ROUND 6 (2026-07-28) — v1 notes applied timestamp-by-timestamp → **travel_mix_v2**
Mike gave per-timestamp notes on v1; every one mapped onto exactly one generator (schedule: rise 6/28/50/72/94 · pulse 14/41/68/95 · trill 29/60/91 · phrases 44/83):
- **bed slightly down** (bed_mult 0.85), **warble slightly up** (0.040 → 0.052)
- **RISE** ("come in slower, last longer, stay lower" ×4 sightings): dur 1.2→2.8, level 0.045→0.028, atk 1.3/rel 1.4
- **TRILL** ("slower, lower, longer fade out" ×3): dur 2.0→3.6, level 0.038→0.029, atk 1.5/rel 1.9
- **PULSE** (0:14 "perfect"; later ones "longer/softer fades"): level KEPT 0.045, dur 2.5→3.2, atk 1.2/rel 1.7
- **both phrases REMOVED from the travel mix** (0:44, 1:22 — "no good. remove")
- **phrase verdicts:** KEEP **2 quizzical · 3 grumble · 6 purr-blip (sparse) · 7 whirr-up-down · 8 double-take**; CUT 1, 4, 5. **Mike on 3: "this sounds like taking damage" — banked as the hurt-sound candidate for later.**
- **classic_soft** "pretty good… low end thrum less overwhelming" → `scape_1c_classic_softer.wav` (bed_mult 0.78). Still alive as the alternate wobble.

Delivered `travel_mix_v2.wav` + `scape_1c_classic_softer.wav` to `Desktop\ufo-hums\travel\`. Verified: warble spectral share doubled (3.9→8.0%), bursts land longer/softer on schedule, no phrase at 44/83 (the 42-44s activity is the pulse burst, rated good).

### ROUND 7 (2026-07-28) — **"the accents are now good."** Bed made quieter and PULSING → travel_mix_v3
Accents are settled. Remaining note was the bed itself: *"turned down a bit… more variance in volume during its cycle… reads as a pretty steady hummmmmm… i want a bit more of a pulsing sound."* Two changes, accents byte-untouched:
- **DEEPSUB voicing slow AM deepened 0.38 → 0.55** in `sound_lab.gd` (this is TOWARD the references' measured strong slow AM ×32-39; the roughness trap was only ever the FAST warble's depth, untouched). TRIM recalibrated (0.1920 → 0.1859).
- **bed_mult 0.85 → 0.75** in the mix.
Delivered `travel_mix_v3.wav`; measured bed cycle depth 0.71 → 0.80 (trough now 20% of crest), bed share down. NOTE: `scape_1c_classic_softer` was dropped from the render list on purpose — it shares the DEEPSUB bed and re-rendering would have silently changed a judged file.

### ROUND 8 (2026-07-28) — **"the base hum is good"**; accents halved both ways → travel_mix_v4
Bed byte-untouched. Accents: **levels ×0.5** (pulse 0.045→0.0225 · trill 0.029→0.0145 · rise 0.028→0.014) and **occurrence halved** (periods 27→54 · 31→62 · 22→44 s — each accent type now surfaces roughly once a minute). Verified on schedule: rise 6/50/94 · pulse 14/68 · trill 30/92. ("frequency by about half" was read as occurrence rate, not pitch — flagged to Mike in delivery in case he meant an octave down.)

### ⚑ ARCHITECTURE NOTE (user, this round) — **ACCENT SOUNDS SYNCED TO ANTENNA LIGHTS *AND* HULL MICRO-ANIMATIONS**
Mike: put lights/antennae on the UFO eventually and *"have the trills and accent sounds coincide with the antennae lighting up"* — and, follow-up, *"possibly couple the sounds with ufo wobbles or other little animations."* **Contract for the `ufo_engine.gd` port:** the burst scheduler must be event-based, not baked — each accent (pulse/trill/rise/phrase) fires a signal (`accent_started(kind, dur)`) and exposes its live 0..1 envelope (the same `gate` value that scales the audio), so ANY subscriber — antenna glow, a hull micro-wobble, a light-strip shimmer — reads ONE number and can never drift from the sound. The flutter `gate` in `_render_scapes.gd` is already exactly that value. **Constraint on the animation half:** accent wobbles must ride the `Visual` node only, exactly like crash knocks — NEVER the body's yaw, because facing IS the aim (CLAUDE.md load-bearing rule).

---

## ⚑ PREVIOUS SITTING (2026-07-27, eighteenth) — **UFO SOUND REWORK: BASE TIMBRE CHOSEN, ENVELOPE NOT BUILT**

**Mike rejected the shipped engine hum outright** ("annoying… something I have to endure, not enjoy") and we spent the sitting finding a replacement by ear. **A base timbre is now chosen. The behaviour on top of it is not built.** Nothing has been wired into the game — `scripts/ufo_engine.gd` still plays the rejected pass-1 hum. Nothing committed.

### ✅ DECIDED: the base timbre is `PURE`
`audio/candidates/ufo_2_pure_loop.wav` — Mike: *"ufo_2_pure_loop is good as a base."* Its exact spec is entry **1** of `SPEC` in `tests/sound_lab.gd`:

> **112 Hz · 2 unison voices detuned 4 cents · partials 1.0 / 0.25 / 0.07 · slow wobble 1.4 Hz at 0.38 · fast warble 26 Hz at 0.06 · low-pass 750 Hz, q 0.5**

That is the whole sound. It loops seamlessly (every frequency is snapped to the 1/40 s grid, verified sample-accurate at the wrap).

### ⏳ NEXT, AND THE ONLY THING LEFT ON THE SOUND: the envelope
Mike's spec, verbatim: *"I don't want it to be constant or continuous. It should come in and out. It should be related to acceleration and deceleration and also should just kind of fade out and in on its own sometimes, and be very minimal."*

So: the tone is right, the **behaviour** is unbuilt. Intended model (not yet written) — level driven by `max(accel_swell, autonomous_swell)`:
- **accel_swell** — target from `|d(speed)/dt|`, so *both* accelerating and braking bring it in; fast attack, slow release so a throttle stab swells and lingers. This is the "footstep."
- **autonomous_swell** — 2–3 very slow LFOs at incommensurate rates, soft-thresholded so it is silent most of the time and swells occasionally without ever being periodic.
- **floor** — probably zero. Real silence between events is the point.
- No pitch movement of any kind. Revs are rejected twice over.

### The four rejected passes, and *why* — do not re-tread these
| pass | what it was | verdict |
|---|---|---|
| 1 | 58 Hz sine hum, pitch swinging ±7.5% with the visual bob | *"annoying… something I have to endure"* |
| 2 | filtered-noise ambient beds, pitch deliberately frozen | *"that's a hum. I want UFO sounds. Spaceship sounds."* |
| 3 | speed-driven glides + acceleration kick (GLIDE/WARBLE/THEREMIN) | *"the WARBLE is the sound type I want… but not the rev ups"* |
| 4 | that warble made constant, built on a **sawtooth** | *"2 DEEP is closest. However they all have a buzz… I want a pure timbre and a warm tone"* |

Diagnoses worth keeping, all measured rather than guessed:
- **Pass 1's fault was never "pitch moved" — it was that pitch moved *cyclically and forever*.** ±7.5% is 2.5 semitones; at 0.6 Hz the ear tracks every swell as a separate *event*, so the sound re-announced itself twice a second. That is what "endure" meant. Modulation above ~2 Hz fuses into texture instead.
- **Pass 1 also had 0% of its energy above 1 kHz and sat at 65 Hz** — under what a laptop speaker reproduces. That is why it read as a fridge.
- **The buzz in pass 4 had two separate causes:** the sawtooth (every harmonic at 1/k — the textbook buzzy wave), *and* a 26 Hz warble ~10× too deep. On a 112 Hz carrier a 26 Hz modulation puts sidebands at 86 and 138 Hz, both inside one critical band — the textbook recipe for acoustic **roughness**. Fixing both cut measured roughness 3.2×.
- **"Purer" and "fuller" only sound contradictory until you split the spectrum:** buzz lives in *high* harmonics (6th+) and in roughness; warmth and body live in *strong low* harmonics (2nd–4th) and in unison detuning. An intermediate build cut both together and measured a 111–140 Hz centroid — repeating pass 1's mistake.

### The measured recipe from Mike's references (`pasted_files/`, seven clips)
Do not re-derive this; `tests/_analyse_refs.py` regenerates it (`python tests/_analyse_refs.py "pasted_files/*.wav"`, needs the MP3s transcoded to WAV first — VLC is on this machine and ffmpeg is not).
- energy centred **143–476 Hz**
- **1–6%** of energy above 1 kHz
- pitch sweeps of **3–5×** — but always as *gestures* tied to an event, never as a cycle
- a **fast warble at 27.6 / 28.1 Hz, WEAK (×4–5)**, and a **slow one at 0.6–2.0 Hz, STRONG (×32–39)**. Getting that balance backwards is what caused the buzz.

### The bench (permanent, keep these)
- **`tests/sound_lab.tscn`** — live A/B on keys 1–4, arrows for volume and wobble depth. The only way to judge this; instant switching matters because memory of the previous candidate decays in seconds.
- **`tests/_calibrate_hums.tscn`** — measures each voicing's raw RMS and prints the `TRIM` line to paste back into `sound_lab.gd`. **Level-matching is not housekeeping:** in an A/B the louder option wins on loudness alone whatever its character.
- **`tests/_render_hums.tscn`** — renders every voicing to seamless-looping 40 s WAVs. Run headless with the output dir after `--`: `… tests/_render_hums.tscn -- "C:/some/dir"`.
- **`tests/_analyse_refs.py`** — spectral centroid, >1 kHz fraction, pitch sweep and AM-rate analysis. Needs numpy + scipy (both present).
- **Perf note:** `pow()`/`round()` inside the per-sample loop made an offline render exceed two minutes. The voice table is now precomputed in `_build_table`; the inner loop is one add, fmod, sin and multiply-add per oscillator. Keep it that way.

### Carried open items on this thread
- **`scripts/ufo_engine.gd` still ships pass 1.** It must be replaced with the PURE spec plus the envelope, and its numbers promoted into `Tuning.gd` + `docs/NUMBERS.md` (the `engine_hum_*` block is entirely obsolete).
- **`CLAUDE.md` has a load-bearing bullet mandating that the hum be synthesised from the bob.** Mike explicitly dropped that requirement ("I'd rather optimize for good sound than require sync"). It must be rewritten when the new engine lands, not before.
- **Licence check before shipping any reference clip.** `pasted_files/` are freesound.org uploads (CC0 / CC-BY / CC-BY-NC all appear on that site; NC cannot ship commercially). Nothing built here carries an obligation — the clips were used only as *measurement* targets, never sampled — but if any actual clip is wanted in the game its licence needs checking on its freesound page first.
- **Still unsounded, per Mike's list:** cows mooing, humans screaming as they run, weapon fire, crashes. His rule for those is *synthesise the sci-fi, source the organic* — a synthesised cow is a joke. Sonniss GDC bundles and CC0 freesound are free and commercially safe.

---

## ⚑ PREVIOUS SITTING (2026-07-27, seventeenth) — SIX-ITEM USER BATCH: **SOUND, SHELL, TORPEDOES, SCOPE, SLOT LOCK, BOLT FIX** — ⏳ STILL AWAITING PLAYTEST

> **Item 1 (the engine hum) is SUPERSEDED — see the sitting above.** The other five stand and are still unplayed.

**Mike sent six asks in one message; all six are built.** Nothing here has been played. Not committed — suggested message at the bottom.

> **NOTE — a parallel session is live in this repo.** `scripts/showcase.gd`, `run_showcase.bat`, `run_lowspec.bat` and edits to `art_pipeline.gd` / `health.gd` / `sector51_arena.gd` / `crucible_arena.gd` are **theirs, not this batch's** — untouched here. Their in-progress showcase rig currently throws `MAX_GLOW_LEVELS` errors when a scene is run with a window (harmless, headless is clean, and it is their fix to make).

### 1. THE ENGINE HUM — the first sound in the game
A low, gentle, oscillating hum, **synthesised live** (`scripts/ufo_engine.gd`, an `AudioStreamGenerator` — no audio files, nothing to import). 58 Hz fundamental + a quiet octave + a slightly detuned twin whose slow beat does the hypnotic work; sine waves only, so it can never get harsh. **It is generated from `player_ufo.bob_norm()` — the exact number that positions the hull** — with the rev as its inverse: the engines swell as the saucer sinks and ease off as it rises. Pitch *and* volume both ride it. Speed adds a little pitch and loudness on top. Player saucer only for now.

### 2. GAME WRAPPING — menu → game → results
The project **boots to `scenes/ui/main_menu.tscn`** (START GAME · QUIT). The end-of-match screen is rebuilt with **PLAY AGAIN** and **RETURN TO MENU** buttons that work on the frozen arena. Every transition goes through `GameState`, which unpauses, frees the mouse and wipes the match books.

### 3. PHOTON TORPEDOES
The homing missile is a **TNG photon torpedo**: a glowing ball of light, no fins or body. And they come in **pairs — two per trigger pull for ONE round of ammo**. #1 flies the normal lazy pursuit; **#2 is wild** — 40° off the aim line, blind for half a second so the peel-off is a real arc, then turning twice as hard to swoop back onto the same target. Rivals fire the same pair.

### 4. THE SNIPER SCOPE
Large circle reticle + centre dot, everything outside it blacked out, a **circular bar counting the 2 seconds down** around it, and anyone inside reads as **TARGET** (brackets + the reticle goes red). **The circle is the hit test** — its radius is derived from the weapon's own cone and the live FOV, so what you see is what the shot does: inside it lands, outside it misses. Damage **150 → 50 (33% of a pool)**, charge **3s → 2s**, the 3-2-1 numeral deleted.

### 5. A FULL SLOT IS LOCKED
Abducting no longer replaces what you hold — **spend it first**. And the beam won't even pick the vehicle up while its slot is full, so the jeep **stays parked** instead of being eaten for nothing. Rivals too.

### 6. THE MACHINE GUN BOLT
**Found the through-the-hull bug:** the 7u bolt mesh was *centred* on the spawn point, so half of it sat inside your saucer. It now grows forward only, from 2.9u out. And on your "how much does rounder cost" question — **~70 tris per live bolt and zero extra draw calls, i.e. free**, so the bolts are capsules now (`gun_tracer_round` reverts it).

### Verified
Throwaway harness (deleted) **25/25** — slot rejection + the beam declining a full-slot jeep and taking it once spent · one pull = 2 torpedoes / 1 round, 40° apart, exactly one running blind · in-reticle shot lands 50, out-of-reticle misses *and still spends the round* · rev tracks the inverted bob 39/40 frames · bolt tail outside the hull, mesh is a capsule. All **19 scenes headless exit 0, zero SCRIPT/engine ERROR**. One new, accepted piece of noise: scenes containing the player now print `1 ObjectDB instance was leaked at exit` — the AudioServer holds its own reference to the hum's `AudioStreamGeneratorPlayback` and releases it on a mix that never comes during shutdown. A **warning**, not an error; exit code and gameplay unaffected; documented in `ufo_engine.gd` so nobody chases it as a regression. **Plus eight rendered PNGs** — and looking at them caught three things exit codes couldn't: the rev lagged the bob by ~0.17s (an ease that shouldn't have been there), the results screen's verdict collided with the combat HUD, and the menu's saucer rendered as a dark blob. All three fixed and re-shot.

## How to playtest this batch
- **The hum first, and just listen.** Hover still and watch the saucer bob. Does the rev rise as it sinks and fall as it rises — genuinely locked, or slightly off? Is it the "could lull a baby to sleep" register, or too loud / too high / too busy? Dials: `engine_hum_hz` (58) · `engine_hum_gain` (0.17) · `engine_hum_pitch_swing` (0.075) · `engine_hum_volume_swing` (0.42). Then fly at speed — the bob flattens with speed, so the sound flattens with it. Right, or should travelling keep the swing?
- **The shell:** launch → menu → START GAME → play a match out → PLAY AGAIN → play → RETURN TO MENU → START GAME again. That whole loop should never leave you with a captured mouse, a frozen tree, or rivals from the last match on the board.
- **Fire torpedoes at a rival across open ground and WATCH.** Do the two arrival angles read as deliberate? Does the wild one's swoop look like a torpedo hunting or like a bug? Dials: `missile_wild_launch_deg` (40) · `missile_wild_swoop_s` (0.5) · `missile_wild_turn_mult` (2.0). And do they look like photon torpedoes — `torpedo_radius` (0.40) / `torpedo_glow_scale` (2.3)?
- **The scope is the big one.** Tap RB with a sniper round and hold someone in the circle: TARGET should appear, the ring should drain over 2s, and the shot should land for 50. Then deliberately let them drift *just* outside the circle before zero — it must miss. **Does the circle feel like the right size?** It is 8°; that is the single dial (`sniper_hold_cone_deg`) and it moves the visual and the mechanic together. Is 33% the right weight now, or has it lost its teeth?
- **Play a whole match under the slot lock.** This is the biggest gameplay change in the batch. Does "spend it before you can restock" make you value what you hold, or does it just leave you flying past loot you want? Watch specifically for: sitting on a 1-round sniper you don't want to waste, and whether the rivals' behaviour reads worse (their AI hunts for weapons it can now be refused).
- **Machine gun:** fire while circling. Nothing should ever appear inside your own hull. Do the round bolts read better or worse than the boxes at speed?
- **Perf (F3):** a live audio generator, capsule bolts and doubled torpedo pools are all new. Integrated graphics must still hold ~60.

### Suggested commit message
`Sound, shell and weapon batch: engine hum, start menu + results flow, photon torpedoes, sniper scope, slot lock, gun bolt fix`

---

## ⚑ PARALLEL SESSION (2026-07-27) — NEW OPTIONAL ARENA: **THE CRUCIBLE** ✅ flown, "good enough for today's testing, we will refine later"

Built in a second window alongside the mechanics work below; **nothing existing was touched** and Sector 51 is still the default. Committed `ee9fa5e` (10 new files, no tag yet — refinement pending).

- **What it is:** a purpose-built UFO combat arena instead of a desert — a machined deck inside a containment wall. Five districts: **THE PIT** (centre, 10u down, four lit gates, the Core spire) · **THE LATTICE** (N, offset column grid + the killbox lane) · **THE GALLERY** (E, blast-wall duel lanes, Range Tower) · **THE SPIRAL** (S, arc-wall chase lanes + two hoops) · **THE WORKS** (W, module stacks + the duct, the one enclosed pocket). Painted deck markings, floodlight masts, stepped spectator bowl.
- **Play it:** `tests/crucible_test.tscn` (same match, same economy, one node swapped — so anything that feels different is the LEVEL). Full spec + open items: **`ARENA_CRUCIBLE.md`**.
- **Same rules kept:** terrain is surface / objects are walls (min cover clearance 12.5u vs hover 9; steepest ramp 32°), nothing overhead collides, abundance economy at Sector 51's density (108 slots at 54 points), the §5 loot bias, respawn markers, the 6.1 toon night look. Chaff was dropped from its tables when the item was cut.
- **Two departures** (a walled arena has no horizon): regen walkers enter from 20 lit **service hatches**, and this builder **owns the host environment**, so the night look actually applies to the world — that is why the Crucible renders at night while `arena_test` still renders in daylight (Sector 51's own daytime `WorldEnvironment` wins; the fix is one line in `sector51.tscn` whenever someone wants it).
- **`tests/crucible_probe.tscn` is permanent** — arena-only (no player), so it audits stock, the §5 rules, cover height vs hover, respawn clearance and terrain slope even while combat scripts are mid-edit. Currently PASS.
- **Refine-later list (nothing blocking):** rival whisker avoidance was tuned on round mesas — watch for sliding along long straight blast walls; the pit's gated rim may camp rather than brawl; arena lighting is cold blue #9FD8FF, which now sits near the player's azure identity colour under the 2026-07-27 one-colour-per-combatant ruling; no arena-select UI (test scene only); perf unmeasured (171 obstacles vs Sector 51's ~140).

## ⚑ CURRENT STATE (2026-07-27, sixteenth sitting, close) — ✅ PLAYTEST-APPROVED ("i played it its good"). THE WHOLE UNTESTED BATCH IS CLEARED.

**Mike played it and approved.** That verdict covers everything that had been stacking up unplayed since the twelfth sitting:

| Step | Tag |
|---|---|
| 4.2 radial blast + drone swarm (+ 3 retunes) | `step-4.2-blast-drones` |
| 4.3 sniper laser | `step-4.3-sniper` |
| 4.4 defensive set | `step-4.4-defensive` |
| 4.5 district distribution → **PHASE 4 COMPLETE** | `step-4.5-distribution` |
| Phase 5 five-saucer roster → **PHASE 5 COMPLETE** | `step-5-roster` |
| 6.1 toon pipeline | `step-6.1-toon` |
| The bespoke-hull spike, the combat HUD, the aim crosshair fix, and the sixteenth sitting's thirteen-item user batch (`6bef618`) | `phase-4-5-6.1-approved` |

**There is no untested backlog any more.** Every playtest checklist below this line has been answered; they are kept as history, not as to-dos.

## → NEXT SESSION: **6.2 Synty POLYGON import** (ROADMAP Phase 6)

Silhouettes only, materials rebuilt to the 6.1 toon pipeline (`ArtPipeline.toonify`). **First thing to ask Mike: where the Synty POLYGON packs are on disk** (Military / Western per the roadmap) — the step cannot start without them, and CLAUDE.md forbids pulling in external assets without flagging licence/low-spec first. After 6.2: 6.3 VFX, 6.4 audio.

## ⚠ STILL OPEN (carried, NOT fixed — chase these when convenient)

1. **`tests/arena_test.tscn` renders in DAYLIGHT.** The 6.1 entity half is correct (dark toon hulls, outlines, identity emissive) but the WORLD half never applies in the arena — blue sky, tan smooth-lit mesas, no banding. Visible in every screenshot this session. Start at `sector51_arena._build_night()` and its `has_env` / `get_parent()` guards, and at `ArtPipeline.toonify(self, false)`. **This is the biggest single visual win still on the table** — the whole night look is built and simply isn't reaching the arena.
2. **Assist LOS is a single centre-to-centre ray**, so a hill lip in front of a lower target can cancel the assist. Unfixed by choice.
3. **The decoy doesn't fool rival AI** (rivals scan registered combatants, not "targets").
4. **Untracked `crucible_*` work in the tree** — `ARENA_CRUCIBLE.md`, `scenes/arena/crucible.tscn`, `scripts/crucible_arena.gd`, `tests/crucible_{test,probe}.*`. Appeared mid-session from another session; deliberately NOT committed. Its two dangling references to the deleted tank/plane scenes were removed so the scenes load. Ask Mike what it is before touching it.

## What the sixteenth sitting shipped (all approved, `6bef618`)

Thirteen user calls in one batch. The load-bearing one:

### ONE COLOUR PER PLAYER, ON EVERYTHING THEY EMIT
Your saucer's lights, your **tractor beam**, and **every weapon you fire** — machine gun, sniper, homing missile, radial blast, drone lasers, mines — are your identity colour (you are azure; rivals are yellow / violet / orange / silver / lime). Weapons no longer have colours of their own. **You can tell who is shooting at you from the shot alone.** This deliberately supersedes ART_DIRECTION_SPEC §4.5's reserved acid-green beam and magenta fire.

- **Machine gun beams**: hot near-white core inside an additive sheath in your colour, 7u long (was a 2.2u dart), 2× thicker, plus a muzzle pop. Dials: `gun_tracer_length` / `gun_tracer_width` / `gun_tracer_glow_scale`.
- **Radial blast is horizontal only.** Shock sphere deleted, debris pinned flat; two fat torus waves instead — fast leading edge, slower trailing one.
- **Tanks and fighter jets CUT.** Shotgunners stay (abductables that bite back). Nothing shoots you but other saucers — which is what makes the colour ruling legible.
- **Hit feedback, three layers, one signal** (`GameState.damage_dealt`, emitted from `Health.take_hit`): victim flashes in the ATTACKER'S colour · hitmarker + **KILL** callout on the crosshair · red screen wash when you're hit.
- **Enemy health bar** over anyone you're damaging, fading ~4s after you stop.
- **Mine: no owner immunity.** Trigger 5u → 9u, blast 8u → 14u.
- **Chaff CUT.** Cover and the cloak beat missiles now.
- **Cloak: your hull is a real semi-transparent ghost.** It never was — the old code drove `GeometryInstance3D.transparency`, a no-op in the Compatibility renderer this project ships. The rebuild also closed the 6.1 floating-outline bug.
- **Speed boost is STAR MODE**: 8s (was 3) of ×1.35 speed **plus ×1.7 accel and ×1.35 turn**, with a halo ring tell.
- **Big round timer** centre-top (red and throbbing under 30s) and **big kill count** top-right.
- **CRASHES AND WIPEOUTS.** Hits and rams rock the hull (pitch/roll only — never yaw, facing is aim). Death is a **1.2s tumble that ends in the explosion**.
- **Beam camera zoom-out OFF** (`cam_beam_zoom_out` 0.0 → 0.35 restores it).

Verified before the playtest: throwaway harness (deleted) 36/36 · all 19 scenes headless exit 0, zero SCRIPT/engine ERROR · population probe PASS · eight rendered PNGs, which caught four things exit codes could not (blast whited out the screen, boost aura swallowed the saucer, cloak ghost was a solid blob, muzzle flash hazed the crosshair — all fixed and re-shot).

---

# ↓ HISTORY BELOW — all playtest-approved; kept for reasoning, not as to-dos

## Previous (2026-07-27, sixteenth sitting, part 1) — THIRTEEN USER CALLS IN ONE BATCH: IDENTITY COLOUR, HIT FEEDBACK, WIPEOUTS, CUTS

**Mike sent one long list of changes; all thirteen are built.** Nothing here has been played yet — **this ADDS to the untested batch (4.2 → 6.1 + hulls + HUD + aim fix), it does not clear it.** Not committed; suggested message at the bottom.

### The load-bearing one: ONE COLOUR PER PLAYER, ON EVERYTHING THEY EMIT
Your saucer's lights, your **tractor beam**, and **every weapon you fire** — machine gun, sniper, homing missile, radial blast, drone lasers, mines — are now your identity colour (you are azure; rivals are yellow / violet / orange / silver / lime). Weapons no longer have colours of their own. **You can now tell who is shooting at you from the shot alone.** This deliberately supersedes ART_DIRECTION_SPEC §4.5's reserved acid-green beam and magenta fire — a per-weapon palette and a per-player palette can't both be the primary read, and you picked per-player.

### What else changed
- **Machine gun beams are much bigger** — a hot near-white core inside an additive sheath in your colour, 7u long (was a 2.2u dart) and 2× thicker, plus a muzzle pop at the nose. Dials: `gun_tracer_length` / `gun_tracer_width` / `gun_tracer_glow_scale`.
- **Radial blast is horizontal only.** Shock sphere deleted, debris pinned flat; replaced by two fat torus waves — fast leading edge, slower trailing one — thicker, wider and with a real vertical bite.
- **Tanks and fighter jets are GONE** (scripts, scenes, dials, placements). Shotgunners stay — they're abductables that bite back. Nothing shoots you but other saucers now.
- **Hit feedback, three layers, one signal.** The victim's hull FLASHES in the ATTACKER'S colour · a hitmarker snaps around your crosshair and a **KILL** callout lands when you finish someone · taking damage washes the screen edges red.
- **Enemy health bar over their UFO** whenever you're damaging them, fading ~4s after you stop. Not a permanent nameplate — it appears *because* you hurt them.
- **Mine: no more owner immunity.** Trigger 5u → 9u, blast 8u → 14u. Whoever goes near it eats it, you included. The 1s arm delay is your only grace.
- **Chaff is cut** from the game entirely. Cover and the cloak are what beat a missile now.
- **Cloak: your own hull is a real semi-transparent ghost.** It never was before — the old code drove `GeometryInstance3D.transparency`, which does nothing in the Compatibility renderer this project ships. Rebuilt on a ghost material, which also kills the 6.1 "floating outline on a cloaked saucer" bug.
- **Speed boost is STAR MODE**, not a mushroom: 8s (was 3) of ×1.35 speed **plus ×1.7 accel and ×1.35 turn** (turn is aim, so you out-aim too), with a pulsing halo ring at the rim.
- **Big round timer** centre-top (red and throbbing under 30s) and a **big kill count** top-right. The corner board dropped to listing rivals.
- **CRASHES AND WIPEOUTS.** A ram, a wall or a big hit visibly ROCKS the hull (pitch/roll only — never your yaw, facing is aim). And death is now a **1.2s tumble that ends in the explosion**: the wreck pops up, flips on all three axes, falls, skips off the ground and sheds sparks, *then* blows up.
- **Beam camera zoom-out is OFF** (your follow-up: it read as speeding up). One dial restores it: `cam_beam_zoom_out` 0.0 → 0.35.

### Verified
Throwaway harness (deleted) **36/36** — per-owner colours on beams and both guns' pools, tracer geometry from Tuning, chaff/tank/plane genuinely absent, blast has no sphere and flat debris, boost multipliers, **a player killed by their own mine**, `damage_dealt` with the right attacker/victim/lethal, a cloaked player ghosted while a cloaked rival is hidden outright, and a wreck still visible and spinning mid-tumble then hidden after. All 19 scenes headless exit 0, zero SCRIPT/engine ERROR; population probe PASS. **Plus eight rendered PNGs** — and looking at them caught four things exit codes couldn't: the blast whited out the whole screen, the boost aura swallowed the saucer, the cloak ghost rendered as a solid blob, and the muzzle flash sat as a permanent haze over the crosshair. All four fixed and re-shot.

### Known, NOT mine, still open
`tests/arena_test.tscn` **still renders in DAYLIGHT** — the 6.1 world-half bug from the fourteenth sitting is untouched and shows in every screenshot. Start at `sector51_arena._build_night()` as that handoff says.

## How to playtest this batch (`tests/arena_test.tscn`)
- **The colour question first:** get three rivals shooting at you at once. Can you tell who's who *from the shots* without looking at the saucers? That's the whole point of the ruling — if two colours read the same at speed, name them and I'll swap the constants.
- **Does a hit feel like a hit?** Land machine gun fire on a rival: crosshair ticks, their hull flashes YOUR azure, their health bar appears overhead. Then kill one — bigger flash, KILL callout. Is the reward moment there now, or does it need to be louder?
- **Watch a saucer die.** Kill a rival close up and just watch: pop, flip, fall, bounce, bang. Is 1.2s the right length? Dials: `wreck_tumble_s`, `wreck_spin_*`, `wreck_launch_up`, `wreck_bounce`.
- **Get rammed into a mesa** and watch your own hull rock and right itself. Too subtle, too much, or does it ever hurt your aim? (It shouldn't — the tumble never touches yaw.) Dials: `tumble_*`.
- **Drop a mine and don't leave.** It should kill you. Then mine a chase lane and see whether it makes you respect your own ground.
- **Pop a boost and just fight for eight seconds** — chase, duel, ram, abduct. Is star mode a window you enjoy being in, or is ×1.35 too weak to feel? Dials: `item_boost_s`, `boost_speed_mult`, `boost_accel_mult`, `boost_turn_mult`.
- **Cloak yourself and fly.** Can you still fly your own ship comfortably? `cloak_self_alpha` (0.18 per surface) is the dial.
- **Blast someone at orbit range.** Can you still see the fight through it? If not, `RING_ALPHA` in `radial_blast.gd`.
- **The HUD:** can you read the clock and your kills mid-fight without looking away? Sizes are `TIMER_PX` / `KILLS_PX` in `combat_hud.gd`.
- **Perf (F3):** more transparent surfaces are in play now (thicker tracers, two blast waves, flash shells, boost auras). Integrated graphics must still hold ~60 — if it dips, say when.

### Suggested commit message
`Batch of user calls: identity colour on all weapons, hit feedback, crash wipeouts, cut tanks/jets/chaff`

---

## Previous (2026-07-26, fifteenth sitting, part 2) — AIM: THE CROSSHAIR NOW SHOWS WHERE THE SHOT LANDS

**Mike's report: "using the gun or sniper the reticle stays on a horizontal plane, but the terrain varies — an opponent may be on higher or lower ground, and my aim is horizontal only, so it's impossible to aim at them."** Diagnosed as a READ problem, and Mike confirmed it: *"the bullets travel to the target but my reticle won't."*

- **The elevation assist was never missing.** `machine_gun.gd:96-99` bends elevation straight to the assist mark, and the sniper's hold test is horizontal-only, so both already hit up-mesa and down-wash targets. The crosshair was projecting the aim line 300u out **at your own altitude**, so the shot looked impossible and you wouldn't take it.
- **Fix:** `aim_system._shot_landing_point()` — the crosshair's HEIGHT now follows the assist mark (what the weapons bend to), or failing that whatever the aim line actually hits, so with nothing marked it rides the mesa/ground ahead. Eased at `reticle_elevation_lerp` (14/s), never snapped. **X is untouched, pure facing** — §7's "never moves independently of facing" holds on the axis you actually aim. Still no lock-on, no target UI, and cover still kills the assist outright.
- **A real bug fell out of making it visible:** the mark was scored by HORIZONTAL bearing only, so a tank or drone almost underneath you (~0° bearing) BEAT the rival 60u ahead — and your bullets elevated into the dirt. New `assist_max_pitch_deg` (35°) rejects near-vertical candidates. A tank 20u out / 9u down is 24°, so ground forces still mark normally.
- **Plus a latent error, pre-existing:** a mark freed mid-frame (drone shot down, decoy expiring) threw on the TYPED assignment before its own validity guard — `player_ufo._apply_steering` and `machine_gun._fire` now use untyped locals.
- **Verified:** throwaway harness (deleted) 6/6 — targets +17u and -7.5u both take the mark and the crosshair lands within 8px of them on screen; 68°-below clutter rejected; crosshair rides a rise with nothing marked. Two PNGs confirm by eye. All 15 scenes headless exit 0, zero SCRIPT/engine ERROR.
- **NOT committed** — waiting on your verdict, with the HUD below.

## How to playtest the aim fix (`tests/arena_test.tscn` — it needs real terrain)
- **The shot you couldn't take:** find a rival up on a mesa or down in the wash and point at them. The crosshair should climb/drop onto them. Fire — it should connect, and now it should LOOK like it will.
- **The sniper is the real test:** paint someone at a different elevation across the Test Range. Does the 3-2-1 feel aimable now?
- **Watch for the crosshair diving at ground clutter** — that's the pitch cap being too loose (`assist_max_pitch_deg`, 35°). If it feels jumpy over broken ground instead, that's the ease rate (`reticle_elevation_lerp`, 14).
- **Cover must still win:** duck a rival behind a mesa mid-burst — the crosshair should let go of them and drop to the rock, and your shots should stop bending.
- **The question worth answering:** does elevation stop being something you fight, without the game feeling like it's aiming for you?

---

## Previous (2026-07-26, fifteenth sitting, part 1) — COMBAT HUD: TWO BIG ITEM SQUARES + A BIG HEALTH BAR (user request, out of roadmap order — this is 6.4 UI territory)

**Mike's ask: "add indicators that show what defensive and offensive weapon u have — right now it's just small text at the bottom. Make it big, square, with an image of the weapon inside, at the top of screen. Also add a big visual health bar at the top."** Built exactly that; nothing else touched. **Everything below this section is still UNPLAYTESTED (4.2 → 6.1 + the hull spike) — this adds to that batch, it doesn't clear it.**

- **`scripts/combat_hud.gd`** (new, at `AimSystem/UI/CombatHUD`) draws the whole top strip in one Control: **[LB square] — [HEALTH BAR] — [RB square]**, left-to-right in bumper order. 112px squares, 440×40 bar, centred, clear of the top-right KILLS board and the sniper's 3-2-1.
- **The old readout is GONE** — the three small bottom-left labels (HP / RB / LB) were deleted from `player_ufo.tscn`, along with `item_slots._repaint()` and `player_ufo._on_health_changed`.
- **Icons are drawn, not imported** — eleven vector glyphs, one per item (gun · missile · blast · drones · sniper / shield · boost · mine · cloak · chaff · decoy), a handful of polys each in a unit box. No textures, no atlas, nothing to import; primitive-stage rule intact and free on the UHD 630.
- **Color language matches the world** (§4.3): red square = offensive/RB, amber square = defensive/LB, green-cyan = health — the same code the jeeps' and vans' lights already teach.
- **Bar reads more than a number:** segment ticks every 50 hp (a 210hp Mothership's pool is visibly longer than a 97hp Scout's on the same bar), a draining damage-trail behind the hit, a pulse under 25%, "DOWN" while wrecked. Empty slots read `EMPTY` with a dim dash; a new item flashes its square for 0.5s.
- **Verified:** all 15 scenes headless exit 0, zero SCRIPT/engine ERROR — **plus seven rendered PNGs** (throwaway harness, deleted) covering every slot state, because 6.1 proved exit codes can't see pixels. Looking at them fixed three real problems: the mine icon read as a sun, the bar's empty half disappeared into the black sky, and the HP number lost contrast at the fill edge.
- **NOT committed** — waiting on your verdict, per the standing workflow. Suggested message in the change-set note.

## How to playtest the HUD (any scene with the player; `tests/slots_test.tscn` is the fastest — one of every item is parked in a row)
- **The glance test:** mid-fight, can you tell what RB and LB will do WITHOUT reading the words? That's what the icons are for — if any glyph fails that (mine vs blast are the two most similar shapes), name it and I'll redraw it.
- **Abduct a jeep then a van** — the matching square should flash and swap its icon instantly. Fire dry: the count ticks down and the square goes `EMPTY`.
- **Health:** take tank fire and watch the trail drain behind the hit; eat a cow and watch it climb. Under 25% the bar pulses — is that warning loud enough, or too loud?
- **Roster read:** switch saucers in `tests/roster_test.tscn` (keys 1-5) — the Mothership's 210 pool should show more tick segments than the Scout's 97 on the same-width bar. Does pool size read?
- **Size and position:** the squares are 112px and the bar 440×40 at 1280×720. Too big / too small / wrong place? Those are three constants at the top of `combat_hud.gd` (`PANEL`, `BAR_W`, `BAR_H`).

---

## Previous (2026-07-26, fourteenth sitting) — FIVE BESPOKE HULLS (SPIKE, out of roadmap order) + THE 6.1 NIGHT LOOK ACTUALLY RENDERED FOR THE FIRST TIME

**User asked for different-looking UFOs (Twisted Metal 2 idea test) — flagged as out of order (this is 6.2 territory) and built anyway, as a LOOKS-ONLY spike.** Every roster profile now wears its own hull; no stat, hitbox, or number changed.

- **`scripts/saucer_hulls.gd`** (new): static toolbox, one silhouette per profile, built from low-segment Godot primitives. Called from `apply_profile()` on BOTH saucer bodies, so it lights up everywhere the roster already reaches — arena_test's five rivals, roster_test's parked lineup, and free: drones (0.22× copies of your Visual) and decoys (full-scale copies) inherit the hull you fly.
- **The five:** Classic (bevelled disc + dome, the icon) · Mothership (stepped barge, bridge, underslung collector ring) · Scout (flattened teardrop, coned nose, swept fins) · Interceptor (delta arrowhead, twin nacelles, chin cannon) · Harvester (octagonal drum, flared intake funnel, two silo tanks).
- **Three rules each hull obeys:** a forward tell at -Z (facing IS the aim), hull parts on the shared dark StandardMaterial3D so ArtPipeline folds them into ONE cached toon material, and the `Lights` node is REUSED not replaced (player_ufo.gd holds an @onready ref and spins it).
- Scene-authored Disc/Dome/Nose meshes in the two .tscn files are now discarded at spawn and rebuilt — left in place on purpose so the scenes still preview in the editor.

## ⚠ THE 6.1 NIGHT LOOK WAS BROKEN — two real bugs, found by finally LOOKING

The thirteenth sitting's open question ("has anyone seen it render?") is answered: **no, and it was wrong.** A throwaway screenshot harness (deleted) rendered the toon world to PNG on the Intel UHD 630:

1. **Everything rendered PURE BLACK** except emissives — the entire world, both renderers. Cause: `toon_world`/`toon_terrain` set `ALBEDO = vec3(0.0)` and pushed all color through `DIFFUSE_LIGHT`, but Godot **multiplies DIFFUSE_LIGHT by ALBEDO** when compositing, so the banded color was zeroed. Fix: `ALBEDO = vec3(1.0)` (the multiply becomes a no-op, palette stays exact). NOT a Compatibility-renderer `light()` limitation — Forward+ was identically black, so that suspect is cleared.
2. **Then it rendered washed-out pale grey.** The §4.1 palette is authored in sRGB but `DIFFUSE_LIGHT` is linear. Fix: `ArtPipeline._linear()` converts the band pair on upload (shadow derived FIRST, since the ratio is an sRGB relationship), and toon_terrain linearizes its vertex colors in `vertex()`.

**Verified by eye, not by exit code:** night sky gradient + stars, violet ground at the intended value, hard band steps, outlines on saucers only.

**STILL OPEN (found, NOT fixed — ran out of session):** `tests/arena_test.tscn` renders in DAYLIGHT — blue sky, tan smooth-lit mesas, no banding or outlines on scenery. The saucers are correct (dark toon hulls, outlines, identity lights), so the entity half of 6.1 works; the world half is not being applied in the arena. Start at `sector51_arena.gd _build_night()` and its `has_env` / `get_parent()` guards, and at `ArtPipeline.toonify(self, false)` (line 96) — the mesas plainly aren't getting it. **This is the first thing to chase next session.**

## How to look at the hulls
- `tests/roster_test.tscn` — parked lineup W→E (Classic · Mothership · Scout · Interceptor · Harvester), keys 1-5 re-skin YOUR saucer live; the hull swaps with the stats now.
- `tests/arena_test.tscn` — five rivals each flying their profile's hull in a real brawl. **Read at combat distance: can you name who you're fighting from the silhouette alone, before you read the identity color?** That is the whole question this spike exists to answer.
- Known reads from the screenshots: hulls are #1A1A24 per §4.6, so they're near-black and the banding barely shows on them — silhouette + outline + identity emissive do all the work. If they read as flat blobs in motion, the lever is a lighter hull value, not more geometry.

---

## Previous (2026-07-25, thirteenth sitting, close) — 6.1 TOON PIPELINE BUILT ON TOP → **THE BATCH PLAYTEST NOW COVERS 4.2 → 4.5 → 5 → 6.1, ALL UNTESTED**

**Session ended at the usage limit** — 6.1 committed headless-clean but **NO ONE has SEEN the night look render** (headless can't; the movie-writer visual check was skipped). First thing next session or first thing Mike does: open `tests/arena_test.tscn` in the editor and LOOK. If the world renders black/wrong, the suspects are `light()` support in the Compatibility renderer and the sky shader — all in `assets/shaders/` + `scripts/art_pipeline.gd`, and reverting the commit tagged in git restores the daytime look wholesale.

## Phase 6.1 block (this sitting) — TOON PIPELINE: banded night, outlines, sky (ART_DIRECTION_SPEC §3/§4)

- **Banded moonlight:** custom `light()` shaders, 3 hard steps, band colors per material (spec palette exact, shadow = lit × cool ratio). Terrain variant rides the repainted vertex colors. No ambient/specular — two colors ARE the lighting.
- **Outlines = semantic** (§3.2): shared inverted-hull next_pass on saucers + abductables ONLY, applied by `ArtPipeline.toonify(root, outline)` — humans/vehicles/saucers call it themselves; the arena builder toonifies scenery with outline OFF. Materials cached per-source (87 humans share one).
- **Night world:** arena `_mat_*` + terrain ramp repainted to §4.1 violet at source; sky is procedural (`night_sky.gdshader` — gradient, haze band, stars, OVERSIZED moon) built by the arena's deferred `_build_night()`, which also retargets the host scene's Sun into the moon (one shared MOON_DIR so sky disc and banding agree). Flat test scenes keep their plain look on purpose (only entities toonify there).
- **Legibility accents (§4.3):** humans + shotgunners carry a warm ember dot (new mesh in their scenes), jeeps a red running light, vans an amber beacon — warm dots = health · red = weapon · amber = defensive, no UI needed. Saucer hulls #1A1A24; identity emissive strips per combatant index (azure player / yellow / violet / orange / silver / lime — spec open #2 first guess).
- **Deferred to 6.3:** facility glow (§4.4), bloom, magenta fire recolor, beam VFX (hex already exact #4DFFC3).
- **Verified:** 9 scenes headless exit 0, zero SCRIPT/engine/shader ERROR; probe PASS. **Not verified: any actual pixel.** Committed; tag `step-6.1-toon` after your verdict.

## How to playtest 6.1 (tests/arena_test.tscn — LOOK first, fly second)
- **Does it render at all?** Night violet world, gradient sky, big warm moon, stars. Black screen / hot pink = shader failure on your GPU — report, revert is one commit.
- **The organising principle (§1):** cool dark world, warm/neon only on things that matter. Screenshot-test it: is a random frame instantly THIS game?
- **Banding:** hard 2–3 step light edges on mesas/dunes/props — no smooth falloff anywhere. Band thresholds are shader uniforms (`band_hi`/`band_lo`).
- **Outlines:** saucers + loot outlined, scenery NOT. Does outlined-means-grabbable read? Width uniform on `outline_hull.gdshader`.
- **Legibility at speed:** from cruise height at night — can you tell human (warm dot) / jeep (red) / van (amber) / cow (bulk) apart without reading silhouettes? That's §4.3's whole job.
- **Identity strips:** six saucers, six emissive colors — who's who in a furball? Do any two read as the same? (Open #2 — these are swappable constants in art_pipeline.gd.)
- **CLOAK CHECK (known open):** cloak a rival (or yourself) — does the OUTLINE fade with the hull, or does a ghost outline float around? If it ghosts, that's a real bug to log.
- **Perf (F3):** the outline pass doubles draw calls on ~90 hero objects and every material became a ShaderMaterial. Integrated graphics must still hold ~60 — if it dips vs the twelfth sitting, say by how much.
- **The question worth answering:** does the game suddenly look like a GAME — and is the night+toon+outline identity strong enough to build 6.2 (Synty silhouettes) on?

---

## Previous (2026-07-25, thirteenth sitting, part 1) — PHASE 5 ROSTER BUILT ("continue building" ruling)

**User said "continue building game" — per the standing workflow that means BUILD, not a playtest verdict**, so Phase 5 (five-saucer roster, stats only) is now code-complete on top of the untested Phase 4 stack. **The batch playtest now covers 4.2 → 4.3 → 4.4 → 4.5 → 5** (checklists stacked below, play in that order; sandbox scenes first, then the arena). No tags have landed for ANY of it — `step-4.2-blast-drones` / `step-4.3-sniper` / `step-4.4-defensive` / `step-4.5-distribution` / `step-5-roster` all wait on verdicts. Every number is still a first guess; 4.5's deferred balance half + the roster spread tune on what the playtest finds. **NOTE:** arena_test's five rivals now each fly a roster profile (stats only — all Phase 4 mechanics identical), so the 4.x arena checklists run against a varied field; if a 4.x number feels off, check whether it's the weapon or the profile flying it. **After the verdicts → PHASE 6 (presentation).**

## Phase 5 block (this sitting) — FIVE-SAUCER ROSTER, STATS ONLY (PROJECT_BRIEF §4)

**Five profiles, zero specials, one mechanism:** `Tuning.saucer_profiles` = multipliers on the shared baselines, applied by `apply_profile()` on both saucer bodies. Axes: speed · accel · turn (= aim speed) · durability · beam radius · **beam strength (divides the ~1s draw-up — a strong beam shrinks the swipe steal window, so beam speed IS swipe safety)** · size (visual + real hitbox).

- **The roster** (full table in NUMBERS.md): **Classic** (baseline) · **Mothership** (0.8 spd, 210 hp, 1.6 beam radius, WEAK 0.75 beam = 1.33s transit, 1.3 size — the designed swipe magnet) · **Scout** (1.2 spd, 97 hp, 0.75 beam, 0.8 size) · **Interceptor** (turn 1.3 — the duelist; my pick) · **Harvester** (1.5 beam = 0.67s transit, 165 hp — the economy character; my pick). The two extra picks cover the axes the suggested trio left unused — swap freely.
- **Player selects via `Tuning.player_saucer`** ("classic"); the real select screen is Phase 7. **Rivals default to classic** (legacy scenes byte-identical in behavior); arena_test's five each fly one profile.
- **Rival AI handicaps stack on top** of profiles (a Scout rival is fast but still a moderate shot). Flee/food/shield thresholds stay ABSOLUTE hp — a fat Mothership flees "later" in pool terms; deliberate, revisit in balance.
- **Verified:** throwaway harness (deleted) 13/13 — pools 210/150/165 land, hitbox+visual scale without re-apply compounding, per-body beam radius, classic fallback, and a REAL measured 39-frame (~0.65s) harvester draw-up vs the 1.0s baseline. All 10 scenes headless exit 0, zero SCRIPT/engine ERROR; probe PASS with the roster live.
- Committed; tag `step-5-roster` after your verdict — **that closes PHASE 5 → next is PHASE 6 (presentation: toon pipeline, Synty import, VFX, audio).**

## How to playtest 5 (roster sandbox: tests/roster_test.tscn · full brawl: tests/arena_test.tscn)
- **The lineup:** five parked saucers W→E — Classic, Mothership, Scout, Interceptor, Harvester. The size read alone (0.8 vs 1.3) should tell you who's who at a glance.
- **Keys 1-5 switch YOUR saucer live** (label top-left). Fly a lap as each: Scout should feel darty and twitchy, Mothership like a barge with authority, Interceptor's nose should SNAP onto targets (turn is aim).
- **The beam stats:** vacuum the human row as Mothership (huge swathe, SLOW draw — watch the catch dangle) then as Harvester (narrower, the voomp lands visibly sooner). Steal from the parked Mothership mid-transit — its 1.33s window should feel like an open door vs the Harvester's 0.67s.
- **In the arena:** the Scout rival should be the annoying one, the Mothership the one you farm steals off, the Interceptor the one that out-guns you in a straight duel. Do the five READ as different pilots before any art lands?
- **Durability check:** kill the Mothership rival (210 hp) vs the Scout (97) — does tanky-vs-fragile parse in fight length without a health bar over their heads?
- **The question worth answering:** with stats only — no specials — do you have a FAVORITE after ten minutes, and is any profile an obvious never-pick (the 4.5-style balance data for the roster spread)?

---

## Previous (2026-07-24, twelfth sitting, part 5) — STEP 4.5 DISTRIBUTION TABLE BUILT → PHASE 4 CODE-COMPLETE (all verdicts pending; 4.2/4.3/4.4 stacked below)

**The WEAPONS_SPEC §5 district table is live — and with it Phase 4 is code-complete** (every §2 weapon, every §3 item, distributed by terrain). Implemented as **bias on top of abundance** (the ruling stands — same slot layout, same counts, only the KIND shifts):

- **Per-district item cycles** (`DISTRICT_MIL`/`DISTRICT_CIV` in the arena builder, classifier = crater inner 65u then compass quadrants): **Test Range** = sniper · missile · mg / chaff · shield · decoy · boost · **Mesa Maze** = radial · drones · mg, **ZERO snipers** (§5: near-useless there, correct and intentional) / cloak · mine · decoy · shield · **Dry Wash** = chase gear / boost · **mine** · chaff · decoy · **Facility** = everything, even · **Crater** = missile · sniper · drones · radial / the premium defensives. Spec §5 table filled in-place; open #6 resolved.
- **The population probe audits it every run now** (same charter as the stock check — a wrong-loot arena runs fine and no grep sees it): no maze snipers · snipers at the range · both slot types in EVERY district · ≥4 offensive + ≥5 defensive ids map-wide. First run PASS: maze 0 / range 2 snipers, all 5 + all 6 ids, every district stocked both.
- **The "balance" half of 4.5 is deliberately deferred to your batch playtest** — every damage/duration number is a first guess until the 4.2–4.5 stack gets played; tuning without that data is noise. The playtest checklists below (4.2, 4.3, 4.4, and this) are the batch.
- **Verified:** probe PASS + arena/weapons4/rival scenes exit 0, zero SCRIPT/engine ERROR.
- Committed; tag `step-4.5-distribution` after your verdict — **that closes PHASE 4 → next is PHASE 5 (five-saucer roster, stats only: beam radius/strength, speed, accel, turn, durability, size — Classic / Mothership / Scout + two more, your call).**

## How to playtest 4.5 (full brawl: tests/arena_test.tscn)
- **Fly the compass and read the loot:** east (Test Range) jeeps should hand you `RB SNIPE` reliably — long open ground where it earns its risk. North maze jeeps: blast/drones/mg only — try holding the maze with a radial blast around corners. South wash vans: boost and MINES for the chase lanes. Crater: the good stuff, contested.
- **Does terrain + weapon click?** Sniping ACROSS the range at someone threading the maze mouth; mining a wash pinch mid-chase; drones in the tight maze slots. The §5 bet is that place implies playstyle — does it?
- **Abundance check (the ruling must survive the bias):** wherever you are, something useful is still always in sight — if any district ever feels DRY (not just differently-flavored), that's a bug against the ruling, not a tuning knob.
- **The question worth answering:** does knowing "sniper lives east, mines live south" start steering WHERE you fly — the distribution table doing design work?

**The full WEAPONS_SPEC §3 defensive roster is live** — five new LB items beside the shield, for player AND rivals; vans now cycle all six. One `activate()` contract behind `item_slots.DEFENSIVE_NODES` / the rival's `_deploy_defensive`:

- **SPEED BOOST (§3.2):** ×1.6 for 3s, camera pullback+FOV sell (the pre-wired 2.1 dials finally light), and boosted CONTACT deals 30 — escape or ram.
- **MINE (§3.3):** drops hovering where you are, blinking red beacon (deliberately visible — area denial, not ambush), arms in 1s, triggers at 5u, 40 dmg + shove in 8u. Owner-immune; 3 per owner (a 4th recycles the oldest).
- **CLOAK (§3.4):** 10s invisible — render (rivals vanish outright; your own hull stays a 75% ghost; shadow hides) AND senses (rival scans, drones, aim assist, missile acquisition, tanks/shotgunners/planes all skip you). Firing shows you at 50% for 0.4s per shot (the consume chokepoint). Already-locked missiles still chase — chaff is THE missile counter, by design.
- **CHAFF (§3.5):** 6s glitter shed; missiles lose lock (and can't re-acquire) within 15u of you.
- **DECOY (§3.6):** a full-scale copy of YOUR saucer patrols from where you dropped it (~25s, 60 hp) — absorbs missiles, sniper rounds, and the assist mark's attention; never fires, never abducts. Dies loud, expires quiet. (Doesn't fool rival AI yet — combatant scans; noted in DECISIONS.)
- **Rival judgement:** hurt below 90 → pops banked shield/cloak/chaff/decoy; boost + mine wait for FLEE (boost the run / mine the pursuit lane).
- **REAL BUG the harness caught:** pooled drones (4.2) ran physics while inactive — 12 invisible drones spawned at origin and FIRED at scene start, chipping ~16 hp before self-destructing. No error, no crash, just wrong numbers — a class greps can't see. Fixed (pooled entities disable physics until activate); the harness's first check is now "nobody hurt at rest."
- **Verified:** throwaway harness (deleted) 18/18; all 6 scenes exit 0, zero SCRIPT/engine ERROR; probe PASS.
- Committed; tag `step-4.4-defensive` after your playtest verdict. **NEXT: 4.5 — district distribution table + balance pass** (sniper lives at the Test Range etc., WEAPONS_SPEC §5) — then PHASE 5 (character roster, stats only).

## How to playtest 4.4 (flat sandbox: tests/weapons4_test.tscn · full brawl: tests/arena_test.tscn)
- **The van row sits just behind your spawn, W→E: BOOST · MINE · CLOAK · CHAFF · DECOY · SHIELD** (console prints it). LB deploys; the label bottom-left says what you're holding. In the arena, vans cycle all six.
- **Boost:** pop it in a straight line — camera pulls back, FOV kicks, and RAMMING a rival mid-boost should hurt them like a weapon (30). Escape AND attack — which do you reach for?
- **Mine:** drop one in the mesa maze or on your tail mid-chase. The blink must read from far off (§3.3 — obvious on purpose). Lure a rival over it. Does the 1s arm delay ever blow YOU up? (It shouldn't — owner-immune.)
- **Cloak:** pop it mid-fight — rivals should break off and wander (you vanished from their brains, not just their screens). Your own hull goes ghost; firing flickers you back at 50%. Grab loot while invisible — the beam cone still shows, is that a fair tell?
- **Chaff:** bait a missile-armed rival, pop chaff as the missile closes — it should go dumb and sail past. The specific counter moment.
- **Decoy:** drop it near a fight and watch missiles + sniper telegraphs pick it instead of you. Shooting it costs a real weapon — does the mind-game land even though rival AI itself isn't fooled yet?
- **Rival use:** wing a healthy rival holding a cloak/chaff — it pops it in your face. Chase a fleeing one holding boost — it mushrooms away (or mines your lane).
- **The question worth answering:** with six defensive answers cycling through vans, does the LB slot become a real decision — and which items are duds vs auto-picks going into the 4.5 balance pass?

**The sniper laser is in** (WEAPONS_SPEC §2.5; `sniper_laser.gd` on both saucer scenes, item id `sniper`, ONE round per grant — jeeps now cycle all FIVE offensive items):

- **Tap RB** (with `RB SNIPE 1`) → the assist mark is captured as THE target, the camera does the game's ONE approved exception — 0.2s blend to a true zoomed forward view (FOV 30, zero lag, level horizon; crosshair self-centres because the camera sits on the aim line) — a big **3-2-1** counts down centre-screen, movement drops to 40%, aim rate to 50%. **Tap again to cancel — weapon retained** (round consumed on FIRE only).
- **The telegraph is mandatory and honest:** a thin red beam TRACKS the target the whole charge, visible to everyone, brightening over the last second; when the victim breaks LOS it visibly splashes on the cover. At zero it **fires automatically**: target still inside the 10° hold cone with LOS → **obliterated (150)**; otherwise it fires along the facing and **misses** (a bystander in that line is honestly hit). A shield absorbs the execution AND pops (missile-class rule).
- **Rivals snipe too:** on a clear shot in a duel they start the 3-2-1 — same 40% slow, no ram lunges mid-charge. The beam painting YOU for three seconds is the warning: break LOS behind a mesa or rush the slowed sniper and punish.
- **Camera architecture (DECISIONS):** the zoom is an OVERLAY blend on the normal chase math, not a mode — fire/cancel/death all restore through the same 0.2s lerp; the camera can never be stuck zoomed.
- **Verified:** throwaway harness (deleted) 13/13 — hold-to-zero obliterates/consumes, cancel retains, cover-at-zero fires-and-misses (round still spent), shield absorb+pop, mid-charge slot replacement cancels. All 5 scenes exit 0, zero SCRIPT/engine ERROR; probe PASS (87 abductables).
- Committed; tag `step-4.3-sniper` after your playtest verdict (with 4.2's tag). **NEXT: 4.4 defensive set** (speed boost, mine, cloak, chaff, decoy — shield already exists) → 4.5 distribution + balance.

## How to playtest 4.3 (flat sandbox: tests/weapons4_test.tscn · full brawl: tests/arena_test.tscn)
- **The SOUTH jeeps by your spawn carry the sniper.** Hoover one → `RB SNIPE 1`.
- **The zoom moment:** tap RB — the camera should LURCH forward into the scope over ~0.2s (fast but *felt*), the world narrows to FOV 30, 3-2-1 appears, and you're crawling at 40%. Tap again — everything eases back, round kept. Does the transition read as *happening to you* (§2.5's teach-itself goal)?
- **The execution:** paint a rival at range on open ground and hold the nose on it — at zero it should vaporize (150). The aim friction plus the 50% zoom aim rate should make holding the cone tense but doable. Dials: `sniper_hold_cone_deg`, `sniper_zoom_turn_scale`, `sniper_charge_s`.
- **The counter (the whole point):** charge at a rival near a mesa — if it slips behind cover you should SEE your telegraph splash on the rock, and at zero the shot fires anyway and misses. Cover must beat the sniper every time.
- **Being sniped:** let an armed rival catch you in the open — a thin red beam locks onto you and brightens for 3 seconds. Is it readable enough to react (break LOS or rush the slowed sniper)? That warning IS the weapon's fairness.
- **The blindness cost:** while zoomed you can't see the other four saucers. Getting jumped mid-charge is intended — does it feel tense or just cheap?
- **The question worth answering:** is the tap → zoom → 3-2-1 → obliterate arc the game's best 4 seconds — and does one round per jeep make it an event rather than a routine?

**Phase 4 is underway.** 4.1 (homing missile + machine gun) was already proven as slot items in the 3.3 stack — no separate build needed. 4.2 (radial blast + drone swarm) is built for player AND every rival, and the **first playtest feedback is already in** (drone rework + blast punch-up below — WEAPONS_SPEC §2.3 amended in place, DECISIONS has the block):

- **Radial blast** (`radial_blast.gd`, item id `radial`, 2 charges/grant): RB → instant — every saucer within 16u takes 30 dmg + a **40 u/s outward shove (user retune: "a strong push", was 26)**. No aim; the skill is WHEN (§2.4). **LOS-gated per target** (a mesa blocks the wave). **FX punched up (user call, cheap on purpose):** additive expanding ring with an ease-out snap + a brighter shock sphere racing ahead + a debris burst — unshaded meshes, zero lights. **Shield rule (spec silent, DECISIONS):** bubble absorbs the damage and POPS (missile-class), but the shove still lands — shockwave is mass, not a projectile.
- **Drone swarm** (`drone_swarm.gd` + `drone.gd`/`drone.tscn`, item id `drone_swarm`, 1 deploy/grant), **reworked per user playtest ×2:** RB → 4 SMALL copies of YOUR saucer (0.22×) exit the hull's underside **ONE BY ONE** (0.3s apart) and **HUNT the nearest enemy saucer within 60u** — each buzzes a chaotic 10u standoff ring around the prey (private bearings, no formation), facing the hunt; no enemy in range → they fall back to buzzing around you. They lase within 30u (2 dmg/0.9s each, LOS-gated, shields deflect). **No lifetime** — each drone dies to **1 weapon hit (no HP pool) · 1 enemy-saucer contact (free — the ram counter) · its own 10-shot magazine** (the 10th laser detonates it), and **every death EXPLODES** like a wrecked saucer. Because the swarm hunts YOUR target, your aim/tracers/missiles both skip AND physically fly through your own drones (`drone_rids()` fed into the flight rays). Swarm dies with a wrecked owner.
- **GLOBAL drone cap 2** (§2.3): holding unfired OR flying counts (`GameState.drone_owners`; a swarm still exiting the hull counts); at cap the vehicle yields its MACHINE GUN instead of nothing; replace-on-abduct never blocks an existing owner. The spec's second entity budget (the dead lifetime) is replaced by the shot budget — a firing drone spends itself dry in ~9s.
- **Rivals use both:** live swarm = "armed" (stays in the fight its drones are winning); deploys at fight start; blasts when you press inside 0.8× ring, or as a FLEE panic at 0.7×.
- **Jeeps now cycle all four offensive items** (missile / mg / radial / drone_swarm) across the abundance rings; per-district weapon character (sniper at the Test Range etc.) is deliberately deferred to 4.5.
- **Verified:** two throwaway harnesses (deleted) — build 18/18, retune 10/10 (staggered 1-then-4 release, private offsets, NO expiry after 20s idle, 1-hit kill, owner-fire immune, 10th-shot detonation, 40-ish shove). All scenes headless exit 0, zero SCRIPT ERROR + zero engine ERROR (the grep caught a stale `drone_lifetime` in weapons4_test's print — fixed); probe: 87 abductables, 14 offensive vehicles.
- Committed; tag `step-4.2-blast-drones` after your playtest verdict. **NEXT after verdict: 4.3 sniper laser** (tap-start/tap-cancel, 3-2-1, the one approved zoom-camera exception) → 4.4 defensive set → 4.5 distribution + balance.

## How to playtest 4.2 (flat sandbox: tests/weapons4_test.tscn · full brawl: tests/arena_test.tscn)
- **In the sandbox, WEST jeeps = BLAST, EAST jeeps = DRONES** (console prints a reminder). In the arena, jeeps hand out all four — `RB BLAST 2` / `RB DRONES` on the HUD tells you what you got.
- **The panic button:** let a rival press you at orbit range, then RB — the ring should CRACK (snap-expand + flash + debris) and the rival should be thrown well clear. Enough punch now, visually and physically? Dials: `radial_knockback` (40), `radial_radius/damage`, ring times in radial_blast.gd.
- **Blast vs cover:** blast with a mesa between you and a rival — it must NOT take damage through the wall.
- **The drone release + hunt:** RB near a rival — four little yous pop out from UNDER you one at a time, GATHER at your hull for a beat (~1.2s each), then peel off and cruise to the nearest enemy at a watchable 18 u/s, buzzing a loose orbiting cloud around it (never a neat ring, never cutting through it). With no enemy within ~60u they loiter around you instead. Is the send-off readable now — release, gather, flow out? Too slow/fast? Dials: `drone_muster_s`, `drone_speed`, `drone_scale`, `drone_release_interval`, `drone_seek_range`, `drone_standoff`. Also: shooting the enemy THROUGH your own swarm should feel clean (your stream passes through your drones).
- **Drone deaths:** every one should END WITH A BANG — shoot an enemy drone (one tracer), ram one (contact), and watch one fire its 10th shot and self-detonate. Do the three deaths all read? Is the 10-shot magazine (~9s of combat per drone) the right lifespan feel?
- **Kill drones both ways:** machine-gun an enemy swarm (§2.2's anti-drone role — now one hit each), then RAM through it — contact kills are free.
- **The cap:** in the sandbox there are 3 drone jeeps but a cap of 2 — grab the third while both rivals hold/fly swarms and you get `RB GUN 150` instead. Feels reasonable or confusing?
- **Rival use:** arm a rival with a drone jeep (or wait — they hunt weapons) and watch it release the swarm the moment it engages you. Rival blasts should shove YOU off when you press them close.
- **Perf (F3, the standing check):** worst case is now 6 saucers + up to 2 swarms + ground forces + regen walkers. If it dips, note when.
- **The question worth answering:** do blast + drones make jeep roulette EXCITING (four possible grants) — and is either one clearly a dud or clearly dominant before 4.5 balances the spread?

---

## Previous (2026-07-24, eleventh sitting, close) — PHASE 3 ✅ PLAYTEST-APPROVED ("mark as good"), tagged `phase-3-approved`

**User verdict after the abundance retune: GOOD.** That verdict covers the current playable state — the 3.3–3.6 stack (two-slot yields, deathmatch, diegetic regen, 5-rival brawl AI) under the ABUNDANCE economy. Phase 3 is closed. ~~NEXT SESSION: Phase 4~~ — 4.2 built this sitting (block above).

---

## Previous (2026-07-24, eleventh sitting, part 5) — PHASE 3 CODE-COMPLETE + FIRST PLAYTEST FEEDBACK APPLIED

**Two rounds of real-playtest fallout on top of the 3.6 build below:**
1. **Empty-arena bug (user-caught):** district_regen's initial fill ran during scene setup and every add_child was silently rejected — deferred fill fixed it; smoke discipline now greps engine `^ERROR:` lines too, and `tests/population_probe.tscn` exists as a PERMANENT stock check.
2. **ABUNDANCE RULING (user): "weapons and health should be plentiful… as soon as I use one, there's another; spread out so everywhere has a few."** The §8/§9 scarcity/district-division economy is dead (spec + CLAUDE.md amended): rings of paired slots across the whole map — a human at every point + a cycled jeep/van/cow beside it, **84 slots at 42 points** (mesa arcs rejected, killbox lane stocked, building footprints excluded). Regen slashed to human 8s / cow 12s / van 15s / military 15s, entries faster (walk 3.0 / amble 2.5 / drive 12). Everything still walks/drives in — never pops.

**NOTE (workflow): steps 3.3–3.6 are built + headless-verified but NONE are playtest-approved yet** — the step tags are build-order markers only. Playtest checklists for each are stacked below; the abundance feel question comes first.

## How to playtest the abundance retune (main scene tests/arena_test.tscn)
- **Density feel:** fly any direction — within a few seconds you should SEE loot (blue figures, olive jeeps, white vans, cows). Use your gun dry mid-fight: is another jeep genuinely in reach? That was the ruling — dial `regen_*_s`, entry speeds, or the ring counts in `_populate_abductables` if it still runs dry.
- **Too much?** If the field feels like a warehouse, first lever DOWN is intervals (not layout).
- **Restock read:** eat something and hang around — its replacement walks/drives in from ~30u out within ~10-20s. Nothing should ever blink into place.

**The full brawl** (ROADMAP 3.6 — the last Phase 3 step): SIX saucers in Sector 51, and every rival lives under the same economy you do:

- **Rivals spawn UNARMED and arm themselves by abduction** (`rival_slots.gd`, named "ItemSlots" so the shared beam's yield routing lands unchanged — the 3.3 "eats weapons without gaining them" interim is closed): slot-gated gun with real ammo (infinite rival ammo is DEAD; planes keep theirs), **missiles** when loaded (new `rival_missile_launcher.gd`, one shot per 3s), **shields** banked from vans and popped when hit below 90 hp, full deflect/absorb body contracts.
- **Everyone fights everyone:** FIGHT targets the nearest saucer, player or rival — rivals kill (and credit) each other on the board. A rival only picks fights while armed; unarmed it works the economy (rams still answer contact). Runs dry mid-duel → breaks off to re-arm.
- **Need-driven hunting:** steal chance (any enemy beam mid-transit within 35u → it flies through the victim, the 3.2 swipe machinery does the rest — **guard your catch now**) → food when under 80 hp → weapon when dry → defensive when empty → graze → wander.
- **The mesa-grind fix:** whisker avoidance (14u lookahead, ±0.7/±1.4 rad, sticky SIDE-major search — angle-major pendulummed in the harness; press-off standoff at walls). No pathfinding — 1 ray when clear, ≤5 when cornered, imperfect on purpose.
- **5 rivals** placed per district in arena_test (never-wired `rival_count` dial deleted); `rival_test` gained two jeeps so its rival arms itself.
- **Verified:** throwaway harness (deleted) 7/7 — unarmed-never-fights, around-a-40u-wall in ~5.5s, self-arms via beam in 2s, marks a mid-transit beam for stealing, pops banked shield on hit, fights when armed, gun pays slot ammo. arena_test + rival_test 600-frame headless exit 0, zero SCRIPT ERROR. **Perf: headless can't measure FPS — F3 in the editor run is YOUR check this playtest** (6 saucers × [hover ray + ≤5 whiskers + 5Hz brain] + ground forces + regen walkers; all scans are group walks, no physics-shape growth).
- Committed; tag `step-3.6-ai` after your playtest verdict. **PHASE 3 COMPLETE pending this verdict → Phase 4 (WEAPONS_SPEC set, one at a time: 4.1 homing missile + mg as the proven pair, then radial blast + drones, sniper laser, defensive set, distribution table).**

## How to playtest 3.6 (main scene tests/arena_test.tscn)
- **Perf FIRST (F3):** 6 saucers brawling + tanks/planes/shotgunners + walkers regenerating. Integrated graphics must hold ~60 — if it dips, note when (mass fight? many beams?).
- **The arms race:** at 0:00 everyone is unarmed. Race the reds to the Test Range — watch a rival hoover a jeep and START SHOOTING YOU with its ammo. Kill it before it arms = denial; it breaks off when dry.
- **Rival vs rival:** stand back and watch two reds duel each other over the crater. Kills between rivals tick THEIR board rows — you can lose the match to a farmer you never fought.
- **Guard the catch:** grab a human with a red nearby — it should notice the dangling transit and dive through you for it. The swipe is now something done TO you by AI. Symmetrically: fly at a beaming rival and take theirs.
- **Navigation:** herd a rival into the mesa maze — it should thread slots and round corners instead of grinding a wall face. It won't path like a human; it should just never STICK.
- **Shield read:** wing a healthy rival that's eaten a van — bubble pops up mid-burst, your tracers come back at you.
- **Dials:** `rival_avoid_lookahead`, `rival_swipe_seek_range`, `rival_food_health`, `rival_shield_health`, `rival_missile_interval` + the whole 1.8 `rival_*` block.
- **The question worth answering:** is a 6-saucer match over a living economy the GAME — fun enough to widen the weapon set on (Phase 4), and is moderate-skill AI beatable but pushy?

---

## Previous (2026-07-24, eleventh sitting, part 3) — STEP 3.5 DIEGETIC REGEN + DISTRICT ECONOMY ✅ (continued to 3.6 = implicit approval), tagged `step-3.5-regen`

**The arena is a living economy now** (ECONOMY_V2 §8/§9/§10; ROADMAP 3.5). Every abductable is a district REGEN SLOT — eat it and, after a slow per-category interval, its replacement **enters the world visibly and travels to its spot. Nothing ever pops in** (§10 acceptance test 8):

- **`district_regen.gd`** (new, built + fed by the arena builder): one slot per abductable — spot, entry SOURCE, interval (±40% jitter so a stripped district refills raggedly, not in a wave), travel speed. Initial fill is instant (the arena starts stocked); regen is what's diegetic. Caps fall out of the model — one object per slot, scarcity = slot count × interval (§9). It also inherits the retired spawner's `owns_match` job (starts the deathmatch clock).
- **Entries are authored geography:** investigators crawl out of the crater wreck · scientists exit the two barracks doors · soldiers step from the bunkers · cows amble in off the south rim · vehicles drive in on the east road and the runway · maze wanderers walk the killbox lane. `walk_in()` lives in human.gd (vehicles/livestock inherit): straight-line, terrain-snapped, faces travel, **abductable en route** — catching a van on the road in is legitimate greed; abduction interrupts the trip.
- **Intervals** (Tuning): human 20s (maze ×2) · livestock 30s · civilian 60s · **military 90s ≈ one restock per slot per 180s match** — weapons stay a prize. Entry speeds: human 2.5 / cow 2.2 / vehicle 9.0 u/s — travel time is part of the cost (a stripped wash takes ~a minute to look alive again).
- **The global scatter-spawner is RETIRED:** `human_spawner.gd` deleted, `human_field_cap`/`human_respawn_interval` dropped — humans live in district slots now (crater 8, facility 5, test range 3, maze 3 = 19 + spill extras), so §8's uneven-population rule finally holds for people too.
- **No pathfinding for walkers** (deliberate): routes are authored down open lanes; occasional clip through seeded debris accepted at primitive stage. Nav is 3.6's problem.
- **Verified:** 6 scenes headless exit 0 / zero SCRIPT ERROR; throwaway harness (deleted) 6/6 — instant initial fill at spots, replacement appears AT the source, provably travels (mid-route sample), arrives + settles abductable, vehicle slot keeps its item_id, entrant abducted mid-drive.
- Committed `329a102`, tagged `step-3.5-regen` (user continued to 3.6 = implicit approval; the 3.5 checklist below still worth a pass).

## How to playtest 3.5 (main scene tests/arena_test.tscn)
- **Strip and watch:** hoover the crater's investigators dry, then hold the area — one by one (20s ± jitter apart) replacements crawl out of the half-buried wreck and walk to their posts. Camp the wreck door and you can eat them as they emerge — farming has a face now, and a cost (§10's "stays thin" rule: does the thin period push you to range elsewhere?).
- **The road watch:** eat a test-range military vehicle, then loiter ~90s — its replacement drives in from the east boundary road. You can beam it mid-drive. Same on the runway (facility) and the south rim (cows ambling in).
- **Never a pop:** keep an eye on any district you strip — everything that returns should be SEEN arriving. If anything blinks into place, that's a bug.
- **Scarcity feel:** 3-minute match vs human 20s / cow 30s / van 60s / military 90s + travel. Too starved? Too generous? Dials: `regen_*_s`, `regen_jitter`, entry speeds, slot counts in `sector51_arena.gd _populate_abductables`.
- **The question worth answering:** does the arena feel ALIVE — and does "where do I fly next" stay a live question every ~30 seconds (§8) now that districts recover on their own clocks?

---

## Previous (2026-07-24, eleventh sitting, part 2) — STEP 3.4 DEATH + DEATHMATCH WIN ✅ (continued to 3.5 = implicit approval), tagged `step-3.4-deathmatch`

**The game is a timed deathmatch now** (pivot ruling ② executed; ROADMAP 3.4). You CAN die, you respawn, most kills wins — and **NO health regeneration of any kind exists anymore**:

- **Auto-heal DELETED** (health.gd; `heal_delay`/`heal_rate` gone). Health comes ONLY from abduction: humans +15, cows +30. `max_health` 100 → **150** (ECONOMY §2: generous pool = running battles — disengage, break LOS, refill, re-enter).
- **KILLS scoreboard replaces the pool board** (GameState reworked): `record_kill`, timer-only end (`TIME UP`), most kills wins, DRAW/NOBODY kept. Pool books (`humans_remaining`, `record_abduction`/`record_drop`, `human_pool_size`) deleted; `tests/pool_test` deleted with them (git has it). HUD: TIME + KILLS header + per-saucer counts; CARRIED label gone.
- **Kill credit:** every `take_hit` carries an optional attacker. Killing blow's attacker scores; anonymous finishes (wall slam, terrain) credit the last aggressor within `kill_credit_window` 4s — so ram-into-wall kills pay. Tanks/shotgunners overwrite that memory but are unregistered → credit NOBODY. Suicide = no credit, no penalty.
- **Death → respawn** after `respawn_delay` 3.0s (was 1.5 regen) at the Sector 51 `respawn_point` **farthest from living enemies** (6 markers, one per district edge, placed by the arena builder). Legacy scenes without markers still regen in place. **Death cost ruling (open resolved, simplest): slots/ammo KEPT** — unarmed respawns into a no-regen arena risked a stalemate before 3.5; cost = the kill + the spill + the trip back. Revisit at 3.5.
- **Drop-on-wreck = the kill bounty now:** dying spills half the humans you ate (floor(carried×0.5)) and resets the count — the wreck site is health bait, contested like everything else.
- **Rival FLEE = food run** (no auto-heal to wait on): low-health rivals run for the nearest human ≥25u clear of the threat and eat their way back to `rival_recover_health`. Spawner decoupled from the dead pool: trickles the field to `human_field_cap` forever (the interim drip until 3.5's diegetic regen).
- **Practice fixture removed from arena_test** (per the 3.2 note — it would farm the kills board); still standalone in `tests/swipe_test.tscn`.
- **Verified:** 8 scenes headless exit 0 / zero SCRIPT ERROR; throwaway harness (deleted) 9/9 — no-self-heal, direct + window + unregistered kill credit, far-marker respawn with full health, items kept, spill 2-of-4 + stomach reset, TIME UP end frozen.
- Committed `d79873f`, tagged `step-3.4-deathmatch` (user continued to 3.5 = implicit approval; the 3.4 checklist below still worth a pass).

## How to playtest 3.4 (main scene tests/arena_test.tscn)
- **The match:** 3:00 on the clock, KILLS board top-right. Kill a rival (missiles from the test range make it quickest) — your count ticks. Die and you're across the map 3s later, full health, items intact.
- **No healing:** take tank fire and watch HP sit there. The only way back up is eating — humans +15, cows +30 in the wash. Does the health-run-under-pressure loop feel like the game now?
- **The kill bounty:** wreck a rival that's been farming and its eaten humans spill out — swoop the wreck site. Watch rivals do the same to you.
- **Ram credit:** shove a rival into a mesa inside the 0.6s window — the slam kill should credit YOU on the board.
- **Fleeing rivals:** chip one below 30 hp — it should break for the nearest safe human cluster and eat, not orbit forever. Kill it mid-run or let it come back fat.
- **Respawn feel:** is 3s downtime + far-side placement the right sting? Dials: `respawn_delay`, `kill_credit_window`, `max_health` (150), `match_time` (180), marker spots in `sector51_arena.gd _place_respawn_points`.
- **The question worth answering:** does dying MATTER (and killing pay) enough to hang the whole match on, while abduction stays the engine underneath?

---

## Previous (2026-07-24, eleventh sitting, part 1) — STEP 3.3 YIELDS + TWO ITEM SLOTS ✅ (continued to 3.4 = implicit approval), tagged `step-3.3-slots`

**The abduction economy is the item economy now** (ECONOMY_V2 §5/§7, WEAPONS_SPEC §1) — and **the energy/heat gauge is DELETED** (pivot ruling ① executed):

- **Three yield categories**, routed by the beam when the voomp lands: humans/shotgunners **+15 hp** · livestock (new cow prop, dry wash) **+30 hp** · **military vehicle** (olive jeep prop) → OFFENSIVE slot · **civilian vehicle** (white/red van prop) → DEFENSIVE slot. Health is capped at max; heal never revives a wreck. Rivals heal off the shared beam too, but CONSUME vehicles without gaining items until 3.6 (eating a weapon = denial, DECISIONS).
- **Two slots, two bumpers:** RB fires the offensive item (`fire_gun` action, RB+LMB — unchanged), **LB deploys the defensive** (`shield` action RENAMED `defensive`; LB/E). Replace-on-abduct, **empty = nothing** — you spawn with nothing and RB/LB are inert until you've abducted. `item_slots.gd` owns state + the two bottom-left HUD labels (`RB GUN 150 / RB MSL 3 / RB —` · `LB SHIELD / LB —`).
- **Machine gun and missile are regular ammo items** (mg 150 rounds / missile 3 per grant): same firing engines, now gated by the slot (`offensive_is` + `consume_offensive` per shot); the slot self-empties at zero. No default weapon, no fallback, no weapon-select.
- **Shield item** (`shield_item.gd`, placeholder defensive): LB → bubble up, slot empties IMMEDIATELY (§3.1 — you can bank another). Bullets ricochet indefinitely (75% snap-back — the bluff pays out); a missile/tank-shell is absorbed AND pops it (the "takes damage" reading, DECISIONS). Rams/swipes still land.
- **DEAD + deleted:** `heat_boost.gd`, `shield.gd`, `heat_gauge.gd`, their player-scene nodes, every heat/overheat/boost-ability Tuning dial, the `boost` action (LT free), `tests/boost_test.*`. Boost camera-sell dials kept, pre-wired for the 4.4 Speed Boost ITEM.
- **Vehicles/livestock extend human.gd** (`abductable_vehicle.gd` + three scenes in `scenes/ground/`) — full transit/swipe machinery inherited; only `abductable` group (rival hunting + pool books stay humans-only). **A swiped vehicle yields to the THIEF** — routing fires on whoever's beam finishes the draw-up.
- **Sector 51 populated per district** (§8, in the arena builder): test range 3 military · facility 1 mil + 2 civ · crater 1 + 1 · dry wash 5 cows + 1 civ · mesa maze nothing. **No regeneration until 3.5 — stripped stays stripped.**
- **Verified:** 7 scenes headless exit 0 / zero SCRIPT ERROR; throwaway harness (deleted) 14/14 — grant/fire-dry/empty-inert/replace/deploy/pop/heals/pool-untouched/steal-lands-in-thief-slot.
- Committed `a8cd702`, tagged `step-3.3-slots` (user continued to 3.4 = implicit approval; the 3.3 playtest checklist below still worth a pass inside a 3.4 match).

## How to playtest 3.3 (main scene tests/arena_test.tscn; flat sandbox: tests/slots_test.tscn)
- **You start EMPTY** — bottom-left reads `RB —` / `LB —` and both bumpers do nothing. First stop: the **Test Range** (east) — olive military vehicles parked in the open. Hoover one → `RB MSL 3` or `RB GUN 150` and RB is live. That first armed moment IS the economy.
- **Run dry:** fire everything. The slot empties mid-fight and RB goes dead — do you feel the pull to fly somewhere armed? (That's §8 doing its job.)
- **Replace-on-abduct:** grab a second military vehicle while loaded — old item gone, no stacking. Same for vans on LB.
- **Shield:** grab a white/red van (facility or wash) → `LB SHIELD`, press LB → bubble up, slot clears. Let the practice tanks shell you: bullets ricochet home, one shell pops it.
- **The health run:** dry wash cows are +30, humans +15. With no other healing (auto-heal still exists until 3.4 — squint past it), does routing for health feel like a real decision?
- **Steal an ITEM:** the parked PracticeUFO (test range) still farms its human — but now fly through ANY rival mid-transit over a vehicle and the weapon lands in YOUR slot. Stealing someone's missile rack is the new signature moment — try it in slots_test (rival + one of everything, flat).
- **Scarcity check (§9):** 5 military vehicles across the whole arena, no regen. Too starved, or correctly tense? Dials: `item_mg_rounds`, `item_missile_rounds`, `yield_health_human/livestock`, placement counts in `sector51_arena.gd _populate_abductables`.
- **The question worth answering:** does "what I'm holding came from where I flew" change how you move around the arena?

---

## Previous (2026-07-24, tenth sitting, part 3) — STEP 3.2 ABDUCTION SWIPE ✅ APPROVED ("ok its good"), tagged `step-3.2-swipe`

**The playtest shaped the mechanic hard — three user-driven iterations this sitting:**
1. First build: steal + dive worked but read muddy → dive deepened/slowed (4.5u).
2. "Only engages when you bump into the other UFO" → **anticipation rework** (the current model below): engage at 12u when closing, fitted glide-under, steal from beneath, collision avoided.
3. Practice fixture added on request: parked `hold_position` rival + `human_respawn_point.gd` between the Test Range tanks in arena_test (+ standalone `tests/swipe_test.tscn`). **Consider removing/relocating the fixture before real match playtests** — it farms the scoreboard.

**The signature steal is in** (WEAPONS_SPEC §4). 3.1 was playtest-approved and tagged `step-3.1-beam`.
- **`tractor_beam.gd`**: victim-side detection — while anything is in transit, the beam scans `GameState.combatants()` (new accessor); another saucer within `swipe_radius` (3.0) + height window (3.0), not wrecked, not mid-dive, **not itself abducting** (§4.2) → ALL in-transit objects transfer to its beam. Both beams flash. Thief-abducting overlap = normal collision, no steal.
- **`human.gd` `swipe_to()`**: transit RESTARTS (~1s) under the thief — the shrunk figure re-inflates and re-sucks (the visible hand-off) and every steal re-opens a full steal window (no immunity; third-party re-swipes live).
- **Dive-under (§4.3)** on both bodies (`swipe_dive()`): automatic sin-arc glide 4.5u deep, **duration fitted to the pass** (2·d/closing, 0.9–2.2s) so the trough lands at the underpass; horizontal control/AI stays live. **Mid-dive = runs no swipe logic, can't be engaged** (stops same-pass ping-pong — first build looped, harness caught it). Saucer rams suppressed while either party dives. **ANTICIPATION rework (user playtest call):** the pass ENGAGES at `swipe_engage_range` 12u when the gap is closing ≥4 u/s (relative) — the thief dips from out there and steals from BENEATH at 3u, collision avoided; saucer hulls are excluded from hover ground-probes (overhead hull read as terrain and yanked the diver up — harness-caught).
- Rivals swipe and get swiped symmetrically (shared beam); deliberate swipe-SEEKING AI is 3.6. Swipe sound = Phase 6 with all audio (voomp precedent).
- **Verified:** 4 scenes exit 0 / zero SCRIPT ERROR; throwaway harness (deleted): scripted fly-through stole at 0.33s into transit, thief dove to 2.8u below hover, stolen human completed into the THIEF (victim scored 0), both-abducting overlap = no theft, own catches completed.
- Committed; tag `step-3.2-swipe` after your playtest verdict.

## How to playtest 3.2 (main scene tests/arena_test.tscn)
- **Practice fixture IN THE ARENA: the PracticeUFO** — a parked rival (`hold_position`, test-only export: no brain/gun/rams; hover + beam + dive live) sits in the open at (96, 18), between the two Test Range tanks, over a human that respawns 2s after every abduction (`human_respawn_point.gd`, pool-refunding so the match isn't drained). Beam lights every ~3s — fly through it mid-transit to steal, loop, repeat. Tanks will shell YOU while you practice; the parked rival is ignored (tanks only target the player). Same fixture also standalone in `tests/swipe_test.tscn` (flat ground, no distractions).
- **Be the thief:** wait near a human cluster, let a rival's beam light up, fly THROUGH the rival while its catch dangles — you should duck under it, surface on the far side, and see the figure re-inflate and rise into YOUR beam. Carried counter credits you.
- **Be the victim:** grab with a rival close by — it can take yours the same way (incidental for now; rivals don't hunt swipes until 3.6). Your beam flashes out as the loot leaves.
- **The §4.2 rule:** while YOUR beam is mid-transit, flying through another mid-transit saucer must feel like a normal bump, not a steal.
- **Readability check (the point of §4.4):** at full speed, is the steal unmistakable — the dive, the double flash, the re-suck? If it reads muddy, dials: `swipe_radius`, `swipe_dive_time`, `swipe_dive_depth`.
- **The question worth answering:** is the swipe a *moment* — would you clip it?

---

## Previous (2026-07-24, tenth sitting, part 2) — STEP 3.1 BEAM REWORK (APPROVED, tagged `step-3.1-beam`)

**The dwell beam is gone.** Per ECONOMY_V2 §1/§4 + ADDENDUM §1:
- **`tractor_beam.gd`**: no charge/dwell/decay — every abductable inside `beam_capture_radius` (4.0, was 2.5 nearest-only) below the saucer is captured INSTANTLY at any speed, ALL at once (greedy — a strafing run vacuums a swathe). Beam visual is **transient**: lit only while something is in transit, flash per capture + per voomp. `is_engaged()` (camera zoom hook) = something in transit.
- **`human.gd`**: transit is a fixed-DURATION draw-up — `_transit_t` runs on `beam_transit_time` (1.0s, LOAD-BEARING: it's the 3.2 swipe window), position lerps from the static grab point to the live under-hull point, so a full-speed saucer drags its catch along and lands it at exactly t=1. Dwell shiver/`feed_beam_charge` deleted. New group **`abductable`** = the explicit ECONOMY §3 opt-in flag (kept alongside `humans`/`human`; begin_abduct/begin_drop manage all; shotgunners inherit).
- **Crates REMOVED everywhere** (ECONOMY §13): `MissileCrates` nodes deleted from sector51/pickup_test/pool_test/ground_test; `weapon_pickup.gd` + `pickup_field.gd` deleted; `beam_dwell/beam_radius/beam_dwell_decay/beam_rise_time/missile_crate_refill/pickup_respawn_s/pickup_trigger_radius` dropped from Tuning (NUMBERS.md rewritten to match). **Missiles are unobtainable until 3.3 — deliberate gap**; the gun (still gauge-fed until 3.3) is the only weapon.
- **Verified:** all four main scenes exit 0 / zero SCRIPT ERROR; throwaway harness (deleted): 8/8 humans captured at a constant 20 u/s, transits 0.98–1.00s, 3-wide cluster swept in one pass.
- Committed `3610471`, playtest-approved, tagged `step-3.1-beam`.

## How to playtest 3.1 (main scene tests/arena_test.tscn)
- **The vacuum run:** fly full speed through a human cluster — captures should fire instantly as you pass (no hover, no slowdown), each figure trailing up under you for the ~1s draw-up while you keep flying. *Voomp* rhythm on a good run = the fantasy.
- **The transit read:** watch a captured human mid-run — it should visibly drag along beneath you as it rises. That's the swipe window 3.2 will steal from; does ~1s feel present enough to matter?
- **Greedy width:** brush past a crowd's edge — a ~4u swathe should sweep. Too generous / too stingy → dial `beam_capture_radius`.
- **Transient beam:** the cone should be an EVENT (blink on capture, lit during transit, gone after) — not a constant lamp. Camera's brief beam zoom pop per run: keep or cut?
- **Shotgunners:** overfly one at speed — it gets hoovered instantly now (the dwell used to give it a shooting window). Too easy, or correctly brutal?
- **No crates anywhere** — confirm nothing orange spins; the gun is your only weapon until 3.3. Rivals share the same instant beam — race one to a cluster and watch it strip a line.
- **The question worth answering:** does instant-capture-at-speed beat creep-and-grab, and is the ~1s dangling catch readable enough to build the signature steal on?

---

## Previous (2026-07-24, tenth sitting, part 1) — BRAWLER PIVOT ADOPTED (docs)

**User call: "full pivot."** Five new root specs (`PROJECT_BRIEF.md`, `ABDUCTION_ECONOMY_SPEC_V2.md`, `ABDUCTION_ECONOMY_ADDENDUM.md`, `WEAPONS_SPEC.md`, `ART_DIRECTION_SPEC.md`) re-found the game as Twisted-Metal-with-saucers. Full decision block in DECISIONS.md (2026-07-24). Headlines:
- **Win = timed DEATHMATCH: you CAN die → respawn, highest kills wins** (user ruling, supersedes the specs' last-saucer-flying — specs amended in place). **NO health regen** — health only from abducting humans/livestock. Pool scoring/can't-die (2.3/2.4) superseded.
- **Energy/heat battery is DEAD** (user ruling): gauge, overheat, LT boost + LB shield abilities all retire at 3.3 — boost/shield exist only as items.
- **No crates.** Two item slots: RB offensive / LB defensive, filled only by abducting military/civilian vehicles, **empty = nothing**, machine gun = a regular ammo-limited item. Heat-gauge gun economy retired.
- **Beam auto-triggers** over abductables at any speed (no dwell); ~1s draw-up; the in-transit item is **swipeable** by a saucer flying through you — the signature mechanic.
- Camera one-mode rule has ONE approved exception: Sniper Laser zoom (WEAPONS_SPEC §2.5).
- **Twin-stick controls PLAYTESTED + APPROVED** this sitting ("good to go") — committed `c86f5ac`, tagged `twin-stick-approved`. Aiming/camera/arena all survive the pivot unchanged.
- Docs updated: CLAUDE.md (load-bearing + guardrails), ROADMAP (Phases 3–8 rewritten; old 2.2/2.3/2.4 marked superseded), GAME_SPEC (supersession banner), this file.

**All four pivot open questions RULED same sitting** (DECISIONS "pivot rulings" block): energy system dead · timed deathmatch/respawn/most-kills · decoy = pure patrol dummy (no abducting, no firing — spec amended) · Beam Jammer cut. Remaining small opens for 3.4: death cost (items dropped/kept?), respawn delay/placement, kill-credit edge cases.

**NEXT: ROADMAP step 3.1 — beam rework** (auto-trigger at full speed, ~1s transit, crates removed). Then 3.2 swipe → 3.3 slots/yields → 3.4 last-saucer-flying → 3.5 diegetic regen → 3.6 five rivals + AI. Nothing implemented yet — Phase 3 code untouched this sitting.

---

## ⚑ DEV TOGGLES ACTIVE (in Tuning.gd) — turn OFF before economy/boundary playtests
- `dev_no_bounds := true` — turn-back / relocate zones OFF (fly anywhere).
- `dev_unlimited_energy` is GONE (3.3) — the energy gauge it disabled no longer exists; item ammo is real and there is no unlimited toggle for it.
- `dev_no_lock_on` is GONE — no-lock stopped being a toggle and became the game (see the aiming banner below). Lock-on code no longer exists to toggle back.
- Abduction camera is **zoom-out only** (no pitch tilt) so aim stays steady — `cam_beam_zoom_out` (0.35). Committed `f4f6921`.

## Previous (2026-07-22, ninth sitting, part 3) — TWIN-STICK CONTROLS (since PLAYTESTED + APPROVED, committed `c86f5ac`, tagged `twin-stick-approved`)

**The control scheme is now AIMING_SPEC §3 twin-stick, as written.** The car scheme (part 2, committed `2e6fcea`) was played once ("feels good") and immediately revised by user call to twin-stick; lock-on remains gone from the codebase.

- **Controls:** left stick / WASD = move fwd/back + strafe left/right RELATIVE TO FACING, full speed both axes (`strafe_speed` 20 = max — circle-strafe); right stick X / mouse X = rotate the saucer (140°/s, eased, response-curved — rotating IS aiming). Facing = aim, HORIZONTAL only; mouse Y ignored. **RB fire (user call, was RT)** + LMB · LT boost · LB shield · RT free.
- **Removed (aiming pivot, still true):** lock-on state/brackets/ring HUD, target switching (flick + wheel), locked orbit movement, lock camera framing, vertical aim (`look_pitch`), `dev_no_lock_on` + the `assist_no_lock_*` profile, `lock_on`/`switch_target_*` actions, `tests/lockon_test.*`. (`aim_left`/`aim_right` were re-added for the right rotation stick — X only.) HUD is a fixed dot+ticks crosshair — no target UI at all.
- **The assist mark** (invisible) replaces the lock: best horizontal bearing off the nose (12° cone, 300u, **LOS-validated once in AimSystem for all consumers**) drives steering friction (0.55 in 10°), bullet magnetism (0.45 of bearing error, capped 12°, **elevation to the mark automatic** — tanks below/planes above get hit by bearing skill alone), 0.9u tracer capture pad (player-only, routed through shield deflect), and missile point-and-shoot. **No LOS = no assist; missiles DROP targets that break LOS** — mesas now genuinely shed pursuit.
- **Camera:** one mode — behind facing, fixed pitch, lag swing-behind; beam zoom + boost sell kept; lock framing/combat zoom deleted.
- **Docs updated:** CLAUDE.md load-bearing section + guardrails (GAME_SPEC §6a lock-on and §19 "no tank controls" SUPERSEDED), NUMBERS.md movement/camera/aim tables rewritten, DECISIONS has the full block.
- **Verified:** all 8 test scenes exit 0 with ZERO script errors (headless exit code does NOT catch parse errors — a throwaway input-simulating fire/steer harness caught a broken `aim_system.gd` that "clean" smoke runs missed; harness deleted, smoke greps now count `SCRIPT ERROR`).
- ~~NOT committed yet~~ — committed `c86f5ac` (2026-07-24) and playtest-approved same day. (AIMING_SPEC.md was already tracked since `2e6fcea` — the "still untracked" note here was stale.)

## How to playtest twin-stick (main scene tests/arena_test.tscn)
- **The circle-strafe (the fantasy §3 protects):** right stick nose onto a rival, hold left stick sideways — you should orbit them at full speed with guns on target the whole way around. Strafe = forward speed now (both 20).
- **Rotate onto a rival and hold RB:** as the nose sweeps them rotation should go slightly heavy (friction), the stream should bend the last few degrees (magnetism), near-misses should still spark (capture pad). Crack shot, not automation.
- **Shoot a tank / a plane:** put the bearing on it and fire — elevation is automatic. Dial `bullet_magnetism` / `bullet_magnet_angle_deg` if shots "know" too much.
- **Cover check (the whole point):** duel, then put a mesa between you — incoming fire AND chasing missiles must go dumb the instant LOS breaks.
- **Missiles:** crate → nose onto a rival → RB. Chases that rival weakly, gives up on lost sight.
- **The questions worth answering:** does strafe-while-rotating beat car steering in the mesa slots, is 140°/s rotation right for the aim stick, and is RB comfortable as the fire button?

## Previous (2026-07-22, ninth sitting, part 1) — SECTOR 51 ARENA BUILT + APPROVED (committed `fce4ab0`, tagged `arena-sector51`)

**The first real arena (spec: `ARENA_SECTOR_51.md` at repo root) — built in ONE pass at full scale (user call, overriding the spec's §10 phase order). Main scene is now `tests/arena_test.tscn`.** Existing systems only — no new weapons/pickups/mechanics; spec items that aren't in the game yet (heavy-weapon/health pickups, crater-dense human bias, AI nav) were skipped on user instruction.

- **`scripts/sector51_arena.gd`** builds everything from data + seeded RNG (deterministic, nothing hand-placed): a vertex-colored heightfield (north high → crater lowest, dune texture, wash swells south, flat facility apron, rim falloff past the 220 boundary) + five districts of primitive-mesh obstructions. `ground_height(x,z)` is the analytic source of truth for terrain, collision, and all placement.
- **Districts:** Crash Site crater (dome wreck, fly-through engine ring, hull shards, debris columns, centre crate + 3 shotgunners), Mesa Maze north (4 staggered arcs, ~10u slot canyons, straight |x|<6 killbox slot with a deep crate), Test Range east (bunkers, rusted hangar row, target-frame gates, 50u control tower landmark), Facility west (flat apron, runway lane, THE open fly-through hangar with a crate inside, solid hangars, radar dishes, comms-mast weave, barracks), Dry Wash south (two sinuous rock chains = pinch/bulge chase lanes with reconnect gaps, rock arch landmark), connector boulders + horizon mountain ring.
- **Load-bearing rule:** anything a saucer flies UNDER (ring, arch, hangar roofs, tower cab, crossbars, dishes) is **visual-only** — the hover probe rays straight down, so an overhead collider would read as "ground" and yank the saucer onto the roof. Collision sits on side supports.
- **`human_spawner.gd`**: scatter points that ray-land on an `arena_obstacle` (mesa top, bunker roof) reroll — humans on unreachable cover would leak the pool. Legacy flat scenes unaffected (all four main scenes re-smoked exit 0).
- **`tests/arena_test.tscn`**: full 2.3/2.4 match + 4 rivals + 2 tanks + 2 parked planes + 3 shotgunners; 10 missile crates (centre / test range / runway / inside hangar / wash / maze slot / 4 connectors). Test scaffolding: pool 60, field cap 24 (arena is ~7.5× pool_test's area; NUMBERS.md keeps canonical 40/16).
- **Verified:** headless smoke exit 0 (arena_test, pool_test, ground_test, pickup_test); arena builds in ~300 ms; layout validated with a throwaway ASCII-map harness (slot lane, crater approaches, wash lanes, outer loop all open — deleted after).
- **Known limits (deliberate):** rival AI has no pathfinding — rivals grind on mesa walls when their target is behind one (2.5/AI-nav work); arena_bounds stays player-only; fences from the spec skipped (below hover height = pure noise).
- Playtested ("much better"), committed `fce4ab0`, tagged `arena-sector51`. User retunes (480 u/s tracers) committed as `b61fd59`.

## How to playtest Sector 51 (main scene tests/arena_test.tscn)
- **Scale:** fly the compass. South spawn → crater → slot canyon → north rim should read as a real journey (~22s corner to corner at cruise, boost cuts it). Landmarks (tower east, arch south, mesas north, runway west, wreck centre) should tell you where you are without a map.
- **Terrain vs objects:** dunes/crater/washes are glide-over contour; mesas/rocks/buildings are walls. Swoop the dry wash south — the up-and-over swells are the terrain-following showcase.
- **The crater pull:** best crate dead centre, shotgunners guarding it, tank on the rim, cover-dense floor vs exposed lip — does the middle keep dragging fights together?
- **The maze:** thread the slots, shake a pursuer, try the straight killbox slot (crate halfway) — does tight-quarters hide-and-seek work at hover speed?
- **The one interior:** fly through the open west hangar (crate inside). Ambush pocket or death trap?
- **The questions worth answering:** does full-scale change the brawl (travel time between fights, districts with personalities), where is it EMPTY (dead zones = spec violation), and does 24-on-field density feel alive or sparse?

---

## Previous state (2026-07-21, eighth sitting) — STEPS 2.3 + 2.4 BUILT (playtest still pending)

**Step 2.4 — win condition (Option 1 + timer) — BUILT, headless-clean, NOT yet playtested.** (2.3 below is committed as `4345a2a`, untagged pending playtest.)
- **`GameState`** now runs the match: a `match_time_left` countdown (from `Tuning.match_time`) and an end-check in `_process` — the match ends the instant the **pool hits 0** (POOL EMPTY) or the **timer expires** (TIME UP), whichever first. `_winner()` = most-carried (DRAW on a tie, NOBODY if no one scored). A new `match_over` flag freezes scoring after the end.
- **End freezes the arena** (`get_tree().paused = true`) behind a centered results banner (`match_result.gd` / `MatchResult` label, `process_mode = ALWAYS`): `MATCH OVER — <reason> / <verdict> / final board / press R to play again`. The test scene catches **R while paused** to unpause + `reload_current_scene()`.
- **HUD** gained a `TIME m:ss` line atop the scoreboard (repaint only on whole-second change). `pool_test` shortens `match_time` 180→120 (test scaffolding) so the timer end is reachable; NUMBERS.md keeps 180.
- **Verified:** throwaway harness confirmed both end paths (POOL EMPTY → YOU wins 4–1, board frozen after end; TIME UP → YOU), deleted after. Headless smoke exit 0 on pool_test, ground_test, pickup_test, boost_test.
- **NOT committed yet** — 2.4 change set is uncommitted on top of the 2.3 commit. After playtest: commit 2.4, then tag `step-2.3-pool` and `step-2.4-win`.

**Step 2.3 — human pool + respawn + scoring — BUILT + committed (`4345a2a`), NOT yet playtested.**
- **`GameState.gd`** is now the pool + score authority (was a stub). `humans_remaining` = the shared depleting pool (grabbable-on-field + unspawned reserve, excludes carried); `record_abduction` drains it by one and lifts the abductor's score; `record_drop` refunds a wreck's spill and drops its score. `changed` signal drives the HUD. Match END/timer is 2.4 — 2.3 only keeps books.
- **`human_spawner.gd`** (new) scatters humans from the pool (uniform disc scatter, ray-snapped, NOT hand-placed), fills the field to `human_field_cap` (16) up front, then trickles one per `human_respawn_interval` (4s) while the pool has reserve. Initial fill is deferred (scene still building children in `_ready`).
- **`tractor_beam.gd`** now reports abduct/drop to GameState and registers each saucer (so YOU/RIVAL show from t=0). **`human.gd`** joins a new `human` group (materialized count) alongside `humans` (grabbable).
- **Scoreboard HUD**: `ScoreLabel` (top-right) in `player_ufo.tscn`, `scoreboard.gd` — `POOL n / YOU n / RIVAL n`, repaint-on-change.
- **New tunable** `human_field_cap` (16) in Tuning + NUMBERS.md. New main scene **`tests/pool_test.tscn`** (compact 80u arena, spawner + one rival + crates). Legacy scenes (pickup_test/ground_test) untouched and still exit 0 (no spawner → no pool line, scores still tally).
- **Verified:** throwaway harness confirmed the accounting (pool 40 → field 16; 2 abducts → pool 38/score 2; drop 1 → pool 39/score 1), deleted after. Headless smoke exit 0 on pool_test, ground_test, pickup_test.
- **NOT committed / not tagged yet** — pending user playtest verdict (see "Step 2.3 — how to playtest" below). Once approved: commit + tag `step-2.3-pool`.

---

## Superseded banner (2026-07-21, close-out) — ROLLED BACK to `a38d015`
**The branch was deliberately reset to commit `a38d015` (this "STEP 2.2 BUILT" state below). Two later sessions were reverted and are NOT in the tree:**
- `bc12437` **Soft lock** (buttonless targeting + "lock no longer changes movement") — this introduced the **big center reticle circle**. The user disliked it and asked for the state *before* it.
- An **eighth-sitting combat build** (weapon data-packages, giant lasers, full soft-lock assist stack) built entirely in an assistant session — never committed; reverted with the above.

**So, intentionally, right now:**
- The reticle is the **small center crosshair only** (no big soft-lock circle). Do not "restore" the circle unless the user asks.
- **Lock-on (RB) still changes movement** (Zelda orbit-mode: locked → left stick = distance/orbit). This is the pre-soft-lock behavior and is the intended current state.
- No `WeaponSystem`/`weapon_package`/`laser_beam`/`hit_stop`; the gun is `machine_gun.gd` (pooled tracers), missiles `missile_launcher.gd`. Main scene `tests/pickup_test.tscn`.

**Recovery (nothing was lost):**
- `git tag pre-reticle-rollback` → the old tip `4200514` (has the soft-lock circle work). `git stash@{0}` → the eighth-sitting combat build. Either can be restored if the user changes their mind.

**If Godot looks stale:** reopen the project / clear `.godot/` so it reloads from disk.

Everything below documents this `a38d015` state (still accurate) and prior sessions.

---

## This session (2026-07-21, seventh sitting) — control retune, then STEP 2.2 BUILT

### Step 2.2 — weapon crates + arena boundaries — BUILT + PLAYTESTED + APPROVED (`step-2.2-pickups`)
- **`weapon_pickup.gd`** (donor `ammo_pickup.gd`, renamed — the gun has no ammo now, so a crate is a WEAPON): orange spinning/bobbing pillar, 5u grab sphere, +2 missiles, blinks out and returns after 6s. Player-only. Silent (audio 4.2).
- **`pickup_field.gd`** places crates from an exported `Array[Vector2]` of XZ points, raycast down so they float 6u above whatever ground is under them — data-driven, never hand-placed; the same point list feeds the 3.1 arena builder.
- **`arena_bounds.gd`** — donor's dwell-then-relocate PATTERN on new geometry: a flat XZ circle (`arena_radius` 220; test scenes override). Out of bounds → flashing TURN BACK for `oob_grace` 8s (playtest retune, was 0.5) → set back on the rim you left from (12u inset), facing untouched, rolling at 25% speed. No visible wall, no ceiling.
- **`missile_start_count` 3 → 0** — you spawn with the gun and nothing else, so the first crate is a real event. This completes the one-shoot-button model below.
- Crates + bounds also added to `tests/ground_test.tscn` (the full MVP mix). New `tests/pickup_test.tscn` is now the main scene.
- Verified in headless with a throwaway harness (deleted): 0→2 missiles on pickup, crate returns at 6s, out-of-bounds relocated to 98u inside a 110u test arena. Smoke test exit 0 on pickup_test, ground_test, boost_test.

### PLAYTEST VERDICT (end of session): 2.1 + 2.2 both PASS
User ran both test passes under the new control scheme: **"both tests pass."** One retune only — `oob_grace` 0.5s → **8.0s** (half a second was a yank; 8s is a warning you can act on, and the relocate becomes the consequence of ignoring it). Tagged `step-2.1-boost` and `step-2.2-pickups`.
- No complaint about the one-shoot-button model, the auto weapon switch, the gun's energy cost, or the overheat stall locking the gun — all three stand as built.

### Control + weapon model retune (user call, applied first)
Applied before playtesting 2.1. Details in DECISIONS (2.1r block).
- **One shoot button (RT).** Machine gun = permanent default, **unlimited ammo** — it drains the shared boost/shield gauge instead (`gun_heat_per_shot` 1.2 ≈ 22/s hosing vs 25/s cooling → ~7s of unbroken fire from cold). Every other weapon is a crate pickup with real ammo, also fired on RT; a loaded pickup owns the trigger and hands it back to the gun the moment it empties. **No weapon-select button.** Missiles are now that pickup — `fire_missile` action DELETED, launcher reads `fire_gun` held.
- **Overheat locks the gun too** (not just boost + shield). One meter, one penalty. Flip by deleting the `boost.overheat_left` guard in `machine_gun._physics_process` if the 1.5s helpless window plays badly.
- **Bigger meter:** `overheat_threshold` 100 → 150; gauge bar 260×10 → 360×13.
- **Rebinds:** RT fire · **LT boost** · **LB shield** · **RB lock-on**. Keyboard unchanged (LMB / Shift-Space / E / Q).
- HUD: `MissileLabel` deleted; one active-weapon readout ("MSL n" while a pickup holds the trigger, else "GUN ∞"), owned by machine_gun.gd. Test scenes' `infinite_ammo` scaffolding turned OFF (the gun can't run dry now).
- Smoke test exit 0 on boost_test, ground_test, weapons_test. **2.1 playtest is still the open item** — now playtest it under the new scheme.

## Previous session (2026-07-21, sixth sitting) — summary
- **Phase 2 begun: step 2.1 boost + shield BUILT (awaiting playtest).** `heat_boost.gd` + `shield.gd` + `heat_gauge.gd` ported together per LIFT_MAP §5c: shared 0-100 heat gauge, overheat = 1.5s stall at ×0.5 speed with both locked out; shield pauses cooling while held (via `add_heat()`'s built-in hold — no direct field write). Pad-surge + all SFX stripped (racer-only / audio 4.2).
- Boost multiplier wired into the player's desired-move vector (whole vector, incl. locked orbit — omnidirectional call). §5b body contracts `bullet_deflect`/`missile_blocked` added to player_ufo, forwarding to Shield null-guarded; gun_tracer/missile_launcher stubs now live. Tank shells also ask `missile_blocked` (one-line 2.1 call — shell = missile weight class); shotgunner pellets deflect free (they reuse gun_tracer). Camera boost-sell (pullback + FOV) was pre-wired at 1.1 and lit up untouched.
- Heat gauge HUD: bottom-center bar in `player_ufo.tscn` under AimSystem/UI (donor path preserved so heat_gauge.gd ports near-verbatim); flashes OVERHEAT during the stall.
- New `tests/boost_test.tscn` (now the main scene): open ground + east wall for boost runs, one rival for incoming fire (deflect + revenge shots), humans to farm under pressure. Headless smoke test exit 0 (boost_test + ground_test).
- **Mid-session retune (user call):** `shield_reflect_chance` 0.25 → 0.75 — deflections now mostly snap back at the shooter (shield = mirror, not wall). Re-check at 2.5 with five rivals.
- Session ended here — 2.1 built + retuned, committed clean, **playtest verdict still pending** (user has not run it yet).

## Step 2.1 — how to playtest (main scene tests/boost_test.tscn)
- **Fire** (RT / LMB): you start with 3 missiles — RT throws those first, then the trigger silently reverts to the machine gun, which never runs out. Hold the gun down and watch the same bar climb: hosing ~7s stalls you. Bursts cost nothing.
- **Boost** (Shift/Space, LT): hold it — quick kick up to 1.6×, bottom bar climbs cyan→red. Release: speed coasts off (no snap) and the bar drains. Ride the edge.
- **Overheat:** pin the bar to the top → OVERHEAT flashes, 1.5s crawl at half speed, boost, shield AND the gun all locked out; camera sagging back in is the penalty read.
- **Shield** (E / LB): bubble up — the rival's tracers ricochet, ~75% snap straight back at it (watch it eat its own bursts). Its ram still lands (shield stops projectiles, not mass). While held the gauge won't cool — guard too long and you stall.
- **Shell block:** stand near a tank in ground_test with the shield up — shells burst on the bubble, no damage, no stagger.
- **The tension (the real question this sitting):** boost to a cluster, hose the tank, shield through the crossfire — three things, one gauge. Does budgeting it feel like a decision or like a nag? Is 150 capacity enough, and is the gun's 1.2/shot too cheap or too dear?
- Dials: `boost_*`/`heat_*`/`overheat_*`/`shield_*` block in Tuning + NUMBERS.md "Boost + shield".

## Step 2.2 — how to playtest (main scene tests/pickup_test.tscn)
- **You start with the gun only** — top-left reads GUN ∞. Fly through an orange pillar: it flips to MSL 2, RT throws missiles until they're gone, then hands the trigger back to the gun. No button, no menu. The spent crate blinks out and returns 6s later.
- **The boundary:** fly ~110u out in any direction (small test arena). TURN BACK flashes and you have 8s to turn around yourself; ignore it and you're set back inside the rim — same facing, still moving.
- **The question worth answering:** with missiles scarce, does the gun-plus-crate rhythm hold up against a tank in `tests/ground_test.tscn` (crates are in there too)? Dial `missile_crate_refill` (2) / `pickup_respawn_s` (6) / `missile_cap` (6).

## Step 2.3 — how to playtest (main scene tests/pool_test.tscn)
- **The HUD (top-right):** `POOL` is the shared reserve everyone draws from; `YOU` and `RIVAL 1` are current CATCH counts. No humans are hand-placed — the spawner scatters 16 across the arena and trickles replacements.
- **Drain the pool:** creep-grab a run of humans. Each *voomp* ticks POOL down and YOU up. Watch a fresh human fade in every ~4s — the field shouldn't feel starved while the pool is deep.
- **The race:** the rival hunts the SAME pool. Let it grab a few and its RIVAL score climbs off the same reserve — beating it to clusters is now the point.
- **Steal it back:** grab a missile crate (orange pillars), wreck the rival while it's carrying. Half its catch spills onto the field → POOL jumps back up and RIVAL's score drops. Re-hoover the spill onto your own tally.
- **The question worth answering:** does contesting a *depleting* pool (vs the old endless humans) make grabs feel like they matter? Is 16-on-field the right crowd density, and is the 4s trickle too fast/slow? Dials: `human_pool_size` (40) / `human_field_cap` (16) / `human_respawn_interval` (4).
- NOTE (2.3-only feel check): before the match can end, focus on whether the *draining pool* itself feels good — density, trickle rate, the race with the rival.

## Step 2.4 — how to playtest (main scene tests/pool_test.tscn)
- **The clock:** top of the HUD now reads `TIME m:ss` (test match is 120s; real backstop is 180). It counts down the whole match.
- **End on pool-empty:** grab aggressively (and let the rival help drain) until `POOL` hits 0 — the match ENDS immediately, arena freezes, banner reads `MATCH OVER — POOL EMPTY` + who won.
- **End on timer:** alternatively just let the clock run to 0:00 → `MATCH OVER — TIME UP`. (Grab enough and pool-empty will beat the clock — that's the intended "usually ends near a depleted pool.")
- **Winner + steal tension:** whoever carries most at the end wins (`YOU WIN` / `RIVAL 1 WINS`). A late steal — wreck the loaded rival to spill its catch and out-grab it before the end — should be able to flip the result. Confirm a big lead never feels safe.
- **Play again:** press **R** on the frozen result to restart the match fresh.
- **The question worth answering:** does the match resolve with real tension (a scramble as the pool runs dry / clock runs down), and does the steal/drop keep it swingy to the end? Dials: `match_time` / `human_pool_size` / `human_field_cap` / `human_respawn_interval` / `drop_on_wreck_fraction`.

## Next session
1. **Step 2.5 — full field (5 rivals) + brawl AI polish:** bump `rival_count` to 5 (6 total), place them, and polish the brawl AI so rivals hunt/fight/gang-up on the leader — moderate skill, beatable. This is the first real test of the boundary (2.2), shield reflect (2.1 @ 0.75), and the win race (2.4) under a crowd. Watch for perf with 6 saucers + ground forces on the low-spec target.

## Previous session (2026-07-21, fifth sitting) — summary
- **1.7 approved → 1.8 built, fixed per playtest, approved (`step-1.8-rival`) → 1.9 ground forces built** (tanks + shotgunners + planes, details in DECISIONS).
- **Step 1.7 BUILT → PLAYTESTED → APPROVED → tagged `step-1.7-collision`.** Then **step 1.8 one-rival-brawler BUILT** (awaiting playtest): 3-state brain (HUNT nearest human / FIGHT: orbit + burst-fire with 6° error + ram charge every ~7s / FLEE under 30 hp until auto-heal hits 70) on the dummy-saucer skeleton; TractorBeam made parent-agnostic and SHARED, so rival grabs + drop-on-wreck reuse the §7 path; `rival_gun.gd` = pooled tracers, burst + scatter, infinite ammo (donor call, re-decide at 2.2); rival takes wall damage only via the shove-window slam (no three-feel — dumb pathing would self-grind); rival missiles deferred to 2.5.
- 1.7 details (approved as built), per LIFT_MAP §3a with the §3b seam cut: three-feel tiers (graze < 45° = tiny max-speed trim + glide; thud ≥ 45° = speed crush to 0.2 floor + rebound shove + 10 dmg; ≥ 70° = 35 dmg), damage per FRESH impact (0.12s linger debounce — grinding doesn't re-hit). **No orientation writes** — the donor's along-wall nose-knock dropped (facing = aim); move_and_slide supplies the deflection.
- **Penalty semantics decided (the open 1.7 question):** everything routes through `_speed_ramp` (max-speed crush, ramps back over ~1s); donor's forward-speed `_penalty` channel not ported.
- **`apply_shove` knockback** (§3d): separate decaying velocity channel on the player, subtracted back out of the intent read so move_accel can't clip it short. Missile stagger (wired at 1.4 behind a has_method guard) now lands on the player too.
- **Ram-as-weapon:** ≥ 35% max speed on saucer contact = speed-scaled knockback (12×frac) + 5 dmg to the rammed, 50% reaction to the rammer, no rammer damage; below that = harmless nudge. Any shove opens a 0.6s window in which a wall contact = 30 dmg slam. New dials `ram_min_speed_frac` 0.35, `ram_reaction_frac` 0.5 (Tuning + NUMBERS).
- **`tests/dummy_saucer.gd/.tscn`** — rammable hover dummy = the 1.8 rival's physical skeleton; first reuse of the Health component (wreck/regen/targets contract worked unchanged).

## Current position
- **Phase 2: steps 2.1 (boost + shield) and 2.2 (crates + boundaries) BUILT + PLAYTESTED + APPROVED**, tagged `step-2.1-boost` / `step-2.2-pickups`, under the retuned one-shoot-button control scheme. **Steps 2.3 (pool + scoring) and 2.4 (win condition + timer) are now BUILT — see the top banner; `tests/pool_test.tscn` is the main scene. Next up: step 2.5 (5 rivals + AI polish).**
- **✅ PHASE 1 COMPLETE — MVP MILESTONE. Steps 1.1–1.9 ALL BUILT + PLAYTESTED + APPROVED** (tagged through `step-1.9-ground`). `tests/ground_test.tscn` = the full MVP mix. Headless smoke test exit 0.
- 1.9 pieces: `scripts/tank.gd` + `tank_shell.gd` (turret slew + slow dodgeable shells, dead = scorched wreck), `scripts/shotgunner.gd` (extends human.gd — grab OR shoot), `scripts/plane.gd` (parked → rise → strafing passes, reuses RivalGun), scenes under `scenes/ground/`.
- Donor code staged in `_lift/` (gitignored). Port per `docs/LIFT_MAP.md` — read it before touching any lifted file.
- Earlier test scenes still runnable: `tests/weapons_test.tscn` (1.3/1.4), `tests/abduct_test.tscn` (1.5), `tests/wreck_test.tscn` (1.6), `tests/collision_test.tscn` (1.7), `tests/rival_test.tscn` (1.8).

## Step 1.8 — how to playtest (main scene tests/rival_test.tscn)
- **Contest abduction:** the red saucer beelines the nearest humans and hoovers with the same beam you have. Race it to a cluster; watch it creep-and-grab.
- **Fight:** close within ~45u → it turns to duel: orbits at ~14u, burst-fires (visibly scattered — strafe and it misses), and roughly every 7s charges a full-speed ram. Lock on (RB/Q), shred it, dodge the bursts.
- **Flee/recover:** drop it below 30 HP → it runs; auto-heal brings it back at 70. Chase or let it go.
- **Steal drops:** let it grab 2+ humans, then wreck it — burst, 1.5s regen, HALF its carry spills in a ring. Hoover the spill.
- **Weapon switch:** dump your 3 missiles into the rival and feel the trigger hand back to the gun — no button, no menu.
- **Ram kill:** shove it into the east wall inside the 0.6s window → 30 dmg slam. Missile stagger near the wall works too.
- **Checks:** lock-on acquires the rival; missiles chase it and fly straight once it wrecks; it never shoots through walls (LOS-gated); wrecking IT doesn't affect your carry; R = relocate.
- Dials: whole `rival_*` block in Tuning (speed/turn/think/engage/orbit/gun/ram/flee) + NUMBERS.md "Rival brawler AI".

## 1.8 playtest round 1 (this sitting): "kinda fun" + three fixes applied
- **Visible spill:** dropped humans tumble out of the wreck (0.7s fall, not grabbable mid-air) instead of appearing on the ground.
- **Fight bouts:** duels no longer circle forever — rival breaks off after 7s to go steal humans (hit it to re-provoke); orbit weaves ±40% and flips direction.
- **Beam-dip camera:** 22° orbit-up while beaming so the human under you is framed.
- Test scene flips `infinite_ammo` ON (player ran dry vs the auto-healing rival; real economy = 2.2 crates).
- **Round 2 pending user verdict** on: does the spill read? do bouts fix the stalemate? is the dip enough (dial `cam_beam_dip_deg`)?

## Step 1.9 — how to playtest (main scene tests/ground_test.tscn)
- **Tanks** (green, guarding the two human clusters): watch the turret track you — orbit and it can't keep up; slow orange shells aim where you WERE. Eat one: 15 dmg + a stagger. Missile it twice (or chip 60 hp) → burst, scorched wreck stays, area is safe to farm.
- **Shotgunners** (olive, standing in the crowds): creep your beam over one — it scores like a human — or shoot it (one hit, gone, no score). Hover low in its 18u range mid-dwell and you'll feel why they exist.
- **Planes** (purple, parked east): approach within ~70u → they rise and start strafing passes; guns only on the run-in, then they overshoot and bank around. Lock on, shred, watch the nose-dive.
- **The mix** (the real test): grab a cluster while a tank pressures you, a shotgunner pecks, the rival races your beam, and a plane strafes through. Wrecked = your humans spill as usual.
- Dials: whole ground-forces block in Tuning (`tank_*`, `shotgunner_*`, `plane_*`).

- ROADMAP note: MVP loop confirmed fun by user across 1.8/1.9 playtests ("kinda fun" → fixes → "ok good" ×2). Re-tune Phase-1 feel anytime.

## How to run
- Editor: open the project in Godot 4.7.1 (`C:\Users\avoca\Godot\Godot_v4.7.1-stable_win64.exe`).
- Headless smoke test (run `--import` first when assets were added). **Exit 0 alone is NOT clean** — also grep the output for `SCRIPT ERROR` *and* engine `^ERROR:` lines (the 3.6 empty-arena bug exited 0 silently — a rejected add_child is an engine ERROR, not a script error):
  ```
  C:\Users\avoca\Godot\Godot_v4.7.1-stable_win64_console.exe --headless --path . --import
  C:\Users\avoca\Godot\Godot_v4.7.1-stable_win64_console.exe --headless --path . --quit-after 120
  ```

## What exists
- `project.godot` — Compatibility renderer, 1280×720, autoloads (Tuning, SaveData, GameState, DebugOverlay), full Input Map (move/aim/gun/missile/boost/shield/pause/debug_toggle; keyboard+mouse and gamepad).
- `scripts/Tuning.gd` — arena tunables per docs/NUMBERS.md + donor feel values. SaveData/GameState are stubs.
- `scenes/main.tscn` — placeholder boot scene (ground plane, light, camera); prints a boot report.
- Folder skeleton: `scenes/{player,rivals,ground,arena,weapons,ui,fx}`, `scripts/`, `audio/`, `assets/`, `tests/`.

## Notes for step 1.1
- Camera: fixed orientation, donor distance/height framing (`Tuning.cam_*`) — re-derive the exact fixed angle against the new plane; never rotates.
- Player: hovering disc, no facing; velocity from move_* action vector × analog magnitude; `stop_damping` at zero input; fixed `hover_height` above terrain via `terrain_follow_lerp`.
- Auto-heal dials (heal delay/rate) are NOT in Tuning yet — add to Tuning + NUMBERS.md at step 1.5 when built.
