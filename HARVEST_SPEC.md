# HARVEST_SPEC.md — THE HARVEST (the new game mode)

> **Status: BUILT — H0 through H9 all executed 2026-08-10** (branch `harvest`,
> tags `h0-no-refill` → `h9-shell`; the H0–H5 loop cleared its playtest gate
> same day, H6–H9 await Mike's next flight). Every ruling below came out of one
> long design conversation with Mike on 2026-08-10. Build order lives in
> `docs/HARVEST_PLAN.md`; per-step notes in `docs/HANDOFF.md`.
>
> **⚑ THIS SUPERSEDES THE DEATHMATCH.** Timed-deathmatch-highest-kills-wins
> (the 2026-07-24 pivot ruling, ROADMAP 3.4) is **REMOVED COMPLETELY** — user
> ruling 2026-08-10, not kept as a selectable mode. The whole deathmatch game is
> preserved at tag **`deathmatch-v1`** on `main`; see §16.
>
> **⚑ ASSUMPTIONS ARE MARKED.** Mike's closing instruction was *"anything I didn't
> answer just make assumptions for now, I'll correct you later if it matters."*
> Everything tagged **〔ASSUMED〕** is a choice made under that licence — it has no
> user ruling behind it and may be overturned cheaply. Everything tagged
> **〔RULED〕** came from Mike directly.

---

## 0. Why this exists

The deathmatch was thin, and Mike named the symptom exactly: *"when I kill the
other UFOs I think okay, now what? When the game starts I think kill the other
UFOs — why?"*

The diagnosis is one step further back. **Abduction — the richest system in the
game — was purely instrumental.** You abducted to get ammo, you used ammo to get
kills, and kills were the only terminal goal. One terminal goal always produces
"okay, now what", because there is nothing to trade off against. Every decision
collapsed into *does this help me shoot that saucer*.

The Harvest flips which system is the point. Abduction becomes the objective;
combat becomes the best means to it. Nothing that was built gets thrown away.

---

## 1. THE LOOP

**Abduct specimens → carry them in your hold → deliver them to the mothership to
bank them.** Everyone can see how loaded you are. Being knocked down drops your
entire hold on the ground for anyone to take.

That is the whole game. Kills are how you take other people's cargo and slow
them down. The reason to fight is that the saucer over there is holding six cows
you want.

---

## 2. CARGO 〔RULED〕

- Abducted **humans / livestock** no longer heal on pickup. They ride in a
  **cargo hold** and score nothing until banked.
- **Hold cap ~6.** The cap is what forces the bank run — you cannot hoard
  indefinitely, so "bank at 3 or push for 6" is a live decision every ~20s.
- **All cargo is worth 1** 〔RULED — Mike declined the graded livestock-1/human-2
  option〕. The scientist (§8) is the one exception.
- **Vehicles are NOT cargo.** The category split is unchanged and needs no
  re-plumbing: military vehicle → offensive item · civilian vehicle → defensive
  item · humans/livestock → cargo (was: health).

### 2.1 The hull tell 〔RULED〕
Cargo reads **on the hull**, brightening/accumulating with each specimen — the
same channel as the damage states, per the ship-is-the-HUD principle. Everyone
can see who is fat from across the map, which is what makes hunting a carrier a
decision rather than a guess.

**A HUD cargo counter exists as well** 〔RULED — Mike explicitly reversed the
earlier "no new HUD panel" proposal: *"for now, add a HUD counting your cargo"*〕.

---

## 3. THE BANK — THE ROVING MOTHERSHIP 〔RULED〕

**One shared mothership** 〔taken as decided — Mike said "the mothership",
singular, throughout〕. Shared is load-bearing: a single bank everyone must visit
is the best source of emergent conflict in the design. It creates predictable
traffic, interception points, and reasons for paths to cross without scripting.
Per-player banks would delete all of it.

### 3.1 It is the cancelled orbital-strike weapon 〔RULED〕
Mike's call: *"for the moving mothership node use the already existing weapon,
mothership orbital strike. We can cancel the weapon and use the visuals."*

**The Mothership Strike item is CANCELLED and becomes the bank.** This is not
just economy — it is the thing that makes the bank legible. A beam-from-above
could otherwise mean "someone is banking" *and* "you are being struck", which is
exactly the ambiguity the whole colour system exists to prevent.

`scripts/mothership_strike.gd` is the donor: it already builds the column
(additive sheath + hot core + ground ring), rides the terrain, runs a positional
hum, and reaches 140u up so it reads "from orbit" at any camera angle.

Side effect: the offensive item pool drops from seven to six.

### 3.2 It drifts, and it is above the top of the screen 〔RULED〕
Mike: *"the mothership will not be infected by the terrain because it is up above
the top of the screen."*

Consequences, all good:
- **No body, so nothing to collide with or path around.** The drift is
  unconstrained; the terrain cannot interfere.
- **What you fly into is the beam column**, at any altitude.
- **The beam is the compass.** A shaft of light visible over terrain from
  anywhere on the map means there is never a waypoint marker or an off-screen
  arrow. You navigate to a pillar of light.

Drift path: a slow lissajous over the arena's bounds at fixed altitude
〔ASSUMED〕 — deterministic, no pathing, no collision, reads organic.

**...and the column stands on the LAND** 〔RULED 2026-08-10〕. Mike: *"the
mothership beam is altered by landscape. For example, if it hits a building, it
goes up on the building; even the edges, which would naturally go down around the
sides of the building, are elevated up off the ground. It looks unnatural."*
Correct — the base came from a single downward raycast at the column's centre, so
any solid it crossed jacked the whole 12 u disc up to that roof, ring and all,
and the light stopped at the rooftop instead of pouring down past it.

The base is sampled from the **arena's own `ground_height`**, which describes
terrain and knows nothing about props, at the centre **and eight points around
the rim, taking the lowest**. A beam is a shaft of light: it reaches the deepest
ground it touches and buildings stand *inside* it. Sinking a hand's width into a
rise is invisible; floating a body-length over flat ground was the complaint.

### 3.3 Uploading 〔RULED〕
Mike: *"flying into it should start a gradual process of uploading your cargo and
you should see the humans fly out of your ship up the beam off the screen one at
a time until you're fully unloaded."*

- One specimen leaves per `bank_upload_interval`, visibly, riding the beam up and
  off-screen.
- **This makes the exposure self-scaling** — six cargo takes three times as long
  as two, so the greedy player is committed exactly proportionally longer. That
  risk curve comes free from the animation.
- **Interruptible and partial** 〔ASSUMED, but strongly implied by "one at a
  time"〕: fly out of the column at four uploaded and you keep the other two.
  This is the drama — bail with a partial score, or hold the beam and eat the
  damage.
- **Cargo cannot be STOLEN at the bank**, only interrupted by damage/leaving. If
  a run could be swiped at the mothership the loop would never close and greed
  would never be rewarded.

### 3.4 Beam colour
Neutral — **not** an identity colour 〔ASSUMED; the identity-colour system is
retired, see §10〕. The bank belongs to everyone.

---

## 4. HEALTH 〔RULED〕

**Banking is the ONLY source of health.** Mike ruled this explicitly and
re-affirmed it after being warned about the risk. Banking converts cargo to score
*and* heals, scaled to how many specimens you dropped off.

This means:
- Health comes from **completing the loop**, not from a snack in a field.
- **The wounded are forced into the most predictable place on the map.** Being
  hurt makes you legible. That is a feature.
- A sip keeps you alive; a feast wins the match.

⚠ **`heal-per-specimen` is now the single most important number in the game**,
because it is the only tap. It is the first dial to reach for if the mode feels
punishing.

⚠ **Known risk, accepted by Mike:** being hurt *and* empty-handed is the worst
state in the game and lasts 30–60 seconds. The hedge I proposed (a small sip on
abduction, the real heal at the bank) was **declined**. If playtest hates it,
that hedge is one number.

---

## 5. DEATH — THE NOTCHED HEALTH BAR 〔RULED〕

Mike's design: *"your life bar can have notches in it, say three notches so your
life bar's divided into four quarters. When you surpass each notch, your UFO
falters, crashes and drops its cargo and gets returned to a starting point. If
the fourth notch fails then you actually die."*

**Three notches, four segments.** Crossing a notch = a **falter**: the existing
tumble/crash plays, you drop your whole hold, and the mothership recovers you to
a spawn point. The fourth segment draining to zero = **real death, out of the
match.**

### 5.1 The notches already exist
`saucer_damage.gd` already ladders the four damage states at 0.75 / 0.50 / 0.25.
**Those ARE the notches.** The ship already visibly escalates at exactly these
points — this makes a built system *mean* something instead of only looking like
something.

**Implementation simplification:** `saucer_damage` should read
`health.notches_broken()` (0–3) directly rather than a health fraction. The four
states then map 1:1 to the four segments, and the ladder becomes correctly
one-way for free.

### 5.2 Broken notches stay broken 〔RULED via "the system we discussed"〕
**Max health shrinks by a quarter with each falter.** Banking heals only within
the bar you have left. Your ship never repairs.

- The match has an arc toward fragility — the endgame is a field of visibly
  wrecked saucers on their last quarter.
- Every falter costs cargo, time, position **and** permanent durability, so
  recovery is a real loss without being an ejection.
- The health bar visibly shrinking is a lives counter that needed no lives
  counter built.
- Without this rule, a well-fed player heals back above a notch, gets the quarter
  back for free, and becomes effectively unkillable.

### 5.3 Damage CLAMPS at a notch 〔RULED — "notches clamp for now"〕
A hit can never carry you past a notch. Health floors at the segment bottom and
the falter triggers there.

**Known consequence, flagged and accepted:** a single stray machine-gun round
delivered at 76% health triggers a full knockdown exactly as well as a sniper
shot would. The cheapest weapon finishes a segment as well as the most expensive
one. Net effect — big weapons are worth spending at the *top* of a segment where
there is a full quarter to chew through; chip damage is what you finish with.
Mike said **"for now"**; if the sniper feels robbed in playtest the fix is the
overflow rule (carry the overflow, but never cross two notches in one hit), which
is one number in `Tuning`.

**The final segment has no notch beneath it** and drains to zero normally. So you
can never be killed from more than a quarter of health — the killing blow always
lands inside the last segment, which is coherent with "very hard to die".

### 5.4 What a falter costs
| Lost | Kept |
|---|---|
| Your entire cargo hold | Your items (both slots, ammo intact) |
| A permanent quarter of max health | |
| Time + position (returned to a spawn point) | |

You return at the **top of your new, shorter bar** 〔ASSUMED〕. No arbitrary
"partial health" number to tune.

Items are kept 〔ASSUMED, proposed and unopposed〕 because losing hold *and*
weapons is a double punishment that kills comebacks. Cargo is what a falter
costs.

### 5.5 THE RECOVERY BEAM — how you come back 〔RULED 2026-08-10〕

Mike: *"the quarterly damage notch — when the ufo crashes to earth, it should not
respawn in a cut scene. The ufo should be regenerated by a mothership or
something and transported in a beam to the new respawn. It should seem like some
organic event is happening: the ufo took damage and crashed, but then within the
world, it is brought back to flying condition."*

The falter's ending was the one moment the game stopped explaining itself: the
hull tumbled, exploded, and a saucer switched on somewhere else in mid-air. **It
is a diegetic event now.** A mothership beam — the same shaft of light the bank
uses, in the recovering saucer's identity colour rather than the bank's neutral
white — stands on the recovery point; the hull forms at the top of it and rides
the light down to hover height.

**The cost of a falter did not change.** The arrival is carved OUT of
`respawn_delay`, not added to it: `recovery_beam_s` (1.5 s of the 3 s) is the
tail of the downtime that used to be dead air after the explosion. You are still
wrecked all the way down — out of `targets`, no beam, no guns — and control
returns at the bottom exactly where it always did.

Rivals are recovered the same way, deliberately: the column's colour says whose
saucer is about to be back in the match, and from across the arena that is
information worth having. The player's camera **cuts** to the top of the column
rather than lagging across the map to it (`chase_camera.snap_behind`, which
existed unused for exactly this).

---

## 6. WIN CONDITIONS 〔RULED〕

Two doors, both live:

1. **Fill the quota** — first to bank the target number ends the match.
2. **Wreck the field** — eliminate every rival (four knockdowns each).
3. *(Backstop)* **Clock expires** — most banked wins.

**Kills are no longer the score.** They remain tracked and remain a HUD callout;
they stop being the win.

### 6.1 The two doors are the same path, and that is intended
With elimination possible, killing a loaded rival dumps their hold *and* removes
a competitor — so every kill accelerates the quota door as well as the kill door.
The doors are not parallel strategies to balance against each other; **killing is
simply the fastest way to harvest.** Quota is how most matches will end;
"wrecked them all" is the rare total-domination flex. That is Carmageddon's
actual structure and it means the doors need no balancing pass.

### 6.2 The best thing the notch system does
**Killing a rival takes four knockdowns, and each one drops their hold.** Combat
pays out *incrementally* instead of all-or-nothing. This directly answers the
risk that players would rationally skip vehicles and weapons to just farm —
fighting is continuously profitable now, not a gamble on one payoff.

### 6.3 The risk to watch
Four knockdowns to eliminate someone is a lot inside a short match. Realistically
nobody gets eliminated most games, which makes the fatal fourth notch rare and
the wreck-the-field door near-unreachable. That may be fine — rarity is what
makes a flex win a flex. **If the fourth notch is never seen in playtest, that is
the signal to shorten the bar or lengthen the match.**

---

## 7. WHAT COMBAT NOW PAYS OUT 〔RULED〕

- **A falter dumps the victim's entire hold** at the crash site as re-abductable
  specimens.
- **Drops persist ~25s** 〔ASSUMED〕 with a loud tell. Permanent drops would silt
  the map up with free score and turn the late match into corpse-vacuuming;
  instant despawn would make kills feel hollow. A kill should create a brief,
  contested pile that both saucers race for — the scramble is the payoff, not the
  kill.
- **The swipe is unchanged** — it still steals only the one specimen in transit.
  Two theft tiers now: the swipe is a nibble, a knockdown is the hold.
- **Star mode's swipe-proofing is unchanged** and quietly becomes the bank-run
  item. No code change, a large promotion in importance.

---

## 8. THE SCIENTIST 〔RULED in shape, numbers ASSUMED〕

A high-value specimen at a lit facility. The balance thinking matters more than
the numbers, because there are four distinct ways it goes wrong:

**It is CARGO, NOT SCORE.** This is the single most important decision. Grabbing
it banks nothing — you still have to fly it home, visibly, while everyone knows
you have it. This one choice defuses most failure modes at once: it converts "who
was nearest when it spawned" (a coinflip, high salt) into "who survives the run
home" (a skill test with a minute of drama). It is an escort mission nobody had
to script. And it means **the player already winning cannot take it safely** —
that is the anti-snowball.

**Value pegged to roughly one hold.** The scientist is a maximum haul compressed
into one known point. Above that and the preceding minutes stop mattering; below
it and it is a curiosity nobody attends.

**It repeats, escalating.** A single spawn is a coinflip rolled once, and the
loser of it has no recourse. Three spawns with rising value give the match a
*pulse* — spread-out harvest, forced convergence, spread out again, final
contest — and the trailing player always has a next one to plan for.

**It is defended, with machinery that already exists.** A couple of shotgunners
at the facility. A careless grab costs health, so whoever commits arrives into
the fight weaker. It is also the Nevada-lab fiction Mike wanted.

**Its location is NOT telegraphed in advance.** Announce at spawn, vary the site.
The failure to expect in playtest is everyone parking at the facility 30 seconds
early while normal play stops; un-telegraphed, camping is a gamble instead of the
correct opening.

**Reading the balance:** if nobody breaks off harvesting to contest it, it is
underpriced. If matches consistently end within 30 seconds of a scientist
banking, it is overpriced. Both are visible in two or three playtests, both are
one number.

---

## 9. HUD 〔RULED〕

Kills come off. Four numbers go on:

| Reading | Why |
|---|---|
| **Cargo held** (4/6) | the greed decision |
| **Banked / quota** (12/20) | the score |
| **Rivals remaining** | load-bearing the moment wreck-the-field is a win door |
| **Clock** | unchanged |

Plus the **notched health bar** — the existing slim top bar gains three notch
marks and visibly shortens as segments are lost.

Cargo also reads on the hull (§2.1), and **the match leader carries a marker on
the hull** 〔ASSUMED — proposed and unopposed〕: a beacon or hotter lights, so the
last 90 seconds has a focus.

---

## 10. COLOUR — WEAPONS OWN IT NOW 〔RULED〕

**⚑ THE ONE-IDENTITY-COLOUR-PER-COMBATANT RULING (2026-07-27) IS RETIRED.**
Mike: *"we're abandoning the idea of each UFO having its own color. I'd rather use
color to signify specific items — each weapon will have its own color."*

**The reframe:** in a deathmatch, colour should answer *who*. In an objective
game, colour should answer *what*. The arena now has to spend colour on dropped
cargo, the bank beam, the scientist, the leader and loaded rivals — and incoming
fire is more useful telling you whether to dodge or eat it than telling you who
sent it.

**Saucer identity is parked, not resolved** 〔RULED: *"don't worry about UFO
identity for now, it's not a huge issue"*〕. Saucers may keep a small accent on
the lights or go fully uniform; either is acceptable until Mike revisits.

### 10.1 The table — one source of truth, three consumers
The colour lives once in `ArtPipeline` and is read by the **projectile FX**, the
**HUD item icon**, and the **hull splatch**. Never re-declared per weapon.

**Offensive**

| Item | Colour |
|---|---|
| Torpedo | Red |
| Laser (machine gun) | Green |
| Sniper | Purple |
| Shotgun / scatter | Rainbow — multicoloured pellets, reads as a category not a hue |
| Area blast / radial | Yellow |

**Defensive**

| Item | Colour + form |
|---|---|
| Shield | Blue |
| Turbo (star mode) | Star form · **gold/white** 〔ASSUMED〕 |
| Cloak | Clear, dotted outline · **white** 〔ASSUMED〕 |
| Mine | Black with red |
| EMP | Electrical circle · **cyan/white-hot** 〔ASSUMED〕 |

〔ASSUMPTION NOTE〕 Mike described turbo, cloak and EMP by *form* rather than
colour. At HUD size in peripheral vision **colour reads and silhouette does
not**, and his stated goal is peripheral recognition — so each has been given a
colour with the form as the secondary read. "Electrical" EMP would also have
collided with shield blue; hence cyan/white-hot against a deep blue shield.

### 10.2 The HUD icons
The existing ammo display (one icon per charge, hollow when spent) takes the
weapon colour: **filled = solid weapon colour, spent = hollow outline in the same
colour.**

### 10.3 The hull splatch changes owner
The "you are being attacked" burst was built on the *attacker's* identity colour.
It now takes the **weapon's** colour. Position still says where it came from;
colour now says what hit you — arguably the more useful of the two. This is a
required change, not an optional one.

### 10.4 Projectiles must read against ANY background
World colour is expected to change and vary between arenas 〔RULED: *"the world
color is going to change and vary too, so no worries about existing art specs"*〕,
so a weapon colour cannot be tuned against one sky.

**Every projectile gets a white-hot core with the weapon colour as the
surrounding glow and trail.** The core guarantees it reads on a light world; the
hue guarantees it is identifiable on a dark one. This replaces per-palette
projectile tuning.

The existing art specs (`ART_DIRECTION_SPEC.md`,
`ART_DIRECTION_SPEC_BLUE_WORLD.md`) are **in flux and are not a constraint on
this pass.**

---

## 11. WEAPON CHANGES 〔RULED〕

### 11.1 Torpedo rework
1. **One projectile per trigger pull** (was two — the TNG pairs behaviour).
2. **Ammo raised to 3.**
3. **Exactly one of the three is the lesser missile, in a random position.**
   Shuffle, not a per-shot roll — a pickup is never a dud overall, but you never
   know which pull gives you the weak one.

The lesser missile is the **slow/indirect** homing type 〔ASSUMED〕 — a worse
missile, not a blank. A shot that does nothing would read as a bug rather than a
gamble.

Naming: **"Torpedo"** is the canonical name 〔ASSUMED〕; "missile" and "photon
torpedo" are used interchangeably across the current docs.

### 11.2 Drones SIDELINED 〔RULED〕
Mike: *"drones are sidelined for now. I don't like the current iteration of them
and I'm not sure what to do."*

**Sidelined, NOT deleted** — treat exactly like hull variety: keep
`drone.gd` / `drone_swarm.gd` intact behind a one-line diversion so a single
`Tuning` flag restores them. Remove from `OFFENSIVE_POOL`.

### 11.3 The resulting roster
With the mothership cancelled (§3.1) and drones sidelined, a clean **5 / 5**:

- **Offensive:** Torpedo · Laser · Sniper · Shotgun · Area blast
- **Defensive:** Shield · Turbo · Cloak · Mine · EMP

### 11.4 THE REFILL MECHANIC IS REMOVED 〔RULED 2026-08-10〕

Mike: *"if you have any ammo left, and you pick up a new item, it defaults to
refilling the same item you currently have. I don't want this. It should not
abduct a new object if you still have a current weapon. And every new abducted
vehicle it's a random weapon. We're abandoning the 'refill your current item by
abducting before reaching empty' mechanic."*

**This kills the refill half of the 2026-08-01 random-yield economy and restores
the full-slot lock**, while keeping the random roll:

- **An occupied slot is a locked slot.** The beam does not pick up a vehicle of
  that category at all while you hold an item of it — regardless of remaining
  ammo. The vehicle stays parked.
- **An empty slot takes a RANDOM item** of the vehicle's category. Unchanged.
- **There is no topping-up.** You spend an item to empty, then you take what the
  roll gives you.

This makes the item economy a clean single rule: **empty your slot to reroll it.**
The hoard-and-stay-stocked half of the fork is gone; what remains is spend-and-
gamble, which was always the more interesting half. It also removes the odd
incentive to fly over vehicles you did not need.

Supersedes: the ⚠ ON TRIAL refill experiment (2026-08-01), which Mike had
himself flagged as *"a temporary test, we may change the ammo system again"* —
this is that change. The full-slot lock's original rationale returns intact:
never destroy loot for nothing.

### 11.4a THE MAGAZINES ARE PER ITEM 〔RULED 2026-08-10, second pass〕

Mike, in full: *"torpedos 3 · machine gun 100 · sniper 1 · shotgun 2 · area blast
2 · shield 1 · turbo 1 · cloak 2 · mine 1 · emp 1."*

| Offensive | rounds | | Defensive | deploys |
|---|---|---|---|---|
| Torpedo | **3** | | Shield | **1** |
| Machine gun | **100** | | Turbo | **1** |
| Sniper | **1** | | Cloak | **2** |
| Shotgun (scatter) | **2** | | Mine | **1** |
| Area blast (radial) | **2** | | EMP | **1** |

**This retires the 2026-08-01 "every item carries ≥2 ammo" floor**, and with it
the flat `item_defensive_charges`. Ammo is how an item is **priced** now: the
five that swing a fight outright — shield, turbo, mine, EMP and the sniper — are
**one use**, and the ones you spend to stay in a scrap carry more.

It also does not slow the economy down, because of §11.4: an empty slot is the
only slot that takes a roll, so a one-shot item is simultaneously the **fastest
reroll you can buy**. The two rules were written a fortnight apart and turn out
to be the same rule from two ends.

**One map, both slots.** `Tuning.item_full_ammo(id)` now answers for defensive
ids as well as offensive ones, and the grant (`item_slots` / `rival_slots`) and
the HUD's pip denominator both read it — a retune can never desync them.
`item_defensive_charges` survives only as the fallback for the three sidelined
defensives (§11.3), so un-sidelining them changes nothing else.

### 11.5 Why Shield and Turbo both exist
Mike raised this directly — Mario Kart merges them, and he wants two.

**They defend two different resources.** Mario Kart merges them because a race
has only one resource: your position. The Harvest has two, and they are lost
independently.

- **Shield protects the SHIP.** Reactive, used when you are already engaged.
  **Massively promoted by the notch system** — health never comes back above a
  broken notch, so *preventing* damage is the only way to keep your bar long.
  It needed no buff; it needed a world where damage is permanent.
- **Turbo protects the CARGO.** Proactive — break away, or close on a carrier.
  Already swipe-proof, which is exactly the cargo half.

Neither needs a mechanical change. What was missing was a *reason* for both, and
the loop supplies it. The whole defensive slot now reads as five answers to one
question — *how do I get my cargo home?*: survive it (Shield), outrun it (Turbo),
avoid it (Cloak), deny the pursuer (Mine), disable the pursuer (EMP). Nothing
overlaps.

---

## 12. RIVAL AI — THE REAL COST 〔RULED: Mike will resource it〕

Rivals must **harvest**, not just fight: seek specimens, fill a hold, judge when
to bank, defend a run, and read other saucers' cargo to prioritise loaded
targets.

**This is the largest single cost in the direction and the one that decides
whether the mode works.** If rivals harvest badly the mode collapses into "ignore
them, farm in peace" and is *thinner* than the deathmatch. Everything else in
this spec is a tuning pass; this is a build.

**Build it LAST**, after the loop is proven with rivals as dumb as they are
today. That way the loop gets judged before the expensive part gets built.

---

## 13. EXPLICITLY UNCHANGED

Everything here stays exactly as it is. The blast radius of this pivot is
contained:

- Twin-stick controls, facing-is-aim, the invisible LOS-gated assist layer.
- The `targets` / `ufo_targets` two-group contract.
- The two-slot item economy (RB offensive / LB defensive, empty = nothing) and
  the **random** roll into an empty slot. *(The REFILL half is removed — §11.4.)*
- The category split (military → offensive · civilian → defensive · humans and
  livestock → cargo, formerly health).
- **Plentiful, evenly-spread abductables.** Scarcity comes from the hold cap and
  the bank run, not from a dry map. A dry map makes the losing player's position
  hopeless; a bank run makes the *winning* player vulnerable — much better, and
  it does not fight the 2026-07-24 playtest ruling.
- The abduction swipe, its dive-under, and star mode's swipe-proofing.
- The chase camera and the sniper's zoom exception.
- Ram damage, the damage-state geometry, `saucer_flair` light ownership.
- The engine travel sound, the SFX bank, `sfx.gd`'s no-audio-files architecture.
- The menu → arena select → match → results shell.

---

## 14. PARKED — NOT REJECTED

| Thing | Status |
|---|---|
| **Mission wrapper** (parameterised matches: quota, rivals, arena, rule flips) | Shelved 2026-08-10. The Nevada-night mission is a *mission file*, not a mode — same engine, different parameters. Defer until the loop is proven. |
| **Ground threats** (tanks that shoot back) | Shelved. When it returns it is **opt-in per mission only, never in versus** — that contains the legibility cost of reopening the 2026-07-27 cut. |
| **Saucer identity colour** | Parked (§10). |
| **Drones** | Sidelined (§11.2). |
| **Hull variety** | Still sidelined from before. |

---

## 15. FIRST-GUESS NUMBERS 〔ALL ASSUMED〕

**None of these are user-approved.** They go in `Tuning.gd` + `docs/NUMBERS.md`
and get tuned by playtest.

| Number | Proposed | Note |
|---|---|---|
| `cargo_hold_cap` | 6 | |
| `harvest_quota` | 20 | **ratio to hold cap is the load-bearing one** — see below |
| `match_time` | **180** 〔RULED to be longer; the value is assumed〕 | Was 120s (2026-08-01 "2-minute rounds"); Mike approved a longer match on 2026-08-10 — *"ya u cn make the match time longer"* — because 120s cannot fit ~3.5 bank runs. 180 is the first guess; tune against how long a full harvest→bank cycle actually takes once H5 is playable. |
| `bank_upload_interval` | 0.5 s per specimen | 6 cargo ≈ 3s exposed |
| `bank_heal_per_specimen` | 12 hp | on a 150 pool: a sip = 12, a feast = 72 (~half a bar). **The most important dial in the game.** |
| `bank_drift_speed` | slow | must be crossable; a bank you can never reach is a broken loop |
| `cargo_drop_lifetime` | 25 s | |
| `notch_count` | 3 notches / 4 segments | thresholds at 0.75 / 0.50 / 0.25 of ORIGINAL max |
| `scientist_spawns` | 3 | at ~25% / 55% / 85% of match time |
| `scientist_values` | 3 / 5 / 7 | escalating; total ≈ 75% of quota if you take all three |
| `item_missile_rounds` | 3 | was 2 |
| `missile_salvo` | 1 | was 2 |

⚠ **The hold-cap : quota ratio is load-bearing.** A full hold at 6 against a
quota of 20 is nearly a third of the win — so stealing one is worth a fight.
Widen that gap (say a 3-cap hold against a 40 quota) and players will *rationally
stop fighting each other*, which would be a strange outcome for a game called UFO
vs UFO.

---

## 16. THE REVERT PATH

**The complete deathmatch game is preserved at tag `deathmatch-v1`** (commit
`25a7f6a` — Phases 0–6 plus 7.1–7.5, pushed to the private remote).

To go back to the game as it was on 2026-08-10, before any Harvest work:

```
git checkout main          # main is untouched — the deathmatch game
```

or to inspect the exact snapshot:

```
git checkout deathmatch-v1
```

**All Harvest work happens on the `harvest` branch.** `main` is not to be merged
into until Mike has played the new mode and said so.

---

## 17. OPEN QUESTIONS FOR MIKE

Non-blocking — assumptions are in place for all of them, per his instruction.

1. **The torpedo "dud"** — confirmed as the *lesser missile*, not a genuine
   misfire? (§11.1)
2. **Turbo / cloak / EMP colours** — assumed gold-white / white / cyan. (§10.1)
3. **Does the shotgunner yield cargo when abducted?** Assumed yes, worth 1.
4. **Saucer identity colour** — parked; needs a call before the art pass. (§10)

*(Closed 2026-08-10: **`match_time` may be longer** — the 120s round is no longer
a constraint. §15.)*
