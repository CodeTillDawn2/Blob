extends Node3D

const Run = preload("res://scripts/world/blackwater_run.gd")
const JADE := Color("68ffcf")
const GOLD := Color("ffbe54")
const VIOLET := Color("b49cff")
const RUST := Color("ff6848")
const PREY := {106:"106_sludge_mite",107:"107_gutter_grub",108:"108_sewer_springtail",
	131:"131_yeast_raft",132:"132_sour_millet",133:"133_drain_gnat",134:"134_sump_roe",
	135:"135_armored_sowbug",136:"136_violet_inkcap",137:"137_furnace_roach",138:"138_algae_dumpling",
	139:"139_cistern_newt",140:"140_rotroot_bulb"}
var run: Run = Run.new()
var camera := Camera3D.new()
const Player = preload("res://scripts/hero/blackwater_player.gd")
const Wildlife = preload("res://scripts/world/blackwater_wildlife.gd")
var wildlife: Wildlife
var hero: Player
var controls: Label
var handles: Array[Node3D] = []
var weight: Node3D
var slime: MeshInstance3D
var shop: Control
var pause_guide: Label
var chamber: Node3D
var bars: Array[Node3D] = []
var meals: Array[Node3D] = []
var door: Node3D
var district_label: Label
var growth: Label
var hint: Label
var clock: Label
var track: ColorRect
var banner: Label
var paused := false
var started := false
var cache := {}
var surfaces := {}
var light := OmniLight3D.new()
var _last_lock := -1


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(camera)
	camera.fov = 58
	camera.near = 0.05
	camera.far = 54
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b191b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4ccd2")
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color("153237")
	env.fog_density = 0.032
	camera.environment = env
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-58,-32,0)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 28
	add_child(light)
	light.light_color = JADE
	light.light_energy = 1.7
	light.omni_range = 5.
	hero = preload("res://scenes/blackwater/blackwater_player.tscn").instantiate() as Player
	hero.run = run
	hero.meals = meals
	hero.handles = handles
	add_child(hero)
	camera.make_current()
	build_hud()
	build_lock()
	refresh()

func material(color: Color, emission := 0.) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = emission > 0
	mat.emission = color
	mat.emission_energy_multiplier = emission
	return mat

func box(parent: Node3D, pos: Vector3, dims: Vector3, color: Color, glow := 0.) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	mesh.material = material(color,glow)
	node.mesh = mesh
	parent.add_child(node)
	node.position = pos
	return node

func model(parent: Node3D, key: String, pos: Vector3, dims: Vector3) -> Node3D:
	if not cache.has(key):
		cache[key] = load("res://drowned_vault/models/" + key + ".glb")
	var node: Node3D = cache[key].instantiate()
	# The atlas carries surface wear. The GLB vertex colors carry the palette.
	for part: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var original := part.mesh.surface_get_material(i) as StandardMaterial3D
			if not original:
				continue
			if not surfaces.has(original):
				var tinted := original.duplicate() as StandardMaterial3D
				tinted.vertex_color_use_as_albedo = true
				surfaces[original] = tinted
			part.set_surface_override_material(i,surfaces[original])
	parent.add_child(node)
	node.position = pos
	node.scale = dims
	return node

