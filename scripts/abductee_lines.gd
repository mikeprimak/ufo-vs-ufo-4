extends Object
## THE CROWD'S VOICE — what a specimen yells when the beam takes it, and what
## the neighbours yell about it. Pure DATA: no logic lives here, so the list can
## be edited (or handed to a voice actor) without reading a line of code.
##
## ⚑ RECORDED VOICE IS THE SHIPPING PLAN (2026-08-10, Mike's ruling — the ONE
## sanctioned exception to sfx.gd's synth-only/no-audio-files architecture; see
## DECISIONS.md). Every entry's `id` IS its filename: drop
## `audio/voice/<id>.wav` into the project, let Godot import it, and that line
## speaks in Mike's voice with no code change. Until a file exists the line
## still plays — Sfx falls back to a synthesised scream in the entry's `tone`,
## and the TEXT shows over the specimen's head either way. That is deliberate:
## the joke is readable from day one and the recording session is never a gate.
##
## `tone` picks the fallback voice AND tells a future actor how to read it:
##   yelp    — short, panicked, up
##   wail    — long, doppler-y, falling away
##   cheer   — delighted; this one WANTED to be taken
##   deadpan — flat, quiet, unbothered (the whole joke is the calm)
##   moo     — animal
##
## Keep every line SHORT. It is read in about a second and a half while the
## reader is flying a saucer: anything longer than about five words is a wall.

## The specimen actually riding the beam.
const ABDUCTED := [
	{"id": "knew_it", "text": "I KNEW IT!", "tone": "yelp"},
	{"id": "chosen_one", "text": "I'M THE CHOSEN ONE!", "tone": "cheer"},
	{"id": "finally", "text": "FINALLY!", "tone": "cheer"},
	{"id": "nobody_believed", "text": "NOBODY BELIEVED ME!", "tone": "wail"},
	{"id": "mom_was_right", "text": "MOM WAS RIGHT!", "tone": "wail"},
	{"id": "see_see", "text": "SEE?! SEEEEE?!", "tone": "cheer"},
	{"id": "not_again", "text": "NOT AGAIN!", "tone": "deadpan"},
	{"id": "take_dave", "text": "TAKE DAVE! DAVE'S RIGHT THERE!", "tone": "yelp"},
	{"id": "not_interesting", "text": "I'M NOT EVEN THE INTERESTING ONE!", "tone": "wail"},
	{"id": "bad_back", "text": "PROBE ME GENTLY, I HAVE A BAD BACK!", "tone": "yelp"},
	{"id": "vegetarian", "text": "I'M A VEGETARIAN! I TASTE TERRIBLE!", "tone": "yelp"},
	{"id": "government_knew", "text": "THE GOVERNMENT KNEW!", "tone": "wail"},
	{"id": "podcast", "text": "I HAVE A PODCAST ABOUT THIS!", "tone": "cheer"},
	{"id": "terms", "text": "I DIDN'T READ THE TERMS!", "tone": "yelp"},
	{"id": "insurance", "text": "DO YOU TAKE INSURANCE?", "tone": "deadpan"},
	{"id": "my_agent", "text": "CALL MY AGENT!", "tone": "yelp"},
	{"id": "oven", "text": "I LEFT THE OVEN ON!", "tone": "wail"},
	{"id": "sandwich", "text": "MY SANDWICH!", "tone": "wail"},
	{"id": "middle_of_something", "text": "I'M IN THE MIDDLE OF SOMETHING!", "tone": "deadpan"},
	{"id": "not_the_face", "text": "NOT THE FACE!", "tone": "yelp"},
	{"id": "the_thing", "text": "IS THIS ABOUT THE THING?", "tone": "deadpan"},
	{"id": "allergic", "text": "I'M ALLERGIC TO SPACE!", "tone": "yelp"},
	{"id": "your_leader", "text": "TAKE ME TO YOUR LEAD— NO, WAIT", "tone": "yelp"},
	{"id": "promotion", "text": "AT LAST, A PROMOTION", "tone": "deadpan"},
	{"id": "so_long", "text": "SO LONG, SUCKERS!", "tone": "cheer"},
	{"id": "worth_it", "text": "WORTH IT!", "tone": "cheer"},
	{"id": "woo", "text": "WOOOOOO!", "tone": "cheer"},
	{"id": "nice_actually", "text": "AAAAH— oh, this is nice actually", "tone": "deadpan"},
	{"id": "my_keys", "text": "I DROPPED MY KEYS!", "tone": "wail"},
	{"id": "carrying_a_lot", "text": "I'M CARRYING A LOT OF STUFF!", "tone": "yelp"},
]

## The neighbours — panicking on the ground, watching someone go up.
const BYSTANDER := [
	{"id": "b_run", "text": "RUN!", "tone": "yelp"},
	{"id": "b_got_kevin", "text": "IT'S GOT KEVIN!", "tone": "yelp"},
	{"id": "b_not_kevin", "text": "NOT KEVIN!", "tone": "wail"},
	{"id": "b_every_time", "text": "EVERY TIME!", "tone": "deadpan"},
	{"id": "b_told_you", "text": "I TOLD YOU!", "tone": "yelp"},
	{"id": "b_get_the_truck", "text": "GET THE TRUCK!", "tone": "yelp"},
	{"id": "b_save_yourselves", "text": "SAVE YOURSELVES!", "tone": "wail"},
	{"id": "b_my_fault", "text": "THIS IS MY FAULT!", "tone": "deadpan"},
]

## Livestock. The deadpan one is the whole reason livestock speak at all.
const LIVESTOCK := [
	{"id": "l_moo", "text": "MOOOO!", "tone": "moo"},
	{"id": "l_moo_q", "text": "MOO?!", "tone": "moo"},
	{"id": "l_moo_flat", "text": "...moo.", "tone": "deadpan"},
	{"id": "l_neigh", "text": "NEIGHHH!", "tone": "moo"},
]

## The shotgunner is an abductable that shoots back (GAME_SPEC §9), so being
## taken is a personal defeat for it and it gets to say so.
const SHOTGUNNER := [
	{"id": "s_not_today", "text": "NOT TODAY!", "tone": "yelp"},
	{"id": "s_been_waiting", "text": "I'VE BEEN WAITING FOR YOU!", "tone": "cheer"},
	{"id": "s_reloading", "text": "I WAS RELOADING!", "tone": "wail"},
]


## Every line in the game, for the recording script and the voice-coverage probe.
static func all_lines() -> Array:
	var out: Array = []
	out.append_array(ABDUCTED)
	out.append_array(BYSTANDER)
	out.append_array(LIVESTOCK)
	out.append_array(SHOTGUNNER)
	return out


## Pick a line from a set, avoiding `avoid_id` so the same gag never lands twice
## running within earshot (the repetition tell — same lesson as sfx VARIANTS).
static func pick(lines: Array, avoid_id := "") -> Dictionary:
	if lines.is_empty():
		return {}
	var i := randi() % lines.size()
	if lines[i].id == avoid_id and lines.size() > 1:
		i = (i + 1) % lines.size()
	return lines[i]
