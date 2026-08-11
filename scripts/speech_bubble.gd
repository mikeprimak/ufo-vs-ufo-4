extends Label3D
## THE FUNNY LINE, over the specimen's head (2026-08-10, Mike's session ask:
## "there should be at least a dozen or two different scream sound effects some
## with funny lines"). Recorded voice is the shipping plan for the DELIVERY
## (DECISIONS.md), but the text ships regardless and is not a placeholder for
## it: a five-word gag read off the screen lands at forty units over engine
## noise, a beam hum and whatever the guns are doing, and an audio-only version
## of this joke would be missed most of the times it fires.
##
## Deliberately cheap, because the crowd is the one system in this game that
## exists in three figures (PERFORMANCE.md):
##   · unshaded, no light, billboarded — the same rules as every other FX here;
##   · DEPTH-TESTED, so a hill hides it. An x-ray line of dialogue would read as
##     HUD, and HUD is a promise that the thing is important;
##   · hard-capped concurrent (Tuning.speech_bubble_max) with a static count, so
##     a saucer hoovering a row of six people cannot paper the screen;
##   · never created at all past speech_bubble_range — a label you can't read is
##     a mesh you paid for.
##
## Lives as a child of the specimen, so it rides the beam up with them and dies
## with them when the voomp frees the body mid-sentence. That is correct: the
## line is theirs, not the world's.

const FADE_FRAC := 0.34        # last third of the life fades out

static var _live := 0          # concurrent bubbles; decremented in _exit_tree

var _t := 0.0
var _life := 2.0
var _rise := 0.0


## Is there room for another line right now, and is `host` close enough to be
## worth one? Asked BEFORE instantiating — the cheap check must come first.
static func has_room(host: Node3D) -> bool:
	if not Tuning.speech_bubbles or not is_instance_valid(host):
		return false
	if _live >= Tuning.speech_bubble_max:
		return false
	if not host.is_inside_tree():
		return false
	var cam := host.get_viewport().get_camera_3d()
	if cam == null:
		return false   # no camera = nobody to read it (headless, between scenes)
	return cam.global_position.distance_to(host.global_position) \
			<= Tuning.speech_bubble_range


## Configure and attach. Caller does `var b := BUBBLE.new(); b.setup(...)` then
## adds it to the specimen — see crowd_voice.gd, the only caller.
func setup(line_text: String, tint: Color) -> void:
	text = line_text
	_life = Tuning.speech_bubble_s
	font_size = 64                                  # rasterised once, shared atlas
	pixel_size = Tuning.speech_bubble_size / 64.0    # …world size comes from here
	outline_size = 14                                # the legibility, on any world
	modulate = tint
	outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	fixed_size = false
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	position = Vector3.UP * Tuning.speech_bubble_height
	# the label must not inherit the specimen's spin (human.gd rotates the body
	# through the whole draw-up) or the text would tumble with them
	top_level = false
	_live += 1


func _exit_tree() -> void:
	_live = maxi(_live - 1, 0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
		return
	# drift up a little and fade — a shout leaving, not a nameplate sitting there
	_rise += delta * 0.35
	position = Vector3.UP * (Tuning.speech_bubble_height + _rise)
	var u := _t / _life
	if u > 1.0 - FADE_FRAC:
		var f := (1.0 - u) / FADE_FRAC
		modulate.a = f
		outline_modulate.a = 0.85 * f