func build_lock() -> void:
	if chamber:
		chamber.process_mode = Node.PROCESS_MODE_DISABLED
		chamber.queue_free()
	run.live_food.clear()
	chamber = Node3D.new()
	add_child(chamber)
	wildlife = Wildlife.new()
	chamber.add_child(wildlife)
	wildlife.setup(run,hero)
	slime = MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = 0.23
	globe.height = 0.44
	globe.material = material(JADE,1.4)
	slime.mesh = globe
	chamber.add_child(slime)
	bars.clear()
	meals.clear()
	handles.clear()
	weight = null
	hero.weight = null
	if _last_lock != run.lock:
		run.set_cargo()
		_last_lock = run.lock
	var district := run.district()
	var warm := GOLD.lerp(RUST, (district % 4) * 0.25)
	# Outer banks sit below the towpath. Water glints through the reeds.
	box(chamber,Vector3(0,-0.32,-24),Vector3(16,0.1,68),Color("123935"))
	box(chamber,Vector3(0,-0.18,-24),Vector3(9.94,0.14,68),Color("25322c"))
	var landmarks := preload("res://scripts/world/blackwater_scale.gd").new()
	chamber.add_child(landmarks)
	landmarks.build(self,run)
	for j in range(7):
		var z: float = -7.9 * j
		var bank: int = -1 if j % 2 == 0 else 1
		var p := Vector3(bank*4.8,1.28,z-3.8)
		if bank < 0 or district >= 4:
			var lantern_scale := 2.8 * run.units_per_cm()
			p.y = 0.12 + 0.8*lantern_scale
			model(chamber,"056_familiar_lantern_lod1",p-Vector3.UP*0.78*lantern_scale,Vector3.ONE*lantern_scale)
		var lamp := OmniLight3D.new()
		chamber.add_child(lamp)
		lamp.position = p
		lamp.light_color = warm
		lamp.omni_range = 6.8
		lamp.light_energy = 2.65
		if district >= 3:
			var prop: String = "127_fungal_seep" if (j+district)%3 == 0 else "123_reed_jam"
			var plant := model(chamber,prop+"_lod1",Vector3(bank*5.43,-0.19,z+0.63*bank),Vector3.ONE*1.1)
			plant.rotation.y = -bank*1.3
	for i in 5:
		var meal := Node3D.new()
		chamber.add_child(meal)
		meals.append(meal)
		meal.position = Vector3(run.food_x(i),0.52,-run.food_z(i))
		var id: int = Run.DIET[district][(run.lock+i)%3]
		if i == 4 or (i == 0 and run.lock % 2 == 1):
			wildlife.add_prey(i)
		else:
			var prey := model(meal,PREY[id],Vector3(0,0.04,0),Vector3.ONE)
			var part := prey.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
			var bounds := part.mesh.get_aabb().size
			# Preserve authored centimetres, with a limit for unusually large forage.
			prey.scale = Vector3.ONE * minf(100.0*run.units_per_cm(), 1.1/bounds[bounds.max_axis_index()])
			prey.position.y = -0.40 + 0.5*prey.scale.y*bounds.y
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.54
		torus.outer_radius = 0.605
		torus.material = material(GOLD,1.8)
		ring.mesh = torus
		meal.add_child(ring)
		ring.position.y = -0.38
	for i in 3:
		var bar := Node3D.new()
		chamber.add_child(bar)
		bars.append(bar)
		bar.position.z = -Run.BARS[i] - 0.57
		var handle := Node3D.new()
		chamber.add_child(handle)
		handle.position = Vector3(0.0, 0.84, -Run.BARS[i] + 0.18)
		handles.append(handle)
		match run.kind(i):
			"L":
				model(bar,"111_blackwater_course_lod1",Vector3(0,0.59,0),Vector3(5,0.75,1.))
				box(bar,Vector3(0,0.61,0),Vector3(10,0.11,0.67),VIOLET,1.3)
			"H":
				model(bar,"117_blackwater_grating_lod1",Vector3(0,0.31,0),Vector3(5,1.,0.43))
				box(bar,Vector3(0,0.55,0),Vector3(10,0.12,0.89),RUST,1.3)
			"G", "S":
				for k in [-1,1]:
					model(bar,"111_blackwater_course_lod1",Vector3(k*5.1,0,0),Vector3(3.38,0.87,1.))
					box(bar,Vector3(k*1.72,0.9,0),Vector3(0.09,1.8,0.67),JADE,1.5)
			_:
				_build_crossing(bar, handle, i)
	model(chamber,"112_sump_arch_lod1",Vector3(0,0,-49),Vector3(2.25,1.55,1.6))
	for k in [-1,1]:
		model(chamber,"111_blackwater_course_lod1",Vector3(k*4.55,0,-49),Vector3(1.75,1.65,1.))
	door = Node3D.new()
	chamber.add_child(door)
	door.position.z = -48.6
	for plank in range(-4,5):
		var h := 3.24 - 0.048 * plank * plank
		box(door,Vector3(plank*0.46,h*0.5,0),Vector3(0.446,h,0.21),Color("734529") if plank%2 else Color("5b351e"))
	for y in [0.58,2.07]:
		box(door,Vector3(0,y,0.13),Vector3(4.14,0.18,0.085),Color("383e42"))
		for x in [-1.84,-0.46,0.46,1.84]:
			box(door,Vector3(x,y,0.19),Vector3.ONE*0.09,Color("b7925c"))
	_ring(door,Vector3(0,1.34,0.22),0.33,Color("c99043")).rotation.x = PI/2
	box(chamber,Vector3(0,0.09,-48),Vector3(3.2,0.1,0.21),JADE,1.5)

