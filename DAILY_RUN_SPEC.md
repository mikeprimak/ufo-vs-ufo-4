# DAILY_RUN_SPEC.md — the seeded daily run

**Status: CONVERSATION / FOURTH PASS (2026-08-11 — §12 global leaderboard added at
Mike's request, reversing §9's rejection; §13 run recording and ghosts; **Steam
confirmed as the shipping platform**, which settles §12.1).** Not approved, not in the
authority chain, no code changed. `HARVEST_SPEC.md` remains the design authority.
This expands `CAMPAIGN_SPEC.md` §5.1 after Mike named the daily-dated variant as the
one worth talking about, and it goes deeper than that section because the idea's
whole viability lives in details that section waved at.

**2026-08-10, Mike: "campaign is on ramp."** So this is the product — the thing the
campaign delivers players to, and the thing they come back to for years. That raises
the stakes on everything below without changing a word of it.

**The pitch in one line:** every day, the game rolls one arrangement of itself —
same arena, same spawns, same rivals, same item order for everybody — and you get
five minutes and a number.

---

## 1. Why this and not a campaign mission

The player in the question is *off and on for twenty years*. That player does not
have a save file to return to, does not remember where they were, and has fifteen
minutes. A campaign asks them to resume. A daily run asks them nothing — it is the
same size every time, it is new today, and it is over before they'd have finished
reading a mission briefing.

And it removes the excuse. In free play, a bad item roll is bad luck and you shrug.
In a seeded run **there is no luck to blame** — everyone flying today got the same
world. The gap between 14 banked and 21 banked is entirely the pilot. That is the
thing people can't leave alone.

## 2. The rule that makes it honest

**The seed fixes the WORLD, not the MATCH.**

This is the part most people get wrong when they first reach for "deterministic
replay", so it is stated up front as a limit, not a caveat:

You cannot replay a fight identically. The moment the player turns left instead of
right, every rival reacts differently, every fight happens somewhere else, and the
run diverges — and no amount of seeding fixes that, because *the player is the
unseeded input.*

That is fine. It is not what fairness needs. Fairness needs everybody to have been
handed **the same world in the same state**: the same map, the same specimens in the
same places, the same rivals, the same bank path, the same item rolls in the same
order. What each pilot then does with it is the entire point of the scoreboard.

So the design target is **reproducible arrangement**, not deterministic simulation.
Deterministic simulation is a much harder problem (floating-point physics, frame
timing, AI ordering) and this feature does not need it and should never chase it.

## 3. Three buckets of randomness

Everything the game currently randomises falls into exactly one of these, and the
bucket decides the treatment.

### WORLD — seeded, must be identical for everyone

The arrangement the pilot is handed. Decided before or independently of play.

- Arena layout where a builder randomises it (scatter, decor placement, contour)
- Abductable spawn spots and their initial population
- The rival roster: which rivals, what stats, where they start
- The bank's drift path
- Scientist spawn sites and their timing
- The **order** the item rolls will come out in (see REACTIVE below)

### NOISE — never seeded, leave exactly as it is

Per-event jitter that exists to stop things looking mechanical. Seeding it buys
nothing (it diverges the instant play diverges) and costs a lot of plumbing.

- Weapon spread: machine gun, scatter, shotgunner, missile wobble
- Every cosmetic random: `sfx.gd`, `ufo_engine.gd` accents, `saucer_flair.gd`,
  hit FX, damage decals, abductee voice line pick, crowd walk directions
- Anything under `tests/`

### REACTIVE — seeded, but the trap is here

Randomness that fires *when the player does something*. The item roll into an empty
slot is the whole category and the whole problem.

If everything shares one global RNG, then **how many times each system has drawn**
changes the sequence — so a pilot who fires more bullets (each drawing a spread
value) gets different item rolls than one who fires fewer. The seed guarantee is
silently dead and the board is a lie.

**The fix is per-stream RNGs.** One `RandomNumberGenerator` instance per system, each
seeded from the day seed by a fixed offset:

