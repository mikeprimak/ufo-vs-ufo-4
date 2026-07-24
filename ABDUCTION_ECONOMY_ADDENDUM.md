# ABDUCTION ECONOMY — ADDENDUM

> **Purpose:** amends `ABDUCTION_ECONOMY_SPEC_V2.md` with the abduction swipe mechanic and item interactions arising from `WEAPONS_SPEC.md`. Read alongside both.

---

## 1. BEAM TRAVEL TIME (clarification / amendment)

The beam captures at **full flight speed** — no slowdown, no hovering — as originally specced. This addendum clarifies what happens after capture:

- Capture into the beam is **instant**.
- Travel from capture point **up into the saucer takes ~1 second**.
- During that second the item is **in transit and vulnerable**.

This one-second window is not incidental. It is the foundation of the game's signature mechanic (§2) and should be treated as a load-bearing value, not a cosmetic animation length.

---

## 2. THE ABDUCTION SWIPE

**The signature mechanic of the game.** Full specification in `WEAPONS_SPEC.md` §4. Summarised here for economy context:

- An enemy saucer flying into the space of a **mid-abduction** saucer **steals the in-transit item**.
- Swipe only succeeds if the **thief is not itself abducting**. If both are abducting, it resolves as a normal UFO collision.
- **Immediate re-swipes are allowed.** No immunity window.
- **All yield types are stealable** — health, offensive, defensive.
- The thief's saucer **dives beneath the victim and rises on the far side** — a brief automatic animation, not player-controlled, existing to make the theft readable at speed.

### Economic consequences

1. **Abduction is now a vulnerable act.** The economy previously carried risk only through *location* (see `ABDUCTION_ECONOMY_SPEC_V2.md` — weight/speed tiers were cut in favour of locational risk). The swipe adds a second risk axis: **proximity to enemies at the moment of capture.**

2. **Contested loot is genuinely contested.** Arriving first at a cluster no longer guarantees the yield.

3. **Beam radius gains strategic weight.** A wide beam pulls more objects simultaneously, meaning more items in transit, meaning more available to steal. This makes the Mothership (slow/tanky/huge beam) a *tempting target* rather than merely a durable one — a useful counterweight to its durability.

4. **Farming has a new cost.** Diegetic slow regeneration already made repeated farming of one area expensive in time. The swipe makes it expensive in risk.

5. **Health theft is permitted and intended.** Stealing a health pickup from a low-health opponent is a legitimate and dramatic play.

---

## 3. DECOY INTERACTION — SUPERSEDED

> **[SUPERSEDED 2026-07-24, user call]** Decoys no longer interact with abductables at all (no fake abductions — see `WEAPONS_SPEC.md` §3.6 amendment). This section and its open question are moot; kept for the record.

The Decoy defensive item (`WEAPONS_SPEC.md` §3.6) ~~mimics~~ mimicked abduction behaviour:

- The decoy flies an autonomous patrol and **plays the full abduction animation** over abductable objects.
- **It does not consume them.** Objects it "abducts" **disappear for a few seconds, then return** to the arena.
- This sells the illusion without stripping the economy or interfering with regeneration timing.

**Open question:** can a decoy's fake abduction be swiped? Recommended **no** — a swipe returning nothing would be a confusing dead end, and the decoy already generates value by wasting attention. If it *can* be swiped and returns nothing, that is a stronger deception but risks reading as a bug.

---

## 4. BEAM JAMMER — CUT

> **[RESOLVED 2026-07-24, user call]** Cut (`WEAPONS_SPEC.md` §3.7). Kept for the record.

Was held as a candidate. If committed, it would have been the only item attacking the **economy layer** rather than the player:

- Disables abduction beams of nearby saucers for a few seconds.
- Denies the yield rather than the health.
- Strongly thematic and without competitor equivalent.

Economy note: a jam during a contested crater fight would be extremely powerful. Duration and radius need conservative starting values.

---

## 5. OPEN

1. ~~Whether decoy abductions are swipeable (§3).~~ **[MOOT 2026-07-24]** — decoys no longer abduct.
2. Whether the ~1s transit time varies by object type or by character beam-strength stat. Current assumption: **uniform**, per the "one tier, simplicity" principle.
3. Whether a swiped item shows any feedback to the victim beyond the visual/audio cue — e.g. a brief HUD flash.
4. Interaction of the swipe with the Shield/Deflector — does a shielded saucer resist being swiped? Recommended **no**; the shield is a projectile defence, not a collision defence.