func panel(parent: Node, pos: Vector2, dims: Vector2, color: Color) -> ColorRect:
	var node := ColorRect.new()
	parent.add_child(node)
	node.position = pos
	node.size = dims
	node.color = color
	return node

func label(parent: Node, pos: Vector2, dims: Vector2, color: Color, font_size: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var node := Label.new()
	parent.add_child(node)
	node.position = pos
	node.size = dims
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_color_override("font_color",color)
	node.add_theme_font_size_override("font_size",font_size)
	return node

func build_hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var ink := Color(0.012,0.04,0.055,0.92)
	panel(ui,Vector2.ZERO,Vector2(1280,78),ink)
	district_label = label(ui,Vector2(30,7),Vector2(450,60),JADE,24,HORIZONTAL_ALIGNMENT_LEFT)
	growth = label(ui,Vector2(430,7),Vector2(420,60),GOLD,22)
	clock = label(ui,Vector2(845,7),Vector2(405,60),Color.WHITE,19,HORIZONTAL_ALIGNMENT_RIGHT)
	track = panel(ui,Vector2(0,75),Vector2(1,3),JADE)
	panel(ui,Vector2(0,628),Vector2(1280,92),ink)
	hint = label(ui,Vector2(0,630),Vector2(1280,44),GOLD,23)
	controls = label(ui,Vector2(0,674),Vector2(1280,32),Color("b5cacc"),16)
	banner = label(ui,Vector2(130,173),Vector2(1020,100),JADE,28)
	pause_guide = label(ui,Vector2(130,273),Vector2(1020,270),Color.WHITE,19)
	for surface in [banner,pause_guide]:
		var bg := StyleBoxFlat.new()
		bg.bg_color = ink
		surface.add_theme_stylebox_override("normal",bg)
	shop = preload("res://scripts/ui/upgrade_menu.gd").new()
	ui.add_child(shop)
	shop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ring(parent: Node3D, at: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.78
	torus.outer_radius = radius
	torus.material = material(color,1.5)
	ring.mesh = torus
	parent.add_child(ring)
	ring.position = at
	return ring


func _build_crossing(bar: Node3D, handle: Node3D, i: int) -> void:
	var kind := run.kind(i)
	var teal := Color("67dfff")
	match kind:
		"N","P":
			var edge := 0.36 if kind == "N" else 0.85
			for k in [-1,1]:
				model(bar,"117_blackwater_grating_lod1",Vector3(k * (2.5 + edge * 0.5),0.64,0),Vector3((5.0-edge)*0.5,2.1,0.42))
				box(bar,Vector3(k*edge,0.85,0.18),Vector3(0.075,1.7,0.12),teal,1.5)
			if kind == "P":
				for n in 9:
					var t := float(n)/8.0
					_ring(bar,Vector3(1.15*sin(t*PI),0.68,0.57-2.8*t),0.8,teal).rotation.x = PI/2
		"T","W":
			var h := 1.48 if kind == "T" else 1.95
			model(bar,"111_blackwater_course_lod1",Vector3.ZERO,Vector3(5.0,h,0.62))
			box(bar,Vector3(0,h,0),Vector3(9.8,0.12,0.65),teal,1.3)
			for k in [-1,1]:
				box(bar,Vector3(0.24*k,0.94,0.68),Vector3(0.1,0.77,0.08),teal,1.7).rotation.z = k * 0.76
		"B":
			box(bar,Vector3(0,0.045,-0.25),Vector3(10,0.09,2.7),Color("05101a"))
			for z in [1.1,-1.6]:
				box(bar,Vector3(0,0.1,z),Vector3(10,0.08,0.095),teal,1.9)
		"D":
			for k in range(-6,7):
				box(bar,Vector3(k*0.76,0.7,0),Vector3(0.68,1.44,0.25),Color("80432a"))
			for k in [-1,1]:
				box(bar,Vector3(0,0.76,0.17),Vector3(2.0,0.12,0.12),RUST,2.0).rotation.z = k * 0.65
		"V","K","M":
			model(bar,"117_blackwater_grating_lod1",Vector3(0,0.9,0),Vector3(5,2.6,0.6))
			if kind == "M":
				_ring(bar,Vector3(0,0.13,1.57),1.13,GOLD)
				weight = Node3D.new()
				chamber.add_child(weight)
				model(weight,"045_moonweight_lod1",Vector3.ZERO,Vector3.ONE*1.7)
				_ring(weight,Vector3.ZERO,0.46,GOLD)
				hero.weight = weight
			else:
				if kind == "V":
					model(handle,"021_sluice_wheel_lod1",Vector3(0,-0.84,-0.2),Vector3.ONE)
				_ring(handle,Vector3.ZERO,0.54,GOLD).rotation.x = PI/2
				for n in 3:
					box(handle,Vector3(0,0,0.05),Vector3(0.82,0.075,0.09),GOLD,1.3).rotation.z = n * PI/3
		"C":
			var guard := model(bar,"141_blind_lamprey",Vector3(0,1.24,0),Vector3.ONE)
			guard.rotation.y = PI/2
			model(bar,"121_scum_pool_lod1",Vector3(0,0.05,1.2),Vector3(4.7,0.14,1.45))
			model(bar,"117_blackwater_grating_lod1",Vector3(0,0.66,0),Vector3(5.0,0.28,0.4))
			box(bar,Vector3(0,0.59,0.28),Vector3(10,0.06,0.06),RUST,2.0)


func key(k: String, pad: String) -> String:
	return pad if hero.using_gamepad else k


func _crossing_hint(i: int) -> String:
	match run.kind(i):
		"L": return "Low lintel   /   Tap " + key("C","B") + " to flatten"
		"H": return "Hot grate   /   Hold " + key("Space","A") + " to jump just before the strip"
		"S": return "Moving sluice   /   Follow the green opening"
		"N": return "Narrow bars   /   Center yourself and tap " + key("Shift","LB") + " to slip through"
		"P": return "Stone culvert   /   Use " + key("Shift + W","LB + forward") + " at the blue rings"
		"T": return "High shelf   /   Use " + key("E + W","Y + forward") + " to tower over the ledge"
		"B": return "Broken path   /   " + key("Tap B","Toggle D-pad Right") + " to bridge, or launch across"
		"W": return "Climb   /   Use " + key("V + W","RB + forward") + " against the wall, then jump or crest it"
		"D": return "Cracked boards   /   Near the X, hold " + key("LMB or H","RT") + " past 60% and release"
		"V": return "Sluice wheel   /   Move close to the wheel and pull with " + key("F","X")
		"K":
			if run.side() >= 1.22:
				return "Heavy enough   /   Rip off the lock with " + key("F","X")
			return "Lock pins   %d / 3     •     %s" % [run.pins, ("Tap " + key("F","X") + " now") if run.pin_lit() else "Wait for the wheel to light"]
		"M":
			if run.carrying:
				return "Moon seal   /   Tap " + key("X","LT") + " on the ring or hold, aim and release to throw"
			return "Moon seal   /   Grab the weight with " + key("Tab or F","D-pad Down or X") + " and carry it to the ring"
		"C": return "Lamprey   /   Hide with " + key("C","B") + " or use Splashdown to stun it and recover slime"
	return "Broken wall   /   Steer between the green lights"


func guidance() -> String:
	if hero.aiming:
		return "%s    %d%%     •     Release to fire    /    %s to cancel" % ["Throw" if hero.throwing else "Launch", roundi(hero.draw * 100.0), key("R","D-pad Left")]
	if not started:
		return "Eat three meals to open each lock. Move to begin or press " + key("F","X") + " to reach for prey."
	if run.hit_time > 0.0:
		return "Recover the glowing slime   /   Flatten to hide, or launch into a hunter"
	if run.in_pipe:
		return "Flow through the pipe   /   Keep moving forward"
	var i := run.next_bar()
	if i >= 0 and not run.opened[i] and Run.BARS[i] - run.z < 5.6:
		return _crossing_hint(i)
	for hunter in wildlife.hunters:
		if hunter.state in [&"Alert", &"Chase", &"Attack"]:
			return hunter.species + "   /   Tap " + key("C","B") + " to hide or launch into it"
	if run.eaten == Run.MEALS:
		if run.lock == Run.LOCKS-1 and run.spent_kg > 0.0:
			return "Recover to 30.48 cm   /   Eat spare meals or " + ("let Mote regrow" if run.regrow else "enable growth with " + key("T","D-pad Up then Y"))
		return "Gate open   /   Cross the green line in the center"
	if run.lock % 2 == 1 and run.z < 4.6:
		return "Feeding shoal   /   Aim near the center and tap " + key("F","X") + " to grab up to %d at once" % hero.growth.get_max_tentacles()
	for n in 5:
		if not run.taken[n] and run.food_z(n) >= run.z - 0.9:
			return "Eat the gold-ringed prey    /    %d more to open the gate" % (3-run.eaten)
	return "Backtrack for missed prey   /   Follow the gold rings behind you"


func refresh(dt: float = 1.0/60.0) -> void:
	var t: float = run.elapsed
	hero.sync_course(dt)
	wildlife.update_actors(started and not paused and not run.won)
	slime.visible = run.loose_kg > 0.0
	slime.position = Vector3(run.loose_at.x,0.36+0.1*sin(t*5.0),-run.loose_at.y)
	light.position = hero.position + Vector3(0,1.65,0.6)
	var rig := hero.camera_rig
	rig._yaw = clampf(rig._yaw, -0.68, 0.68)
	var zoom := clampf(rig._zoom_mult,0.75,1.23) * lerpf(1.04,0.88,run.district()/9.0)
	var focus := Vector3(run.x*0.52,0.16+run.height*0.36,-run.z-2.56)
	camera.position = focus + Vector3(0,clampf(8.5 - (rig._pitch-HeroCameraRig.REST_PITCH)*6.0,4.7,12.5),8.06).rotated(Vector3.UP,rig._yaw) * zoom
	camera.look_at(focus)
	for i in 5:
		if meals[i].has_meta("reeling"):
			continue
		meals[i].visible = run.food_available(i)
		meals[i].rotation.y = t*1.15+i
		meals[i].position = Vector3(run.food_x(i), 0.52 + 0.07*sin(t*3.+i), -run.food_z(i))
	for i in 3:
		if run.kind(i) in ["G","S"]:
			bars[i].position.x = run.gap(i)
		bars[i].visible = not run.opened[i] and (run.z < Run.BARS[i] or (run.kind(i) == "P" and run.in_pipe))
		handles[i].visible = bars[i].visible
		if run.kind(i) == "K":
			handles[i].scale = Vector3.ONE * (1.0 if run.pin_lit() or run.side() >= 1.22 else 0.55)
	door.visible = run.eaten < Run.MEALS or (run.lock == Run.LOCKS - 1 and run.spent_kg > 0.0)
	district_label.text = "%02d    /    %s" % [run.district()+1,Run.DISTRICTS[run.district()]]
	growth.text = "%.2f cm   •   %s   •   %d / 3 meals" % [run.size_cm(),hero.growth.mass_text(hero.growth.current_mass),run.eaten]
	clock.text = "LOCK   %02d / 40        %02d:%02d" % [run.lock+1,int(t/60.),int(t)%60]
	track.size.x = 1280.*(run.lock+run.z/Run.LENGTH)/Run.LOCKS
	hint.text = guidance()
	var buy := "Upgrades available" if hero.growth.has_affordable_upgrade() else "Body upgrades"
	controls.text = "%s   %s       •       %s   Tentacles ×%d       •       %s   Jump       •       %s   %s       •       %s   Controls" % [key("U","D-pad Up"),buy,key("F","X"),hero.growth.get_max_tentacles(),key("Space","A"),key("C","B"),"Dive" if run.splash_unlocked and run.height > 0 else "Flatten",key("Esc","Start")]
	if hero.selected_form != &"":
		var form := str(hero.selected_form).trim_prefix("morph_").replace("_"," ").capitalize()
		controls.text = "%s   •   %s  Relax       •       %s  %s       •       %s  Tentacles ×%d       •       %s  Controls" % [form,key("R","D-pad Left"),key("U","D-pad Up"),buy,key("F","X"),hero.growth.get_max_tentacles(),key("Esc","Start")]
	banner.visible = paused or run.won
	hero.victory_open = banner.visible
	banner.text = "BLACKWATER     /     Paused" if paused else "DAYLIGHT     /     1 ft × 1 ft × 1 ft\n120 meals    •    %02d:%02d    •    %s to replay" % [int(t/60.),int(t)%60,key("R","Back")]
	pause_guide.visible = paused
	if paused:
		pause_guide.text = "Tap a form to keep it. Tap again or use " + key("R","D-pad Left") + " to relax.\n\n" + key("WASD   Move      Space   Jump / kick      C   Flatten / dive      Shift   Slip\nE   Tower      V   Cling      B   Bridge      Q / Z   Sculpt      R in play   Relax\nF   Grab / operate      Tab   Pick up      X   Drop / hold to throw      LMB or H   Launch\nRMB   Orbit      Wheel   Zoom      U   Body upgrades      T   Regrow\n\nEsc   Resume       R   Restart       F1   Sewer Escape       F2   Sandbox","Left stick   Move      A   Jump / kick      B   Flatten / dive      LB   Slip\nY   Tower      RB   Cling      D-pad Right   Bridge      D-pad Left   Relax\nX   Grab / operate      D-pad Down   Pick up      LT   Drop / throw      RT   Launch\nRight stick   Orbit / aim      R3   Zoom      D-pad Up   Upgrades      Y in shop   Regrow\n\nStart   Resume       Back   Restart")


func _physics_process(dt: float) -> void:
	if paused or run.won:
		return
	var motion := Input.get_vector("move_left","move_right","move_backward","move_forward")
	if not started:
		var active := not motion.is_zero_approx()
		for action in ["tentacle_attack", "jump_climb", "slingshot_charge", "morph_tower", "morph_slip", "morph_flatten", "morph_rigid", "morph_rigid_toggle", "wall_stick", "morph_narrow_fine", "morph_widen_fine", "toggle_passive_growth"]:
			if Input.is_action_just_pressed(action):
				active = true
		if not active:
			refresh(dt)
			return
		started = true
	var previous: int = run.lock
	var prev_hit: float = run.hit_time
	var bites: int = run.eaten
	var low: bool = run.flat
	var grounded := run.height == 0.0
	hero.drive(dt,motion)
	if run.hit_time > prev_hit:
		hero.play_sfx("alert")
		hero.trigger_rumble(0.4,0.5)
	if run.won:
		hero.play_sfx("victory")
	elif run.eaten > bites:
		hero.play_sfx("switch" if run.eaten == Run.MEALS else "absorb")
	elif low != run.flat:
		hero.play_sfx("morph")
	elif grounded and run.height > 0.0:
		hero.play_sfx("hop")
	if run.lock != previous:
		hero.play_sfx("splash")
		build_lock()
	refresh(dt)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var keyboard := event is InputEventKey
	var code := (event as InputEventKey).keycode if keyboard else KEY_NONE
	if (code in [KEY_ESCAPE,KEY_F3] or (not keyboard and event.is_action_pressed("switch_mode"))) and not run.won:
		paused = not paused
		hero.prepare_for_menu()
		hero.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
		refresh()
	elif (code == KEY_R or event.is_action_pressed("reset_level")) and (paused or run.won):
		get_tree().reload_current_scene()
	elif code == KEY_F1:
		get_tree().change_scene_to_file("res://scenes/sewer_poc/sewer_escape.tscn")
	elif code == KEY_F2:
		get_tree().change_scene_to_file("res://scenes/playground/test_gym.tscn")