```gdscript
# illustrative, not a proposal for its final home
var rng_items      := RandomNumberGenerator.new()
var rng_spawns     := RandomNumberGenerator.new()
var rng_rivals     := RandomNumberGenerator.new()
var rng_arena      := RandomNumberGenerator.new()

rng_items.seed  = day_seed ^ 0x1111
rng_spawns.seed = day_seed ^ 0x2222
# …
```

Now the Nth item roll of the day is the same for everybody regardless of what else
happened, because nothing else draws from that stream. Two pilots who empty an
offensive slot for the third time both get the third offensive item on the list.

**This is the single load-bearing implementation decision in the document.** A single
global seeded RNG looks like it works, passes a casual test, and is wrong.

## 4. How big is the audit, really

Grepping `randi|randf|pick_random|shuffle|RandomNumberGenerator|randomize` across
`**/*.gd` today: **309 occurrences in 39 files.**

That number is alarming and mostly irrelevant. The distribution:

| Where | Hits | Bucket |
|---|---|---|
| `sfx.gd` | 94 | NOISE — untouched |
| Arena builders (sector51 34, nevada 21, farmland 18, crucible 12, kansas 5) | 90 | WORLD — needs the arena stream |
| `rival_ufo.gd`, `rival_gun.gd`, `rival_missile_launcher.gd` | 16 | split: roster/spawn = WORLD, aim jitter = NOISE |
| `human.gd`, `district_regen.gd`, `scientist_director.gd`, `shotgunner.gd` | 16 | WORLD — spawn placement and timing |
| `tractor_beam.gd` | 5 | **REACTIVE — the item roll, the one that matters most** |
| Weapons, FX, engine, flair, menus, tests | ~88 | NOISE — untouched |

So the real work is: **the arena builders, the spawners, the rival director, and the
item roll.** Call it four streams and a focused pass through five arena scripts. Not
trivial, not a rewrite, and every line of it is mechanical.

**Verification is not optional.** Two runs of the same seed with a scripted input
(or no input at all) must produce byte-identical world state at t=0 and identical
spawn/roll sequences over the clock. Without a probe asserting that, this feature
rots the first time someone adds a `randf()` to a spawner — and it rots *silently*,
which is the worst property a scoreboard can have. `tests/daily_probe.tscn`, in the
style of `shell_probe.tscn`.

## 5. Deriving the day's seed

```gdscript
var d := Time.get_date_dict_from_system(true)   # true = UTC
var day_seed := d.year * 10000 + d.month * 100 + d.day
```

UTC, not local — so the run rolls over at the same instant everywhere and two people
comparing numbers are never a day apart. Local time is the small friendly choice that
breaks the only thing the feature is for.

The date is also the run's name: **HARVEST RUN — 2026-08-11.** Human-readable,
reproducible from nothing, and it needs no storage.

### 5.1 It is global — and it needs no server to be global

This is the good part, and it is worth being precise about because it is easy to
assume it requires infrastructure it does not.

**Yes: you and someone in Tokyo fly the identical run.** Same arena, same specimens
in the same places, same rivals in the same spawns, same bank drift, same item order.
And tomorrow it is a different world, for both of you, at the same instant.

Nothing coordinates that. There is no server handing out the day's map. Both machines
compute `20260811` from the calendar and derive the same world from it, offline, in a
few microseconds. **The two copies agree because arithmetic agrees.** That is the
whole trick, and it means the "everyone in the world plays the same run" property is
free — it survives having no backend, no account, no internet connection, and the
studio shutting down in fifteen years.

**What is NOT global is the scoreboard.** As specced there is nowhere for your 21 and
Tokyo's 23 to meet. The shared *world* is in the build; the shared *comparison* is
out-of-band — a forum thread, a Discord, a screenshot, a streamer saying "today's is
brutal." That sounds like a shortfall and mostly isn't: **Wordle had no leaderboard
either.** It had a shared daily puzzle and a paste-able result, and the comparison
happened everywhere except inside the game. The daily run is the same shape.

The in-game half of that is one small feature — a **copy-to-clipboard result string**
on the results screen:

```
HARVEST RUN 2026-08-11 · Kansas · 4 rivals
21 banked · 2 falters · attempt 3
```

