class_name TestGymController
extends Node3D
## Manages the interactive Mote Test Gym:
##   - Connects Hero telemetry to the live HUD
##   - Spawns Dungeon Raiders (helmet, sword, buckler + inner skeleton) and
##     Armored Boars (spiked iron collar + inner skeleton) so you can watch
##     organics slowly & gruesomely dissolve while non-organics are left behind!
##   - Supports quick reset (Backspace) to test small-vs-large traversal at any time

const PREY_SCENE: PackedScene = preload("res://scenes/world/dissolvable_prey.tscn")

@onready var hero: GelatinousHero = $GelatinousHero
@onready var hud: HeroHUD = $HeroHUD
@onready var prey_container: Node3D = $PreyContainer

var _spawn_specs: Array[Dictionary] = [
	{"pos": Vector3(-3.6, 0.65, 2.8), "type": DissolvablePrey.PreyArchetype.ADVENTURER, "name": "Dungeon Raider", "mass": 2.4},
	{"pos": Vector3(3.2, 0.55, 3.2), "type": DissolvablePrey.PreyArchetype.ARMORED_BOAR, "name": "Armored Boar", "mass": 2.0},
	{"pos": Vector3(-1.4, 0.65, 5.2), "type": DissolvablePrey.PreyArchetype.ADVENTURER, "name": "Crypt Scout", "mass": 2.4},
	{"pos": Vector3(5.2, 0.55, 0.8), "type": DissolvablePrey.PreyArchetype.ARMORED_BOAR, "name": "Dungeon Boar", "mass": 2.2},
	{"pos": Vector3(-5.8, 0.65, -2.0), "type": DissolvablePrey.PreyArchetype.ADVENTURER, "name": "Torchbearer", "mass": 2.6},
	{"pos": Vector3(0.0, 0.65, -11.0), "type": DissolvablePrey.PreyArchetype.ADVENTURER, "name": "Vault Guard", "mass": 3.4},
	{"pos": Vector3(-9.0, 0.55, -9.5), "type": DissolvablePrey.PreyArchetype.ARMORED_BOAR, "name": "Gatehouse Boar", "mass": 3.2},
	{"pos": Vector3(9.0, 3.45, -5.5), "type": DissolvablePrey.PreyArchetype.ADVENTURER, "name": "Lookout Raider", "mass": 3.8},
]

var _respawn_timer: float = 0.0


func _ready() -> void:
	var lod_mgr := ScaleLODManager.new()
	lod_mgr.name = "ScaleLODManager"
	add_child(lod_mgr)
	if hero != null and hud != null:
		hero.hero_state_updated.connect(hud.update_telemetry)
	_spawn_initial_prey()
	_spawn_practice_morsels()
	_spawn_carryable_props()
	_spawn_locked_test_doors()


func _spawn_practice_morsels() -> void:
	# One cast can reach all three from spawn after two tentacle purchases.
	for i in range(-1, 2):
		var morsel := preload("res://scenes/world/edible_morsel.tscn").instantiate() as EdibleMorsel
		morsel.morsel_radius = 0.17
		morsel.nutrition_mass = 0.06
		morsel.morsel_color = Color("edaa4e")
		morsel.gravity_scale = 0.0
		morsel.position = hero.position + Vector3(1.16 * i, 0.46 + 0.3 * i, -1.75 + absf(i) * 0.35)
		add_child(morsel)


func _spawn_locked_test_doors() -> void:
	# Door A (1.45 kg rip threshold): Pick lock silently at starting 1.0 kg, or hit [G] to rip off hinges!
	var d1 := LockableSewerDoor.new()
	d1.door_name = "Test Vault Door (Pick @ 1kg / Rip @ 1.45kg)"
	d1.door_size = Vector3(2.4, 2.6, 0.24)
	d1.rip_door_mass = 1.45
	d1.position = Vector3(-4.2, 0.0, -3.5)
	add_child(d1)

	# Door B (0.85 kg rip threshold): Immediately rip off its hinges at starting 1.0 kg!
	var d2 := LockableSewerDoor.new()
	d2.door_name = "Rusted Cell Door (Rip Now!)"
	d2.door_size = Vector3(2.2, 2.5, 0.22)
	d2.rip_door_mass = 0.85
	d2.position = Vector3(4.2, 0.0, -3.5)
	add_child(d2)


func _spawn_carryable_props() -> void:
	var props: Array[Dictionary] = [
		{"pos": Vector3(-1.8, 0.35, 1.2), "kind": NonOrganicRemnant.PropKind.IRON_NAIL, "name": "Iron Nail", "min_mass": 0.03, "weight": 0.12},
		{"pos": Vector3(1.8, 0.35, 1.2), "kind": NonOrganicRemnant.PropKind.BRASS_WEIGHT, "name": "Brass Counterweight", "min_mass": 0.24, "weight": 0.42},
		{"pos": Vector3(0.0, 0.35, -0.5), "kind": NonOrganicRemnant.PropKind.IRON_TORC, "name": "Iron Torc", "min_mass": 0.50, "weight": 0.35},
	]
	for spec in props:
		var rem := NonOrganicRemnant.new()
		rem.remnant_name = String(spec["name"])
		rem.prop_kind = spec["kind"]
		rem.min_hero_mass_to_carry = float(spec["min_mass"])
		rem.plate_weight_value = float(spec["weight"])
		rem.hold_until_ejected = true
		rem.position = spec["pos"]
		add_child(rem)


func _process(delta: float) -> void:
	_respawn_timer += delta
	if _respawn_timer >= 6.0:
		_respawn_timer = 0.0
		if prey_container != null and prey_container.get_child_count() < 3:
			var spec: Dictionary = _spawn_specs[randi() % _spawn_specs.size()]
			var jitter := Vector3(randf_range(-0.6, 0.6), 0.35, randf_range(-0.6, 0.6))
			_spawn_prey(spec["pos"] + jitter, spec["type"], String(spec["name"]), float(spec["mass"]))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_level") and hero != null:
		get_tree().reload_current_scene()
	elif event.is_action_pressed("switch_mode") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F1):
		get_tree().change_scene_to_file("res://scenes/sewer_poc/sewer_escape.tscn")


func _spawn_initial_prey() -> void:
	for spec in _spawn_specs:
		_spawn_prey(spec["pos"], spec["type"], String(spec["name"]), float(spec["mass"]))


func _spawn_prey(pos: Vector3, arch: DissolvablePrey.PreyArchetype, p_name: String, nut_mass: float) -> void:
	if prey_container == null:
		return
	var p: DissolvablePrey = PREY_SCENE.instantiate() as DissolvablePrey
	p.archetype = arch
	p.display_name = p_name
	p.nutrition_mass = nut_mass
	p.flesh_hp = 95.0 + nut_mass * 8.0
	p.skeleton_hp = 42.0 + nut_mass * 4.0
	if arch == DissolvablePrey.PreyArchetype.ADVENTURER:
		p.flesh_color = Color(0.58, 0.37, 0.31)
	else:
		p.flesh_color = Color(0.64, 0.39, 0.34)
	p.position = pos
	p.rotation.y = randf_range(0.0, TAU)
	prey_container.add_child(p)
