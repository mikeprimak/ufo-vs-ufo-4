# HUD SPEC — UFO vs UFO

> ⚑ **2026-08-10 — THE HARVEST PIVOT. `HARVEST_SPEC.md` (repo root) is the design authority and WINS wherever this document conflicts with it.** Headlines it overturns here: kills come off the HUD as the score — the readouts are cargo held, banked/quota, rivals remaining, clock (§9) · the health bar is NOTCHED (three notch marks, chars its lost quarters, the denominator shrinks — §5) · §2's damage-state ladder now runs on `notches_broken`, the segments and the four states map 1:1 · item ammo icons wear the WEAPON's colour (§10.2). §3 hardpoints stay rejected. Sections not contradicted still stand.

> **Purpose:** defines the heads-up display approach — a largely diegetic HUD where the saucer's own appearance carries the player's vital information, with minimal overlays only where precision or match-meta requires. Companion to the art specs, `JUICE_SPEC.md`, `WEAPONS_SPEC.md`, `PROJECT_BRIEF.md`.
>
> **Engine:** Godot 4.x. **Target:** integrated graphics, no discrete GPU.

---

## 1. PHILOSOPHY — THE SHIP IS THE HUD

The HUD is **diegetic**: information lives *in the game world on the saucer itself*, not painted as gauges over the screen. Reference point: Dead Space (health on the character, not in a corner). This fits this game unusually well because a prior decision already set it up — **the whole saucer is the player's color and the player is always looking at it.** Vital info on the ship means zero attention-splitting and a clean frame, which preserves the clarity the whole game is built on.

**The split that governs everything here:**
- **Your OWN vitals** → diegetic, felt, on your ship (you're always watching it; you want immersion + glanceable state).
- **ENEMY health** → a precise floating bar that appears only while they're taking damage (you want the exact number to decide commit-or-retreat, only when it's relevant).
- **Match meta** (score, time, who's alive) → tiny clean corner overlay (no natural home on the ship; don't force it there).

Each method goes where it is strongest.

---

## 2. YOUR HEALTH — FOUR DAMAGE STATES (diegetic)

Your health is shown by the **visible physical condition of your saucer.** It doesn't have a bar — it deteriorates. Four discrete, swappable visual states at health thresholds. Discrete (not continuous mesh deformation) because it's cheap: toggling pre-made elements (bent antenna, cracked dome, smoke emitter, dead lights) rather than simulating damage.

**Design each state around escalating SILHOUETTE + BRIGHTNESS change**, so health reads at distance (shape/brightness) with fine detail (cracks, smoke) as the close-up read.

| State | Threshold (tune) | Appearance |
|---|---|---|
| **Pristine** | ~100–75% | Clean hull, fully lit, vivid color, all lights steady. |
| **Lightly damaged** | ~75–50% | A few dead lights, minor scorch, color slightly dimmed. "Fine" at distance, "scuffed" up close. |
| **Heavily damaged** | ~50–25% | Bent antenna, cracked dome, some lights blinking, visible dimming, thin smoke wisp. Silhouette starts changing; clearly "hurt" at distance. |
| **Critical** | ~25–0% | Heavy smoke, sparking/flickering, dome dark/shattered, listing/wobbling flight, color barely lit. Reads "about to die" from anywhere. |

- **Critical state doubles as the low-health juice cue** (see `JUICE_SPEC.md` §4.6 / §5) — the smoke, flicker, and wobble are both HUD and feedback. One feature, two rents.
- States must change **silhouette and overall brightness**, not just fine surface detail, so an enemy (and you) can read approximate health from across the arena. Cracks/bent-antenna detail is the reward for a close look; the broad "broken and dim" read must work at distance.

### 2.1 Precise self-health readout (minimal, paired with the states)
The four states are **mood-accurate but number-vague** — they don't tell you "one more hit or not." In attrition combat that exact call matters. So pair the diegetic states with **one minimal precise readout** of your own exact health:
- A small unobtrusive element — e.g. a thin rim indicator on your own saucer, or a small pip near screen-center / under your ship.
- Kept subtle so it doesn't clutter the frame; it's there for the commit-or-retreat decision, while the damage states carry the feeling.
- This is the one concession away from pure diegesis, and it's deliberate: felt state + precise number, each doing what it's best at.

---

## 3. LOADOUT — HARDPOINT VISIBILITY (diegetic)

Your carried weapon and defensive item are shown as **distinct visible hardpoints mounted on the saucer** — you can see what a ship is carrying by looking at it. This is the most ambitious part of the HUD and is staged (see §3.3) because full execution is expensive.

