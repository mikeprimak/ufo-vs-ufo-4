extends Node
## Match-level state: the shared human pool, per-combatant abduction counts,
## match timer, win check (GAME_SPEC §7). Stub — wired up in Phase 2 (2.3-2.4).

signal match_ended(winner)

var humans_remaining := 0                # shared depleting pool
var abduction_counts := {}               # combatant id -> humans abducted
var match_time_left := 0.0
var match_running := false
