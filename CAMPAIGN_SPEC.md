# CAMPAIGN_SPEC.md — the 12 missions, and what comes back after them

**Status: CONVERSATION / ONE RULING LANDED (2026-08-10).** Still not a spec, still
changes no code. `HARVEST_SPEC.md` remains the design authority. But §7's first
question — the one everything else hung on — **has been answered by Mike: the
campaign is the ON-RAMP, not the product.** §1.1 works through what that costs and
what it buys, and the rest of the document has been re-pointed at it.

This is Claude's opening position on Mike's question:

> *"how do i structure the mission after mission plan? what keeps a player coming
> back through the whole 12 mission campaign? what keeps the 40 year old whose been
> playing this game off and on for 20 years coming back to play again at the end of
> the day"*

It is written to be **disagreed with in specifics**. The parts most likely to be
wrong are flagged as such. §7 is the list of things only Mike can answer.

The relevant existing position is HARVEST_SPEC §14's shelf table:

> **Mission wrapper** (parameterised matches: quota, rivals, arena, rule flips) —
> Shelved 2026-08-10. The Nevada-night mission is a *mission file*, not a mode —
> same engine, different parameters. Defer until the loop is proven.

That architecture is right and this document assumes it. A mission is a data file.
Twelve missions is twelve data files and one wrapper, or it is scope creep.

---

## 1. The claim this whole document rests on

**A campaign is not what brings the 40-year-old back.**

Nobody reopens a game after twenty years because they remember mission 7. They come
back because a four-minute session still feels good in the hands, and because there
is a number they can beat tonight.

The twenty-year returners — Micro Machines, Mario Kart 64, Carmageddon, Rocket
League, Tetris — are all the same shape: **a loop, a score, and a couch.** Where a
campaign exists at all, it was the thing you did once to learn the controls and see
the tracks. It is the on-ramp. It is not the road.

So the question splits in two, and they want different answers:

| | Job | Length | Success looks like |
|---|---|---|---|
| **The campaign** | Teach the verbs, tour the arenas, hand the player off | ~3–4 hours, played once | The player finishes it wanting to keep flying |
| **The return loop** | Be worth fifteen minutes at the end of a day, forever | Endless | A personal best they can't stop poking at |

The risk of building only the first: **a game with a defined end.** You finish
mission 12 and the software is over. That is the failure mode this document exists
to avoid, and it is a real one — it is what happens by default if the campaign is
where all the design attention goes.

~~**⚠ Most likely to be wrong:** the strength of this claim.~~ **RULED 2026-08-10,
Mike: "campaign is on ramp."** The claim stands. The alternative reading — a
campaign-shaped game content with a defined end — is closed.

## 1.1 What the ruling costs, and what it buys

An on-ramp is a different object from a product, and five things follow immediately.
These are consequences, not new proposals:

**1. The campaign must be walk-around-able.** An on-ramp nobody can bypass is a
gate. Free play, every arena, and the daily run are available from the menu on
first boot. A returning player who already knows how to fly never has to prove it
again, and a player who bounces off mission 4 has lost access to nothing. This
answers §7 Q3 as a consequence rather than a preference — see §4's unlock paragraph,
which is now mostly deleted.

**2. Twelve is now under real pressure.** An on-ramp should be **as short as it can
be while still doing its job**, because every mission past the teaching is time spent
away from the thing the player is being on-ramped *to*. Twelve missions of a
five-minute loop is an hour-plus of curriculum for a game whose whole pitch is
pick-up-and-play. This does not overrule the twelve — §7 Q2 stays open and it is
Mike's number — but the burden has flipped: each mission now has to justify existing,
rather than the cut having to justify itself.

**3. Act 3 changes job entirely.** It was reading as a difficulty climax. Under the
ruling it is a **showroom**: every flip in missions 9–12 is a parameter free play
exposes, and the mission exists to show the player that parameter is fun so they go
turn it on themselves. That reframes what makes a good flip — not "hardest" but
"most likely to be re-enabled voluntarily."

**4. Mission 12 is a door, not a finale.** It should not end on a victory screen and
a credits roll. It should end by handing over the sandbox and today's run — literally
the next screen. A campaign that ends *well* is a campaign that failed at being an
on-ramp, because the player felt finished.

