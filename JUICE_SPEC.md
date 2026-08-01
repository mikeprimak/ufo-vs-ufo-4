# JUICE & GAME-FEEL SPEC — UFO vs UFO

> **Purpose:** defines the feedback and polish layer ("juice") that makes actions feel responsive and satisfying. Companion to `PHYSICS_SPEC.md`, `WEAPONS_SPEC.md`, the art specs, `PROJECT_BRIEF.md`.
>
> **Engine:** Godot 4.x. **Target:** integrated graphics, no discrete GPU.

---

## 1. WHAT JUICE IS

The feedback layer on top of every action that makes the game feel alive and responsive. Same mechanic, different feel: a silent action is dry; an action the world *reacts* to — sound, motion, particle, flash, shake — is juicy. Juice changes no underlying mechanics; it changes how they *feel to touch*. It is often the last 10% of work that delivers 50% of the "this feels good" impression.

**Core principle: every action deserves a reaction, on multiple channels at once.** A single event (a hit landing) confirmed simultaneously through sound + motion + visual reads as weighty and real. One channel = dry. Three stacked = juicy.

---

## 2. THE GOVERNOR — CLARITY WINS (read this first)

This game's identity is **clarity** (see art specs). Juice *adds* visual/motion noise; clarity *removes* it. They conflict, and the rule is absolute:

> **When juice and clarity conflict, clarity wins. Juice PUNCTUATES key moments; it does not FILL every frame.**

- Juice fires on **events** (a hit, a kill, an abduction, the swipe), not continuously.
- The clean space *between* punches is what makes the punches land. A game juicy everywhere all the time reads as noise; a clean canvas with sharp bursts reads as crisp and powerful.
- Every juice technique below is subordinate to readability. If a fight becomes hard to read, cut juice, not clarity.

---

## 3. SOUND — THE FIRST AND BIGGEST INVESTMENT

**Sound is the highest juice-per-effort available, and it has NO GPU cost** (flagged in the art spec as the place to over-invest). On integrated-graphics hardware this is free juice. If only one thing is done for game feel, it is rich, punchy sound on every action.

**Every action gets a sound. No silent actions.** Minimum list:
- Weapon fire (per weapon — each should sound distinct)
- Impact / hit landing
- Taking damage
- Abduction start (beam on)
- Abduction complete (object secured)
- **The swipe** (a distinct, punchy theft sound — signature moment)
- Boost / drift release
- Saucer death / explosion
- Low-health warning
- ~~UI: menu clicks, selection, match start/end~~ — **BUILT 2026-08-01**, the last silent actions on this list: `ui_move` (55 ms, deliberately the quietest sound in the game), `ui_select` (rises where move falls, so the pair separates with your eyes on the screen rather than the cursor), `match_start`, `match_end`. New `ui` family with its own gain dial; menu sound is wired once at `menu_nav`'s focus/press chokepoint rather than per screen.

Sound design guidance: punchy, short, distinct per action; layered (a fire sound = mechanical click + energy whoosh + low thump reads richer than one tone). Audio is where to invest disproportionately for quality-per-effort.

---

## 4. VISUAL & MOTION TECHNIQUES

Listed by impact-per-effort. All are subordinate to §2.

### 4.1 Hit feedback (most important combat juice)
When anything takes damage it MUST visibly react:
- **Hit flash** — the struck object blinks bright/white for 1–2 frames. (Reads beautifully against the whole-saucer saturated color: a pink saucer flashing white on hit is unmistakable.)
- **Small knockback** — already provided by `PHYSICS_SPEC.md` Layer 2 forces.
- **Particle burst** at the impact point (small, brief).
- **Sound** (see §3).
Dry combat is combat where hits have no feedback and you can't tell you're landing them. This is what makes shooting feel connected.

### 4.2 Screen shake
- Short, small camera kick on impacts, big weapon fire, nearby explosions, deaths.
- **Restraint is the rule:** small and brief. Big/constant shake nauseates and destroys clarity. A tiny kick, gone in a fraction of a second.

### 4.3 Hit-stop / impact freeze
- On BIG hits only (sniper kill, strong impact): freeze the game for a few frames at the moment of contact.
- Invisible-but-felt; makes big hits land like a punch. Nearly free.
- **Reserve for big moments** so it stays special. Not on every machine-gun tick.

### 4.4 Anticipation & follow-through (squash/stretch)
- Actions wind up and overshoot rather than snapping linearly. A saucer dips before launching; a UI element scales past its size then settles; a pickup bobs.
- Makes motion feel alive rather than mechanical. The drift design already embodies this (wind-up spin → release burst) — apply the same instinct to menus, pickups, deaths, spawns.

### 4.5 Particles (use, but bounded by the potato)
- Bursts on impact, muzzle flashes, explosion debris, beam sparkle, boost trails.
- **Constraint:** particles are overdraw + CPU — the two potato enemies. Keep them **small, brief, GPU-driven, capped** (per art/physics specs). A short sharp burst reads *more* juicy than a lingering cloud AND costs less — brief-and-sharp wins twice.

