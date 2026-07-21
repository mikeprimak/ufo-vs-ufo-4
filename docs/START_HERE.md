# START HERE — Starting the Arena Brawl project (migration from the racer)

This is the **arena-brawl** version of UFO vs UFO, pivoted from your free-flight racer. You're starting a **new project**, seeded from the old build's reusable parts. Follow these steps in order.

## STEP 0 — Back up the old build FIRST (do this today, before anything)
Your old racer repo has no remote backup (a known risk) and you're about to make a big move. Freeze it safely:
1. Create a **new empty PRIVATE** GitHub repo (e.g. `ufo-racer-archive`).
2. In the old project folder:
   `git remote add origin <that-url>` → `git push -u origin master --tags`
3. This preserves your working racer permanently. It's now your **reference / parts-donor** — you'll copy code out of it, never edit it.
**Do not proceed until the old build is safely pushed.**

## STEP 1 — Create the new project
1. Open Godot 4.7.1 → New Project → name it (e.g. `ufo-arena`) → **Compatibility renderer** → Create.
2. Put this folder's contents into the new project root:
   - `CLAUDE.md` at root
   - `/docs` folder (GAME_SPEC, NUMBERS, ROADMAP, PERFORMANCE, GIT_WORKFLOW — and Claude Code will add DECISIONS.md + HANDOFF.md)

## STEP 2 — Point Claude Code at it, kick off Step 0.1
Open the new project folder in Claude Code and paste:

> Read CLAUDE.md and everything in /docs. Confirm you understand this is the ARENA-BRAWL version (omnidirectional twin-stick, fixed height, fixed camera, auto tractor beam, most-humans-abducted win, can't-die) pivoted from a racer — NOT a racing game — by summarizing the design, pillars, guardrails, and roadmap in 8 lines or less. Then do ROADMAP Step 0.1: new project scaffolding — Compatibility renderer confirmed, folder structure, .gitignore, git init, lift the Tuning.gd/SaveData.gd/GameState.gd autoload pattern and the DECISIONS.md + HANDOFF.md + headless-smoke-test conventions from the old build's approach, the full Input Map (gamepad + keyboard), and an F3 debug overlay. End with what works, how to test, and a suggested commit message. Don't go past Step 0.1.

## STEP 3 — Connect the new repo to GitHub
Create a second new empty PRIVATE repo (e.g. `ufo-arena`), then connect + push (Claude Code can give exact commands).

## STEP 4 — Build the roadmap, lifting as you go
Each session: **"Continue with the next roadmap step."** When a step says **LIFT**, have the old project folder open as reference; tell Claude Code where the old code lives so it can port and adapt it (e.g. "the reticle code is in the old build at scripts/aim.gd — port it and adapt inputs to the new omnidirectional scheme"). Claude Code can't reach into the other repo itself — you either paste the relevant old scripts into the chat, or copy the files into the new project for it to adapt.

## What carries over vs. what's new (so you know what to expect)
**LIFT (port, don't rewrite):** weapons (gun/missile), detached reticle + lock bracket, collision feels (graze/thud/shove), damage/wreck/regen, heat boost + shield, ammo pickups, invisible boundaries + relocate, and the whole Tuning/docs/smoke-test skeleton.
**NEW spine:** omnidirectional flight (no facing), fixed height, fixed camera, auto tractor beam + creep-and-grab, shared human pool + most-abducted scoring + steal/drop, arena spaces, ground forces, brawl AI.
**DROPPED (the pivot's cost):** courses/splines/forks, pacing system, race management, racing-line AI, DKR turn/pitch flight, chase-cam-follows-facing.

## Your two jobs Claude Code can't do
1. **Play-test and tune feel** — especially Phase 1 (the brawl-and-abduct loop). Only you can feel if it's fun.
2. **Test on your actual laptop** — the min-spec bench. Watch the crowd-of-humans perf risk especially.

## First things to sanity-check when Phase 1 is playable
- Does "push a direction = go that direction on screen" always hold with the fixed camera? (If the camera ever rotates, that's a bug — it must stay fixed-orientation.)
- Does creep-and-grab feel satisfying (voomp voomp) rather than sluggish? (Tune beam dwell.)
- Is the battlefield readable — can you tell who's shooting you and where the humans are?