**5. The success metric is no longer completion.** Nobody needs to finish this. The
question a playtest asks is *"is this player now flying well, and do they want to
keep flying?"* — which can be true at mission 5. It should be abandonable at any
point with no ceremony and no "are you sure".

**And one thing it does not change:** the campaign still has to be good. An on-ramp
that is boring is a worse first impression than no campaign at all, because it is the
first three hours anybody spends with the game. "It's only the on-ramp" is not a
licence to under-build it — it is a constraint on its *length and its ambition*, not
on its quality.

## 2. The one structural rule

**Each mission is the Harvest loop plus exactly one new idea. Never two.**

The loop never changes across all twelve: abduct into the hold, fly it home, bank it
for score and health. That constancy is the point — it is what makes the game
learnable, and it is "simplicity is the product" applied to structure rather than to
features.

What escalates is the **pressure on the loop**: how many rivals, how hostile the
arena, how tight the quota, which single rule is flipped.

A mission that introduces two things teaches neither. If a mission below looks like
it is carrying two ideas, that is a bug in this draft, not a licence.

## 3. The twelve — a first pass

Three acts of four. Every entry is *loop + one thing*. Numbers are placeholders for
argument, not proposals for `Tuning`.

### Act 1 — the verbs (1–4)

No rule flips at all. Just escalating company.

| # | The one new idea | Shape |
|---|---|---|
| 1 | **The loop exists** | Empty arena, no rivals, quota ~10. Fly, hover, bank. Teaches: the beam is automatic, and banking is the heal |
| 2 | **Someone else wants it** | One rival. Teaches the swipe — theirs first, then yours |
| 3 | **The hold is a liability** | Three rivals, quota ~20. Teaches the cap of 6, and that a full hold makes you the most interesting thing on the map |
| 4 | **Damage is permanent** | Tight quota, hot map, first falter engineered to be near-unavoidable. Teaches the notch, the spill, the permanently shorter bar |

**Mission 4 is the most important mission in the game.** A player who has not
understood that health only comes from banking, and that a falter costs a quarter of
the bar forever, has not understood the Harvest. Everything after it is tourism if
this one doesn't land. It should be authored last and playtested hardest.

### Act 2 — the pressure (5–8)

Introduce systems that already exist, one at a time.

| # | The one new idea | Shape |
|---|---|---|
| 5 | **The scientist** | The escort run with everybody watching. HARVEST_SPEC §7's "escort mission nobody had to script" is already this — the mission just guarantees you meet it |
| 6 | **The arena fights you** | The Crucible. Tight cover, sniper lanes, nowhere safe to cross |
| 7 | **A different win door** | Time-up / most-banked instead of quota. A genuinely different brain: bank early and often vs. hoard for one big run |
| 8 | **You are the prey** | Five rivals, cargo-weighted hunting at full strength, you are the one everyone is flying at |

### Act 3 — the flips (9–12)

Now invert things. One flip per mission, and each flip is a parameter the free-play
sandbox also exposes.

**Post-ruling (§1.1.3), this act is a showroom.** Its job is not to be the hard part
— it is to make the player want to switch these on themselves afterwards. Pick flips
by *"would they re-enable this voluntarily?"*, not by *"is this the hardest?"*

| # | The flip | What it changes |
|---|---|---|
| 9 | **Hold cap 3** | Twice the runs, twice the exposure. Turns the game into commuting under fire |
| 10 | **The bank moves differently** | Roves at double speed, or two banks alternating. Attacks the routine that has formed by now |
| 11 | **One slot only** | Offensive *or* defensive, chosen at the briefing. The only choice the campaign ever offers the player (see §4) |
| 12 | **All of it** | Quota ~30, best arena, full roster. Not a boss — the loop at full temperature. **Ends on a door, not a finale** (§1.1.4): the screen after it is the sandbox and today's run, not credits |

**⚠ Weakest section.** Act 3's flips are guesses. The right flips are the ones that
emerge from playing the sandbox and noticing which parameter changes the game most.
Do not author these until the wrapper exists and has been played with.

## 4. What the campaign must never become

These are all the same mistake wearing different hats, and PROJECT_BRIEF §5 already
cut the original: Carmageddon's credit/repair/upgrade economy.

- **No XP, no unlock tree, no currency.** Not even a cosmetic one.
- **No loadout selection before a match.** The item economy is the tractor beam and
  the empty slot (HARVEST_SPEC §11.4); a pre-match picker deletes it. Mission 11's
  one-slot choice is the single deliberate exception and should be treated as
  suspicious even so.
