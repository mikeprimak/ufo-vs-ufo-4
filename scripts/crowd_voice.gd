extends Object
## THE ONE PLACE A SPECIMEN SPEAKS (2026-08-10). Pick a line, play it, put the
## text over their head — three things that must always happen together, so they
## happen in one function and every caller is a one-liner.
##
## Same discipline as the hit-feedback chokepoint (CLAUDE.md: everything hangs
## off `GameState.damage_dealt`, never wired per weapon): the crowd is going to
## grow more mouths — bystanders, livestock, the shotgunner, whatever comes next
## — and the moment "play a sound" and "show the text" are wired separately at
## each of them, half of them will drift out of sync and the recorded-voice swap
## will have to find every site.
##
## Sfx.voice() decides recorded-vs-synthesised; SpeechBubble decides whether a
## label is affordable. Neither decision belongs to the specimen, and neither is
## visible from here.

const Lines := preload("res://scripts/abductee_lines.gd")
const BUBBLE := preload("res://scripts/speech_bubble.gd")

## THE HARVEST'S RULE OF LIGHT (§10): warmth sits on the things you are there to
## take. The crowd's text is that same warm white, so a line reads as "this is
## loot talking" on any world, in any palette, without a second colour system.
const WARM := Color(1.0, 0.93, 0.78)

## Never the same gag twice running anywhere on the map — the repetition tell,
## same lesson as the sfx VARIANTS table. Static because it is about what the
## PLAYER just heard, which no single specimen can know.
static var _last_id := ""


## Say one line from `lines` (an abductee_lines.gd set). Silent no-op for an
## empty set, so a parked truck can be asked to speak like everything else.
static func speak(host: Node3D, lines: Array, tint := WARM) -> void:
	if lines.is_empty() or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var line: Dictionary = Lines.pick(lines, _last_id)
	if line.is_empty():
		return
	_last_id = String(line.get("id", ""))
	Sfx.voice(line, host.global_position)
	# the sound always plays; the LABEL is the thing that gets rationed
	if BUBBLE.has_room(host):
		var b: Label3D = BUBBLE.new()
		b.setup(String(line.get("text", "")), tint)
		host.add_child(b)
