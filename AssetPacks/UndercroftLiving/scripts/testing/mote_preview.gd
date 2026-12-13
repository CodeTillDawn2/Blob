extends SceneTree
## Fleet preview of real runtime scenes. Output directory is supplied by blob-godot-preview.

var _out: String
var _failed := false


func _initialize() -> void:
	_out = OS.get_environment("MOTE_PREVIEW_OUT")
	var args := OS.get_cmdline_user_args()
	var option := args.find("--out")
	if option >= 0 and option + 1 < args.size():
		_out = args[option + 1]
	call_deferred("_capture")


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	if picture == null or picture.is_empty() or picture.save_png(_out.path_join(filename + ".png")) != OK:
		_failed = true
		push_error("Cannot capture " + filename)
	else:
		print("MOTE_PREVIEW ", filename)


func _capture() -> void:
	if _out.is_empty() or DirAccess.make_dir_recursive_absolute(_out) != OK:
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 10.
	camera.position = Vector3(0,0,10)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101d29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dbf3ff")
	env.ambient_light_energy = 0.86
	camera.environment = env
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-38,-36,0)
	sun.light_energy = 1.55
	var actors := []
	var names := ["Goblin Minion","Kobold Warrior","Goblin Boss","Giant Spider","Mimic","Hydra","Giant Rat","Imp","Skeleton","Griffon"]
	for i in 10:
		var scene = load("res://living/"+names[i].to_lower().replace(" ","_")+".tscn")
		var actor = scene.instantiate()
		root.add_child(actor)
		actor.ai_enabled = false
		actor.automatic_lod = false
		actors.append(actor)
		var shape = actor.get_node("Body").shape
		var factor: float = 1.39 / actor.span
		actor.scale = Vector3.ONE*factor
		actor.rotation_degrees = Vector3(20,-27,0)
		actor.position = Vector3(-4+(i%5)*2,1.64-2.6*(i/5)-factor*shape.size.y*.56,0)
		var label := Label.new()
		root.add_child(label)
		label.size = Vector2(256,38)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = names[i]
		label.position = Vector2((i%5)*256,286+333*(i/5))
		label.add_theme_font_size_override("font_size",19)
		label.add_theme_color_override("font_color",Color("aee0d4"))
	for action in ["Idle","Run","Attack","Death"]:
		for actor in actors:
			actor.play_clip(action,0)
			actor.players[0].advance(0.4 if action=="Attack" else (0.21 if action=="Run" else (0.93 if action=="Death" else 0.0)))
			actor.players[0].pause()
			actor.set_process(false)
		await _frames(4)
		await _shot(action)
	for actor in actors:actor.free()
	for child in root.get_children():
		if child is Label:child.free()
	camera.free()
	sun.free()
	var demo=load("res://showcase.tscn").instantiate()
	root.add_child(demo)
	await _frames(7)
	await _shot("Showcase")
	demo.mode.button_pressed=true
	await _frames(30)
	await _shot("AI")
	quit(1 if _failed else 0)

