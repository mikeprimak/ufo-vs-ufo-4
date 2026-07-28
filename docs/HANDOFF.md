# HANDOFF.md — session state

> Read me first each session. Update at the end of every change set.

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
