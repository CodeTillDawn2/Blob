extends GelatinousHero
## The course owns collisions in district units. Reuse the hero scene for morphs,
## input devices, charge indicators, sound, the living membrane and each coil.
const Course = preload("res://scripts/world/blackwater_run.gd")
const Body = preload("res://scripts/hero/blackwater_growth.gd")
const Mode = BlobMorphController.MorphMode
var run: Course
var body: Body
var meals: Array[Node3D]
var handles: Array[Node3D]
var weight: Node3D
var facing_mark := Node3D.new()
var draw := 0.0
var aiming := false
var throwing := false
var cast_delay := 0.0
var _flight := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _toss_lock := -1


func _ready() -> void:
	super()
	add_to_group(&"blackwater_mote")
	# Blackwater advances us exactly once from its lock simulation.
	set_physics_process(false)
	stomach_area.monitoring = false
	# A small chevron under the leading edge makes quarter turns readable on a cube.
	add_child(facing_mark)
	var mark_material := StandardMaterial3D.new()
	mark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark_material.albedo_color = Color("8bffda")
	for sign_x in [-1.0,1.0]:
		var arm := MeshInstance3D.new()
		var strip := BoxMesh.new()
		strip.size = Vector3(0.22,0.022,0.05)
		strip.material = mark_material
		arm.mesh = strip
		arm.position.x = sign_x * 0.085
		arm.rotation.y = -sign_x * 0.55
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		facing_mark.add_child(arm)
	body = growth as Body
	body.passive_growth_enabled = false
	body.upgrade_purchased.connect(_spend)


func is_defeated() -> bool:
	# The creature pack uses this hook to discard hidden or unavailable targets.
	return run.won or run.flat or run.clinging or run.in_pipe or (run.z >= 9.0 and run.z < 30.0)


func _spend(_ability: StringName, _rank: int, kg: float) -> void:
	run.spent_kg += kg
	run.splash_unlocked = growth.rank_of(&"splashdown") > 0


func prepare_for_menu() -> void:
	cancel_draw()
	super()


func cancel_draw() -> void:
	draw = 0.0
	aiming = false
	throwing = false
	camera_rig.set_aiming(false)
	_hide_slingshot_trajectory_beads()


func reach() -> float:
	return 3.6 * (1.35 if growth.rank_of(&"reach") else 1.0) * clampf(run.side(), 0.86, 1.25)


func _pickup(distance: float) -> bool:
	if run.cargo_gate < 0 or run.carrying or run.opened[run.cargo_gate] or _flight > 0.0:
		return false
	if not run.path_clear(run.cargo.y) or Vector2(run.x,run.z).distance_to(run.cargo) > distance:
		return false
	run.carrying = true
	play_sfx("clink")
	return true


func _meal_hit(target: Node3D) -> void:
	var i := meals.find(target)
	if i >= 0 and run.eat(i):
		play_sfx("absorb")
		trigger_rumble(0.25, 0.12)
		# Draw each meal down its own strand before dissolving.
		var tween := target.create_tween().set_parallel()
		tween.tween_property(target, "position", position + Vector3.UP * 0.42, 0.16)
		tween.tween_property(target, "scale", Vector3.ONE * 0.04, 0.18)
		tween.chain().tween_callback(target.hide)
		target.set_meta("reeling", true)


func _handle_hit(target: Node3D) -> void:
	var i := handles.find(target)
	if i >= 0 and run.kind(i) == "V":
		run.pull(i)
		play_sfx("switch")
	elif target == weight:
		_pickup(reach() * 1.5)


