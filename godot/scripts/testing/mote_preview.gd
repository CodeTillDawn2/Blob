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
	if not OS.get_cmdline_user_args().has("--sewer"):
		await _blackwater()
		quit(1 if _failed else 0)
		return
	var sewer := preload("res://scenes/sewer_poc/sewer_escape.tscn").instantiate()
	root.add_child(sewer)
	current_scene = sewer
	await _frames(40)
	await _shot("01-basin")
	var hero := sewer.get_node("GelatinousHero") as GelatinousHero
	sewer.get_node("HeroHUD").hide()
	sewer.get_node("SewerHUD").hide()
	var portrait := Camera3D.new()
	sewer.add_child(portrait)
	var focus := hero.global_position + Vector3.UP * 0.102
	portrait.global_position = focus + Vector3(0.19, 0.13, 0.36)
	portrait.look_at(focus)
	portrait.near = 0.01
	portrait.fov = 51
	portrait.make_current()
	await _frames(3)
	await _shot("02-portrait")
	sewer.queue_free()
	await process_frame
	await process_frame

	var gym := preload("res://scenes/playground/test_gym.tscn").instantiate()
	root.add_child(gym)
	current_scene = gym
	hero = gym.get_node("GelatinousHero") as GelatinousHero
	hero.growth.passive_growth_enabled = false
	await _frames(33)
	var shop: Control = gym.get_node("HeroHUD/ShopLayer/UpgradeMenu")
	shop.call("open_for", hero)
	await process_frame
	await _shot("03-upgrades")
	shop.call("_buy_selected")
	shop.call("_close")
	hero.growth.purchase(&"tentacles")
	hero.growth.purchase(&"splashdown")
	await _frames(18)
	Input.action_press("slingshot_charge")
	await _frames(37)
	await _shot("04-draw")
	Input.action_press("morph_reset")
	await _frames(2)
	Input.action_release("morph_reset")
	Input.action_release("slingshot_charge")
	await _frames(18)
	gym.get_node("HeroHUD").hide()
	var camera := Camera3D.new()
	gym.add_child(camera)
	camera.fov = 49
	camera.global_position = hero.global_position + Vector3(1.5, 3.0, 2.45)
	camera.look_at(hero.global_position + Vector3(0.0, 0.48, -0.85))
	camera.make_current()
	Input.action_press("tentacle_attack")
	await _frames(2)
	Input.action_release("tentacle_attack")
	await _frames(14)
	await _shot("05-tentacles")
	await _frames(35)
	Input.action_press("jump_climb")
	await _frames(16)
	Input.action_release("jump_climb")
	Input.action_press("morph_flatten")
	await _frames(2)
	Input.action_release("morph_flatten")
	for i in range(18):
		if hero.get_telemetry()["splash_cooldown"] > 0.0:
			break
		await physics_frame
	await _frames(7)
	await _shot("06-splash")
	# Let the last impact finish and release the scene before closing the renderer.
	await _frames(35)
	gym.queue_free()
	await process_frame
	await process_frame
	quit(1 if _failed else 0)

func _blackwater() -> void:
	var level = preload("res://scenes/blackwater/blackwater.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await _frames(40)
	await _shot("01-droplet")
	Input.action_press("move_right")
	await _frames(8)
	Input.action_release("move_right")
	Input.action_press("morph_tower")
	await _frames(2)
	Input.action_release("morph_tower")
	await _frames(20)
	await _shot("02-tower")
	Input.action_press("morph_reset")
	Input.action_press("move_forward")
	await _frames(12)
	Input.action_release("morph_reset")
	Input.action_release("move_forward")
	level.run.x = 0.0
	var run = level.run
	var hero = level.hero
	run.lock = 1
	run.z = 1.55
	level.started = true
	level.build_lock()
	await _frames(8)
	level.shop.open_for(hero)
	await process_frame
	level.shop._buy_selected()
	level.shop._buy_selected()
	level.shop._close()
	await _frames(8)
	Input.action_press("tentacle_attack")
	await _frames(2)
	Input.action_release("tentacle_attack")
	await _frames(14)
	await _shot("03-shoal")
	await _frames(60)
	for sample in [12,24,39]:
		run.lock = sample
		run.z = 0.0
		run.x = 0.0
		run.eaten = 3 if sample == 39 else 0
		run.spent_kg = 0.0
		run.taken.fill(false)
		run.opened.fill(false)
		level.started = true
		level.build_lock()
		await _frames(20)
		await _shot("scale-%02d" % (sample + 1))
	level.queue_free()
	await process_frame
	await process_frame
