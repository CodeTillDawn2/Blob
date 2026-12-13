extends RefCounted

const Level = preload("res://scenes/blackwater/blackwater.tscn")
const Run = preload("res://scripts/world/blackwater_run.gd")


static func check(tree: SceneTree, errors: Array[String]) -> void:
	await _living(tree, errors)
	await _actions(tree, errors)
	var level = Level.instantiate()
	tree.root.add_child(level)
	level.set_physics_process(false)
	var run: Run = level.run
	if run.size_cm() != 1.0 or not level.hero is GelatinousHero:
		errors.append("Blackwater must start as Mote at 1 cm")
	var previous := -1
	var meals := 0
	var checked := {}
	for frame in 108000:
		if run.won:
			break
		if previous != run.lock:
			if previous >= 0:
				level.build_lock()
				await tree.process_frame
			previous = run.lock
			level.refresh()
		var old_bites := run.eaten
		var old_bar := run.next_bar()
		_navigate(run)
		if run.lock == previous:
			meals += run.eaten - old_bites
			if old_bar >= 0 and run.next_bar() != old_bar:
				checked[run.kind(old_bar)] = true
	level.refresh()
	print("Blackwater traversal seconds=",run.elapsed," meals=",meals," cm=",run.size_cm()," lock=",run.lock+1," z=",run.z," crossings=",checked.keys())
	if not run.won or run.elapsed < 640.0 or meals != 120 or not is_equal_approx(run.size_cm(),30.48) or checked.size() != 14:
		errors.append("Blackwater traversal failed at %d, z=%.2f, x=%.2f, crossing=%d, meals=%d" % [run.lock+1,run.z,run.x,run.blocked,run.eaten])
	level.queue_free()
	await tree.process_frame
	await tree.process_frame


static func _navigate(run: Run) -> void:
	# Follow the same thresholds as the player. No upgrade, teleport or unlocked
	# gate is needed on this path. Walk across the first three meals of a shoal.
	var target := 0.0
	var flat := false
	var jump := false
	var nearest := 100.0
	var forward := 1.0
	run.slipping = false
	run.tower = false
	run.bridge = false
	run.stick = false
	for i in 5:
		var distance := run.food_z(i) - run.z
		if run.eaten < 3 and not run.taken[i] and distance >= -0.7 and distance < nearest:
			target = run.food_x(i)
			nearest = distance
	if run.lock % 2 and run.eaten < 3 and run.z >= 3.48:
		forward = 0.0
	var i := run.next_bar()
	if i >= 0 and Run.BARS[i]-run.z < nearest:
		# A meal beyond a crossing must not pull steering away from the opening.
		target = 0.0
		var d: float = Run.BARS[i] - run.z
		match run.kind(i):
			"H": jump = d < 1.1
			"L","C": flat = d < 1.2
			"N","P": run.slipping = d < 1.4
			"B": run.bridge = d < 1.4
			"T": run.tower = d < 1.4
			"W": run.stick = d < 1.4
			"D":
				if d < 1.8 and run.launch_time <= 0.0:
					run.launch(0.0,1.0)
			"K","V":
				if d < 2.5 and frame_for_pull(run.elapsed):
					run.pull(i)
			"M":
				if not run.opened[i]:
					if not run.carrying:
						target = run.cargo.x
						if Vector2(run.x,run.z).distance_to(run.cargo) < 1.5:
							run.carrying = true
					elif d < 1.45:
						run.drop_cargo(Vector2(run.x,run.z))
			_: target = run.gap(i)
	run.step(1./60., Vector2(clampf((target-run.x)*4.,-1.,1.),forward),flat,jump)


static func frame_for_pull(elapsed: float) -> bool:
	return int(elapsed * 60) % 44 == 0


static func _frames(tree: SceneTree, count: int) -> void:
	for i in count:
		await tree.physics_frame