func cast() -> void:
	if cast_delay > 0.0:
		return
	var radius := reach()
	var i := run.next_bar()
	var origin := position + Vector3.UP * 0.5
	var action: bool = i >= 0 and run.kind(i) in ["V","K"] and not run.opened[i]
	if action and origin.distance_to(handles[i].position) <= radius:
		# Sample a pin on the input frame, even though the coil lands later.
		if run.kind(i) == "K":
			var count := run.pins
			run.pull(i)
			play_sfx("switch" if run.opened[i] or count != run.pins else "clink")
		tentacles.cast_at(handles[i].position, handles[i], radius, _handle_hit)
	elif is_instance_valid(weight) and not run.carrying and _flight <= 0.0 and not run.opened[run.cargo_gate] and run.path_clear(run.cargo.y) and origin.distance_to(weight.position) <= radius:
		tentacles.cast_at(weight.position, weight, radius, _handle_hit)
	else:
		var available: Array[Node3D] = []
		for n in meals.size():
			if run.food_available(n) and run.path_clear(run.food_z(n)) and origin.distance_to(meals[n].position) <= radius:
				available.append(meals[n])
		available.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position))
		var slots := growth.get_max_tentacles()
		for n in mini(available.size(), slots):
			var target := available[n]
			tentacles.cast_at(target.position, target, radius, _meal_hit)
		if available.is_empty():
			for n in slots:
				var direction: Vector3 = -global_basis.z.rotated(Vector3.UP, 0.28 * (n - (slots - 1) * 0.5))
				tentacles.cast_at(origin + direction * radius, null, radius, _meal_hit)
	play_sfx("tentacle")
	cast_delay = 0.69


func _aim() -> float:
	return -sin(camera_rig._yaw)


func _toss_point() -> Vector3:
	var length := 0.5 + draw * 4.8
	var point := Vector3(clampf(run.x + _aim() * length, -3.7, 3.7), 0.4, -minf(run.z + length, Course.BARS[run.cargo_gate] - 0.7))
	var plate := Vector3(0.0, 0.4, -Course.BARS[run.cargo_gate] + 1.0)
	return plate if point.distance_to(plate) < 1.15 else point


