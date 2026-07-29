# ARENA SPEC — KANSAS FARMLAND (new test arena)

> **Purpose:** describes a new test arena set in Kansas farmland, to be built as a NEW world. Does not overwrite or replace `ARENA_SECTOR_51.md` (the existing Nevada arena) — this is a second, separate arena.
>
> **Uses:** the `ART_DIRECTION_SPEC_BLUE_WORLD.md` palette (blue one-hue world, saturated player saucers, warm-white emissive pickups).
>
> **Companion to:** `PROJECT_BRIEF.md`, `WEAPONS_SPEC.md`, `ABDUCTION_ECONOMY_SPEC_V2.md` + addendum.
>
> **Engine:** Godot 4.x. **Target:** integrated graphics, no discrete GPU.

---

## 1. CONCEPT

A caricatured American Midwest farmland at night. Flat open Kansas plains — farms, fields, silos, barns — with farmers, cows, and tractors to abduct. The fantasy: saucers descending on sleepy farm country to harvest it, the classic abduction setting.

Rendered in the blue-world palette: the whole landscape is shades of cold blue, the abductable farm life and machinery glow warm white, and the saucers are vivid saturated color.

---

## 2. OVERALL LAYOUT — CENTER-AND-RING

The arena has a clear two-zone structure:

### Central open area
- A large, **open, mostly flat** space at the center of the arena.
- Few or no obstacles — open sightlines, open flight.
- This is the high-risk / high-reward heart: the most exposed place, but (per the economy) it should carry the best or densest loot, so players are drawn into the open to contest it.
- Tactically: this is where long-range weapons dominate and where there is nowhere to hide. Entering the center is a commitment.

### Surrounding ring
- A **circular band around the central area** containing the obstacles, dividers, and pathways.
- This is where cover lives — barns, silos, fences, equipment, field dividers create line-of-sight breaks, chokepoints, ambush corners, and winding routes.
- Tactically: this is where the cover-based combat happens — the arena geometry that makes the "no weapon hits through broken line of sight" rule meaningful.
- The ring is the tight, ambush-friendly counterpart to the open center.

### The relationship
- The contrast between exposed center and cover-rich ring is the core spatial idea: **"I need to fight safely" sends you to the ring; "I need the best loot" pulls you into the center.**
- Movement between ring and center should be readable — clear openings/approaches through the ring into the open middle, so approaching the center is a visible, committing act.

---

## 3. TERRAIN

- **Flat Kansas plains** — terrain contour is gentle and, per the movement rules, gameplay-irrelevant (saucers fly at fixed hover height and glide over ground contour). Ground is a visual ramp only.
- All meaningful geometry is **discrete placed objects** (barns, silos, fences, etc.), not sculpted terrain. Placement, not sculpting.
- Reminder from the core rules: **any object intended as cover must be taller than saucer hover height.** A cover object shorter than hover height doesn't block anything. Silos and barns easily satisfy this; low fences and field dividers may only partially block, which is a design tool (partial cover) if used deliberately.

---

## 4. ENVIRONMENT OBJECTS (non-abductable scenery — cold blue)

These are permanent scenery. They are NOT abductable (abductable is an explicit opt-in — most of the world is not). All rendered in the blue world palette.

- **Silos** — tall, cylindrical, excellent full cover (clearly taller than hover height). Strong vertical landmarks; good for orienting in the ring.
- **Barns** — large, blocky, full cover; the biggest footprint obstacles. Possible interior if one is wanted as the "only interior" landmark (optional; not required).
- **Farmhouses** — medium buildings, cover and character.
- **Fences / field dividers** — low linear elements that divide the fields into a patchwork. Partial or no cover depending on height; primarily they define pathways and visually organize the ring into lanes.
- **Crop fields** — flat visual patches (corn, wheat) that texture the ground of the ring. Purely visual; not obstacles, not abductable. They are the "forest clearing" case — flying over them does nothing; they are scenery, not loot.
- **Grain elevators, windmills, water towers** — tall vertical props for landmarks and cover variety.
- **Hay bales, troughs, equipment** — small props for visual detail and minor partial cover.
- **Roads / dirt tracks** — visual pathways that can guide the eye and suggest routes through the ring.

