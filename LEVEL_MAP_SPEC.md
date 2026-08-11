# LEVEL_MAP_SPEC.md — drawing an arena as a map image

**Status: DRAFT / PROPOSAL (2026-08-10).** The parser does not exist yet. This document
is the contract it will be built against, and the how-to for authoring the map that
feeds it. Nothing here changes any shipping arena — the five procedural builders
(`sector51_arena.gd`, `kansas_arena.gd`, `nevada_arena.gd`, `crucible_arena.gd`,
`farmland_arena.gd`) keep working untouched while this grows alongside them.

The idea: **a colour-keyed PNG is the level file.** Not a picture to be interpreted —
a data file that code parses exactly. You draw a top-down plan in any paint program;
the builder extrudes it into a playable arena.

---

## 0. Quickstart

**Drawing a map:**

1. Open `levels/_template_640.png` in a paint program. Keep `levels/_legend.png` open beside it.
2. Antialiasing **off**. Pencil / fill bucket / rectangle only — no soft brushes, no opacity.
3. White everywhere → grey streets → buildings by tier → parks and lots.
4. Save as PNG into `levels/`, e.g. `levels/downtown_01.png`.

Read §4 (scale) before you start — it is the thing that most often goes wrong.
**Draw a rough one first.** The first map's job is to test the legend and the scale,
not to be a good level.

**Regenerating the template** (only if the legend changes):

```
python levels/_make_template.py
```

Legend colours are declared at the top of that script. Until the parser exists that is
their only home; once it exists, see §9 — they must not be declared in two places.

---

## 1. The canvas

| | |
|---|---|
| Size | **640 × 640 pixels**, exactly |
| Format | **PNG**, RGB. Never JPG — JPG invents colours that aren't in the legend |
| Scale | **1 pixel = 1 world unit** |
| Origin | centre pixel (320, 320) = world (0, 0) |
| Orientation | image up = world **north** = −Z; image right = +X |
| Play area | a circle of **radius 220 px** centred on the image |

Pixel → world is therefore just `world_x = px − 320`, `world_z = py − 320`.

Everything outside the 220 px circle is out of bounds — the player gets a TURN BACK
warning and is relocated after `oob_grace` (8 s). Paint out there if you like; it
becomes horizon dressing and costs nothing but the draw.

**Your usable canvas is the 440 px circle in the middle.** That is the whole arena.

## 2. The legend

Nine colours, all flat fills. `levels/_legend.png` is the same table as a reference sheet.

### Ground — no collision, purely surface

| Hex | Name | Meaning |
|---|---|---|
| `#FFFFFF` | white | open ground / plaza / pavement — **the default, start here** |
| `#808080` | grey | road / street — also where ground vehicles enter the map |
| `#2E8B2E` | green | park / grass |
| `#8A5A2B` | tan | dirt / bare lot |
| `#3060C0` | blue | water — decor, you fly over it |

### Buildings — solid cover, full collision

| Hex | Name | Height |
|---|---|---|
| `#FFE000` | yellow | low-rise, 16 u |
| `#FF8000` | orange | mid-rise, 26 u |
| `#E00000` | red | tower, 40 u |
| `#7B2FBE` | purple | skyscraper, 60 u |

### Guides

| Hex | Name | Meaning |
|---|---|---|
| `#FFB0D0` | pink | template guides — **ignored by the parser**, draw over freely |

Ignored pixels resolve to open ground.

The parser matches each pixel to its **nearest** legend colour, so antialiased fringes
and slightly-off picks degrade gracefully instead of breaking the map. Hard edges are
still strongly preferred: what you draw is then exactly what you get.

## 3. The one rule that reframes everything

**Building height is cosmetic.** Saucers fly at a fixed `hover_height` of 9 units above
the terrain and there is no manual altitude — so a building is a **wall you go around**,
never a thing you fly over. Anything clearing ~14 u blocks line of sight completely, and
all four building tiers clear it by design.

So the four colours are **skyline, not gameplay**. The gameplay is the **footprint**.

Which means: the map you draw in plan view *is* the maze the fight happens inside. There
is no hidden third dimension to reason about. That is the whole reason this pipeline works.

## 4. Scale intuition

At 1 px = 1 unit, measured off the arenas that already exist:

| Thing | Size on the map |
|---|---|
| Play area | 440 px across |
| Existing dirt road | 10 px wide |
| A barn (best hard cover in Kansas) | 30 × 17 px |
| A farmhouse | 15 × 13 px |
| A grain silo | 9 px across |
| A city street (suggested) | 12–16 px |
| A city block (suggested) | 60–90 px |

**A downtown here is about 5–6 blocks across.** It is a compact core, not a city — plan
for a dense few blocks with real character rather than a sprawl that reads as texture.

