# ART DIRECTION SPEC — UFO vs UFO

> **Purpose:** defines the visual style, palette, shading approach, and rendering budget for the game. Companion to `PROJECT_BRIEF.md`, `ARENA_SECTOR_51.md`, `AIMING_SPEC.md`, `ABDUCTION_ECONOMY_SPEC_V2.md`.
>
> **Engine:** Godot 4.x. **Target:** integrated graphics, no discrete GPU.

---

## 1. SUMMARY

Low-poly geometry from the Synty POLYGON asset family, rendered with **banded (toon) lighting**, a **tight restricted palette**, and **selective outlines**. The reference point is silkscreen poster art rather than hand-drawn ink — bolder and higher-contrast than *Sable*, which was the starting reference but whose soft, low-contrast look fights combat legibility.

The first arena, **Sector 51**, is set at **night under moonlight**.

The organising principle of the whole look:

> **The world is cool and dark. Everything that matters is warm or neon. The two ranges never overlap.**

This is simultaneously the style signature and the readability system. It is what should make a screenshot instantly identifiable as this game.

---

## 2. ASSET SOURCE

- **Primary library:** Synty POLYGON packs — Military (vehicles, characters, desert buildings, interiors), Western (mesas, buttes, cliffs, cacti), plus coverage for livestock and civilian vehicles.
- **Rule:** stay inside one publisher's compatible family. Consistency of source is what makes assembled assets look intentional.
- **Textures are not used.** Synty ships textured with its own soft-lit look; all materials are overridden with the project's own shaders. We are buying **silhouettes and coverage**, not textures.
- Synty ships FBX, Unity/Unreal-first. Import into Godot 4 is fine; materials are rebuilt regardless.

---

## 3. SHADING MODEL

### 3.1 Banded lighting
- One directional light (the moon). No dynamic secondary lights on scenery.
- Lighting quantised in the shader to **2–3 hard steps**. No smooth falloff.
- Hard, clean edges between bands. This is the single defining shading characteristic — do not soften it.
- Implemented as a custom Godot shader applied to all world geometry.

### 3.2 Outlines — semantic, not decorative
- Technique: **inverted hull** (draw a slightly enlarged, inside-out, dark copy of the mesh behind the original; the fringe becomes the outline).
- **Outlines mean "this matters."** Applied ONLY to:
  - Saucers (all five)
  - Abductable objects (humans, livestock, military vehicles, civilian vehicles)
- **Not** applied to scenery — mesas, cliffs, buildings, terrain, cacti, non-abductable props.
- This doubles as a gameplay tell: outlined = interactable, and it keeps the per-object draw cost off the high-count scenery.
- **Do not** use post-process depth/normal edge detection. It is full-screen and too expensive on integrated graphics.

### 3.3 Terrain
- Terrain is heightmap-driven and **gameplay-irrelevant** (saucers fly at fixed height above it — see `PROJECT_BRIEF.md` §4). It is a visual ramp only.
- All tactically meaningful geometry is discrete placed objects (mesas, buildings, masts), not sculpted terrain.
- Terrain uses the same banded shader; contour reads through the hard band edges.

---

## 4. PALETTE — SECTOR 51 (NIGHT)

**Principle:** night is rendered as dark saturated **blue-violet**, never black. Black reads as dead and flat; desaturated blue-violet reads as moonlight.

### 4.1 World — everything lives in this cool range

| Element | Shadow | Moonlit |
|---|---|---|
| Sand / ground | `#2A2438` | `#4A4258` |
| Sand warm hint (dune tops only, sparing) | — | `#5A4E5C` |
| Mesas / cliffs | `#1E1A2A` | `#3A3448` |

Mesas are darker and cooler than the ground so they read as mass. Combined with the hard banded edges, they present as strong graphic shapes — which is what they need to be, since they are the arena's cover.

### 4.2 Sky

The sky is a large fraction of every screenshot, is nearly free to render, and is the one surface where the asset library constrains nothing. **Invest here.**

| Element | Colour |
|---|---|
| Zenith | `#0D0B18` |
| Horizon | `#2E2840` |
| Horizon haze band | `#3A3450` |
| Moon (oversized, slightly warm) | `#E8E4D0` |

- Vertical gradient zenith → horizon.
- Stars as a simple texture, not geometry.
- Moon deliberately oversized — it is a landmark and a style signature.
- The thin horizon haze band lifts the whole scene and makes the arena read as large. Cheap, high impact.

### 4.3 Abductable objects — warm, against the cool world

Colour encodes yield category. Readable at combat speed, from above, in the dark, **with no UI element required**.

| Object | Body | Light / accent | Yields |
|---|---|---|---|
| Humans | — | Warm amber `#FFB84D` (headlamp / torch / ember) | Health |
| Livestock | `#C9A87A` lit surfaces | None — distinguished by bulk and silhouette | Health |
| Military vehicles | Steel-blue `#4A5568` | **Red** running light `#FF3B3B` | Offensive weapon |
| Civilian vehicles | Dusty tan `#6B5D4F` | **Amber** headlights `#FFC857` | Defensive item |

**Humans must carry a small emissive light source.** A single warm dot per person, visible at range. This is the solution to the "distinguish humans from vehicles from above at speed" legibility problem — do not rely on silhouette alone at night.

