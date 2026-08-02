extends Node
## ENGINE BED/WARBLE REBALANCE A/B (2026-08-01 user ask: "de emphasis the low
## end and emphasize the medium wobble. as a test/iteration").
##
## The converged recipe is untouched — this only moves the two LAYER GAINS the
## mix already exposes (Tuning.engine_bed_gain / engine_warble_gain). Renders
## the CURRENT balance plus three candidates at rising warble shares, each
## LEVEL-MATCHED to the current render's RMS by recalibrating engine_master
## (the loudest candidate must not win on loudness — the travel-sound rule).
##
## Run: godot --headless --path . tests/_render_engine_ab.tscn -- "out/dir"
## Prints the calibrated (bed, warble, master) triple per candidate — applying
## a winner is exactly those three Tuning edits.

const RATE := 22050
const CAL_S := 20.0                      # calibration pass length
const OUT_S := 30.0                      # final render length
## Power shares relative to the approved mix (bed 90% / warble 10%): gains are
## the approved values scaled by sqrt(share ratio).
const CANDIDATES := [
	{"name": "engine_current_90_10", "bed": 0.75, "warble": 0.052},
	{"name": "engine_A_70_30", "bed": 0.661, "warble": 0.0905},
	{"name": "engine_B_50_50", "bed": 0.559, "warble": 0.1168},
	{"name": "engine_C_30_70", "bed": 0.433, "warble": 0.1383},
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	var keep_bed: float = Tuning.engine_bed_gain
	var keep_warble: float = Tuning.engine_warble_gain
	var keep_master: float = Tuning.engine_master

	# the reference loudness: the current balance at the calibrated master
	Tuning.engine_bed_gain = CANDIDATES[0]["bed"]
	Tuning.engine_warble_gain = CANDIDATES[0]["warble"]
	var target_rms := _rms(_render(CAL_S, keep_master))
	print("target RMS (current mix): %.4f" % target_rms)

	for c in CANDIDATES:
		Tuning.engine_bed_gain = c["bed"]
		Tuning.engine_warble_gain = c["warble"]
		var rms1 := _rms(_render(CAL_S, keep_master))
		var master: float = keep_master * target_rms / maxf(rms1, 0.0001)
		var buf := _render(OUT_S, master)
		var rms2 := _rms(buf)
		print("%s: bed %.3f warble %.4f -> engine_master %.2f (RMS %.4f)"
				% [c["name"], c["bed"], c["warble"], master, rms2])
		_save(dir.path_join(c["name"] + ".wav"), buf)

	Tuning.engine_bed_gain = keep_bed
	Tuning.engine_warble_gain = keep_warble
	get_tree().quit()


## Fresh engine instance per render, fixed seed — candidates differ only by the
## dials, never by the accent schedule.
func _render(secs: float, master: float) -> PackedFloat32Array:
	var engine_script: GDScript = load("res://scripts/ufo_engine.gd")
	var eng: Object = engine_script.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	eng.set("_rng", rng)
	eng.call("_build_tables")
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	for i in out.size():
		out[i] = tanh(eng.call("_sample") * master)
	eng.free()
	return out


func _rms(buf: PackedFloat32Array) -> float:
	var acc := 0.0
	for v in buf:
		acc += v * v
	return sqrt(acc / maxf(float(buf.size()), 1.0))


func _save(path: String, samples: PackedFloat32Array) -> void:
	var pcm := StreamPeerBuffer.new()
	for v in samples:
		pcm.put_16(int(clampf(v, -1.0, 1.0) * 32000.0))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % path)
		return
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