### 3.1 Representation
- **Offensive weapon** and **defensive item** each appear as a distinct mounted part on the hull.
- **Silhouette-first:** each item's part is a distinct *shape* (stubby missile pod vs long thin sniper barrel vs cluster of drone bays), readable by silhouette the way abductables are. Shape over fine detail — keeps it cheap and on-style.
- **Glowing hardpoints:** the mounted part is emissive (consistent with the world's emissive language), so it pops as a bright shape against the hull and reads at a glance.
- **Mirrored layout matching the controls:** offensive mounts on one side/position, defensive on the mirrored side — echoing right-bumper=offensive, left-bumper=defensive. The item's position on the ship maps to the button that fires it. Real clarity win.

### 3.2 The scope cost (why it's staged)
There are **5 offensive + 6 defensive items** = up to 11 distinct mounted parts, each needing to read clearly on **5 saucer models**, at distance, in the minimal style. That's the expense. Mitigations: silhouette-first shapes, glow to pop, and the staging below.

### 3.3 Staging — prove it on your own ship first
Build in value order; do NOT attempt all 11 items × 5 ships × all-distances × all-viewers as the first pass (that's the time-sink):
1. **First:** your OWN weapon and defense as distinct glowing hardpoints on your OWN ship, readable from your own camera. High value, bounded scope. Get it feeling good.
2. **Then, if working:** extend to enemy-readable hardpoints (seeing an opponent's loadout by looking at them — a real tactical layer).
- A cheaper enemy-read fallback if full readability is too costly: enemies read broad *category* or just "armed/not," while you see your own in full detail.

---

## 4. ENEMY HEALTH — ON-DAMAGE FLOATING BAR

Enemy health is shown by a **precise health bar that appears above the enemy saucer only while it is taking damage**, then fades out.

- **Appears on damage, hides otherwise** — keeps the frame clean when not fighting; gives the exact read precisely when it's relevant (you're shooting them, deciding whether to commit to the kill).
- **Precise** (a real bar), because the commit-or-retreat decision on an enemy needs the number, and their diegetic damage-states may not read exactly at distance.
- Complements the enemy's own damage-state appearance: the damage states give the ambient "that one's hurt" read across the arena; the floating bar gives the exact value the moment you engage.
- Bar styling: minimal, readable, ideally tinted or marked with the enemy's player color so in a multi-enemy fight you know whose bar it is.

---

## 5. MATCH META — MINIMAL OVERLAY

Information with no natural home on the ship lives in a small, clean screen overlay:
- Score / kills, time remaining, who's alive (player-color markers).
- Kept minimal and out of the way — glanced at between engagements, not during them.
- Do NOT force this onto the saucer; diegesis is for personal vitals, not match state.

---

## 6. READABILITY FALLBACK (the one place pure diegesis can bite)

On-ship info can become unreadable exactly when needed if the saucer is small on screen or occluded by cover.
- Mitigate with the minimal precise self-health element (§2.1) always readable near the ship/center, and/or by keeping the camera close enough that your own saucer is never too small to read its damage state.
- Flagged so Claude Code plans the fallback rather than discovering the failure in a fight behind cover.

---

## 7. SUMMARY

| Info | Method | Where |
|---|---|---|
| Your health (felt) | Four diegetic damage states (silhouette + brightness escalation) | On your ship |
| Your health (precise) | Minimal readout | On/near your ship |
| Your loadout | Glowing mirrored hardpoints (control-matched) | On your ship |
| Enemy health (ambient) | Their damage states | On their ship |
| Enemy health (precise) | Floating bar, on-damage only, player-color tinted | Above their ship |
| Match meta | Minimal overlay | Screen corner |

The through-line: **the ship is the HUD** — its condition is health, its mounted shapes are loadout — with minimal overlays only where felt information isn't precise enough (self exact-health) or has no home on the ship (enemy precise health, match meta).

---

## 8. OPEN

1. Exact health thresholds for the four damage states — tune.
2. Form of the precise self-health readout (rim indicator vs center pip vs under-ship) — pick and test against the small-saucer fallback.
3. Hardpoint art scope — how far to push §3.3 staging; whether enemies read full item or category.
4. Whether damage states need to be authored per saucer model or can share a modular damage-overlay system across all five (modular is cheaper — bent antenna / crack / smoke / dead-lights as reusable attachable elements).
5. Enemy floating bar: fade timing, and behavior when multiple enemies are damaged at once.
6. Low-spec: damage-state smoke/particles coordinate with `JUICE_SPEC.md` and `PHYSICS_SPEC.md` Layer 3 caps.