At a glance: **warm dots = health · red = weapon · amber = defensive.**

### 4.4 Facility district lighting

The Facility (west district) is the only location with real man-made light.

| Element | Colour |
|---|---|
| Sodium-vapour pools | `#FF8C42` |
| Cold fluorescent windows | `#D4F0E0` |

It should glow visibly from across the map — a navigational landmark, and it makes the Facility feel like the inhabited, dangerous place it is.

### 4.5 Combat colours — RESERVED

**These hues appear nowhere in the world palette. That exclusivity is the entire point — it is what makes them readable and what makes the screenshots distinctive. Do not use them for scenery, UI chrome, or decoration.**

| Element | Colour |
|---|---|
| Abduction beam | Acid green-cyan `#4DFFC3` |
| Projectiles / weapon fire | Hot magenta `#FF4DD8` |
| Damage / explosion core | White-hot `#FFF5E0`, falling off to magenta |

Magenta reads instantly against violet ground, red vehicle lights, and amber humans — nothing else in the scene is near that hue.

### 4.6 Saucers

- Bodies dark — `#1A1A24` — so they do not compete with the FX.
- **Per-player emissive strips** in the five player-identity colours.
- This is the **only** place player-identity colour appears in the game.

---

## 5. VFX BUDGET AND APPROACH

The saucers and weapon effects are where visual spend is concentrated. This is affordable because they are **few** and **brief**.

### 5.1 What is affordable

- **Saucers:** max five on screen. Can carry real polygon density, extra shader passes, inverted-hull outlines, animated emissive panels, spinning rings, localised distortion.
- **Weapon FX:** transient. A muzzle flash lasts ~0.1s, a missile trail a couple of seconds. Amortised cost is tiny.
- **Abduction beam:** fires briefly and captures at full flight speed (see `ABDUCTION_ECONOMY_SPEC_V2.md`) — it is a **transient** effect, not a persistent one. It can therefore be considerably more elaborate than a constantly-on beam would allow.

### 5.2 Techniques to use

| Technique | Why |
|---|---|
| Emissive + bloom on dark base | Highest impact-per-cost available. The core of the whole look. |
| Vertex animation (wobble, pulse, spin) | Runs on GPU, effectively free, no CPU cost |
| Light trails as extruded ribbon geometry | Cheaper and cleaner than particle trails |
| Localised screen-space distortion | Cheap over a small patch (under a saucer, around a beam) |
| **GPU** particles (Godot 4) | Substantially cheaper than CPU particles |
| Projected decal for beam ground-pool | Fakes the beam lighting the ground without a real light |

### 5.3 Techniques to avoid

| Avoid | Why |
|---|---|
| Real-time point lights per projectile | Cost multiplies with count; five saucers firing = dozens of lights |
| Large soft-alpha particle clouds | Overdraw — the main killer on integrated graphics |
| Full-screen post-process per effect | Full-screen cost for a localised result |
| Screen-space distortion at large scale | Cheap when small, ruinous when full-screen |
| Post-process edge-detect outlines | See §3.2 — use inverted hull on hero objects instead |

### 5.4 Cost principles

- What kills integrated graphics is **overdraw** (stacked transparent surfaces) and **draw call count** (many separate objects) — *not* shader complexity on a handful of pixels.
- An elaborate material on a saucer is fine. A screen-filling additive plume is not.
- The world needs **few object types repeated**, not many unique ones.
- Effects should be **small and brief** rather than large and lingering.

### 5.5 Bloom discipline

With a dark world and bright emissives, bloom carries a lot of the look — and is the primary failure mode. **Keep the bloom radius tight.** The failure state of a night scene is a smeary glow-fest where nothing has edges. The hard banded edges of the shading must stay hard.

---

## 6. RATIONALE / REJECTED

- **Sable as a direct target.** Sable's look depends on long, clean, unbroken contours over sparse, smooth geometry, and reads as hand-drawn ink. Synty geometry is busier and more faceted — a heavy ink outline on a Synty model produces many short scribbly lines rather than few confident ones. Chasing Sable exactly means fighting the asset library, violating the efficiency pillar. **Technique retained (banded lighting, selective outlines); mood and contrast level rejected.**
- **Sable's soft low-contrast palette.** Actively works against combat legibility with five saucers and projectiles in flight. Replaced with high-contrast poster/silkscreen treatment.
- **Bespoke art.** Solo project, low art confidence. Single consistent asset library plus authored shading and palette is the efficient path.
- **Post-process outline (depth/normal edge detect).** Genuinely expensive on integrated graphics; the one stylisation that breaks the potato constraint.
- **Painting night as black.** Reads dead and flat. Dark saturated blue-violet instead.

---

## 7. OPEN

1. Exact band count and threshold values for the toon shader — needs tuning in-engine against real assets.
2. Player-identity colours for the five saucers' emissive strips — must be distinguishable from each other AND from the reserved combat colours.
3. Saucer model treatment — whether saucers are Synty-sourced, bespoke, or kitbashed. They are the hero asset and the one place bespoke geometry may be worth the effort.
4. Daytime / alternate arena palettes — this spec covers night Sector 51 only. The cool-world / warm-and-neon-signal principle should carry over; the specific hex values will not.
5. Beam VFX detail design — geometry, animation, timing, ground decal behaviour.
