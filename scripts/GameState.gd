extends Node
## Match-level state (GAME_SPEC §7): the shared, depleting human POOL and each
## combatant's SCORE. Built at step 2.3.
##
## - Pool (`humans_remaining`): the contested resource — grabbable humans on the
##   field PLUS the reserve not yet spawned; it does NOT count carried ones.
##   Any abduction drains it by one; drop-on-wreck refunds what was spilled.
## - Score: humans a combatant is currently HOLDING. Not a running total —
##   getting wrecked spills carry, so the number can go DOWN (that is the whole
##   point of stealing drops). Lazily keyed by the saucer Node.
##
## Bookkeeping only. The win check that reads `humans_remaining` / scores — and
## the match timer — arrive at 2.4; here we just keep the books and light the
## scoreboard HUD.

signal changed   # pool or a score moved — the scoreboard repaints

var humans_remaining := 0          # the pool (field + reserve, excludes carried)
var match_running := false

var _combatants: Array[Node] = []  # registration order (YOU first) — stable scoreboard
var _scores := {}                  # saucer Node -> humans currently carried
var _names := {}                   # saucer Node -> display name


## Called by whoever owns the match setup (the spawner). Order-independent vs
## saucer registration: it zeroes any scores already registered and resets the
## pool; saucers that register afterwards simply start at zero.
func start_match() -> void:
	humans_remaining = Tuning.human_pool_size
	match_running = true
	for c in _scores:
		_scores[c] = 0
	changed.emit()


## Each saucer registers once (via its shared TractorBeam) so it shows on the
## board from t=0, before it has grabbed anything.
func register(saucer: Node) -> void:
	_ensure(saucer)
	changed.emit()


func record_abduction(saucer: Node) -> void:
	_ensure(saucer)
	_scores[saucer] += 1
	if match_running:
		humans_remaining = maxi(humans_remaining - 1, 0)
	changed.emit()


## Drop-on-wreck (§7): a wrecked saucer spilled `count` of its carry back onto
## the field — off its score, back into the pool for anyone to re-grab.
func record_drop(saucer: Node, count: int) -> void:
	if count <= 0:
		return
	_ensure(saucer)
	_scores[saucer] = maxi(_scores[saucer] - count, 0)
	if match_running:
		humans_remaining += count
	changed.emit()


func score_of(saucer: Node) -> int:
	return _scores.get(saucer, 0)


func scoreboard_lines() -> Array[String]:
	var out: Array[String] = []
	for c in _combatants:
		out.append("%s %d" % [_names[c], _scores[c]])
	return out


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
