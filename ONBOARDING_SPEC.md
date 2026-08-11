# ONBOARDING_SPEC.md — ROADMAP 7.6 (teach-by-design, no tutorial)

> **Status: BUILT 2026-08-10, UNPLAYED.** Subordinate to `HARVEST_SPEC.md`
> everywhere they touch. Every ruling here is a *first pass* — the whole point of
> the step is that it gets judged in one flight by someone pretending not to know
> the game.

---

## 0. The pillar this serves

`PROJECT_BRIEF.md` §27, pillar 1: **"Anyone should start having fun within
seconds. No tutorial required."** That is not "the game explains itself in a
tutorial you can skip" — it is *there is no tutorial*, so the game itself has to
do the teaching, in place, while you play.

The deathmatch honoured this for free. Shoot the other saucer, get a point; the
one sentence of rules fit on the intro card and the rest was discoverable by
pressing things. **The Harvest is a bigger machine** — a hold with a cap, a
roving mothership beam, delivery as the only heal, knockdowns that spill
everything, and an item economy whose central rule is a *refusal*. None of that got a teaching
pass when it was built, because it was built for the person who designed it.

**7.6 is that pass.** It adds no tutorial, no pop-up to dismiss, no modal, no
"press A to continue", and no gating of any kind.

---

## 1. THE METHOD 〔RULED〕

**One-shot, in-context, unmissable, never again.**

Every teach is a single line of the game's own headline type, posted *at the
moment the situation first arises*, and never shown to that player again — ever,
across sessions, persisted in the save file. **One line is exempt and is a
recurring alert rather than a lesson — the full hold (§2.1.1).**

Three reasons this is the right shape and not a compromise:

- **It costs nothing to a player who already knows.** A returning player sees
  none of it. A tutorial you can skip still asks a question; this never does.
- **The moment is the lesson.** "Sending cargo up is the only heal" read on a
  menu is trivia. The same sentence arriving the first time you are hurt and hunting for
  a health pickup that does not exist is an answer to a question you are
  actively asking.
- **It already exists.** `match_intro.announce(text, tint)` — the H7 event
  banner the scientist director posts through — is the exact grammar, in the
  exact place, with the punch curve and the outline already written. 7.6 is
  **one new script and no new UI.**

### 1.1 What it explicitly does NOT do
- **No waypoint marker or off-screen arrow to the bank.** `HARVEST_SPEC` §3.2 is
  a hard ruling: *the beam is the compass*, you navigate to a pillar of light.
  7.6 may **name** the pillar. It may not point at it.
- **No control prompts on the HUD.** The item panels already carry their role and
  bumper permanently (`combat_hud.gd`, 2026-07-31 buildout), and movement teaches
  itself in the first two seconds. There is nothing missing here.
- **No pausing, slowing, gating or spawning-for-teaching.** The world does not
  change shape because you are new.

---

## 2. THE SIX GAPS 〔RULED: these are the ones worth a line〕

Each is something a first-time player **cannot** learn by playing, ranked by how
badly the game reads without it.

| # | id | The gap | Why it does not teach itself |
|---|---|---|---|
| 1 | `item_taken` | An occupied item slot **refuses** loot at any ammo level | **The only rule in the game that looks like a bug.** You fly over a jeep and the beam ignores it, with nothing on screen saying why. Post-H0 this is the entire item economy — empty a slot to reroll it |
| 2 | `hurt_no_heal` | There is no health pickup, anywhere, ever | Every instinct from every other game sends a hurt player hunting for one. The absence of a thing cannot announce itself |
| 3 | `first_cargo` | The specimen in your hold is worth **nothing** until it goes up the mothership beam | The hold counter climbing reads as a score. It is not one |
| 4 | `first_bank` | Sending cargo up is **the only heal** | The green bar moves at the same moment five other things do, and it is the load-bearing consequence of the whole design |
| 5 | `hold_full` | A full hold **stops taking specimens** | The beam going quiet over a cow is the same silence as gap 1 |
| 6 | `first_falter` | A knockdown cost you your whole hold and **permanently** shortened your bar | The most dramatic and least explained event in the game. It happens fast, during a tumble, while you are not reading the HUD |

### 2.1 The lines 〔RULED by Mike, 2026-08-10 — three of these are language rules, not taste〕

**"BANK IT" IS NOT TO BE USED ANYWHERE IN THE GAME.** The action is *send it to
the mothership*, and it is one verb in every line that names it. The item line
does not say LOCKED — it says what you picked up. **"NOTCH" IS NOT A
PLAYER-FACING WORD** — the falter line says what it actually costs.

