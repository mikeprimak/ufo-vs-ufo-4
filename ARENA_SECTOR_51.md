# ARENA SPEC — "Sector 51" (Nevada Desert)

> Build spec for the first arena of **UFO vs UFO** — a 3D arena combat game (Twisted Metal with flying saucers). This document is the source of truth for arena geometry, pickups, and layout. Implement to this spec; do not invent additional regions or mechanics.

---

## 1. CORE MOVEMENT MODEL (context — affects all geometry)

- Saucers fly at a **fixed height above the terrain surface** (terrain-following). They rise and fall with ground contour automatically.
- **Terrain (ground) is a surface, not an obstacle.** Hills, dunes, slopes, crater bowls = smooth ramps the saucer glides over.
- **Objects are hard obstructions.** Buildings, mesas, cliffs, rock spires, masts, hangars = solid collision. Saucers CANNOT fly over them.
- Therefore: **any object intended as cover must be TALLER than the saucer's flight altitude.** This is the fundamental rule of the arena. Cover only works if it exceeds hover height.
- Movement is planar (forward/back/strafe on the hover plane). No player-controlled vertical.
- **No ceiling.** Open sky above at all times.

**Key implication for level building:** the arena is effectively a maze at hover-altitude, dressed as an open desert landscape. Ground = flow. Objects = walls.

---

## 2. ARENA OVERVIEW

**Shape:** roughly circular, with a strong central feature ringed by four distinct districts.

**Scale target:** crossing the full map corner-to-corner takes **~20–25 seconds at cruise speed**. Tune arena dimensions to hit this, not to a fixed unit count.

**Player count:** 5 saucers (player + 4 AI). Design density for this; must remain readable with 5 simultaneous combatants.

**Elevation flow:** terrain rises toward the north (mesas high), falls toward the south (canyons low). The **central crater is the lowest point** — approaching the centre is always a descent.

**Region map:**
```
                 NORTH
            [ MESA MAZE ]
                  |
 WEST                          EAST
[ FACILITY ] — [ CRATER ] — [ TEST RANGE ]
                  |
           [ DRY WASH ]
                 SOUTH
```

All four districts connect to the centre AND to their two neighbours — the arena must support a **full outer loop** as well as spokes through the middle. No dead ends anywhere.

---

## 3. CENTRE — "The Crash Site"

**Function:** the arena's centre of gravity. Draws all players. Site of chaotic multi-saucer fights.

**Geometry:**
- A **shallow bowl-shaped crater** — terrain depression, smoothly ramped (saucers glide down into it; the bowl itself is NOT an obstruction).
- Lowest elevation point in the arena.
- Contains a **half-buried alien craft**: hull plates, a broken ring structure, scattered wreckage.

**Cover objects (must exceed hover height):**
- Several **hull fragments standing on end** — scattered hard cover.
- A **broken engine ring** — a large ring structure the saucer can **fly through** (creates a gap/portal).
- **Debris columns** — thin tall obstructions, weave-through spacing.

**Design requirements:**
- Cover must be **scattered, not walled** — players can always find a piece to break line of sight, but never total safety.
- **Entrances from all four districts** — minimum 4 approach routes, ideally 6+. Fights here must be multi-directional.
- Rim of the crater = exposed high ground; crater floor = cover-dense. This creates a risk gradient within the space.

---

## 4. NORTH — "The Mesa Maze"

**Function:** tightest region. Ambush, close brawls, shaking pursuers.

**Geometry:**
- A cluster of **tall flat-topped mesas packed close together**, forming genuine **slot canyons at hover altitude**.
- Mesas are **significantly taller than hover height** — total hard cover, no sightlines through.
- Highest terrain elevation in the arena.

**Design requirements:**
- **Shortest sightlines in the map.** Corners everywhere.
- Must be a **maze with multiple routes** — loops, not dead ends. A player must always be able to keep moving through.
- One **narrow straight slot** running through the middle toward the crater — a fast shortcut that functions as a killbox if someone is waiting. This is a deliberate risk-reward route.
- Passages sized so a saucer can navigate comfortably but not casually — tight enough to feel like threading.

---

## 5. EAST — "The Test Range"

**Function:** longest sightlines. Long-range weapon duels. Exposed movement.

**Geometry:**
- **Flat, open terrain.** Minimal ground undulation.
- Sparse **man-made cover**: concrete bunkers, a row of rusted hangars, target frames, a control tower.

**Design requirements:**
- **Longest sightlines in the arena.** This is where heavy/long-range weapons dominate.
- Cover is **isolated and widely spaced** — moving between cover pieces is a visible commitment/risk.
- The **hangar row** has gaps you can weave through — the only tight-quarters fighting in this district.
- **Control tower** = a tall landmark, visible from most of the map, aids orientation.

---

## 6. SOUTH — "Dry Wash Canyons"

**Function:** the best chase terrain. Winding pursuit lanes.

**Geometry:**
- A network of **eroded canyons and dry riverbeds** cut into the terrain.
- Lowest region after the crater. Terrain **undulates strongly** — saucers swoop down into washes and rise over banks (terrain-following showcase).
- Canyon **walls are hard obstruction**; the wash floors are rideable terrain.

