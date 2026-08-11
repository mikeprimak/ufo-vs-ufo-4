extends Node
## The cargo hold (H1, HARVEST_SPEC §2): abducted humans/livestock no longer
## heal — they ride here, worth nothing until banked at the mothership (H2/H3).
## One count, one cap; the cap is what forces the bank run ("bank at 3 or push
## for 6" is the loop's live decision). Sibling of ItemSlots/TractorBeam on
## both player and rivals — the beam routes the old health yield here.
## A falter dumps the WHOLE hold (H4/H5) — dump() is that spill's source.
##
## H7 (HARVEST_SPEC §8): the hold carries a MANIFEST now — one entry per
## specimen, its banked worth. Everything is worth 1 except the scientist
## (§2's one ruled exception), who occupies ONE slot against the cap but banks
## and heals as `scientist_values[n]`. The cap stays a specimen count on
## purpose: the scientist is "a maximum haul compressed into one point", so it
## must still fit in a working hold — value is what it concentrates, not bulk.

signal changed

var count := 0                  # specimens aboard — the cap/HUD/spill number
var manifest: Array[int] = []   # per-specimen banked worth, FIFO with count


func cap() -> int:
	return Tuning.cargo_hold_cap


## The beam's pickup gate for humans/livestock — a full hold leaves them
## parked, same "never destroy loot for nothing" spirit as the item slots.
func has_room() -> bool:
	return count < cap()


## One specimen aboard, of the given banked worth (1 = everything but the
## scientist). Over-cap adds are dropped — the beam's has_room gate means this
## only guards the capture→voomp race.
func add(worth := 1) -> void:
	if count >= cap():
		return
	count += 1
	manifest.append(maxi(worth, 1))
	changed.emit()


## The bank's per-specimen upload (H2) — one at a time, riding the beam up.
## Returns the specimen's WORTH (H7), 0 when the hold is empty. FIFO: the
## first specimen caught is the first one up the beam.
func take_one() -> int:
	if count <= 0:
		return 0
	count -= 1
	var w := 1
	if not manifest.is_empty():
		w = int(manifest.pop_front())
	changed.emit()
	return w


## The falter spill (H4/H5): returns the whole manifest, zeroes the hold. The
## beam spawns a drop per entry — a scientist falls back out AS a scientist.
func dump() -> Array[int]:
	var m := manifest.duplicate()
	manifest.clear()
	count = 0
	if not m.is_empty():
		changed.emit()
	return m


## Is the scientist aboard? (H7 — the carrier tell reads this: the whole lobby
## must know who has it, HARVEST_SPEC §8.)
func has_prize() -> bool:
	for w in manifest:
		if w > 1:
			return true
	return false
