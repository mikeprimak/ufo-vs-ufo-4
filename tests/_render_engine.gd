extends Node
## Renders the ACTUAL game engine (scripts/ufo_engine.gd) to a WAV — the check
## that the live port still matches what Mike approved (travel_mix_v4).
## Run: … --headless tests/_render_engine.tscn -- "out/dir" [seconds]
##
## Uses the engine's own _sample() with a fixed RNG seed, the same tanh master
## stage as its _process, and no body (the wreck fade never engages). Compare
## the output's RMS / bed share / warble share / accent schedule against the
## approved render before trusting any retune.

const RATE := 22050


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var secs: float = float(args[1]) if args.size() > 1 else 100.0
	var engine_script: GDScript = load("res://scripts/ufo_engine.gd")
	var eng: Object = engine_script.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	eng.set("_rng", rng)
	eng.call("_build_tables")
	var pcm := StreamPeerBuffer.new()
	for i in int(secs * RATE):
		var v: float = tanh(eng.call("_sample") * Tuning.engine_master)
		pcm.put_16(int(clampf(v, -1.0, 1.0) * 32767.0))
	eng.free()
	var path := dir + "/engine_live_render.wav"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % path)
	else:
		var head := StreamPeerBuffer.new()
		head.put_data("RIFF".to_ascii_buffer())
		head.put_32(36 + pcm.data_array.size())
		head.put_data("WAVE".to_ascii_buffer())
		head.put_data("fmt ".to_ascii_buffer())
		head.put_32(16)
		head.put_16(1)
		head.put_16(1)
		head.put_32(RATE)
		head.put_32(RATE * 2)
		head.put_16(2)
		head.put_16(16)
		head.put_data("data".to_ascii_buffer())
		head.put_32(pcm.data_array.size())
		f.store_buffer(head.data_array)
		f.store_buffer(pcm.data_array)
		f.close()
		print("wrote %s" % path)
	get_tree().quit()