## 5. Design guidance for this game

- **The centre should be exposed.** Kansas proved the centre-and-ring shape: an open
  middle with the best loot, a cover-rich ring around it. Entering the open is a
  commitment. A downtown version of this is a plaza, a park, or a wide intersection.
- **Long straight avenues are sniper lanes.** The sniper laser is a 2 s charge, LOS-gated,
  and it wants sightlines. Include some. Do not make every street one.
- **Vary block size.** A uniform Manhattan grid has no landmarks — you get lost and every
  fight feels the same. Irregular blocks, a diagonal, an odd-shaped plaza.
- **Keep the network connected.** Cover you can be cornered in is good; a dead end with
  no second exit is just a death sentence.
- **Leave the rim band (r ≈ 180–220) relatively open.** Respawn pads are derived there and
  need clear ground.
- **Run at least four streets out to the play edge.** That is where ground vehicles drive
  in from, so streets are functional, not just decoration.

## 6. What you do NOT draw

The builder derives these from the geography, so they are not on the map:

- abductable spots (humans, livestock, military and civilian vehicles)
- item category placement
- UFO respawn pads
- the mothership bank (it roves on a drift path)
- scientist contest sites
- decor: street furniture, fences, small props, the horizon outside the play circle
- fine terrain contour

This is deliberate. Hand-placing that layer is most of the tedium of a level and none of
the design, and deriving it keeps the draw-call batching intact (PERFORMANCE.md) — repeated
geometry is flushed into shared `MultiMeshInstance3D` batches, exactly as the procedural
arenas already do.

If a playtest says a derived thing lands somewhere wrong, we add a marker colour for it
then — not before.

## 7. Workflow

1. Open `levels/_template_640.png`. Keep `levels/_legend.png` open beside it.
2. Draw. Save as PNG into `levels/`, e.g. `levels/downtown_01.png`.
3. Zoom to 800 % and spot-check that edges are hard and colours are exact.
4. Hand it over; the parser turns it into a playable arena.

### Tool notes (Windows)

**Windows Paint** is fine for a first map. **Paint.NET** is better and free — it has layers,
so guides and buildings can live apart.

Whatever you use: **turn antialiasing off, no soft brushes, no partial opacity.** In
Windows Paint that means Pencil, Fill (bucket), and the Rectangle/Line shapes — avoid the
Brush tool. Type exact hex codes via *Edit colors → hex field*.

## 8. Traps for whoever builds the parser

**Do not `load()` the map through Godot's import pipeline.** Dropping a PNG in the
project makes Godot generate a `.import` alongside it and hand back a *texture* —
which may be VRAM-compressed, and lossy compression invents colours that were never
in the legend. That silently corrupts a file whose entire job is exact colours.

Read the raw file instead:

```gdscript
var img := Image.new()
img.load(path)          # or Image.load_from_file(path)
```

…or set the map's import mode to keep-file / lossless. Either way, **verify** after
loading by asserting that the parsed colour histogram contains only legend entries
(plus fringes) — a corrupted map should fail loudly, not produce a subtly wrong arena.

**The arena contract is non-negotiable.** Whatever the parser emits, the builder that
consumes it must satisfy exactly what every existing arena satisfies, or the rest of
the game silently fails around it:

- `ground_height(x, z)` — the one source of truth for elevation
- `district_at(p)` — **static**, so probes can audit geography without an instance
- groups `arena_obstacle` and `respawn_point`
- a `DistrictRegen` child fed a slot table `{scene, spot, source, interval, speed, item}`
- `free_spawn(want)` — nudge a hand-typed coordinate off solid geometry
- `_add_harvest()` — the bank scene plus a `ScientistDirector` with `label_fn`
- `ArtPipeline.declare_palette(...)` as the **first** statement in `_enter_tree`, before
  anything paints itself
- build in `_enter_tree`, not `_ready`, so the terrain body exists before siblings ray-snap

**Batch the repeats.** Identical geometry must be flushed into shared
`MultiMeshInstance3D` groups keyed by (mesh, material), the way the procedural arenas
already do. A city of individually-noded buildings is a draw-call wall, and draw calls
are exactly what integrated graphics cannot afford.

## 9. Open questions (resolve after the first map is flown)

- Topography: a second greyscale `height.png` for landforms, or keep authored maps flat and
  let code add gentle contour? Deferred — a downtown barely needs it, and it doubles the
  authoring work for the first test.
- Building yaw: recovered by fitting an oriented bounding box to each blob, so diagonal
  streets and angled blocks should work. Unproven until a map with diagonals is parsed.
- Whether the legend lives in one place across Python and GDScript, or is declared once in
  GDScript and the template generator reads it. It must not be declared twice.
