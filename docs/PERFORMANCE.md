# PERFORMANCE.md — Low-spec rules (Arena Brawl)

> Mission: smooth on a laptop with **no dedicated GPU**. Performance is a design constraint. Cheaper option wins. Test on the actual low-spec laptop regularly. (Lifted from the racer build; adapted for arenas.)

## Hard targets
- **60 fps** on integrated graphics at 1080p (30 lock only if forced).
- The dev's own no-GPU laptop is the min-spec bench.
- In-game quality toggle (Low/Medium) + resolution setting.

## Biggest win: only render/simulate what's near the player
- An arena is bounded, but can be busy (humans, ground forces, rivals, projectiles). **Cull and LOD aggressively** — only fully render/animate what's on-screen or near. Distant humans/enemies can be cheap billboards or simplified.
- Cap active entities and **pool** projectiles, tracers, beam FX, explosions (reuse, never spawn/free per-frame). The racer's pooled-tracer approach carries over — apply it to everything spammy.

## Rendering
- **Compatibility (GL) renderer**, not Forward+.
- Flat / unlit or simple-shaded materials. No realistic PBR, no per-pixel lighting everywhere.
- No realtime shadows on most objects (bake/fake). No dynamic GI/SSAO/heavy post. Light bloom OK.
- Low-poly: saucer <=1,500 tris; humans/props tiny; on-screen total well under ~150k. Small atlased textures; reuse materials (fewer draw calls). Limit transparency/overdraw (beams, trails modest).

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
