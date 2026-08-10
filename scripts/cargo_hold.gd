extends Node
## The cargo hold (H1, HARVEST_SPEC §2): abducted humans/livestock no longer
## heal — they ride here, worth nothing until banked at the mothership (H2/H3).
## One count, one cap; the cap is what forces the bank run ("bank at 3 or push
## for 6" is the loop's live decision). Sibling of ItemSlots/TractorBeam on
## both player and rivals — the beam routes the old health yield here.
## A falter dumps the WHOLE hold (H4/H5) — dump() is that spill's source.

signal changed

var count := 0


func cap() -> int:
	return Tuning.cargo_hold_cap


## The beam's pickup gate for humans/livestock — a full hold leaves them
## parked, same "never destroy loot for nothing" spirit as the item slots.
func has_room() -> bool:
	return count < cap()


func add(n := 1) -> void:
	count = clampi(count + n, 0, cap())
	changed.emit()


## The bank's per-specimen upload (H2) — one at a time, riding the beam up.
func take_one() -> bool:
	if count <= 0:
		return false
	count -= 1
	changed.emit()
	return true


## The falter spill (H4/H5): returns everything, zeroes the hold.
func dump() -> int:
	var n := count
	count = 0
	if n > 0:
		changed.emit()
	return n
