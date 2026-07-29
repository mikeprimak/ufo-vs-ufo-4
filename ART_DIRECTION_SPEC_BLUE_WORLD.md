# ART DIRECTION SPEC — BLUE WORLD (palette test)

> **Purpose:** defines the minimal-palette visual scheme for a new test world. This is a NEW spec — it does not overwrite the existing `ART_DIRECTION_SPEC.md`. It supersedes that spec's palette section and its "dark saucer body" decision *for this test world only*, so the two can be compared.
>
> **Companion to:** `PROJECT_BRIEF.md`, `KANSAS_ARENA_SPEC.md` (the arena that uses this palette).
>
>
> **⚑ AMENDED 2026-07-28 (user ruling) — THE LOOK IS LIT LOW-POLY 3D, NOT FLAT.** Verbatim: *"the ufo in the blue world spec looks too flat. eliminate the flat art spec element and make the world just low poly 3d."* The **colour system in §1-§4 is untouched and still the whole point**; what is superseded is the *rendering* half of §5 — the unshaded saucers and pickups and the banded (toon) shader on world and terrain. Everything in this world is now ordinary lit material: one moon, lambert falloff, specular off, roughness 1. A low-poly mesh lit that way shades face by face, and the geometry does the work a shader was doing. See §5 for what replaced what.
>
> **Engine:** Godot 4.x. **Target:** integrated graphics, no discrete GPU.

---

## 1. THE CORE IDEA

The palette is built on **three jobs, not three colors.** A minimal look reads as intentional only if every color has exactly one job and jobs never share a hue.

1. **The world** — one hue (blue), many shades. Desaturated.
2. **The players** — each saucer one vivid saturated hue, unique to that player.
3. **The pickups** — all abductables glow the same warm white.

Everything in the game belongs to exactly one of these three categories. Nothing crosses over. That separation is simultaneously the aesthetic and the readability system — they are the same thing.

**The one-sentence rule:** *the world is cold blue and desaturated; players are vivid saturated color; pickups are warm white; and those three never borrow each other's colors.*

---

## 2. THE WORLD — ONE BLUE HUE

- **Every physical, non-interactive object in the world is a shade of blue.** Sky, ground, mesas, hills, barns, silos, fences, rocks, roads, dividers — all the same hue, distinguished only by **brightness** and **silhouette**.
- **Hue variety is what kills a minimal palette; value variety does not.** Many shades of one blue reads as unified and deliberate. A second environmental hue reads as "a normal game." So: no second world hue. Ever. No exceptions for "just this one prop."
- Suggested value range (blue hue, tune in-engine):
  - Sky / darkest: very dark blue, near-black
  - Ground: dark mid-blue
  - Raised objects (barns, silos, obstacles): slightly lighter or darker than ground so they read as distinct mass against it via the banded shading
- **The world is never saturated.** Saturated color is reserved for players. If any scenery reads as vivid, it's wrong.

### Distinguishing world objects
- Done entirely by **silhouette** (shape) and **value** (light/dark).
- The hard-edged banded shader (see §5) makes raised objects read as strong graphic shapes against the ground even in a single hue.

---

## 3. THE PLAYERS — WHOLE-SAUCER SATURATED COLOR

**This supersedes the earlier dark-saucer-body decision.** Saucers are NOT dark with a colored strip. **The entire saucer is the player's color.**

- Body, dome, accent lights, beam, weapons, projectiles, and any drones are ALL the player's single saturated hue.
- **The hull is LIT (2026-07-28).** One hue does not mean one value: the moon models the dome, the rim and the underside so the craft reads as an object rather than as a coloured cutout. The hue is what identifies it; the shading is what makes it look like a thing. Emission underneath keeps it visible at any distance — see §5.
- **Rationale:** a fully saturated saucer against a desaturated one-hue world is visible at any distance, any angle, even when small on screen. You cannot lose a saturated object in a desaturated world. This directly solves the long-standing "how do I see an enemy at distance" problem — a bright pink saucer is trivially easier to track than a dark grey one.
- **Identity is absolute and needs no learning:** everything of a given color IS that player — their craft, their ray, their shots, their drones. In a chaotic five-way fight there is zero ambiguity about who did what.
- **Drift-readability is solved for free:** because the whole craft is the color, it doesn't matter which way it banks, spins, or faces — nothing to occlude.