| id | Fires when | Line |
|---|---|---|
| `first_cargo` | first specimen ever enters your hold | `SPECIMEN ABOARD · SEND IT TO THE MOTHERSHIP` |
| `item_taken` | first item ever fills a slot | `WEAPON PICKED UP` / `DEFENSIVE ITEM PICKED UP` (by category) |
| `hold_full` | **every time** the hold reaches its cap | `CARGO HOLD FULL · RETURN TO MOTHERSHIP BEAM` |
| `first_bank` | first specimen ever sent up | `SENT TO THE MOTHERSHIP · THE ONLY HEAL IN THE GAME` |
| `hurt_no_heal` | first drop below half your segment **while you have never sent any up** | `SEND ABDUCTED ITEMS TO THE MOTHERSHIP TO HEAL YOUR UFO` |
| `first_falter` | your first knockdown | `PERMANENT DAMAGE TAKEN · YOUR CARGO IS LOST` |

### 2.1.1 ⚑ THE FULL HOLD IS AN ALERT, NOT A LESSON 〔RULED〕
Mike: it should say that *"every time your hold is full, not just the very first
time."* So `hold_full` is the one line outside the one-shot system — it is not
teaching a rule you might not know, it is reporting the state of your ship, and
a state alert that fires once is a broken gauge. Two consequences, both
deliberate: it is **never written to the save**, and it **does not spend the
per-match lesson cap** — one greedy run would otherwise eat a first-time
player's entire budget of actual teaching.

### 2.1.2 What `item_taken` no longer says
Naming the category is a *notification*; the LOCK rule behind it — an occupied
slot refuses the next vehicle at any ammo level — is now **unstated**. That is
Mike's call taken literally, and it is worth knowing it was a trade: gap 1 is
still the one rule that reads as a bug. If it wants the rule back, the smallest
version is a second clause (`WEAPON PICKED UP · SPEND IT TO TAKE A NEW ONE`),
one string in `coach.gd`'s `ITEM_LINES`.

### 2.2 Colour 〔ASSUMED〕
Cargo/mothership lines take the bank column's own neutral pale (`0.78, 0.86, 1.0`) so the
words and the pillar are visibly the same subject. The two bad-news lines
(`hurt_no_heal`, `first_falter`) take the clock's warning red. `item_taken`
takes a plain silver — the item panels own red (offensive) and amber
(defensive), and picking either would imply the rule applies to one slot.

---

## 3. ORDERING AND RESTRAINT 〔RULED〕

- **One line at a time.** The coach queues and posts only when the banner is
  free, so it can never stomp the scientist's `SCIENTIST SPOTTED` (or be stomped
  by it), and two triggers in the same second read as two beats, not one
  overwrite.
- **Nothing during the count-in or after the match ends.** The 3·2·1 outranks
  everything; a lesson posted at the results screen is a lesson for nobody.
- **A hard cap of two LESSONS per match** 〔ASSUMED〕. Five one-shot lessons
  exist but a first match should never feel narrated. The rest keep until next
  time — they are one-shot *ever*, not one-shot *per match*, so nothing is lost
  by waiting. The `hold_full` alert is outside the cap entirely (§2.1.1).

---

## 4. WHAT IS NOT IN 7.6

- **The leader's hull marker.** `HARVEST_SPEC` §9's last line — *"the match
  leader carries a marker on the hull"* 〔ASSUMED — proposed and unopposed〕 — is
  **not built** and was never built. It is legibility, not onboarding: it answers
  "who do I stop", which is a question veterans ask too. Natural next step; the
  scientist's carrier tell (`scientist_director.gd`) is the pattern to copy.
- **A pause menu.** `player_ufo.gd:252` still reads *"until a real pause menu
  exists, Esc frees the mouse"*. That is a shipping gap (7.7), not a teaching one.
- **Anything that changes the game.** No difficulty ramp, no easier first match,
  no rival handicap. Flagged and rejected: a first-match handicap teaches the
  player the wrong game.

---

## 5. DIALS

| Dial | Default | Note |
|---|---|---|
| `coach_enabled` | `true` | off = the game says nothing, ever |
| `coach_once_ever` | `true` | `false` = every teach fires once **per match** instead of once per save — **this is the playtest setting**, and how to see them all again without deleting the save |
| `coach_max_per_match` | `2` | §3's restraint cap |

**To re-see the teaching after it has been learned:** flip `coach_once_ever` to
`false`, or delete `user://save.cfg` (which also drops settings and arena bests).

---

## 6. ACCEPTANCE

`tests/_probe_coach.tscn` — headless, exit 0:
- each of the six triggers fires its own line;
- a fired LESSON never fires again, in the same match or a later one;
- the `hold_full` ALERT fires every time the hold fills, and never enters the save;
- the item line says WEAPON / DEFENSIVE ITEM by category;
- no line anywhere contains the word "bank";
- `hurt_no_heal` is suppressed once anything has been sent up;
- the per-match cap holds;
- nothing posts during the count-in or after the match ends;
- the flags survive a save/load round trip.