**Design requirements:**
- **Medium sightlines, curving lanes.** Signature pursuit terrain.
- **Multiple parallel routes** that split and reconnect — chases must be able to diverge and re-converge.
- A **natural rock arch** the saucer can fly through — landmark + risk-reward shortcut.
- No dead ends; all washes must connect onward.

---

## 7. WEST — "The Facility"

**Function:** man-made contrast. Mixed sightlines. Contains the only interior space.

**Geometry:**
- Area 51-style base: **hangars, perimeter fences, radar dishes, a runway, comms masts**.
- Rectilinear layout — deliberate visual and navigational contrast to the natural rock elsewhere.
- Flat terrain.

**Design requirements:**
- **Buildings = hard cover.** The **runway = a long open lane** (a long sightline within an otherwise cluttered district).
- **Radar dishes and comms masts** = tall thin obstructions. They break line of sight but allow tight weaving — a distinct movement texture from the chunky rock formations.
- **One hangar has an open interior** the saucer can fly into and through. This is the only enclosed pocket in the arena. It is an ambush spot and a shortcut, and it is dangerous (limited exits). **Do NOT add a ceiling anywhere else.**

---

## 8. PICKUPS — the circulation engine

**Governing rule: the more exposed the position, the better the pickup.** Safety and reward must always be in tension.

| Location | Pickup | Respawn | Exposure |
|---|---|---|---|
| Centre crater (dead centre) | **High-value special** (heavy weapon / shield / damage buff) | Slow | Maximum — contested constantly |
| Test Range (open ground) | Heavy weapon | Medium | High — requires crossing open ground |
| Mesa Maze (deep in a slot) | Health | Medium | Low — natural retreat for wounded players |
| Facility (runway) | Weapon | Medium | Medium — fast grab, open lane |
| Facility (inside hangar) | Weapon | Medium | Medium — safe but trappable |
| Dry Wash (mid-route) | Health | Medium | Medium |
| Connecting routes (scattered) | Minor ammo / small health | Fast | Low — makes travel always mildly rewarding |

**Purpose:** pickups exist to force circulation. Players must not be able to camp one spot profitably. Scattered minor pickups along routes keep players moving between districts.

---

## 9. ARENA DESIGN PRINCIPLES (validation checklist)

Build must satisfy all of these:

1. **No dead space** — every area has a reason to visit (pickup, route, vantage, cover).
2. **Loops, not dead ends** — every region supports circulation; players can break line of sight and come back around.
3. **Sightline variety** — long (Test Range), medium (Dry Wash), short (Mesa Maze), mixed (Facility), chaotic (Crater).
4. **Risk-reward geography** — best pickups in most exposed/contested positions.
5. **A centre of gravity** — the crater pulls players together; fights happen rather than everyone orbiting.
6. **Readability** — distinct, unmistakable landmarks per region (crater wreck, mesas, control tower, arch, radar dishes). Player must always know where they are at speed with 5 saucers active.
7. **Full outer loop + centre spokes** — navigable ring around the arena plus routes through the middle.
8. **Cover always within a few seconds' flight** — fleeing is always possible, but costs position.

---

## 10. BUILD ORDER

**Do NOT build all five regions at once.**

**Phase 1 (build this first):** the **Crater + Mesa Maze**, connected.
- This pairs one open contested space with one tight cover-dense space.
- It is the minimum viable test of whether fixed-height flight combat with hard obstructions delivers Twisted Metal tension.
- Success criterion: chasing a rival through the slot canyons and bursting into the crater feels good.

**Phase 2:** add Dry Wash (chase terrain) — validates pursuit lanes.

**Phase 3:** add Test Range and Facility — completes sightline variety and the outer loop.

Do not proceed to the next phase until the previous one plays well.

---

## 11. PERFORMANCE CONSTRAINTS

Target: **must run on integrated graphics / no discrete GPU.**

- Low-poly geometry throughout. Mesas, buildings, and rock formations are large simple forms — favour few large obstructions over many small ones.
- Reuse modular pieces (mesa variants, hangar, bunker, debris) rather than unique meshes per instance.
- Aggressive occlusion: the maze and canyon regions naturally occlude — exploit this.
- Keep simultaneous active entities low (5 saucers + projectiles + pickups).
- No dynamic shadows on the general environment; bake or fake.
- Terrain should be simple heightfield geometry, not high-detail sculpting.

---

## 12. OPEN ITEMS (not yet specified — do not invent)

These require design decisions before implementation:
- **Win condition** — last saucer flying VS abduction-based scoring. If abduction: humans scatter across districts, densest cluster in the crater; wrecking a rival makes them drop their haul.
- **Weapon set** — must be tuned to the sightline profile above (at least one long-range option for the Test Range, one close-quarters option for the Mesa Maze).
- **AI navigation** — how AI saucers route through the maze, use cover, and contest the centre.
- Exact arena dimensions in world units (derive from the ~20–25s crossing-time target once flight speed is set).
