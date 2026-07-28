extends Node
## Throwaway: render each sound-lab voicing to a 16-bit WAV so they can be
## auditioned outside the engine. Reuses sound_lab.gd's DSP directly (a fresh
## instance per voicing, so filter state never bleeds between them) rather than
## duplicating it — the files and the bench must never disagree.
##
## 40 seconds each, because the only question left about a constant sound is
## whether it wears thin, and that cannot be judged in five.
##
## SEAMLESS LOOP: 40s is an exact whole number of cycles of every component in
## STEADY (150 / 2.0 / 28 Hz), DEEP (112 / 1.4 / 26) and SHIMMER (188 / 2.6 /
## 34), so the last sample runs into the first with no discontinuity and those
## three can be looped forever in any player — which is how they will actually
## be heard in game. They get no fades, deliberately: a fade is what would break
## the loop. DRIFT's LFOs are incommensurate by design and cannot loop, so it
## alone is faded.

const RATE := 22050
const GAIN := 1.35
const SECS := 40.0
const WARMUP := 2.0    # discarded: lets the filter reach its steady state
const FADE := 0.15     # DRIFT only

@export var out_dir := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else out_dir
	var lab_script: GDScript = load("res://tests/sound_lab.gd")
	var names: Array = lab_script.get_script_constant_map()["NAMES"]
	for design in names.size():
		var lab: Object = lab_script.new()
		lab.set("_design", design)
		lab.set("_depth", 1.0)
		# every voicing loops now: sound_lab snaps each frequency to the LOOP_S
		# grid, so 40s is a whole number of cycles of every component
		var path: String = "%s/ufo_%d_%s_loop.wav" % [dir, design + 1,
				String(names[design]).to_lower()]
		_render(lab, path, true)
		lab.free()
	print("done")
	get_tree().quit()


func _render(lab: Object, path: String, loops: bool) -> void:
	var pcm := StreamPeerBuffer.new()
	for i in int((WARMUP + SECS) * RATE):
		var t := float(i) / float(RATE)
		lab.set("_t", t - WARMUP)   # so the recorded region starts at phase zero
		var v: float = tanh(lab.call("_sample") * GAIN)
		if t < WARMUP:
			continue
		if not loops:
			var rt := t - WARMUP
			v *= minf(minf(rt / FADE, (SECS - rt) / FADE), 1.0)
		pcm.put_16(int(clampf(v, -1.0, 1.0) * 32767.0))
	_write_wav(path, pcm.data_array)


func _write_wav(path: String, data: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % path)
		return
	var head := StreamPeerBuffer.new()
	head.put_data("RIFF".to_ascii_buffer())
	head.put_32(36 + data.size())
	head.put_data("WAVE".to_ascii_buffer())
	head.put_data("fmt ".to_ascii_buffer())
	head.put_32(16)          # PCM chunk size
	head.put_16(1)           # format: PCM
	head.put_16(1)           # channels: mono
	head.put_32(RATE)
	head.put_32(RATE * 2)    # byte rate = rate * channels * bytes-per-sample
	head.put_16(2)           # block align
	head.put_16(16)          # bits per sample
	head.put_data("data".to_ascii_buffer())
	head.put_32(data.size())
	f.store_buffer(head.data_array)
	f.store_buffer(data)
	f.close()
	print("wrote %s (%d bytes)" % [path, data.size()])