static func _actions(tree: SceneTree, errors: Array[String]) -> void:
	var level = Level.instantiate()
	tree.root.add_child(level)
	var run: Run = level.run
	var hero = level.hero
	var growth: BlobGrowthController = hero.growth
	await _frames(tree,3)
	if growth.get_max_tentacles() != 5 or not run.splash_unlocked or growth.rank_of(&"reach") <= 0 or growth.rank_of(&"quick_draw") <= 0:
		errors.append("Blackwater should start with all abilities unlocked")
	run.lock = 1
	run.z = 1.7
	level.started = true
	level.build_lock()
	await _frames(tree,2)
	Input.action_press("tentacle_attack")
	await _frames(tree,2)
	Input.action_release("tentacle_attack")
	await _frames(tree,26)
	if run.eaten != 3 or run.taken.count(true) != 3:
		errors.append("Blackwater volley did not reel in three distinct meals")
	await _frames(tree,28)
	Input.action_press("jump_climb")
	await _frames(tree,9)
	Input.action_release("jump_climb")
	Input.action_press("morph_flatten")
	await _frames(tree,2)
	Input.action_release("morph_flatten")
	await _frames(tree,8)
	if run.splash_time <= 0.0 or run.height != 0.0:
		errors.append("Blackwater dive did not land")
	Input.action_press("slingshot_charge")
	await _frames(tree,25)
	if hero.draw < 0.60:
		errors.append("Blackwater Quick draw did not accelerate charging")
	Input.action_press("morph_reset")
	await _frames(tree,2)
	Input.action_release("morph_reset")
	Input.action_release("slingshot_charge")
	await _frames(tree,3)
	if hero.aiming or run.launched:
		errors.append("Blackwater failed to cancel a launch")
	run.lock = 12
	run.z = 6.5
	level.build_lock()
	await _frames(tree,3)
	Input.action_press("tentacle_attack")
	await _frames(tree,2)
	Input.action_release("tentacle_attack")
	await _frames(tree,40)
	if not run.opened[0]:
		errors.append("Blackwater tentacle failed to open the valve")
	run.x = -1.35
	run.z = 15.0
	Input.action_press("pickup_non_organic")
	await _frames(tree,2)
	Input.action_release("pickup_non_organic")
	if not run.carrying:
		errors.append("Blackwater brass weight pickup failed")
	run.x = 0.0
	Input.action_press("expel_non_organics")
	await _frames(tree,37)
	Input.action_release("expel_non_organics")
	await _frames(tree,34)
	if not run.opened[1] or run.carrying:
		errors.append("Blackwater aimed throw failed to land on the plate")
	run.lock = 39
	run.eaten = 3
	run.z = 47.0
	level.build_lock()
	await _frames(tree,2)
	Input.action_press("move_forward")
	for i in 120:
		if run.won:
			break
		await tree.physics_frame
	Input.action_release("move_forward")
	if not run.won or not is_equal_approx(run.size_cm(),30.48):
		errors.append("Final lock should allow a one-foot finish")
	print("Blackwater controls checked full kit, volley, dive, launch, valve, plate and finish")
	level.queue_free()
	await tree.process_frame
	await tree.process_frame

static func _living(tree: SceneTree, errors: Array[String]) -> void:
	var level = Level.instantiate()
	tree.root.add_child(level)
	await _frames(tree,3)
	var hero = level.hero
	Input.action_press("morph_slip")
	await _frames(tree,2)
	Input.action_release("morph_slip")
	await _frames(tree,3)
	if not level.run.slipping:
		errors.append("Slip ignored before first movement")
	Input.action_press("move_right")
	await _frames(tree,10)
	Input.action_release("move_right")
	Input.action_press("morph_tower")
	await _frames(tree,2)
	Input.action_release("morph_tower")
	await _frames(tree,18)
	if hero.rotation.y > -1.1 or not level.run.tower or hero.morph.current_ratios.y < 1.25:
		errors.append("Mote lost his facing or tower form on release")
	for action in ["morph_slip","morph_rigid","wall_stick","morph_flatten"]:
		Input.action_press(action)
		await _frames(tree,2)
		Input.action_release(action)
		await _frames(tree,3)
		if hero.selected_form != StringName(action):
			errors.append("Form did not persist after release " + action)
	if not level.run.flat:
		errors.append("Flatten did not hide Mote")
	Input.action_press("morph_reset")
	await _frames(tree,2)
	Input.action_release("morph_reset")
	if level.run.flat or hero.selected_form != &"":
		errors.append("Relax did not clear selected form")
	var guard = level.wildlife.hunters[0]
	level.run.x = guard.position.x
	level.run.z = -guard.position.z - 0.8
	await _frames(tree,81)
	if guard.players.size() != 3 or guard.players[guard.tier] == null or level.run.loose_kg <= 0.0:
		errors.append("Living guard failed to animate, pursue or strike")
	guard.take_damage(guard.max_health,hero)
	if guard.clip != "Death":
		errors.append("Guard did not switch to death clip")
	print("Living actors checked guard contact, clips, turning, persistent forms and reset")
	level.queue_free()
	await tree.process_frame
	await tree.process_frame
