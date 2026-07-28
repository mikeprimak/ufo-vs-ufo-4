extends Node
## Throwaway: measure each voicing's RAW output level (no master gain, no
## limiter) so the bench can level-match them.
##
## This matters more than it sounds: in an A/B the louder option wins on
## loudness alone, whatever its character. Unmatched candidates would make the
## whole listening test worthless.

const RATE := 22050
const TARGET_RMS := 0.12


func _ready() -> void:
	var lab_script: GDScript = load("res://tests/sound_lab.gd")
	var names: Array = lab_script.get_script_constant_map()["NAMES"]
	var trims := []
	for design in names.size():
		var rms := _rms(lab_script, design)
		var trim: float = TARGET_RMS / maxf(rms, 1e-9)
		trims.append(trim)
		print("%-9s rms %.4f  -> trim %.4f" % [names[design], rms, trim])
	print("TRIM := [%s]" % ", ".join(trims.map(func(t): return "%.4f" % t)))
	get_tree().quit()


## 9 seconds, skipping the first so the filter has settled before anything is
## counted. Long enough to average over several cycles of the 1.4-2.6 Hz wobble.
func _rms(lab_script: GDScript, design: int) -> float:
	var lab: Object = lab_script.new()
	lab.set("_design", design)
	lab.set("_depth", 1.0)
	lab.set("_trim_enabled", false)
	var acc := 0.0
	var counted := 0
	for i in int(10.0 * RATE):
		lab.set("_t", float(i) / float(RATE))
		var v: float = lab.call("_sample")
		if i > RATE:
			acc += v * v
			counted += 1
	lab.free()
	return sqrt(acc / float(counted))
