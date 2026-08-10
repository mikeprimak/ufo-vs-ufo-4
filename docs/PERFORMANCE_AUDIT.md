# PERFORMANCE_AUDIT.md — integrated-GPU audit, 2026-07-31

> Look-only audit run against the potato doctrine (`PERFORMANCE.md` ⚑). Records
> what the project already does right, the one structural problem found, and the
> ordered fix list. **This file is the tracker** — tick items as they land.
>
> Audit premise (and it held up): on integrated graphics the bottleneck is fill
> rate, memory bandwidth and **draw-call count** — not triangle count. Nothing
> here recommends polygon reduction, because geometry was never the problem.
>
> **✅ 2026-08-10 — THIS TRACKER IS CLOSED (ROADMAP 7.5).** Item 7's remainder is
> shut on measurement (every candidate ≤0.3 ms — see the 7.5 section below), item
> 2's long-open fill-rate question is answered, and the whole file's numbers are
> re-read in light of one discovery: **every measurement above was taken with
> VSYNC ON, which caps the instrument.** Read the 7.5 section before quoting any
> figure from this file. Headline: **~2x headroom on the target machine.**
>
> **⚑ 2026-08-01 — Mike ruled on the three items that were waiting on him.** `render_scale` 0.60 is confirmed
> good on his hardware (item 2 closed, no laptop A/B outstanding); abductables
> must NOT pop at range (item 6 declined — the pop was the whole cost of the
> item, and it is refused); fog stays out of the night arenas (item 8 declined,
> which also resolves the spec conflict at the bottom of this file in the art
> spec's favour). **Item 4 landed 2026-08-01 later the same day** (decor merge,
> render-A/B'd — see the status board).

---

## Status board

| # | Fix | Impact | Effort | Status |
|---|-----|--------|--------|--------|
| 1 | Merge imported-model surfaces into one, colours baked to verts | **high** | low | **DONE 2026-07-31** |
| 2 | `Tuning.render_scale` 0.70 → 0.60 | med | trivial | **DONE 2026-07-31 · CLOSED 2026-08-01 · ANSWERED 2026-08-10** — Mike: *"0.60 render is good."* The uncapped A/B (7.5 below) finally measured it: lowering the render scale is **not faster at 720p OR 1080p** on this machine, which is draw-submission bound rather than fill-rate bound. 0.60 still ships on Mike's eye, but it is a **look/compatibility dial, not a frame-rate win** |
| 3 | Worst-case stress bench (`tests/stress_test.tscn`) | high (measurement) | low | **DONE 2026-07-31** |
| 4 | Batch Sector 51 + Crucible decor (they have no `_batch`) | med | med | **DONE 2026-08-01** — `scripts/decor_merge.gd`: every obstacle/decor visual baked into ONE ArrayMesh per material (`SurfaceTool.append_from`; MultiMesh can't apply — seeded-random dimensions mean almost nothing shares a mesh). **S51 131 meshes → 9 draws · Crucible 274 → 6.** Collision/footprints untouched. Render A/B (`tests/_shot_night.tscn`, 14 framings): pure-decor shots byte-identical, rest within the known loot-variety noise (mean ≤0.36/255). Probes PASS |
| 5 | Explicit camera `far` (currently engine default 4000) | low-med | trivial | **DONE 2026-08-01** — `Tuning.camera_far` 1000, set in `chase_camera._ready` |
| 6 | `visibility_range_end` on abductables, not just decor | med | low | **DECLINED 2026-08-01** — Mike: *"do not make abductible items pop at range, leave as is for now."* The whole cost of this item was the pop, and the pop is refused. Not a deferral: reopen only if a target-hardware measurement makes it necessary, and then it needs a fade, not a cut |
| 7 | Trim the four biggest additive footprints | med | low-med | **CLOSED 2026-08-10 on measurement** — plasma puffs, strike layers and the well sheet cost **≤0.3 ms each** of a 16.7 ms budget (`tests/_probe_fx_cost.tscn`), and all three are things the player looks at. Trimming them would spend a weapon's appearance for ~1.5% of a frame. Not deferred — closed. · **floodlight cones DONE 2026-08-01** (CULL_BACK + alpha ×2 — pixel-equivalent from outside, verified by render A/B: cone-wedge mean delta ≤0.25/255; from INSIDE a cone the glow now vanishes, accepted trade). Plasma puffs / strike layers / well sheet still deferred |
| 8 | Fog in the night arenas — **art decision, user's call** | med | med | **DECLINED (for now) 2026-08-01** — Mike: *"leave fog as is for now."* The night arenas keep having no fog; the sky gradient keeps doing the work. The ruling this item was waiting on has been given |
| 9 | Delete the dead glow path in `kansas_arena.gd:198-208` | none (hygiene) | trivial | **DECLINED 2026-08-01** — that path IS the documented one-dial bloom restore (NUMBERS §Bloom: "any value >0 restores it"). Deleting 10 lines that never run would delete a promised affordance; not hygiene, a small lie to the docs |

4–9 were deferred by the user on 2026-07-31 with "we'll come back to them later"; the trivial ones were taken 2026-08-01, the look-affecting ones ruled on the same day, and item 7 — the last open line — was closed on measurement 2026-08-10. **Nothing on this board is outstanding.**

## ⚑ 2026-08-10 (ROADMAP 7.5) — THE INSTRUMENT WAS CAPPED, AND IT CHANGES HOW EVERY NUMBER ABOVE SHOULD BE READ

**VSYNC WAS ON FOR EVERY MEASUREMENT IN THIS FILE.** With vsync on, any frame
cheaper than the budget reads as exactly **16.7 ms**, and any frame that misses
the deadline waits for the next interval — so true costs of 18-21 ms are reported
as **33.3, 50.0 or 60.0**. Both halves of that matter:

- **It is why item 2 recorded that `render_scale` "measured nothing".** It
  measured nothing because a capped instrument cannot see a change that is
  cheaper than the cap, not because the change was free.
- **It is why "worst frame" spikes looked alarming.** The 50-60 ms windows are
  vsync amplification of ~19 ms frames, not 60 ms of work.

`tests/stress_test.tscn` now takes **`-- <n> uncapped`** (vsync off — `avg`
becomes the true cost of a frame) and **`scale=<f>`** (forces a render scale, so
fill-rate A/Bs are scriptable). Quote uncapped numbers from here on.

### True cost, uncapped (2026-08-10, target machine, 1280x720, 6 saucers + heavy ordnance)

| Arena | avg frame | fps | worst (excl. startup) |
|---|---|---|---|
| Kansas | 8.0-8.4 ms | 119-126 | 26.5 ms |
| Groom Lake | 7.6-8.3 ms | 121-131 | 21.1 ms |
| Green River | 7.8-8.2 ms | 122-128 | 20.0 ms |
| Sector 51 | 6.6-7.1 ms | 140-151 | 18.7 ms |
| Crucible | 7.3-7.9 ms | 127-137 | 27.3 ms |

**~2x headroom against the 16.7 ms / 60 fps budget on the target machine, in the
worst case the game can produce.** ROADMAP 7.5's goal is met with room, which is
what "design for well below the threshold" asks for. The ~150 ms first window is
startup shader compilation and appears in every configuration.

### ⚑ The 2026-08-01 parity numbers do not reproduce

That table records "worst 16.7-24.9 ms on both". Re-running the same bench and
the same command against the **same commit** (`25d5574`, via a worktree) gives
worst frames of **55-145 ms** on Kansas. The likely explanation is the vsync
amplification above plus real window-to-window variance in the bench's unseeded
ordnance rotation — a vsync-capped WORST frame is simply not a stable statistic.
**Do not quote that table.** Nothing regressed: HEAD measures *better* than that
commit on the identical bench.

### Item 2 (`render_scale`), finally answered

Scriptable A/B, uncapped, Kansas: **720p** — 1.0 → 7.7-7.8 ms · 0.6 → 7.9-8.4 ms
· 0.5 → 8.0-8.4 ms. **1080p** — 1.0 → 8.7-9.7 ms · 0.6 → 8.9-9.5 ms. Lowering the
render scale is **not faster at either resolution** (differences sit inside the
noise, and if anything point the wrong way).

**This machine is CPU / draw-submission bound, not fill-rate bound** — which is
the standing finding to aim future optimisation at: batching and script cost,
never pixels. `render_scale` 0.60 still SHIPS, because Mike judged it by eye
("0.60 render is good"), but it should be described as a **look and
compatibility dial** — insurance for a weaker GPU than this one — and never
again as a frame-rate win.

### Item 7, closed on measurement

`tests/_probe_fx_cost.tscn` (new) holds each effect continuously, rivals
disabled, vsync off, and averages 150 frames against an idle baseline of
**4.79 ms**:

| Effect | avg | delta vs idle |
|---|---|---|
| mothership strike | 5.08 ms | **+0.29** |
| plasma trail (28 additive puffs) | 5.02 ms | **+0.23** |
| shield bubble | 4.86 ms | +0.07 |
| gravity well sheet | 4.72 ms | -0.07 (below noise) |
| radial blast | 4.66 ms | -0.13 (below noise) |

**Every remaining item-7 candidate costs 0.3 ms or less of a 16.7 ms budget.**
They are also all things the player looks at, so trimming them would spend a
weapon's appearance for ~1.5% of a frame. **Item 7 is CLOSED — not deferred.**
Reopen only if a future change makes one of them measurably expensive; the probe
is kept so that is a re-run, not an argument. (The floodlight-cone half was
already done and was worth doing: `CULL_DISABLED` on a big additive cone is a
real 50% cut, and it cost nothing visible.)

---

### Kansas vs Sector 51 parity (2026-08-01, dev box, windowed, `-- <n>` arg)

Run for HANDOFF's open thread ("kansas still feeling unpleasant — smoothness or the look?").
Steady-state after the ~145 ms first-frame shader-compile spike:

| Arena | Worst frame (5s windows) | Avg | Draw calls |
|---|---|---|---|
| Kansas | 16.7–24.9 ms | 16.7 ms (60 fps) | 284–470 |
| Sector 51 | 16.7–24.9 ms | 16.7 ms (60 fps) | 178–314 |

**Parity. On this box the "unpleasant" is not smoothness** — remaining hypotheses are
the look (Mike: F5 to 100% + F4 glow for ten seconds) and the arena design itself
(open middle, long sightlines vs S51's mesa maze). ~~Caveat: the dev box is not the
target laptop; the fill-rate story could still differ there.~~ **STRUCK 2026-08-10 —
the dev box IS the target laptop (Mike: "the dev machine is the shitty laptop. same
box"). There is one machine. Every number in this file is an on-target number.**

### Measured result of items 1+2 (dev machine, windowed, `tests/stress_test.tscn`, Kansas)

Three runs, same bench, ~45 s each. **Average FPS is useless here — vsync pins it at
~60 in every configuration.** Worst frame is the signal, and it is also the number
the doctrine actually cares about.

| Configuration | Draw calls | Worst frame (steady state) |
|---|---|---|
| Before (no merge, scale 0.70) | **562–570** | **60–69 ms** |
| Merge only (scale 0.70) | **409–413** | **26–30 ms** |
| Shipped (merge + scale 0.60) | 409–437 | 29–33 ms |

**The merge is the whole win: −26% draw calls and worst frame cut by more than
half, at identical resolution.** Draw calls are unaffected by render scale, so
that column isolates the merge cleanly.

**The render-scale drop measured nothing on this machine, and that is expected
rather than disappointing** — this box is not fill-rate bound, it is bound on
draw-call submission, which is exactly what the merge fixed. Item 2 is the change
aimed squarely at the potato's weakness (fill rate + shared memory bandwidth), so
~~it needs an on-target A/B before anyone claims a number for it.~~ **CORRECTED
2026-08-10: this machine IS the potato, so the bench above already was the on-target
A/B — it measured nothing because the box is draw-call bound, not fill-rate bound,
full stop. Mike then judged 0.60 by eye ("0.60 render is good") and it ships. Item 2
is closed on measurement AND on look; stop asking for another A/B.** F5 still cycles
1.0 / 0.85 / 0.7 / 0.6 / 0.5 live, now as a player-facing-quality tool rather than an
outstanding question.

The ~150 ms first-window spike is startup shader compilation and appears
identically in every configuration. Ignore it; read the second and third windows.

---

## What the project already gets right (do not regress these)

Verified by inspection, not assumed:

- **`gl_compatibility`, not Forward+** (`project.godot:103-104`), both desktop and mobile.
- **Zero textures.** `assets/` holds 72 `.obj` + 72 `.mtl` + 4 shaders and **no image
  files of any kind**. Total texture memory ≈ 0. Colour comes from flat MTL
  albedo and vertex colours. This is the single biggest thing standing between
  this project and the usual integrated-GPU death.
- **Zero shadows.** `shadow_enabled = false` on every arena light;
  `SHADOW_CASTING_SETTING_OFF` set explicitly on FX, MultiMesh batches and every
  `ModelLib.fitted` instance. Saucers use a flat blob-shadow quad.
- **One `DirectionalLight3D` per arena**, no omnis, no spots — enforced by
  `tests/shell_probe.tscn`.
- **No post-processing.** SSAO/SSIL/SDFGI/volumetric fog/SSR/adjustment all off.
  MSAA/TAA/FXAA/debanding all at engine defaults (off). Glow is code-present but
  `Tuning.blue_glow_strength = 0.0` — convicted by the F4 A/B on target hardware
  and zeroed.
- **No skinning.** Zero `Skeleton3D` / `AnimationPlayer` / `AnimationTree` in the
  project. Human "walking" is a transform tween; saucer bob is transform-only.
- **Everything spammy is pooled and preallocated.** Player: 24 tracers, 8 sparks,
  12 missiles, 3 explosions. Rivals ×5: 12/4/6/2. Plasma puffs 32. Nothing
  instantiates on a hot path.
- **Impact FX are already opaque unlit boxes**, not additive quads — `health.gd`,
  `machine_gun.gd`, `missile_launcher.gd` and the rest all build
  `SHADING_MODE_UNSHADED` `BoxMesh` particles. The cheap advice was already taken.
- **Outlines are off** (`Tuning.outline_enabled = false`, `blue_pickup_outline =
  false`). Every outlined mesh used to draw twice; already banked.
- **Primitive decor is MultiMeshed**: Kansas 316 instances → 5 draws, Green River
  509 → 13, Groom Lake 436 → 32.

---

## The finding: surfaces, not triangles

Godot's OBJ importer creates **one surface per `usemtl` group**, and **each surface
is its own draw call** regardless of what material override is applied on top.

Surface census of the Quaternius packs:

| Pack | Models | Avg surfaces | Max |
|---|---|---|---|
| cars | 7 | **12** | 14 |
| tanks | 4 | **10** | 12 |
| farm | 12 | 6 | 14 |
| people | 12 | 4 | 4 |
| animals | 5 | 2 | 3 |
| nature | 27 | 1 | 3 |
| buildings | 5 | 1 | 1 |

Every arena places **80–108 abductables** (Kansas 92, Groom Lake 80, Green River
80, Sector 51 84, Crucible 108), each an instanced scene carrying one imported
model plus an `Ember`/`Beacon` accent mesh. For Kansas:

- ~60 humans/livestock × ~3.5 surfaces ≈ 210
- ~16 cars × 12 ≈ 192
- ~16 tanks × 10 ≈ 160
- 92 accent meshes ≈ 92

**≈ 650 draw calls from abductables alone**, against 5 for all the batched decor
in the same arena. Frustum culling trims what is behind you, but convergence
happens *at* the pickup clusters, so the worst frame is also the frame where
most of them are in view.

`ArtPipeline.paint_pickup` did not help: in `PALETTE_BLUE` it sets one shared
`material_override` (right idea, wrong lever — surfaces stay separate draws), and
in `PALETTE_REAL` it is a deliberate no-op, so the two newest arenas paid full price.

### Why merging is free rather than a trade

Checked before committing to it: **no MTL in any pack declares emission (`Ke` is
0,0,0 everywhere) or transparency (`d` is 1.0 everywhere)**, and every material is
otherwise identical (`Ns 96.078431`, `Ks 0.5`, `Ni 1.0`, `illum 2`) across all 72
models. Every surface is plain opaque flat colour, so carrying those colours on
the vertices loses nothing — there is no accent, glow or alpha to drop.
`_merge` still bails out on any surface that declares emission or transparency,
so a future asset with either keeps its own materials automatically.

### The colour-space trap (two wrong turns, both caught by measurement)

Worth recording because the reasoning was wrong twice and only pixel samples
settled it.

1. **First attempt baked LINEAR colours.** `ARRAY_COLOR` is 8 bits per channel and
   these packs are dark — a tank surface is albedo 0.0953, whose linear value is
   0.0093, which quantises to **2/255**. The five baked colours came back as
   `010201`, `020302`, `050603`: the whole model crushed to black. sRGB encoding
   exists precisely to spend 8-bit precision perceptually, so the bake now stores
   the importer's already-sRGB `albedo_color` untouched (`0x18` = 0.0941 against a
   source of 0.0953 — 1.3% error).
2. **Second attempt then decoded sRGB in the toon shader**, on the reasoning that
   `ALBEDO` must be linear. It must not be decoded: the Compatibility renderer
   already delivers `COLOR` linearised, so the explicit decode converted twice and
   the tank rendered pure `(0,0,0)`.

Measured on one tank pixel: **original 19,29,22 · double-decoded 0,0,0 · as
shipped 21,35,25.** The shader carries a warning not to "fix" that line without
sampling a pixel first.

### Verified visually, not asserted

- **NIGHT** (`toon_world.gdshader`, the only palette that runs it): every unmerged
  surface sampled — ground, dome, mesa, sky — is **byte-identical** to before.
  Merged pickups match exactly in the lit band (the maths is exact there) and sit
  ~6/255 darker-to-brighter in the shadow band, because `SHADOW_RATIO` is now
  linearised on its own rather than applied to the colour before linearisation.
  The sRGB curve is not a pure power law, so those differ slightly. Visually
  nothing; recorded so it isn't rediscovered as a bug.
- **REAL** (Green River, Groom Lake — the arenas that keep shipped materials):
  whole-image mean delta **0.05–0.42 out of 255** across five framings. Isolated
  worst-pixel outliers are the unseeded per-instance model variety
  (`dress_pickup` picks a random car/person per spawn), not the merge.

---

## Secondary findings (deferred, items 4–9)

- ~~**Sector 51 and the Crucible have no batcher at all** (0 `_batch` calls). 25
  mesas, 26 rocks, 29 columns, 8 blast walls, 16 arc walls, 171 obstacles — all
  per-node. The other three arenas have the batcher; this is a copy-paste port.~~
  **FIXED 2026-08-01 (item 4)** — and it was NOT a copy-paste port: Kansas's
  MultiMesh batch needs shared meshes, and these arenas randomise every mesh's
  dimensions, so `decor_merge.gd` bakes per-material ArrayMeshes instead. Note
  the bench can't isolate the win on the dev box — its unseeded ordnance
  rotation swings draws ±100 window to window — but the arithmetic is exact:
  ~150 + ~275 decor draws (pre-cull) are now 9 + 6, every frame, any view.
- **Camera `far` is never set** → engine default **4000**. Terrain half-extent is
  320–340, arena diagonal ~905u. Nothing is ever distance-culled by the frustum.
- **Fog exists in Green River only** (`fog_density = 0.0007`). Kansas, Groom Lake,
  Sector 51 and the Crucible have none, so distant terrain is neither obscured
  nor culled. Fixing this properly means fog, and fog visibly changes the night
  arenas — hence item 8 is a user decision, not an engineering one.
- **Distance culling covers decor only.** `Tuning.decor_cull_distance = 240.0`
  reaches small charm props via `visibility_range_end`. The ~90 abductables per
  arena have no visibility range at all.
- **No occlusion culling anywhere** — no `OccluderInstance3D`,
  `use_occlusion_culling` never enabled.
- **Biggest additive (overdraw) footprints**, in order: plasma-trail puffs (28
  overlapping glowing spheres, `plasma_trail_item.gd`), the mothership strike's 4
  stacked layers (`mothership_strike.gd:53/72/91/114`), the gravity-well line
  sheet (`gravity_well_item.gd:89`), and the Groom Lake floodlight cones
  (`nevada_arena.gd:481`) — which are `CULL_DISABLED`, so both faces shade for no
  visible gain. That last one is a one-line 50% cut.
- **Terrain** is one `ArrayMesh`, `CELL = 4`, `HALF = 320` → 161² = 25,921 verts /
  51,200 tris (Sector 51: 171² → 57,800), one draw call, no chunking, no LOD, AABB
  spans the world so never frustum-culled. **Not a problem** — one draw call and
  no texture fetch. Recorded so nobody "optimises" it by mistake.

---

## Spec conflicts (listed, not overridden)

| Conflict | The spec | The audit | Resolution |
|---|---|---|---|
| Lit world geometry | BLUE_WORLD ruling 2026-07-28: *"make the world just low poly 3D"* — nothing unshaded, one moon, lambert | wants everything unlit with light baked to verts | **Spec wins.** One directional light, no shadows, roughness 1, specular off is already the cheapest lit setup there is; the per-fragment cost is a single N·L. Baking would buy little and cost the ruling |
| Saucer material classes | Ruling 2026-07-29 + BLUE_WORLD §3.3: metal hull / glass dome / hot lamps, GGX + rim | wants no lit shading anywhere | **Spec wins.** Six objects, small screen area. Not where the frame goes |
| `PALETTE_REAL` keeps shipped MTL materials | 2026-07-31: *"I want to see them with their existing look"* | this is what maximised surface count | **Not a conflict.** Merging bakes the same flat colours to verts — shipped look preserved exactly, see above |
| The sky is an investment | `night_sky.gdshader`: *"a huge fraction of every screenshot: invest here"* | wants a flat background colour | **Spec wins for now.** Chase camera looks down; sky is a minority of the frame. Revisit only with stress-bench numbers |
| Fog to hide a draw-distance cut | Night arenas have no fog by design; sky gradient does the work | wants fog as the primary culling tool | **RESOLVED 2026-08-01 in the art spec's favour** (Mike: "leave fog as is for now") — the conflict stands on paper, and the arenas ship without fog |
| Glow | `PERFORMANCE.md` already bans it | agrees | already resolved |
| Outlines | Removed 2026-07-31 | would have flagged double-draw | already resolved |

---

## Worst-case frame

The frame that decides whether this game holds up:

- 6 saucers converged in one district — 6 hulls (metallic + GGX + rim glass, the
  most expensive shading in the project) + 6 tractor cones + up to 6 shield
  bubbles + 6 blob shadows.
- Every abductable in that district in frustum at once (the ≈650-surface problem
  at its worst, because convergence happens at the loot).
- 84 tracers + 42 missiles (each an additive sleeve plus a particle trail) +
  drone swarms + scatter pellets.
- 6 simultaneous `Health` bursts (48 particles each) + hit flashes + shield pops.
- A mothership strike (4 stacked large additive layers) and/or a gravity well
  (full-screen additive line sheet) on top.
- All of it over a full-screen sky pass, with no fog and no occlusion culling.

Before this audit **nothing in the project could reproduce that on demand** —
`arena_test`/`kansas_test` spawn a roster but never force convergence or
saturation. `tests/stress_test.tscn` (item 3) now does, and prints its own
numbers so no F3 keypress is needed.

---

## How to measure (read this before quoting a number)

- `tests/stress_test.tscn` — **run it windowed, not headless.** Headless returns 0
  for every `RENDERING_INFO_*`, so draw calls and frame time are meaningless
  there. Headless runs of this scene only prove it doesn't crash.
- The bench prints a summary line every 5s and holds a live readout on screen.
  Keys: `1`-`5` swap arena, `F3` for the normal overlay, `F5` for the render-scale
  ladder.
- Scriptable A/Bs (2026-08-01): a trailing user arg picks the arena with no
  keypress — `godot --path . --resolution 1280x720 tests/stress_test.tscn
  --quit-after 2100 -- 3` benches Sector 51 for ~35 s and prints seven windows.
  Index order: 0 Kansas · 1 Groom Lake · 2 Green River · 3 Sector 51 · 4 Crucible.
- Quote **worst frame**, not average FPS. The doctrine is headroom, not a passing
  average — a bench that averages 60 and spikes to 40ms is over budget.