Cheap, offline, and it is the entire distribution mechanism. Without it the shared
world exists and nobody can easily talk about it. **⚠ Open** whether it ships in v1
(§11).

### 5.2 The version trap

**A seed only reproduces a world within one build of the game.** Retune spawn
density, change an arena, add an item, and seed `20260811` produces a *different*
world on v1.3 than it did on v1.2. Two players comparing numbers across a patch are
comparing nothing, and neither of them will notice.

This is a real trap and it has a cheap answer: **stamp the build alongside the date**
— `HARVEST RUN 2026-08-11 · v1.2` — on the screen, in the save record, and in the
share string. Scores are comparable within a build stamp and not across one.

What NOT to do is fold the version into the seed. It looks like the tidy fix and it
breaks the property this whole feature exists for: two players on different builds
would get different worlds *silently*, which is worse than getting the same world and
being told the comparison is stale.

Corollary for later: once the daily is live, **a balance patch invalidates history.**
That is an argument for keeping the daily's inputs — spawn tables, item roll, arena
geometry — stable once shipped, and for doing the four-part retune and the crowd
verdict *before* this feature exists rather than after (§10).

## 6. What the day rolls

The seed picks the configuration too, not just the contents. Rotating on the day
seed:

| Parameter | Range |
|---|---|
| Arena | any unlocked arena |
| Rivals | 2–5 |
| Duration | fixed at 5:00 — **do not vary this** |
| Win door | most banked at time-up, always |

Duration and win door stay fixed on purpose. The run's value is that it is *the same
size every day* — a known, small, repeatable commitment. A day that takes twelve
minutes is a day the tired player skips.

**⚠ Open:** whether the daily should ever roll a §3-style rule flip (hold cap 3, fast
bank). It would keep the variety alive over months. It also means some days are
weird days, and a weird day on a five-minute run with one score is just a bad day.
Lean toward: no flips in v1, revisit after a month of playing it.

## 7. Scoring, retries, and the thing that must not become homework

**Unlimited retries.** Play today's run as many times as you like; the board keeps
your best.

The one-attempt version creates more tension and is correct for a game with a global
leaderboard to police. This game has no backend and no accounts (§9), so there is
nobody to keep honest, and one-attempt would purely mean the tired player gets one
bad run and closes the game. Unlimited retries *is* the compulsion loop: the second
attempt is the good one, because now you know where the bank drifts.

Tracked in `SaveData`:

- best banked for today
- all-time best on any daily, with its date
- best-ever first attempt — **optional, and possibly the more interesting number**,
  since a cold read of an unseen world is the real skill

### No streaks. No punishment for the off years.

The player in the question plays *off and on for twenty years*. Every retention
mechanism that punishes absence is aimed at somebody else and will actively repel
this one:

- **No streak counter.** A broken streak is a reason to stop opening the game.
- **No "you missed 4 runs".**
- **No rewards, unlocks or currency for playing daily.** (Also just the
  PROJECT_BRIEF §5 guardrail again.)
- **Past days stay playable.** There is no server, so nothing expires — offer the
  last ~30 dates in a list. Coming back after two years should present a shelf of
  runs to try, not a monument to what was missed.

That last one costs nothing and is the whole thesis of this document made concrete.

## 8. The screen

```
        HARVEST RUN — 2026-08-11              v1.2
        Kansas · 4 rivals · 5:00

        TODAY'S BEST         14 banked
        ALL-TIME BEST        21 banked   (2026-07-30)

              [ FLY ]

        ‹ earlier runs
```

Build stamp top-right per §5.2. The results screen gains one extra affordance:
**[ COPY RESULT ]**, which puts §5.1's share string on the clipboard.

One screen, one button, everything the player needs in six lines. It reuses the
existing match, the existing results screen and the existing menu shell.

## 9. Rejected, and why

- ~~**Online leaderboards.**~~ **UN-REJECTED 2026-08-11, Mike: "I wanted to add a
  global leaderboard."** Worked through in §12. The objections were real (running
  cost, moderation, unfixable cheating) and none of them are disqualifying; §12 is
  written around minimising each.