- **No narrative dependency between missions.** Missions are replayable in any order
  once seen. A player who forgets mission 6 has lost nothing.
- **No cutscenes.**
- **No difficulty that only means bigger numbers.** Rival *count* and rival *skill*
  are the two honest dials.

~~**Unlocks are access, never power.** Finishing a mission opens arenas, rival counts
and rule flips *for free play*.~~ **Cut by the on-ramp ruling (§1.1.1): nothing is
locked at all.** Everything is on the menu from first boot. An on-ramp you are forced
onto is a gate, and a returning player must never have to re-earn a map they played
in 2029.

What survives of the idea is the principle it was protecting: **progression is never
power.** Every saucer in every match remains identical — already the ruling for
hulls, and now the ruling for the campaign too. There is simply nothing left for the
campaign to hand out except the *knowledge of how to fly*, which is the correct
answer and the cheapest one to build.

### Par, not stars

Each mission stores a **personal best** (time-to-quota, or banked-at-time-up) against
bronze/silver/gold pars. That is the per-mission replay hook, and it costs a save
field and a line on the results screen.

It must never buy anything. The moment gold unlocks a weapon, §4's whole list is back.

### Story, cheaply

One **briefing screen** per mission — four lines of alien bureaucracy about quota —
and the existing results screen re-read as a performance review. That is enough to
make twelve missions feel like a career. It costs no build time and no player time,
and it can be deleted without touching a system.

## 5. What actually earns the return

In order of value per unit of work.

### 5.1 The seeded run

> **Expanded into its own document: `DAILY_RUN_SPEC.md` (2026-08-10)**, after Mike
> named the daily-dated variant as the one worth talking about. That document
> supersedes this section on every detail — particularly the per-stream RNG
> requirement, which this section is naive about. What follows is the summary.

**One arena, one seed, a fixed rival roster, five minutes, one number.**

#### What a seed is

Everything the game randomises — which item you roll into an empty slot, where the
abductables regenerate, where the bank starts its drift, which rivals you draw and
where they spawn — comes out of a random number generator. A **seed** is the single
number that generator starts from. Same seed in, *the exact same sequence of
"random" events out, every time.*

So a seeded run is: **the same five minutes, offered to everyone, replayable
identically.** Not a level someone designed — a rolled-up arrangement of the game
that happens to be interesting, frozen so it can be compared.

#### What it actually looks like to play

A menu item next to FREE PLAY. Press it and you get:

```
        HARVEST RUN — 2026-08-11
        Kansas · 4 rivals · 5:00

        YOUR BEST TODAY      14 banked
        YOUR BEST EVER       21 banked   (2026-07-30)

              [ FLY ]
```

Five minutes, the timer runs out, you see your number against your best. Then you
press it again, because this time you know where the bank drifts.

That last sentence is the entire mechanism. In free play, a bad roll is bad luck and
you shrug. In a seeded run **there is no luck to blame** — everybody flying today's
run got the same map, the same spawns, the same rivals, the same item rolls. The
difference between 14 and 21 is entirely you. That is what makes it impossible to
stop poking at.

#### Why it's the cheapest thing in this document

It is a seeded RNG and a save field. No new arena, no new weapon, no new AI, no
server, no account, no backend. Godot's `RandomNumberGenerator` already takes a seed;
the work is routing the systems that currently call global random through one seeded
instance, and storing a best per date in `SaveData`.

The catch is that routing: **anything still using unseeded random breaks the
guarantee**, and a run that isn't actually identical is worse than no run at all,
because the score board becomes a lie. That's a real audit across the spawners, the
item roll and the rival director — not a hard one, but not nothing either.

The 40-year-old with twenty minutes after the kids are down plays **this**, forever.
Not mission 7.

If exactly one thing from this document gets built, it should be this.

**Variants, if it lands:** a weekly run on a harder configuration; a run seeded from
a code you can type in and hand to a friend ("try 4417"); a personal-best ghost.
All of them are the same machinery with a different seed source. None of them are
needed for the first version.

### 5.2 Persistent bests in free play

Most banked in five minutes, per arena, per rival count. Cheap. Turns every casual
session into a comparison with the last one.

### 5.3 Local versus