func _arc(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.UP * (4.8 * t * (1.0 - t))


func _aim_beads() -> void:
	for i in _trajectory_beads.size():
		var bead: MeshInstance3D = _trajectory_beads[i]
		var f := (i + 1) / float(_trajectory_beads.size())
		var t := f * (0.45 + 0.62 * draw)
		var pos := position + Vector3.UP * 0.52
		if throwing:
			pos = _arc(pos, _toss_point(), f)
		else:
			pos += Vector3(4.0 * _aim() * t, maxf(-run.height, (4.0 + draw * 4.0) * t - 8.5 * t * t), -Course.SPEED * t)
		bead.global_position = pos
		bead.visible = true
		bead.scale = Vector3.ONE * (1.8 if i == 11 else 0.8)


func _draw_controls(dt: float) -> void:
	if Input.is_action_just_pressed("morph_reset"):
		cancel_draw()
		selected_form = &""
		morph.set_mode(Mode.CUBE)
		camera_rig._yaw = 0.0
		camera_rig._pitch = HeroCameraRig.REST_PITCH
		return
	if not aiming and run.launch_time <= 0.0 and not run.diving:
		throwing = run.carrying and Input.is_action_just_pressed("expel_non_organics")
		aiming = throwing or Input.is_action_just_pressed("slingshot_charge")
		if aiming:
			camera_rig.set_aiming(true)
	if not aiming:
		return
	var action: String = "expel_non_organics" if throwing else "slingshot_charge"
	if Input.is_action_pressed(action):
		var rate := 1.5 if not throwing and growth.rank_of(&"quick_draw") > 0 else 1.0
		draw = minf(1.0, draw + dt * rate / 0.95)
		_aim_beads()
	elif throwing:
		if draw < 0.16:
			run.drop_cargo(Vector2(run.x,run.z))
		else:
			_flight = 0.42
			_toss_lock = run.lock
			_from = position + Vector3.UP * 0.52
			_to = _toss_point()
			run.carrying = false
		play_sfx("clink")
		cancel_draw()
	else:
		run.launch(_aim(), draw)
		play_sfx("slingshot")
		cancel_draw()


func drive(dt: float, move: Vector2) -> void:
	if _resume_guard:
		_resume_guard = false
		return
	if Input.is_action_just_pressed("toggle_passive_growth"):
		growth.toggle_passive_growth()
	run.regrow = growth.passive_growth_enabled
	var dive := run.height > 0.0 and run.splash_unlocked and run.splash_time <= 0.0
	select_form(dive)
	if Input.is_action_just_pressed("pickup_non_organic"):
		_pickup(1.65)
	if Input.is_action_just_pressed("tentacle_attack") or Input.is_action_just_pressed("debug_feed_burst"):
		cast()
	_draw_controls(dt)
	run.slipping = selected_form == &"morph_slip"
	run.stick = selected_form == &"wall_stick"
	run.tower = selected_form == &"morph_tower"
	run.bridge = selected_form == &"morph_rigid"
	var flatten := selected_form == &"morph_flatten" or (dive and Input.is_action_just_pressed("morph_flatten"))
	var sculpt := Input.get_axis("morph_narrow_fine","morph_widen_fine")
	if sculpt != 0.0:
		morph.adjust_fine_width(sculpt * stats.fine_morph_rate * dt)
	run.width = morph.current_ratios.x if morph.current_mode == Mode.CUSTOM else 1.0
	var previous := Vector3(run.x,run.height,-run.z)
	var was_diving := run.diving
	var was_stuck := run.clinging
	var previous_lock := run.lock
	run.step(dt, Vector2.ZERO if aiming else move, flatten, Input.is_action_pressed("jump_climb"))
	var heading := Vector2(run.x - previous.x, run.z + previous.z)
	if aiming or run.launch_time > 0.0:
		_facing_yaw = camera_rig._yaw
	elif heading.length_squared() > 0.000001 and previous_lock == run.lock:
		_facing_yaw = atan2(-heading.x, heading.y)
	elif move.length_squared() > 0.01:
		_facing_yaw = atan2(-move.x, move.y)
	rotation.y = lerp_angle(rotation.y, _facing_yaw, 1.0 - exp(-16.0 * dt))
	if was_diving and not run.diving:
		_show_splash_ripple(2.9)
		play_sfx("splash")
		trigger_rumble(0.36, 0.55)
	if run.clinging and not was_stuck:
		play_sfx("wall_stick")
	velocity = (Vector3(run.x,run.height,-run.z) - previous) / dt if previous_lock == run.lock else Vector3.ZERO


func _pose() -> void:
	_is_rigid_bridging = run.bridge
	_slingshot_tension = draw
	_landing_pulse = run.landing
	_damage_flash = maxf(0.0, run.hit_time * 2.0 - 1.0)
	_special_state = SpecialMoveState.SPLASHDOWN if run.diving else SpecialMoveState.NONE
	digestion.digest_pulse_strength = run.pulse
	_shader_bar_strain = 0.95 if run.slipping and run.next_bar() >= 0 and run.kind(run.next_bar()) == "N" and Course.BARS[run.next_bar()] - run.z < 0.75 else 0.0
	_shader_tube_squeeze = 1.0 if run.in_pipe else 0.0
	is_stealthed = run.flat or run.clinging
	if aiming:
		morph.set_slingshot_tension(draw)
	elif run.clinging:
		morph.set_mode(Mode.WALL_STICK)
	elif run.flat or run.diving:
		morph.set_mode(Mode.FLATTEN)
	elif run.in_pipe or run.slipping:
		morph.set_mode(Mode.SLIP)
	elif run.tower and not run.ledge:
		morph.set_mode(Mode.TOWER)
	elif run.bridge:
		morph.set_mode(Mode.RIGID_BRIDGE)
	elif morph.current_mode != Mode.CUSTOM:
		morph.set_mode(Mode.CUBE)


func sync_course(dt: float) -> void:
	body.sync_body(run.full_kg(), run.full_kg() - run.spent_kg)
	position = Vector3(run.x, 0.06 + run.height, -run.z)
	_pose()
	var s := run.side()
	var dims := morph.tick_morph(dt, s * s * s, self, 0)
	facing_mark.position = Vector3(0,0.08,-dims.z*0.5-0.23)
	facing_mark.visible = not run.won and not run.in_pipe
	_apply_dimensions(dims)
	_update_gelatinous_visuals(dt, dims, s)
	cast_delay = maxf(0.0, cast_delay - dt)
	tentacles.tick_tentacles(dt, dims)
	if is_instance_valid(weight) and run.cargo_gate >= 0:
		if _toss_lock != run.lock:
			_flight = 0.0
		if _flight > 0.0:
			_flight = maxf(0.0, _flight - dt)
			weight.position = _arc(_from, _to, 1.0 - _flight/0.42)
			if _flight <= 0.0:
				run.drop_cargo(Vector2(_to.x,-_to.z))
				play_sfx("clink")
		elif run.carrying:
			weight.position = position + Vector3(0.16,0.38,0.12) * dims
		else:
			weight.position = Vector3(run.cargo.x,0.4,-run.cargo.y)
