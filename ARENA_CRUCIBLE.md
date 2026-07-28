# ARENA SPEC — "The Crucible" (Arena 02, OPTIONAL)

> A second arena for **UFO vs UFO**, built to answer one question Sector 51 can't:
> **does the game read better in a place that was BUILT for this fight?**
> Sector 51 is a desert saucers happen to brawl over. The Crucible is a machined
> combat deck inside a containment wall, with lit gates, painted markings,
> service hatches and a spectator bowl. Same rules, opposite premise.
>
> **Status (2026-07-27): built, flown, provisionally approved** — *"it's good
> enough for today's testing purposes, we will refine later."* Not a design
> verdict; the refinement list in §6 is still open. Optional and additive —
> nothing in Sector 51, the roster, the weapons or the economy was touched to
> make it. Run it with `tests/crucible_test.tscn`; the desert is still exactly
> where it was. Committed `ee9fa5e`, deliberately **untagged** until refined.

---

## 1. WHAT IT IS (and what it deliberately is not)

| | Sector 51 | The Crucible |
|---|---|---|
| Premise | natural desert, found location | built venue, purpose-made |
| Cover | mesas, boulders, wreck | columns, blast walls, module stacks |
| Ground | dunes, washes, crater bowl | machined terraces stepping down to a pit |
| Edge | horizon fades into waste | **containment wall + spectator stands** |
| Read | "where am I in the desert" | "which part of the arena am I in" |
| Loot arrives | walks in from the map edge | **walks out of lit service hatches** |

Everything load-bearing is unchanged: fixed-height terrain-following flight, cover
that must beat hover height, the abundance economy, the district loot bias
(WEAPONS_SPEC §5), respawn markers, the toon night look. It is a **level swap** —
so anything that feels different in a playtest is the LEVEL, not the game.

---

## 2. THE TWO RULES THE GEOMETRY OBEYS

1. **Terrain is a surface; objects are walls.** Every obstacle clears hover
   height (9) with margin — the probe measures it: minimum cover clearance is
   12.5u. The steepest ramp anywhere in the play circle is 0.62 (~32°), so the
   deck is always flow, never a wall.
2. **Nothing overhead collides.** Gate lintels, hoop rings, the duct roof, tower
   cab and crane arms are visual only — collision lives on the side supports, or
   the hover ray would read the roof as ground and yank the saucer onto it.

---

## 3. LAYOUT

```
                       NORTH
                  [ THE LATTICE ]
                        |
   WEST                 |                 EAST
[ THE WORKS ] —— [ THE PIT ] —— [ THE GALLERY ]
                        |
                  [ THE SPIRAL ]
                       SOUTH
        ( all of it inside the CONTAINMENT WALL )
```

Play circle is unchanged at `Tuning.arena_radius` 220, so crossing time matches
Sector 51 (~20–25s). The wall sits at 228 — **outside** the invisible boundary, so
`arena_bounds` still governs; the wall is the visible promise of it.

### THE PIT (centre) — the crucible itself
Flat floor 10u below deck, a 28u ramp up to grade: approaching the centre is
always a descent, and the rim always looks down into it. Furniture: the **Core**,
a six-sided monolith with a lit collar (the arena's landmark, visible from every
district), three buttresses, six lit blast pylons. A **rim wall ring** with four
**lit cardinal gates** makes the pit a room you enter rather than a dip you drift
into — and the gate is a chokepoint worth camping.

### THE LATTICE (north) — ambush, shortest sightlines
An orthogonal grid of 9×9×26 columns, rows offset half a step so there are no
free sightlines — except the one the designers left: the **killbox lane** straight
down x = 0 from the north wall to the pit's north gate, framed by three lit
gantries you fly under. Patterned dropouts (not noise) open plazas and loops.

### THE GALLERY (east) — long range, the sniper's home
Four lanes between long blast walls running radially, with one staggered crossing
gap per lane — the longest sightlines in the arena. Three isolated bunkers make
crossing between lanes a visible commitment. The **Range Tower** anchors the far
end; fly-through target gates give you something to range against.