### 3.1 ONE HULL SHAPE FOR EVERY SAUCER — hull variety is sidelined
**Added 2026-07-28 (developer ruling): every saucer in the game shares the SAME shape — the one the player currently flies (the "classic" disc).** The per-profile bespoke hulls (mothership / scout / interceptor / harvester) are **sidelined, not deleted**: the code stays in `scripts/saucer_hulls.gd`, untouched and fully reachable, to be reworked and re-implemented later.

- **Why it belongs in this spec:** the blue-world scheme makes *colour* the entire identity system. If saucers differ in shape as well, the player is being asked to read two identity channels at once, and the weaker one (shape at distance, at an angle, mid-spin) undermines confidence in the strong one. One shape means colour is unambiguous and load-free: **everything of that colour is that player, and nothing else about the craft is telling you anything.**
- It also isolates the palette test. With one silhouette, any difference you can see between two saucers *is* the colour scheme working or failing.
- **Implementation:** one flag, `Tuning.saucer_hull_override` (`"classic"`). Setting it to `""` restores per-profile hulls immediately with no other edit anywhere.
- **This is SHAPE only.** The roster's stats — speed, accel, turn, durability, beam radius/strength — and the `size` multiplier that scales the hull still vary per profile. A Mothership is the same silhouette, bigger and tougher.

### 3.2 Value inside the one hue — the forward tell
The whole saucer is the player's hue, but it is **not one flat value**. The accent parts (nose, canopy, rim lights) burn **hotter and brighter in the same hue** than the body does.

*(This survived the 2026-07-28 lighting change unchanged, and it had to: the tell is a difference in BRIGHTNESS, which shading scales rather than erases. Lighting made the whole rule cheaper, not redundant — the hull now has a lit side and a shadow side of its own, and the nose is still the hottest thing on it.)*

This is not a second colour and not an exception: it is exactly the value-variety technique §2 prescribes for the world, applied to the craft. It exists because a completely flat saucer failed a test the palette doesn't cover — **you could not tell which way it was pointing**, and in this game the facing IS the aim (`AIMING_SPEC.md` §3). One craft, one hue, and you can still read where its nose is at fifty units.

### 3.3 Three material classes inside the one hue (added 2026-07-29, user ruling)
*"I want it all green but refined to look more material accurate. The body should look like green metal. The dome green glass. The lights green lights."*

§3.2's value variety is kept and extended: the craft is still ONE hue, but its parts now differ in **finish** as well as brightness, so the saucer reads as a made object rather than a coloured shape.

| Part | Finish | Dials |
|---|---|---|
| Hull (disc, skirt) | **metal** — metallic + tight roughness, Schlick-GGX specular, so the moon strikes a narrow glint on whichever facets face it. **Lowest emission of the three**: emission is what keeps a saucer visible at range, but too much of it flattens the very shading that makes it read as metal | `blue_saucer_metallic` · `blue_saucer_roughness` |
| Dome / canopy | **glass** — alpha, near-zero roughness, rim term. You see the hull through it and the edge lights up where it turns away. Back-face culled (one layer of glass, not two) and it carries **no outline pass**: an opaque inverted hull behind alpha reads as a smear, and the disc beneath still carries the silhouette | `blue_glass_alpha` |
| Nose + rim lights | **lights** — the only class loud enough to be the thing you see first. Still LIT rather than unshaded (§5 as amended) — the emission does the work `SHADING_MODE_UNSHADED` used to | `blue_light_emission_mult` |

**This is the one place §5's "specular disabled, roughness 1" does not apply, and the exception is deliberate and bounded to saucers.** That rule exists so the WORLD stays matte painted mass and no moving highlight competes with the identity colours. A saucer is not world: it is the object the whole palette is built to make readable, and a specular glint on it is information about the craft, not noise against it. Scenery, terrain and pickups are unchanged.

**Hue never varies between the three classes** — this is finish and value only, so rule 2 of §6 and the §3.2 forward tell both survive intact.

### Player colors
Vivid saturated hues, drawn from this pool:
**green, purple, yellow, red, orange, pink.**

