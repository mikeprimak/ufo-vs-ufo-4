# ENERGY_ITEMS_SPEC.md — "Items are energy-based" (A/B experiment)

> **STATUS: EXPERIMENT (2026-08-11, Mike's ask) — built to be A/B playtested
> against the shipping pickup economy, one button-press apart.** Neither model
> has a verdict yet. The pickup economy (HARVEST_SPEC §11) remains the shipping
> default; nothing in this file overrides HARVEST_SPEC when the toggle is off —
> and with the toggle off the pickup game is byte-identical to before this
> experiment existed.
>
> ⚠ This mode knowingly revisits the "NO energy/heat gauge" prime directive
> (CLAUDE.md — the 2026-07-24 ruling that killed the shared battery). That is
> licensed by Mike's explicit 2026-08-11 ask: *"the ufo has a single energy
> meter, like a battery in an electric vehicle."* The directive still binds the
> pickup mode and every other system.

## 1. The ask (Mike, verbatim intent)

Two item models, easy to switch back and forth:

- **"Items are pickup-based"** — the current game. Offensive and defensive
  items arrive via abduction: pick up a tank, get a machine gun.
- **"Items are energy-based"** — the new model. The UFO has a **single energy
  meter, like an EV battery**, and **five functions**, each deployable in
  unlimited use at any time, each draining the meter over use/time:
  **speed increase · cloak · shield · machine gun · photon torpedoes (homing)**.
  **No vehicle item pickups, no sniper, no area blast** — only those five.

## 2. The switch

- **Main menu → `ITEMS: PICKUPS` ⇄ `ITEMS: ENERGY`** (third entry — shell_probe
  pins SETTINGS as the second). Applied via `SaveData` setting `energy_items`,
  so it persists across launches; the flag is `Tuning.items_energy_based`.
- Takes effect on the **next match** (saucers read it at spawn). The bottom
  hint line on the menu rewords itself per mode.

## 3. The battery (`scripts/energy_system.gd`, node "EnergySystem")

One meter, `energy_max` 100, on the player AND every rival — symmetric, like
everything in this game.

- **Regen:** `energy_regen` 4/s trickle, always (except while wrecked).
  〔ASSUMED — Mike specced the drains, not the refill; passive regen is the
  simplest loop that keeps "unlimited use" true. `0` turns it off.〕
- **Respawn:** the recovery beam delivers a **full battery**.
- **Empty:** every sustained function dies at once; toggles need
  `energy_min_activate` 10 to switch back on (no flicker at the floor). The
  gun keeps sputtering at whatever the trickle affords — an empty EV limps,
  it doesn't vanish.

## 4. The five functions

| Function | Input (KB / pad) | Model | Cost |
|---|---|---|---|
| Machine gun | LMB / RB (`fire_gun`) | hold-to-fire, unchanged engine | 0.6 / round (~10.8/s) |
| Photon torpedo | **RMB / RT** (`fire_torpedo`, NEW) | per shot, same homing, no wild-round shuffle (no magazine to gamble) | 20 / torpedo |
| Shield | E / LB (`defensive`) | **toggle**; missile hit still pops it | 8 /s |
| Cloak | **Q / X** (`fn_cloak`, NEW) | **toggle**; the battery is the clock (not `cloak_s`); **firing still breaks it** | 5 /s |
| Turbo (star mode) | **SHIFT / LT** (`fn_boost`, NEW) | **hold**; release = ~0.3s tail | 12 /s |

Not in this mode, per the ask: sniper, radial blast, scatter, drones, mine,
EMP, decoy, gravity well, plasma trail, mothership strike. Their scripts are
untouched — the slot layer refuses their claims, so they sleep.

⚠ **Flagged consequence:** star mode is swipe-proof (2026-08-01 ruling), and
turbo is now hold-to-run — so a player with battery can guard a catch through
its whole transit by holding SHIFT. It costs 12/s against 4/s regen, so it is
a real spend, but the item-scarcity price the 2026-08-01 ruling leaned on is
gone. Playtest question, not pre-solved.

## 5. What the abduction economy becomes

- **Vehicles are NOT abductable** — the beam leaves every jeep, tank and van
  parked (`slot_free` says no in this mode). They stay in the world as scenery
  and the district regen keeps behaving normally.
- **Cargo is untouched.** Humans/livestock/scientist → hold → mothership →
  banked = score + the only heal. The Harvest is the same game in both modes;
  only where your firepower comes from changes.
- The swipe, the falter spill, the notch bar, kill credit: all unchanged.

## 6. Rivals

Same battery, same drains, zero new brain code — the slot layer answers the
old questions in the new currency (`rival_slots.gd`):

- `offensive_is("machine_gun"/"missile")` → "can the battery pay?", so the
  existing burst-fire and 3s-interval torpedo cadence just run.
- `has_offensive()` → battery-backed **true**, so rivals hunt specimens and
  fights, never parked vehicles.
- `defensive_id` is pinned `"shield"` — the flinch response and the bank-run
  defence reach the one defensive function rivals use in this mode. (Rival
  cloak/turbo use: future retune if the mode wins.)

## 7. HUD

The two item panels are replaced by **one ENERGY panel** (electric cyan,
`COL_ENERGY`): the battery bar with a % readout, and the five functions'
key+name legend under it — **lit cyan while running, normal when affordable,
dimmed when the battery can't cover it**. Health/cargo/clock/score untouched.
The crosshair is the machine gun's (the mode's always-on weapon).

## 8. Numbers

All in `Tuning.gd` under "⚡ ITEMS ARE ENERGY-BASED", mirrored in
docs/NUMBERS.md. All 〔ASSUMED〕 first guesses except the roster of five and
the no-pickup rule, which are RULED.

## 9. Implementation shape (for future sessions)

The mode lives at the **slot layer**, deliberately: `item_slots.gd` /
`rival_slots.gd` answer `offensive_is` / `consume_offensive` / `slot_free` /
`take_defensive` from the EnergySystem when the flag is on, so the firing
engines, the tractor beam, the rival brain, the coach and the aim HUD all run
unmodified. The player's three non-trigger functions are driven by
`energy_system.gd` (input → toggles → item `activate()/sustain()/shut_down()`
hooks). Grep for `items_energy_based` — every branch is marked ⚡.

**Test:** `tests/_probe_energy.tscn` (20 checks, headless) — the battery, the
two tills, refusal of pickups/grants, shield drain + death-at-empty, cloak
broken by firing, rival contract. Pickup-mode regression: `shell_probe` 41/41.

## 10. Open questions (for the playtest)

1. How should the battery refill? Trickle regen (built) vs banking-refills
   (couples to the Harvest loop) vs abduction-refills (vehicles → charge)?
2. Does always-available MG flatten the item drama the random rolls created?
3. Torpedo at 20 = five per full charge — spam or scarcity?
4. The swipe-proof turbo hold (§4 ⚠).
5. Should rivals cloak/turbo in this mode?