### THE SPIRAL (south) — chases
Three concentric arc walls with staggered gaps: curving lanes that split and
reconnect, which is what a pursuit needs. Two **hoops** on the middle lane are
risk-reward shortcuts. The only place the deck is allowed to breathe — a shallow
engineered roll, banked-track style.

### THE WORKS (west) — stacks and the one interior
Four module-stack clusters with ~10u slots, coolant tanks (round cover among all
the boxes), gantry cranes to weave, and the **duct**: two long walls, open at both
ends, roof visual-only. The arena's only enclosed pocket — ambush spot and
shortcut, dangerous because there are only two ways out.

### THE SHELL
32-segment containment wall (32u tall) with buttress ribs and **8 lit sally-port
gates**, eight floodlight masts, and a stepped spectator bowl outside. The bowl is
terrain, not geometry — free, and it caps its own height so the skyline stays a
stadium ring instead of growing into a mountain.

---

## 4. THE ECONOMY (unchanged rules, new plumbing)

- Abundance ruling holds: rings of paired slots (a human at every point, plus a
  cycled jeep/van/cow beside it) — **108 slots at 54 points**, deliberately close
  to Sector 51's density so a playtest measures the level, not the loot.
- District bias per WEAPONS_SPEC §5, mapped: pit = crater (premium both slots) ·
  gallery = test range (**sniper's home**) · lattice = mesa maze (**zero snipers**,
  correct and intentional) · spiral = dry wash (chase gear, boost, mines) ·
  works = facility (everything).
- **Service hatches replace "walks in from 30u out."** A walled arena has no
  horizon to walk in from, so 20 lit hatch pads (8 inside the wall gates, 8
  mid-deck, 4 in the pit) are the entry points; every slot regenerates out of its
  nearest one. Nothing pops; loot has a door.
- Placement is auditied against **exact oriented-box footprints** recorded as the
  arena builds — no hand-kept table of "don't spawn here" rectangles.

---

## 5. VERIFICATION (what has actually been checked)

- `tests/crucible_probe.tscn` — permanent, loads the arena ALONE (no player, so it
  runs even while combat scripts are mid-edit) and audits: stock ≥40, all three
  yield kinds, every district carries both slot types, no lattice sniper, sniper
  present in the gallery, ≥4 offensive / ≥5 defensive ids, **no loot outside the
  play circle**, **every obstacle taller than hover cover**, **respawn points clear
  of geometry (measured against the real collision shapes)**, and **terrain slope
  glide-able**. Currently PASS.
- `tests/crucible_test.tscn` — full match, 400 frames headless: exit 0, zero
  SCRIPT ERROR, zero engine ERROR. Build cost 293 ms, 171 obstacles.
- **Rendered and looked at** (throwaway harness, deleted — the 6.1 lesson): six
  viewpoints. The night toon look applies to the world here, including the
  terrain — this arena's builder owns the host environment instead of deferring
  to it.

## 6. NOT DONE / OPEN — the refine-later list

- **Flown once, not tuned.** Every number is still a first guess: pit depth,
  lattice column spacing, gallery lane width, wall height, loot density. All of
  them are constants at the top of `crucible_arena.gd` or single numbers in the
  district builders — none of it is in Tuning, because none of it is gameplay.
- **Arena lighting is cold blue `#9FD8FF`**, chosen before the 2026-07-27
  one-identity-colour-per-combatant ruling. It now sits close to the player's
  azure `#4DA6FF`. If a saucer's own lights ever get lost against a lit gate or
  pylon cap, shift the arena accents to a neutral pale (drop the saturation in
  `_mat_glow` / `_mat_glow_dim`) — the world should never wear a combatant's hue.
- Rival AI has never flown it. Whisker avoidance was tuned against round mesas;
  long straight walls and 90° corners are a different problem — worth watching
  whether rivals slide along a blast wall.
- No arena-select UI: it is a test scene, and Sector 51 remains the default.
- Perf unmeasured on the UHD 630 (171 obstacles vs Sector 51's ~140, but simpler
  meshes and no scattered rock fields). F3 during the playtest.