- **None of the players is blue.** Blue is the world. A blue saucer would camouflage.
- All of them must be distinguishable from each other AND from the warm white of pickups.
- The world's blue was chosen specifically so all of these pop against it.

**Resolved 2026-07-28:** the spec offered six candidates for five slots and asked for one to be dropped — but this game fields **six combatants** (you + five rivals), so **all six are used** and there is nothing to drop. Assigned in registration order, player first: **green** (you) · yellow · orange · red · pink · purple. Verified by render: all six read apart at once against the blue world.

---

## 4. THE PICKUPS — UNIFORM WARM-WHITE GLOW

- **Every abductable object glows fully and uniformly in warm white.** Not a point accent, not a lamp — the *entire* object is emissive warm white. The whole cow glows, the whole tractor glows, the whole farmer glows.
- **All pickups are the same brightness.** Brightness is NOT used to distinguish categories. (Brightness-tier signaling is explicitly rejected — see below.)
- **Warm white is chosen because it is neither blue (the world) nor any player hue.** It reads as its own third class: "alive / grabbable." Warm light against cold blue is a naturally readable, pleasing contrast — firelight against night.
- **Storytelling bonus:** in a cold dark blue world, the only warm light is the living things and working machines — exactly what the player is there to harvest. The world glows warmest where the loot is.

### How categories are distinguished
- **Silhouette does all the categorization work.** A farmer, a cow, and a tractor are radically different profiles even as solid glowing shapes.
- **Model selection is therefore a readability requirement, not just an art choice:** abductable models must be picked for maximally distinct silhouettes so the yield categories never blur at speed or distance.
- **Brightness tiers: rejected** by explicit decision. Categories are read by shape (and possibly muted hue — see fallback), never by how bright a pickup is.

### Fallback if silhouette proves insufficient (iterate only if testing shows a real failure)
- If two categories blur in play (e.g. civilian truck vs military truck from above), introduce a **muted warm tint** to tag category *within the warm family*: e.g. health warm-white/gold, military muted warm-red, civilian muted warm-amber.
- These stay **warm and desaturated** so "warm = grabbable" remains the primary read and they never compete with the vivid saturated players.
- Keep muted-red pickups clearly softer than the vivid red player: **players are vivid, pickups are warm-but-soft.** That saturation gap keeps the two systems apart.
- **Do not pre-apply this.** Start pure warm-white; add tint only to the specific categories that actually confuse in testing. Add color only where a real readability failure demands it.

---

## 5. RENDERING — HOW TO GET THE GLOW CHEAPLY

> **⚑ AMENDED 2026-07-28 (user ruling): "eliminate the flat art element and make the world just low poly 3D."** The look is **emissive + tight bloom over ORDINARY LIT LOW-POLY shading**. Two things in the original text are superseded and must not be reinstated in this world:
> - **the unshaded pickups and saucers** — a solid colour from every angle is exactly what read as "too flat"; they take the moon now, with the emission underneath;
> - **the banded (toon) shader on world geometry and terrain** — replaced by plain lambert. One moon, specular off, roughness 1.
>
> Nothing else changed. Emissive is still the reason things pop at distance; bloom is still one cheap full-screen pass; outlines still ride saucers and abductables only; the three colour classes of §1-§4 are untouched. **The NIGHT palette (`ART_DIRECTION_SPEC.md`, Sector 51, the Crucible) keeps its banded look — that one is play-test approved and this ruling was about this world.**
>
> **One consequence worth writing down:** the banded shader GUARANTEED a visible shadow band (lit × 0.55). Real lambert does not — a face turned away from the moon gets ambient and nothing else. So this world's ambient had to come up (`Tuning.blue_ambient_energy`, landing the shadow side at roughly a third of the lit side) or every unlit wall in the arena goes to black. Value is the whole of §2's system; it has to survive on the shadow side too.

### Emissive (the key technique)
- **Emissive** = a material that *looks* bright but does NOT cast light on surrounding surfaces. A neon sign that glows but doesn't light the wall behind it.
- Because it illuminates nothing, it costs almost nothing. You can have as many emissive objects as you want.
- **Pickups and saucers are emissive.** This is what makes them pop at any distance for effectively free.
- **They are also LIT (2026-07-28).** Emissive and lit are not alternatives — emission sets the floor (visible at range, feeds the bloom) and the moon adds the form on top. Emissive *instead of* lighting is what "too flat" meant.