### 4.6 Pulsing / reactive scaling & color
- Pickups gently bob and pulse to read as "grabbable."
- Low-health saucers flash/smoke.
- The abduction beam pulses as it pulls.
- Telegraphs (sniper charge, etc.) pulse to warn.
- Cheap; makes the world feel responsive and readable at once.

### 4.7 Camera responsiveness
- Subtle reactive camera: slight pull-back on boost, small push-in on impact, the drift-camera swing (already designed).
- The camera *participating* adds life. Keep subtle — big camera moves fight clarity.

---

## 5. PER-EVENT JUICE CHECKLIST

The key events and the feedback each should fire. (S=sound, always present.)

| Event | Feedback stack |
|---|---|
| **Weapon fire** | S + muzzle flash + tiny shake (big weapons) + slight recoil/anticipation |
| **Hit lands** | S + hit-flash on target + particle burst + knockback (physics) + small shake |
| **Take damage** | S + ~~screen-edge flash/vignette~~ + small shake + saucer reaction — **AMENDED 2026-07-31/08-01: NO full-screen effect.** The vignette was built and then deleted by user ruling; the damage-scaled splatch on the hull replaced it (it names the attacker and their position, which a vignette cannot) and PERFORMANCE.md bans full-screen passes by name. Do not reintroduce one. The shake is the added channel, sized off the same damage curve as the splatch |
| **Abduction start** | S + beam-on visual + beam pulse begins |
| **Abduction complete** | S + bright completion flash + object secured pop |
| **THE SWIPE** (signature) | S (distinct theft sound) + violent visual yank of object across + bright flash + brief shake. Must feel like a theft. |
| **Boost / drift release** | S + burst/trail + camera pull + speed-lines (subtle) |
| **Kill / saucer death** (emotional peak — most juice) | S (big boom) + bright flash + debris burst (Layer 3 crash) + shake + brief hit-stop |
| **Low health** | S (warning) + pulsing flash + smoke trail |
| **Match start / end** | S + UI anticipation/overshoot animation — **BUILT 2026-08-01.** Start = a non-blocking card in the lower-centre band (DEATHMATCH + clock + win condition fly in from opposite sides and overshoot, then FIGHT punches in white-hot and cools to your identity colour, growing as it leaves), over a match that is already running — **no countdown, nothing frozen**, because a real 3-2-1 needs a start-lock on the player and every rival brain. End = the results screen ASSEMBLES (wash fades up over the last frame of the fight → headline drops → verdict punches → rules sweep → board → buttons rise), skippable throughout. Sounds `match_start` / `match_end`, and the riser is built to resolve exactly where FIGHT lands |

---

## 6. WHERE TO SPEND (priority for this game)

1. **Sound on everything** — free on this hardware, biggest return. Over-invest.
2. **Abduction + the swipe** — signature moments; deserve the most juice. Satisfying beam sound, pull effect, bright completion flash; the swipe gets a violent yank + sound + flash so the theft *feels* like one.
3. **Kills** — emotional peak; flash, shake, debris, boom, hit-stop.
4. **Hit feedback** — flash + small shake + particle + sound on every hit, so combat feels connected.
5. **Restraint everywhere else** — keep between-moments clean so the punches read.

---

## 7. OPEN

1. Sound asset sourcing/style — punchy and distinct per action; sci-fi palette. (Audio is the disproportionate-investment area.)
2. ~~Exact shake magnitudes/durations~~ — **ANSWERED 2026-08-01, by measurement.** Trauma-based, angle = trauma² × 6.0° ceiling, decay 2.4/s, and the ladder that actually results: graze ~0.08° · a full 25-damage hit ~0.7-1.0° · your own sniper shot ~0.6° · a mine or radial blast ~1.1° · a saucer exploding at your hull ~2.2-2.7°, everything settled inside 0.4s. Distance-attenuated to nothing at 90u. **Pitch and yaw only, never roll** — the chase camera's standing contract is a flat horizon, and §2 agrees with it. Numbers in `docs/NUMBERS.md`; `tests/_probe_juice.tscn` prints the ladder for retuning.
3. ~~Which hits get hit-stop and exact freeze length~~ — **ANSWERED 2026-08-01: two events in the whole game**, a kill you FINISHED and your own death, 0.09s real (≈5 frames at 60) at `time_scale` 0.05. Contribution kills are deliberately excluded — a freeze for a wreck you weren't watching reads as a hitch, not a punch. Audio is not time-scaled, so the bang plays at full speed across the frozen frame.
4. Particle budgets per event on target hardware (coordinate with `PHYSICS_SPEC.md` Layer 3 caps).
5. Low-spec scaling: like cosmetic physics, non-essential juice (extra particles, some shake) can be reduced on the weakest hardware without affecting gameplay — a natural quality setting.
