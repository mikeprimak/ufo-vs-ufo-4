extends Node
## The probe's stand-in for AimSystem/UI/MatchIntro — the two methods the coach
## actually calls, and a note of what it was asked to show. Always free, so the
## probe never waits on the 4.2s count-in the real card would run.

var probe: Node = null


func note_free() -> bool:
	return true


func announce(text: String, _tint: Color) -> void:
	if probe != null:
		probe.note_posted(text)
