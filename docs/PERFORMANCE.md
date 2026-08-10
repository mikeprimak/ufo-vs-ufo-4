# PERFORMANCE.md — Low-spec rules (Arena Brawl)

> Mission: smooth on a laptop with **no dedicated GPU**. Performance is a design constraint. Cheaper option wins. Test on the actual low-spec laptop regularly. (Lifted from the racer build; adapted for arenas.)

## ⚑ THE POTATO DOCTRINE (2026-07-31 user rulings — supersedes any softer reading of this file)
- **"The very top priority for this game is performance over graphics."** The user will change art style, game mechanics and game design to keep combat smooth on weak machines. When perf and looks conflict, perf wins without debate.
- **Design for WELL BELOW the threshold, not at it.** *"I don't want to be optimizing at the threshold of performance, I want to design for well below the threshold."* A feature that runs at 60 exactly is over budget — build so a worse machine than the bench still has headroom.
- **Weigh this first in every decision, and push back**: if a request (including the user's own) would spend the headroom, say so before building.
- **Proven on target hardware, 2026-07-31:** environment glow (one "cheap" full-screen pass) was the Kansas lag — convicted by F4 A/B, removed. Full-screen post effects are effectively banned; any exception needs an on-target A/B first.
- **Tools**: F3 = metrics HUD (frame vs cpu ms = GPU- vs script-bound; draw calls vs a healthy arena's baseline = prop cost) · F4 = glow A/B · F5 = 3D render-scale ladder. Every change set quotes its frame cost or shows the F3 numbers unchanged.
- **`tests/stress_test.tscn` is the worst-frame bench (2026-07-31)** — six saucers converged over the densest loot, every pool saturated, heavy ordnance rotating. **Run it WINDOWED**; headless zeroes every `RENDERING_INFO_*`. Keys `1`-`5` swap arena.
- **⚑ MEASURE UNCAPPED OR YOU ARE MEASURING THE CAP (2026-08-10, ROADMAP 7.5).** With vsync on, every frame cheaper than the budget reads as exactly **16.7 ms**, so *any* optimisation cheaper than the cap measures as zero — and any frame that misses the deadline waits for the next interval, so a true 19 ms frame is reported as **33 or 50**. That single fact explains both of this project's confusing perf results: why dropping `render_scale` "measured nothing", and why worst-frame spikes looked catastrophic. Pass **`-- <n> uncapped`** for true frame cost and **`scale=<f>`** to A/B a render scale. The old advice to read the spike and ignore the average is **inverted uncapped**: the average is now the honest number for anything paid every frame, and the spike is for hitches.
- **THE BOTTLENECK IS CPU / DRAW SUBMISSION, NOT FILL RATE** (measured 2026-08-10 at 720p *and* 1080p: lowering the render scale is not faster at either). Aim optimisation at **batching and script cost, never pixels**. `render_scale` remains a look/compatibility dial — insurance for a machine weaker than this one — not a frame-rate win.
- **Where the project actually stands (2026-08-10, uncapped, target machine, worst case the game can produce): 6.6-8.4 ms/frame across all five arenas — roughly 2x headroom against 60 fps.** Re-measure with the bench before believing any claim of a regression; a docs number that doesn't reproduce is a docs bug, and this file has had one.
- **A DRAW CALL IS PER SURFACE, NOT PER OBJECT** (audit finding, 2026-07-31, `docs/PERFORMANCE_AUDIT.md`): an imported model costs one draw call **per `usemtl` group** no matter what `material_override` you stack on it. That is how 90 pickups became ≈650 draw calls while 316 fence posts cost 5. Anything imported and placed in bulk goes through `ModelLib.merged_mesh()`.

## Hard targets
- **60 fps** on integrated graphics at 1080p (30 lock only if forced).
- The dev's own no-GPU laptop is the min-spec bench — **with headroom to spare, not just passing**.
- In-game quality toggle (Low/Medium) + resolution setting (`Tuning.render_scale` is the engine half of this, 0.70 default).

## Biggest win: only render/simulate what's near the player
- An arena is bounded, but can be busy (humans, ground forces, rivals, projectiles). **Cull and LOD aggressively** — only fully render/animate what's on-screen or near. Distant humans/enemies can be cheap billboards or simplified.
- Cap active entities and **pool** projectiles, tracers, beam FX, explosions (reuse, never spawn/free per-frame). The racer's pooled-tracer approach carries over — apply it to everything spammy.

## Rendering
- **Compatibility (GL) renderer**, not Forward+.
- Flat / unlit or simple-shaded materials. No realistic PBR, no per-pixel lighting everywhere.
- No realtime shadows on most objects (bake/fake). No dynamic GI/SSAO/heavy post. ~~Light bloom OK.~~ **Bloom is NOT OK (2026-07-31): the F4 A/B convicted even "one tight full-screen pass" of the Kansas lag on the target machine. No full-screen post, period.**
- Low-poly: saucer <=1,500 tris; humans/props tiny; on-screen total well under ~150k. Small atlased textures; reuse materials (fewer draw calls). Limit transparency/overdraw (beams, trails modest).
- **Repeated decor is MultiMeshed, never per-node** (kansas_arena `_batch`/`_flush_batches`: 316 fence/hay/horizon nodes → 5 draws, identical pixels). Any arena that scatters the same mesh more than ~10× uses the batcher.
- **Sub-pixel props get visibility ranges** (`Tuning.decor_cull_distance`): if it's invisible at distance X anyway, stop rendering it there.

## CPU / simulation
- Cheap collision: spheres on saucers, simple shapes on ground/props. No mesh-accurate collision, no crumple physics — fake impact feel.
- Cheap AI: rivals + ground forces use simple steering + decision rules, no navmesh. Many cheap agents > few expensive ones.
- **Crowd of humans is the new perf risk** (Carmageddon-style density). Keep humans dirt-cheap: simple shapes, minimal/no per-frame logic until near the player, pooled, LOD'd. A "sidewalk full of people" must not tank the frame.

## Audio
- Compressed (Ogg Vorbis). Doppler/pitch-shift cheap — use freely.

## Process
- Profile early/often (Godot profiler + F3 overlay). Watch draw calls, physics time, frame time, and entity counts.
- If a feature drops framerate on the min-spec laptop, it's not done — fix or cut before moving on.

## Anti-patterns (do NOT)
- Rendering/simulating the whole arena + full crowd at once. Forward+/realtime shadows/PBR/GI on integrated hardware. High-poly "optimize later." Spawning/freeing projectiles or humans every frame instead of pooling. Mesh-accurate collision or rigidbody crumple.