The Micro Machines answer, and honestly the real twenty-year answer.

**Flagged as expensive, not proposed.** Split-screen doubles the scene render on
hardware chosen for having no GPU, which is a direct collision with PERFORMANCE.md
and with the potato-spec directive. It needs its own investigation and its own
verdict; it must not be smuggled in as part of a campaign decision. But if it is ever
affordable it outweighs everything else in this document combined.

### 5.4 The thing that isn't a feature

**The skill has to live in the hands.** The circle-strafe bank run, reading a swipe
before it lands, spending the sniper's two seconds. That is what a body still
remembers in 2046.

Which is the real argument against everything in §4: anything that lets a player win
by having *unlocked* more rather than by *flying* better is subtracting from the
twenty-year value, no matter how good it looks on a feature list.

## 6. Suggested order of work — do not author twelve missions

Twelve mission files is a lot of authoring against a wrapper that doesn't exist and a
curriculum nobody has flown.

**The on-ramp ruling reorders this.** The campaign no longer blocks anything: it is
not the product, it gates nothing (§1.1.1), and the daily run does not depend on it.
So the daily moves up, and the campaign waits for a wrapper it can be cheap on.

1. **The seeded daily run** (`DAILY_RUN_SPEC.md`). Independent of all of this,
   depends only on the approved Harvest loop, and it is the product now. Its own §10
   still has it queued behind the unplayed playtest batch — `human.gd`'s crowd is one
   of the systems its seeding pass touches, so doing it before that verdict means
   doing it twice.
2. **The wrapper.** A mission file (quota, rivals, arena, time limit, one flip) plus
   the loader. Small, and every later question needs it.
3. **Three missions: 1, 4 and 7.** These test the three claims the curriculum
   actually makes — that the loop teaches itself, that the falter lands, and that an
   alternate win door is a different game. If those three play, the rest is
   authoring. If they don't, the structure was wrong and nine files got saved.
4. **Everything else**, after a playtest verdict on the above — and with §1.1.2's
   pressure on the count applied by then, "everything else" may be five missions
   rather than nine.

Note the overlap with ONBOARDING_SPEC.md: **missions 1–3 and the 7.6 coach are the
same job done twice.** Whichever way they reconcile, it should be one teaching
system, not two — and the coach already exists and is sitting unplayed in the queue.
That reconciliation is a prerequisite for Act 1, not a detail of it.

## 7. The questions only Mike can answer

1. ~~**Is the campaign the product, or the on-ramp?**~~ **ANSWERED 2026-08-10 —
   the ON-RAMP.** Consequences worked through in §1.1.
2. ~~**Why twelve?**~~ **Still open, and now the live one.** Under the ruling an
   on-ramp wants to be as short as it can be while doing its job (§1.1.2). Is twelve
   a felt length, an arena multiple, or a round number? If it's a round number, the
   honest answer is probably eight — Act 1 and Act 2 do the teaching, and Act 3 is a
   showroom that could be two missions instead of four.
3. ~~**Does the campaign gate free play at all?**~~ **ANSWERED as a consequence
   (§1.1.1) — nothing is locked.** Flag it if that reads wrong; it deleted most of
   §4's unlock paragraph.
4. **Is a per-mission personal best interesting to you,** or is it clutter on a game
   whose whole pitch is pick-up-and-play? Note it competes with the daily's board now
   — two scoreboards for a player who may only want one.
5. **Does the seeded run appeal at all?** (§5.1.) It is the load-bearing
   recommendation here, and it is the one a lot of people bounce off — some players
   find a fixed daily compulsive and some find it homework.
6. **Split-screen: worth an investigation, or dead on performance?** (§5.3.)
7. **Does the campaign reconcile with the 7.6 coach, or replace it?** The ruling
   sharpens this one rather than settling it: if the campaign IS the on-ramp, then
   the campaign is onboarding, and there cannot be two onboarding systems. Either
   missions 1–3 absorb the coach, or the coach stays and missions 1–3 are redundant
   with it. The coach already exists and is sitting unplayed in the queue, which
   argues for flying it before authoring anything that duplicates it.

## 8. Status of this document

Not a spec. Not in the authority chain. Not referenced from CLAUDE.md, and no entry
in DECISIONS.md — because nothing has been decided. If and when this gets argued into
a shape Mike approves, it earns those things then.
