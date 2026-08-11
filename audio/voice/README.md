# audio/voice — THE ABDUCTEE VOICE LINES

**Mike's ruling, 2026-08-10:** the crowd's funny lines are **recorded**, not
synthesised. This is the **one sanctioned exception** to `scripts/sfx.gd`'s
no-audio-files architecture (see `docs/DECISIONS.md`). Everything else in the
game is still synthesised at boot and that is unchanged.

## How to add a line

1. Record it. 2. Name the file exactly as the table below says. 3. Drop it in
   this folder. 4. Open the project in Godot once so the import runs.

That's the whole deployment. **No code change, no list to update.** `Sfx.voice()`
looks for `res://audio/voice/<id>.wav` and uses it if it exists; the lookup is
negative-cached, so unrecorded lines cost one filesystem check per match.

**Nothing is a gate.** Record one line or all forty-five, in any order, over any
number of sessions. Until a given file exists that line still fires — you get a
synthesised scream in its tone plus the on-screen text — so the game is
playable and the joke lands the whole way through.

## Recording spec

| | |
|---|---|
| Format | `.wav`, mono, 44.1 kHz, 16-bit (matches the synth bank exactly) |
| Length | keep under ~2s — `Tuning.speech_bubble_s` is 2.0s and the specimen is gone in ~1s |
| Level | normalise to about −3 dBFS peak; per-line balance is `LEVELS["voice_line"]` in `sfx.gd`, one number for all of them |
| Room | dry. The game bakes its own arena echo into the outdoor bangs; a roomy take will fight it |
| Delivery | see `tone` — that column is the direction, not a category |

Playback pitches each take by ±3% only. If you want twelve different *people*,
that has to be in the performance (or a pitch/formant shift baked into the
file) — the engine will not do it for you, because pitching a recorded human
wide enough to change who they are makes them a chipmunk.

### The tones

| tone | how to read it |
|---|---|
| `yelp` | short, panicked, pitch going **up**. Over before you can react |
| `wail` | longer, falling away, doppler-ish — the one already going up in the beam |
| `cheer` | delighted. This person **wanted** to be taken |
| `deadpan` | flat, quiet, unbothered. The calm **is** the joke — do not sell it |
| `moo` | animal |

## Priority

If you record only some, do the `wail` and `cheer` **abducted** lines first:
those are the ones that play on the specimen you are personally looking at,
riding a beam, centre screen. Bystander lines are crowd texture — they fire at
most three at a time (`Tuning.panic_max_voices`) and are the least missed.

## The lines

`id` is the filename. Text is what appears over their head — the recording
should match it, because the player reads and hears it at once.

### Abducted — the one actually going up

| file | line | tone |
|---|---|---|
| `knew_it.wav` | I KNEW IT! | yelp |
| `chosen_one.wav` | I'M THE CHOSEN ONE! | cheer |
| `finally.wav` | FINALLY! | cheer |
| `nobody_believed.wav` | NOBODY BELIEVED ME! | wail |
| `mom_was_right.wav` | MOM WAS RIGHT! | wail |
| `see_see.wav` | SEE?! SEEEEE?! | cheer |
| `not_again.wav` | NOT AGAIN! | deadpan |
| `take_dave.wav` | TAKE DAVE! DAVE'S RIGHT THERE! | yelp |
| `not_interesting.wav` | I'M NOT EVEN THE INTERESTING ONE! | wail |
| `bad_back.wav` | PROBE ME GENTLY, I HAVE A BAD BACK! | yelp |
| `vegetarian.wav` | I'M A VEGETARIAN! I TASTE TERRIBLE! | yelp |
| `government_knew.wav` | THE GOVERNMENT KNEW! | wail |
| `podcast.wav` | I HAVE A PODCAST ABOUT THIS! | cheer |
| `terms.wav` | I DIDN'T READ THE TERMS! | yelp |
| `insurance.wav` | DO YOU TAKE INSURANCE? | deadpan |
| `my_agent.wav` | CALL MY AGENT! | yelp |
| `oven.wav` | I LEFT THE OVEN ON! | wail |
| `sandwich.wav` | MY SANDWICH! | wail |
| `middle_of_something.wav` | I'M IN THE MIDDLE OF SOMETHING! | deadpan |
| `not_the_face.wav` | NOT THE FACE! | yelp |
| `the_thing.wav` | IS THIS ABOUT THE THING? | deadpan |
| `allergic.wav` | I'M ALLERGIC TO SPACE! | yelp |
| `your_leader.wav` | TAKE ME TO YOUR LEAD— NO, WAIT | yelp |
| `promotion.wav` | AT LAST, A PROMOTION | deadpan |
| `so_long.wav` | SO LONG, SUCKERS! | cheer |
| `worth_it.wav` | WORTH IT! | cheer |
| `woo.wav` | WOOOOOO! | cheer |
| `nice_actually.wav` | AAAAH— oh, this is nice actually | deadpan |
| `my_keys.wav` | I DROPPED MY KEYS! | wail |
| `carrying_a_lot.wav` | I'M CARRYING A LOT OF STUFF! | yelp |

### Bystanders — the neighbours, watching someone go up

| file | line | tone |
|---|---|---|
| `b_run.wav` | RUN! | yelp |
| `b_got_kevin.wav` | IT'S GOT KEVIN! | yelp |
| `b_not_kevin.wav` | NOT KEVIN! | wail |
| `b_every_time.wav` | EVERY TIME! | deadpan |
| `b_told_you.wav` | I TOLD YOU! | yelp |
| `b_get_the_truck.wav` | GET THE TRUCK! | yelp |
| `b_save_yourselves.wav` | SAVE YOURSELVES! | wail |
| `b_my_fault.wav` | THIS IS MY FAULT! | deadpan |

### Livestock

| file | line | tone |
|---|---|---|
| `l_moo.wav` | MOOOO! | moo |
| `l_moo_q.wav` | MOO?! | moo |
| `l_moo_flat.wav` | ...moo. | deadpan |
| `l_neigh.wav` | NEIGHHH! | moo |

### The shotgunner — the one abductable that shoots back

| file | line | tone |
|---|---|---|
| `s_not_today.wav` | NOT TODAY! | yelp |
| `s_been_waiting.wav` | I'VE BEEN WAITING FOR YOU! | cheer |
| `s_reloading.wav` | I WAS RELOADING! | wail |

---

Source of truth for this table is `scripts/abductee_lines.gd`. Add a line there
and it is in the game immediately (text + synth fallback); record its `.wav`
here whenever you like.