- **Daily rewards / login bonuses / unlockables.** PROJECT_BRIEF §5.
- **Notifications or reminders.** Wrong game, wrong player.
- **Varying the run length.** §6.
- **Deterministic full-match replay.** §2 — a much harder problem this feature does
  not need.

## 10. Where it sits in the build order

It does not depend on the campaign, the mission wrapper, or the level-map parser. It
depends only on the Harvest loop, which exists and is approved.

It should still wait behind the playtest queue — 7.6 onboarding, the four-part
retune, and THE CROWD are all unplayed, and `human.gd`'s crowd is one of the systems
the seeding pass touches, so doing this first means doing it twice.

Rough shape when it comes up: the four RNG streams and the probe first (that's the
risky half and it's testable headless), then the seed derivation and config roll,
then the save fields, then the screen.

## 11. Questions for Mike

1. **Retries: unlimited, as recommended?** Or does one-attempt-a-day appeal more
   than the argument in §7 allows for?
2. **Is "best first attempt" a number worth showing,** or is that two scoreboards
   where the game wants one?
3. **Should the daily roll rule flips** once there are rule flips to roll? (§6.)
4. **Five minutes — right size?** It is a guess anchored on nothing but the shape of
   a tired evening.
5. **Does the copy-to-clipboard share string ship in v1?** (§5.1.) It is the only
   thing that turns "everyone flew the same run" from a fact into a conversation, and
   it is maybe an hour of work — but it is also the first thing in this game that
   assumes the player has somewhere to paste it.
6. ~~**Does the daily need the campaign at all?**~~ **ANSWERED 2026-08-10, Mike:
   "campaign is on ramp."** The daily is the return loop; the campaign is the thing
   that delivers players to it. This document no longer waits on `CAMPAIGN_SPEC.md`
   for anything, and the build order there (§6) now puts the daily first.
7. ~~**Is the game shipping on Steam?**~~ **ANSWERED 2026-08-11: YES.** §12.1 is the
   path; §12.2 survives only as the web-demo footnote (§12.1a).
8. **Global board, friends board, or both?** (§12.6.) And does the board rank *best
   attempt* or *first attempt*? (§12.7 — they are different games.)
9. **Is the local ghost of your own best run worth building on its own** (§13.7), ahead
   of any leaderboard? It needs no backend and it is the highest-value offline thing
   in either document after the daily itself.

---

## 12. The global leaderboard

**Added 2026-08-11 at Mike's request, reversing §9.** Structure: pick a backend
(§12.1–12.3), decide what a score even means (§12.7), accept a cheating posture
(§12.4), and design a board that doesn't demoralise the player this whole document
was written for (§12.6).

### 12.1 The decision that determines everything: Steam or not

> ✅ **ANSWERED 2026-08-11 — the game ships on Steam.** This section is the plan.
> §12.2 is no longer a fork; it survives only as §12.1a's web-demo footnote.

**If the game ships on Steam, use Steam Leaderboards and stop reading §12.2.**

It is not close. Steam gives you, for free and forever:

| Problem | Steam's answer |
|---|---|
| Server + hosting | Valve's, no running cost, no uptime on you |
| Player identity | The Steam account. No signup, no login screen, no password reset |
| Display names | Steam persona names — **already moderated by Valve** |
| Friends board | Built in, one API flag. The most-used board in practice |
| GDPR / data deletion | Valve's problem, not a solo dev's |
| Shutdown risk | Outlives the studio |
| Cost | £0 |

Against that, a self-hosted board is months of accumulated small obligations. The
only reasons to build one anyway: the game ships off-Steam (itch, GOG, console), or
you want one board spanning stores.

**Godot 4 access is via GodotSteam** (GDExtension). Flagging it against the
CLAUDE.md plugin guardrail explicitly, because that rule requires it:

- **Why:** the only practical route to the Steamworks API from GDScript; the
  alternative is writing a GDExtension binding yourself.
- **Low-spec-safe:** yes — it is an API binding, no rendering, no per-frame cost.
- **License:** MIT, and Steamworks itself is free for shipping partners. Clean for
  commercial release.
- **Cost if it goes wrong:** the leaderboard silently degrades to local-only. That is
  the correct failure mode and §12.5 makes it explicit.

The API surface you need is small — find-or-create a board, upload, download a slice:

```gdscript
# illustrative
Steam.findOrCreateLeaderboard(board_name, Steam.LEADERBOARD_SORT_METHOD_DESCENDING,
                                          Steam.LEADERBOARD_DISPLAY_TYPE_NUMERIC)
Steam.uploadLeaderboardScore(banked, true, [falters, attempts])   # keep-best
Steam.downloadLeaderboardEntries(1, 10, Steam.LEADERBOARD_DATA_REQUEST_GLOBAL)
Steam.downloadLeaderboardEntries(-4, 5, Steam.LEADERBOARD_DATA_REQUEST_GLOBAL_AROUND_USER)
Steam.downloadLeaderboardEntries(0, 0,  Steam.LEADERBOARD_DATA_REQUEST_FRIENDS)
```

**⚠ Verify before committing to the daily shape:** a *daily* board means one
leaderboard per day — 365 a year, created at runtime via find-or-create. Steam
supports runtime creation, but there is a cap on how many leaderboards an app may
have, and I do not know the current number with enough confidence to design against
it. Check it in the Steamworks docs first. If the cap bites, the fallback is a
**rolling set**: one board per day-of-year (365 fixed boards, reused annually and
cleared), or a single all-time board plus a small window of dated ones.

### 12.1a What confirming Steam settles, and the one thing it breaks

**Settled, at no cost:** hosting · identity · moderated display names · the friends
board · GDPR · **and tape hosting** (§13.3's leaderboard-attached UGC is a Steamworks
feature, so §13 loses its storage problem too). Three separate parts of this document
stop needing a backend at the same moment.

**Also now available and NOT proposed:** Steam Cloud (would sync `SaveData` across
machines — plausible later, not part of this) and achievements (a different
conversation entirely, and one that runs straight at PROJECT_BRIEF §5).

**Newly required, and it is real work:** GodotSteam must be wired into the **export
pipeline**, not just the project — the GDExtension binaries ship per platform, and
`v1.0`'s export step (ROADMAP 7.7) grows accordingly. Steamworks also needs a partner
account and an App ID before any of this can be tested end-to-end; dev testing against
Spacewar (App ID 480) is the usual stopgap and is fine for D5's plumbing.

**The one thing it breaks: the HTML5 demo has no leaderboard.** ROADMAP 7.7 ships a
web demo, and a browser build cannot reach the Steamworks API. Do not solve this by
standing up a parallel backend for the demo — that reintroduces every §9 cost for the
audience least likely to sustain it. The demo gets the daily run with **local bests
only**, which still works completely (§5.1: the shared world needs no server, so a
demo player is genuinely flying the same run as everyone else — they just can't see
the board). If the demo ever needs a board, that is its own decision.

### 12.2 If not Steam: the three routes

> Superseded by the 2026-08-11 answer for the shipping build. Kept because the
> question could reopen for a console port or a non-Steam storefront, and because
> the Supabase table below is the reference schema if it ever does.

In increasing order of work and control.

**(a) A Godot-specific leaderboard service.** SilentWolf and LootLocker both do
exactly this and both have free tiers. Drop-in, days not weeks. The cost is a
third-party dependency holding your players' scores, a free tier that can change, and
a shutdown risk you don't control. Fine for a first release; check current pricing and
terms yourself, as those move.

**(b) A general BaaS** — Supabase (Postgres + REST, generous free tier) or PlayFab.
More work than (a), much more control, and Supabase in particular is a good fit
because a leaderboard is *one table*:

```sql
create table daily_scores (
  day        int    not null,          -- 20260811
  build      text   not null,          -- '1.2'  (§5.2 — keying on this is mandatory)
  player_id  uuid   not null,
  name       text   not null,
  banked     int    not null,
  falters    int    not null,
  attempts   int    not null,
  created_at timestamptz default now(),
  primary key (day, build, player_id)
);
create index on daily_scores (day, build, banked desc);
```

Upsert on conflict keeping the higher `banked`, and the read is one indexed query.

**(c) Roll it yourself** — a small HTTP API on Fly.io / Railway / Cloudflare Workers
+ D1, over the same table. Genuinely about 200 lines. You own it completely, including
at 3am. Only worth it if (a) and (b) are both unacceptable.

**In every case the client side is the same:** `HTTPRequest`, a POST on results and a
GET on the daily screen, both fully async and both allowed to fail (§12.5).

### 12.3 Scale and cost — the reassuring part

One row per player per day. Ten thousand daily players is ten thousand rows a day,
~3.6M a year, a few hundred MB with indexes. That is *nothing* — inside the free tier
of essentially every option above, and trivially inside a £5/month box if not.

The cost of a leaderboard was never the compute. It is §12.4 and moderation.

### 12.4 Cheating: pick a posture, don't chase a solution

Be clear-eyed: **a global score board on an offline single-player run is
unwinnably cheatable.** The client computes the score and sends it. Anyone can send
whatever they like. Every mitigation below raises effort; none closes it.

Postures, cheapest first:

1. **Accept it.** The top ten becomes fiction if the game gets attention. Surprisingly
   viable *if the board people actually look at is the friends board* (§12.6).
2. **Sign the payload** (HMAC with a secret in the client). Stops the drive-by, falls
   to anyone who opens the binary. Worth the hour anyway.
3. **Plausibility validation server-side.** Reject the impossible: negative values,
   sub-duration submissions, more banked than any pilot could physically fly.
4. **Seed-bounded validation — this game's unfair advantage.** Because the world is
   reproducible from the day seed, the server can compute *from that seed alone* the
   total specimens that exist plus regeneration over five minutes, and therefore a
   hard ceiling on banked. Most games cannot bound a score this tightly; this one can,
   because the world is a pure function of the date. **This is the highest
   value-per-effort anti-cheat available here** and it exists purely as a side effect
   of the seeding work §3 already requires.
5. **Replay verification.** Submit the input stream, re-simulate, compare. The gold
   standard — and it requires the deterministic simulation §2 explicitly declines to
   build (fixed timestep, deterministic physics, no cross-platform float divergence).
   That is a large, genuinely hard project in Godot. **A leaderboard is the only thing
   that would justify reconsidering §2, and I still would not: the cost is enormous
   and posture 4 gets most of the benefit.**

**Recommendation: 2 + 3 + 4, and a moderation tool that lets you delete a row.** Then
stop. Time spent past that is time not spent on the game.

### 12.5 The rule that keeps the game offline-first

**The leaderboard is never in the critical path.** Every network call is async and
every failure is silent-to-cosmetic:

- No internet → the daily plays normally, the board area shows *"offline — scores
  saved locally"*, and submissions queue for the next successful launch.
- Board unreachable → same.
- Service discontinued in 2031 → the game is exactly what it is today, minus a panel.

This is not defensive coding, it is the design: §5.1's shared world needs no server,
so **the version of this game with a dead backend is still the whole game.** Never let
a leaderboard call block the FLY button, gate the results screen, or produce an error
dialog.

### 12.6 Designing the board for the player in the question

A global board has a failure mode aimed precisely at the returning 40-year-old: they
fly a decent run, look at the board, see **rank 41,206**, and learn that they are
nobody. That is the exact opposite of what §7's no-streaks section is protecting.

So the panel leads with the comparisons that flatter effort, and the global rank is
present but not the headline:

```
        HARVEST RUN — 2026-08-11              v1.2
        Kansas · 4 rivals · 5:00

        YOU              21 banked        top 12%
        FRIENDS          2nd of 7
        TODAY'S BEST     34 banked

              [ FLY ]        [ BOARD ]
```

Four principles:

- **Percentile, not rank.** "Top 12%" is a compliment; "41,206th" is a verdict. Same
  data.
- **Friends first if Steam is available.** A board of seven people you know beats a
  board of forty thousand you don't, it is the one people check daily, and it is
  socially cheat-resistant in a way no server-side check is.
- **Today's best is a target, not a ranking.** One number to chase, refreshed daily —
  and today's best being beatable-looking is what starts attempt two.
- **Nothing on the board is ever a punishment.** No decay, no demotion, no "you have
  fallen 400 places", no seasonal reset that erases you.

### 12.7 The question the board forces: best, or first?

§7 chose unlimited retries with the board keeping your best. That was uncontroversial
when the board was local. Globally it is a real design fork, because **"best of
unlimited attempts" ranks persistence, not piloting** — the top of the board will be
whoever ground the same five minutes forty times.

Three ways out:

| | What it ranks | Cost |
|---|---|---|
| **Best attempt** (as specced) | Persistence + skill | Simple. Top of board is a grind |
| **First attempt only** | Cold reading of an unseen world — arguably the truer skill | Brutal: one bad start and your day is over |
| **Both, two boards** | Both, honestly labelled | Two boards to build and explain |

**Recommendation: both, with FIRST ATTEMPT as the headline board and BEST as the
secondary.** First-attempt is the more interesting competition *and* it is the one
that respects the tired player's single evening run — they are on the main board with
everyone else without having to grind. Best-attempt then exists for the people who
want to grind, without their grinding setting the bar for anyone else. It costs one
extra column and one extra board.

### 12.8 Build order

Bolt-on, not foundational. Do it **after** the local daily is playing well:

1. Local daily complete and enjoyed (§10). Nothing here happens before that.
2. Answer §11 Q7 (Steam or not) — it selects §12.1 or §12.2.
3. Submit + read, async, offline-first (§12.5). Global board only, single board.
4. Percentile and friends panel (§12.6).
5. Anti-cheat postures 2–4 (§12.4) and a way to delete a row.
6. First-attempt board (§12.7) once there is enough traffic for two boards to make
   sense.

Steps 3 and 4 are the feature. Everything after is hardening, and none of it should
precede the game being fun offline.

---

## 13. Watching the leader's run

**Added 2026-08-11 at Mike's request.** Yes, this is buildable, and it is a much
smaller job than it sounds — provided it is built the right way, which is *not* the
way most people reach for first.

### 13.1 Two ways to record, and only one of them works here

**Input replay** — record the player's button presses, re-simulate the match on
playback. Tiny files (a few KB). It is how speedrun verification usually works.

**It is the wrong choice for this game, and §2 already explains why.** Re-simulating
requires the simulation to be deterministic: same inputs, same physics, same result,
on every machine and every build. This game's sim is not deterministic and §2 declines
to make it so. A replay that desyncs is not "slightly off" — the rivals make one
different decision three seconds in and the rest of the recording is a work of
fiction, showing a run that never happened while claiming to be evidence.

**The tape** — record where everything *was*, a few times a second, and on playback
just move things there. No simulation, no AI, no physics: a puppet show driven by
recorded transforms.

This is the right answer, and the reason is worth stating plainly: **a tape cannot
desync, because there is nothing running that could diverge.** It sidesteps the
hardest engineering problem in this document rather than solving it, and it keeps
§2's ruling intact.

### 13.2 What goes on the tape

Per sample, for every saucer: position, yaw, and a small flags/state byte (beam on,
boosting, cloaked, wrecked, cargo count). Plus a sparse event list stamped with a
time — fired weapon X, banked N, faltered, abducted, died.

Everything else is **re-derived on playback**, not recorded: engine audio, particles,
hull damage state, HUD, lighting, the crowd's idle wander. Those are all functions of
state the tape already carries, and recording them would multiply the file for no
gain.

**Sample rate 20 Hz, interpolated on playback.** Physics runs at 60; three-times
interpolation of a hovering saucer is visually indistinguishable, and it thirds the
file.

**Quantise.** Positions as 16-bit integers across the 440-unit play circle gives
~0.007 unit precision — far finer than anything visible. Yaw as 16-bit. Then delta
against the previous sample and compress the lot (`PackedByteArray.compress` with
zstd).

Rough size for a five-minute run with six saucers: raw is a couple of MB, and after
quantisation, delta and compression it should land in the **low hundreds of KB**.
That is a small image. Budget 500 KB and treat overrun as a bug.

Recording cost at runtime is a few hundred bytes a frame written to a buffer —
irrelevant against the potato-spec budget. Playback is *cheaper than the game*: no
AI, no physics, no collision.

### 13.3 Where the tapes live

**On Steam this is a solved, built-in feature.** Steam leaderboards support attaching
a file to a score entry — you write the tape to Remote Storage, share it, and attach
the returned handle to your entry; anyone reading the board can then download it.
Valve hosts it, free.

```gdscript
# illustrative — verify current GodotSteam signatures before relying on these
Steam.fileWrite("daily_20260811.tape", bytes)
Steam.fileShare("daily_20260811.tape")        # → UGC handle, async
Steam.attachLeaderboardUGC(leaderboard_handle, ugc_handle)
```

This is precisely the mechanism racing games use for ghost data, and it means on
Steam the hosting problem for this feature **does not exist**.

**Off Steam:** object storage (Supabase Storage, Cloudflare R2, S3), with one rule —
**only store tapes worth watching.** Top 10 per day, not everyone's. At 500 KB × 10 ×
365 that is under 2 GB a year, and pruning to the last 30 days keeps it near-free.
The client uploads its tape only when the server confirms the score placed.

### 13.4 The part that makes it more than a curiosity

Three things fall out of having tapes, in increasing order of value:

**1. Watch today's best.** A `[ WATCH ]` button on the daily screen. You fly your 21,
you see 34 at the top, you watch how they did it — and the answer is always a route
you didn't think of, on a map you both know intimately because you flew it an hour
ago. That last clause is what makes it work here and not in most games: **you are
watching a run through a world you personally know**, so you can actually read what
they did differently.

**2. Free camera.** Because the tape is state rather than inputs, playback can be
watched from anywhere — behind the leader, behind a rival they robbed, or overhead
watching the whole map. Input replay would give this too, but it is worth noting it
comes free.

**3. The ghost.** Fly today's run with the leader's saucer overlaid as a translucent
ghost on their recorded path. This is Mario Kart's time-trial ghost, and it is the
single strongest retention feature in this document after the daily itself — it turns
a solo five minutes into a race.

It is only possible **because the world is seeded.** Their path through the map is
meaningful in your run because it is the *same map with the same specimens in the same
places.* In an unseeded game a ghost is nonsense.

One honest caveat to state in-game: the ghost is a **path, not an opponent.** Their
rivals reacted to them; yours react to you. They banked specimens that are still
sitting there in your run. It is a route to learn from and a pace to chase, not a
fair head-to-head — and pretending otherwise would be a lie the player notices
within one run.

### 13.5 Tapes as anti-cheat — the bonus

§12.4 accepted that a fabricated score cannot be prevented. Tapes raise that bar
sharply and cheaply:

- **Require a tape for a top-100 entry to count.** Faking a number is editing an
  integer. Faking a plausible five-minute tape means producing a coherent flight path
  with matching bank events — vastly more work than most cheaters will do.
- **Machine-check the tape against the seed:** speeds within limits, positions inside
  the play circle, bank events at the bank's actual recorded position for that
  timestamp, banked total matching the claimed score. All computable from the day
  seed, all cheap.
- **Watch it.** A suspicious #1 is now a thing you can look at, which is a moderation
  tool no amount of server validation gives you.

This does not make the board honest. It makes cheating tedious, which in practice is
most of the way there for a game of this size.

### 13.6 The version trap, again

A tape is transforms, so it plays back without needing the original game logic — but
it is still only *correct* against the arena it was recorded in. Play a tape from v1.2
on v1.3 with a moved building and you watch a saucer glide through a wall.

**Store the build stamp on the tape and refuse to play a mismatch** (or play it with a
visible warning). Same rule as §5.2, same reason.

### 13.7 Build order

Strictly after §12, and after the local daily is enjoyed. But note the ordering
opportunity: **the recorder is worth building before the leaderboard**, because a
local ghost of *your own* best run is valuable on its own and requires no backend at
all. That is a genuinely good feature that ships offline.

1. Recorder + local playback. Watch your own last run.
2. Local ghost of your own best (§13.4.3) — offline, no server, high value.
3. Tape upload/download attached to the board (§13.3).
4. Watch today's best (§13.4.1), free camera (§13.4.2).
5. Ghost of the global leader.
6. Tape-gated top-100 validation (§13.5).

Steps 1 and 2 are worth doing even if the leaderboard never happens.