---

## 5. ABDUCTABLE OBJECTS (warm-white glow — the loot)

Per the economy, abductable is an explicit opt-in flag; these glow warm white; categories read by silhouette. Kansas-flavored mapping to the three yield categories:

| Yield | Abductable | Notes |
|---|---|---|
| **Health** | **Farmers** (humans) | Distinct upright human silhouette |
| **Health** | **Cows / livestock** | Bulky four-legged silhouette — clearly different from farmers |
| **Offensive weapon** | *(military vehicles — see note)* | Kansas is civilian farmland; see §5.1 |
| **Defensive item** | **Tractors** and farm vehicles (combine harvesters, pickup trucks) | Civilian/utility vehicle silhouette |

### 5.1 The military-vehicle problem in a farm setting
The yield taxonomy needs **military vehicles → offensive weapons**, but pure farmland has none. Options for Claude Code / the developer to choose:
1. **A National Guard / military presence responding to the invasion** — a few army vehicles moving in on roads (fits the "farm country under alien attack" fiction and gives a reason for military hardware to appear).
2. **Reuse the Sector 51 military assets** thematically as a nearby base or a convoy passing through.
3. **Reflavor offensive yield** to farm-appropriate objects for this arena (e.g. some other distinct silhouette), if keeping it purely civilian is preferred.
- Recommendation: option 1 — it keeps the established yield taxonomy intact and adds narrative life (the farm fights back).

### 5.2 Silhouette distinctness requirement
Because the blue-world palette makes all pickups the same warm-white uniform brightness, **the farmer / cow / tractor / military-vehicle silhouettes must be chosen to be maximally distinct from above.** This is a hard selection criterion, not a preference. If two blur in testing, apply the muted-warm-tint fallback from the palette spec — but only to the offending categories.

### 5.3 Regeneration
Per the economy, abductables regenerate **diegetically and slowly**: cows wander in from field edges, farmers walk out of farmhouses/barns, tractors drive in along the roads. Slow enough that farming an area has a real cost.

---

## 6. LOOT GEOGRAPHY (economic character by zone)

Per the brief's principle that districts have distinct economic character ("I need a weapon" and "I need health" send you to different places):

- **Central open area:** the densest / best loot — draws players into the exposed middle. Highest risk, highest reward. Given the swipe mechanic, the center becomes the prime contested-abduction battleground.
- **The ring:** more distributed, cover-adjacent loot. Safer to harvest because cover is nearby, but less concentrated.
- Consider giving different arcs of the ring slightly different economic flavor (e.g. a barn-heavy sector rich in one yield type, a field-heavy sector in another) so the ring isn't uniform and players learn where to go for what. (Optional refinement; full distribution table is open.)

---

## 7. HOW THIS ARENA DIFFERS FROM SECTOR 51

- **Sector 51** (Nevada): crater-centered hub-and-spoke of four distinct districts (mesa maze, test range, dry wash, facility).
- **Kansas** (this arena): simpler, cleaner **center-and-ring** geometry — one open middle, one cover-rich circular band. A more legible, more symmetrical layout; a good contrast to Sector 51's asymmetric districts and a simpler first test of the blue-world palette.
- Different setting fiction (farm vs desert base), different abductable flavor (farmers/cows/tractors vs base personnel/military hardware), same underlying rules.

---

## 8. OPEN

1. The military-vehicle solution for offensive yield (§5.1).
2. Whether any barn has an interior (the "only interior" landmark), or whether this arena has no interior.
3. Full loot distribution — center vs ring, and any per-sector flavor in the ring.
4. Exact size/scale of the central open area relative to the ring — needs tuning for match pacing (too big a center = too exposed; too small = the ring dominates).
5. Number and placement of the openings through the ring into the center (how committing it is to enter the middle).
6. Whether the ring is a true continuous circle or a set of distinct sectors with gaps.