### Real lights (avoid)
- A **real light** illuminates nearby surfaces and is expensive; cost multiplies with count.
- **Avoid real lights.** The only sanctioned real light is possibly the moon (one directional light for the banded shading). Pickups and saucers do NOT use real lights — they use emissive.

### Bloom
- **Bloom** = the soft halo around bright things; a single screen-wide effect applied once per frame, not per object. Cheap.
- Emissive + bloom together is the entire trick behind good-looking night glow.
- **Keep bloom tight (small radius).** Turned up too high, everything smears into glowing mush and the shapes lose their edges. Restrained bloom keeps glows punchy and silhouettes sharp — and sharp silhouettes are load-bearing here (see §4).

### ~~Banded shading~~ → LOW-POLY LIT SHADING (amended 2026-07-28)
- ~~One directional light (the moon), quantised to 2–3 hard steps in-shader. Hard edges between bands, no smooth falloff.~~
- One directional light (the moon), **ordinary lambert falloff, no quantisation**. Specular disabled and roughness 1 everywhere: this world is matte painted mass, and a moving highlight would compete with the identity colours. **(Saucers are the one exception, added 2026-07-29 — see §3.3. The rule is about the world; the craft is what the world exists to make readable.)**
- Applied to all world geometry and to the terrain's district vertex colours. **The low-poly geometry is what makes raised objects read as strong shapes within a single hue** — a faceted mesh lit by one light shades face by face, which is the same graphic read the bands were faking, done by the model instead of the shader.

### Outlines
- Inverted-hull outlines ONLY on saucers and abductables (the things that matter). Not on scenery — too many draw calls on integrated graphics.
- No post-process (depth/normal) edge detection — full-screen and too expensive.

---

## 6. THE SIX RULES (do not break)

1. Every world object is a shade of the one blue hue. No second environmental hue, ever.
2. Saturated color is reserved for players. It appears only on saucers and what they emit. No scenery is ever saturated.
3. Every pickup is uniform warm-white emissive, all the same brightness — and lit, like everything else in this world (§5 as amended 2026-07-28).
4. Pickup categories are read by silhouette (models chosen for distinct profiles). Muted warm tint added only if testing proves silhouette insufficient.
5. Brightness and silhouette distinguish world objects; hue never does. Warm-vs-cold-vs-saturated distinguishes the three classes; nothing shares a class's color.
6. **Every saucer is the same shape (§3.1).** Colour is the only identity channel; shape carries no information about who anyone is.

---

## 7. OPEN

0. ~~Whether the unshaded/banded flat treatment is right.~~ **RESOLVED 2026-07-28 — it isn't. Everything is lit low-poly; see the §5 amendment.** What remains to judge by eye is the ambient level (`Tuning.blue_ambient_energy`): too low and shadow faces go black, too high and the world reads washed.

1. ~~Which five of {green, purple, yellow, red, orange, pink} are the player colors.~~ **RESOLVED 2026-07-28** — six combatants, so all six are used; see §3 Player colors.
2. Exact blue hue and the value ladder for the world — tune in-engine. *(First pass built: a six-step ladder from `#131b2c` to `#55688f`, all one hue, in `kansas_arena.gd`.)*
3. Band count / thresholds for the toon shader — tune in-engine. *(Currently the shared 3-step `toon_world` / `toon_terrain` bands, unchanged from the night palette.)*
4. Whether pickups need the muted-warm-tint fallback (§4) — decide only after play-testing silhouette-only. *(Built pure warm-white, as instructed. Not yet play-tested.)*
5. Whether the moon exists as a directional light here, or whether even that is faked. *(Built as one real directional light, and it is **cold** — a warm moon would put warm light somewhere other than the loot, and "warm = grabbable" is the third class's whole job.)*
6. Bloom radius/intensity — tune in-engine against the darkest and brightest elements together. *(Built tight: glow levels 1-2 only, `Tuning.blue_glow_*`. `blue_glow_strength = 0.0` turns it off outright.)*
7. **NEW — when hull variety is reworked (§3.1), does it come back at all in this palette?** One shape is currently doing real work for the colour system, so re-introducing silhouettes is a palette decision as much as an art one.
