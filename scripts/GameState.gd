extends Node
## Match-level state (GAME_SPEC §7): the shared, depleting human POOL, each
## combatant's SCORE, the match TIMER, and the win check. Pool + scores built at
## 2.3; timer + end-condition + winner added at 2.4.
##
## - Pool (`humans_remaining`): the contested resource — grabbable humans on the
##   field PLUS the reserve not yet spawned; it does NOT count carried ones.
##   Any abduction drains it by one; drop-on-wreck refunds what was spilled.
## - Score: humans a combatant is currently HOLDING. Not a running total —
##   getting wrecked spills carry, so the number can go DOWN (that is the whole
##   point of stealing drops). Lazily keyed by the saucer Node.
## - End (Option 1 + timer backstop): the match ends the instant the pool hits
##   zero OR the timer expires — whichever first — and the most-carried wins.
##
## Three phases, driven by two flags:
##   no match  (running=false, over=false): legacy scenes with hand-placed
##             humans — scores tally, but there's no pool/timer/end.
##   in match  (running=true):  pool drains, timer ticks, end can fire.
##   over      (over=true):     frozen — scores locked, results showing.

signal changed                              # pool/score/timer moved — HUD repaints
signal match_ended(winner: String, reason: String)

var humans_remaining := 0                   # the pool (field + reserve, excludes carried)
var match_time_left := 0.0
var match_running := false
var match_over := false

var _combatants: Array[Node] = []           # registration order (YOU first) — stable scoreboard
var _scores := {}                           # saucer Node -> humans currently carried
var _names := {}                            # saucer Node -> display name
var _last_shown_sec := -1                   # only repaint the HUD when the clock's whole second changes


## Called by whoever owns the match setup (the spawner). Order-independent vs
## saucer registration: it zeroes any scores already registered and resets the
## pool/timer; saucers that register afterwards simply start at zero.
func start_match() -> void:
	humans_remaining = Tuning.human_pool_size
	match_time_left = Tuning.match_time
	match_running = true
	match_over = false
	_last_shown_sec = -1
	for c in _scores:
		_scores[c] = 0
	changed.emit()


func _process(delta: float) -> void:
	if not match_running:
		return
	match_time_left = maxf(match_time_left - delta, 0.0)
	# end the instant either condition trips — pool first, it's the dramatic one
	if humans_remaining <= 0:
		_end_match("POOL EMPTY")
		return
	if match_time_left <= 0.0:
		_end_match("TIME UP")
		return
	var sec := int(ceil(match_time_left))
	if sec != _last_shown_sec:
		_last_shown_sec = sec
		changed.emit()


## Each saucer registers once (via its shared TractorBeam) so it shows on the
## board from t=0, before it has grabbed anything.
func register(saucer: Node) -> void:
	_ensure(saucer)
	changed.emit()


func record_abduction(saucer: Node) -> void:
	if match_over:
		return  # match's done — the tally is frozen
	_ensure(saucer)
	_scores[saucer] += 1
	if match_running:
		humans_remaining = maxi(humans_remaining - 1, 0)
	changed.emit()


## Drop-on-wreck (§7): a wrecked saucer spilled `count` of its carry back onto
## the field — off its score, back into the pool for anyone to re-grab.
func record_drop(saucer: Node, count: int) -> void:
	if match_over or count <= 0:
		return
	_ensure(saucer)
	_scores[saucer] = maxi(_scores[saucer] - count, 0)
	if match_running:
		humans_remaining += count
	changed.emit()


func score_of(saucer: Node) -> int:
	return _scores.get(saucer, 0)


## Every registered saucer — the swipe scan (3.2) walks this instead of
## group-tagging bodies; anything with a beam registered here at _ready.
func combatants() -> Array[Node]:
	return _combatants


func scoreboard_lines() -> Array[String]:
	var out: Array[String] = []
	for c in _combatants:
		out.append("%s %d" % [_names[c], _scores[c]])
	return out


func _end_match(reason: String) -> void:
	if match_over:
		return
	match_running = false
	match_over = true
	match_time_left = 0.0
	changed.emit()                      # final POOL/TIME repaint before the banner
	match_ended.emit(_winner(), reason)


## Most-carried wins. A shared top score is a DRAW; nobody scoring is NOBODY.
func _winner() -> String:
	var best := -1
	var name := "NOBODY"
	var tie := false
	for c in _combatants:
		var s: int = _scores[c]
		if s > best:
			best = s
			name = _names[c]
			tie = false
		elif s == best:
			tie = true
	if best <= 0:
		return "NOBODY"
	return "DRAW" if tie else name


func _ensure(saucer: Node) -> void:
	if _scores.has(saucer):
		return
	_scores[saucer] = 0
	if saucer.is_in_group("player"):
		_names[saucer] = "YOU"
		_combatants.push_front(saucer)  # YOU stays first even if a rival scored first
	else:
		var rivals := 0
		for c in _combatants:
			if not c.is_in_group("player"):
				rivals += 1
		_names[saucer] = "RIVAL %d" % (rivals + 1)
		_combatants.push_back(saucer)
