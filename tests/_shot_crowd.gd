extends Node3D
## Windowed look-check for THE CROWD (2026-08-10) — the parts the behaviour
## probe cannot judge: does a posed figure actually READ as a person mid-stride,
## is the panic silhouette legible from a saucer's distance, and is the speech
## bubble the right size (a label is either invisible at range or a wall).
##
## Run WINDOWED (the crowd's whole point is what it looks like):
##   godot --path . tests/_shot_crowd.tscn -- "C:/some/dir"
##
## Not a pass/fail harness. It writes PNGs and quits; the verdict is Mike's.

const HUMAN := preload("res://scenes/ground/human.tscn")
const LIVESTOCK := preload("res://scenes/ground/livestock.tscn")
const ArtPipeline := preload("res://scripts/art_pipeline.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "."
	ArtPipeline.declare_palette(ArtPipeline.PALETTE_NIGHT)
	_build_world()

	var crowd: Array[Node3D] = []
	for i in 10:
		var h: Node3D = HUMAN.instantiate()
		add_child(h)
		h.global_position = Vector3(float(i % 5) * 2.4 - 4.8, 0.0,
				-2.0 + float(i / 5) * 3.0)
		crowd.append(h)
	var cow: Node3D = LIVESTOCK.instantiate()
	add_child(cow)
	cow.global_position = Vector3(7.0, 0.0, 0.0)

	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.global_position = Vector3(0.0, 3.4, 12.0)
	cam.look_at(Vector3(0.0, 1.0, 0.0))
	cam.make_current()

	# ── unbothered: the idle pose spread dress_pickup rolls ──
	for i in 90:
		await get_tree().process_frame
	await _shoot(dir, "crowd_idle")

	# ── mid-stride, close: does the walking pose + bob read as walking? ──
	cam.global_position = Vector3(0.0, 2.0, 5.5)
	cam.look_at(Vector3(0.0, 0.9, 0.0))
	for i in 120:
		await get_tree().process_frame
	await _shoot(dir, "crowd_walking_close")

	# ── THE PANIC, from a saucer's eye — hands up, then running ──
	cam.global_position = Vector3(0.0, 9.0, 14.0)
	cam.look_at(Vector3(0.0, 0.0, 0.0))
	crowd[0].begin_abduct(self)          # `self` stands in for the saucer
	for i in 8:
		await get_tree().process_frame
	await _shoot(dir, "crowd_panic_freeze")   # the hands-up beat + the bubbles
	for i in 45:
		await get_tree().process_frame
	await _shoot(dir, "crowd_panic_run")

	# ── the label at range: legible, or a wall? ──
	cam.global_position = Vector3(0.0, 12.0, 34.0)
	cam.look_at(Vector3(0.0, 0.0, 0.0))
	var talker: Node3D = crowd[5]
	preload("res://scripts/crowd_voice.gd").speak(talker,
			preload("res://scripts/abductee_lines.gd").ABDUCTED)
	for i in 6:
		await get_tree().process_frame
	await _shoot(dir, "crowd_bubble_range")
	get_tree().quit()


func _build_world() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400.0, 2.0, 400.0)
	shape.shape = box
	shape.position = Vector3(0.0, -1.0, 0.0)
	floor_body.add_child(shape)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.13, 0.17)
	plane.material = mat
	mi.mesh = plane
	floor_body.add_child(mi)
	add_child(floor_body)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	light.light_energy = 0.9
	add_child(light)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.06, 0.1)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.3, 0.34, 0.45)
	e.ambient_light_energy = 0.5
	env.environment = e
	add_child(env)


func _shoot(dir: String, shot_name: String) -> void:
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join("%s.png" % shot_name))
	print("shot %s" % shot_name)
