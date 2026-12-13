class_name SewerPressurePlate
extends Area3D
## Scale-gated mechanical sewer pressure plate!
## Activates when the combined weight of Mote (using live growth.current_mass) PLUS any
## expelled NonOrganicRemnant metal relics sitting on the plate reaches `required_mass`!
##
## Teaches two scale/ability lessons:
##   1. Tiny Mote is physically too light to depress heavy sewer switches!
##   2. Even before reaching full weight, Mote can expel [X] scavenged brass coins or
##      strain them through jail bars onto the plate to add counterweight!

signal plate_activated(plate_name: String)
signal plate_deactivated(plate_name: String)

@export var plate_title: String = "Sluice Counterweight Plate"
@export var required_mass: float = 0.40
@export var latch_open: bool = true
@export var plate_size: Vector2 = Vector2(1.45, 1.45)

var is_activated: bool = false
var current_weight: float = 0.0

var _plate_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _label: Label3D
var _bodies_on_plate: Array[Node3D] = []
var _hint_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("pressure_plate")
	collision_layer = 0
	collision_mask = 2 | 4 | 8 # Player (2) + Prey (4) + Remnants (8)
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_visuals()


func _physics_process(delta: float) -> void:
	if _hint_cooldown > 0.0:
		_hint_cooldown = maxf(0.0, _hint_cooldown - delta)

	var total_w: float = 0.0
	var hero_on_plate: Node3D = null
	for i in range(_bodies_on_plate.size() - 1, -1, -1):
		var b: Node3D = _bodies_on_plate[i]
		if not is_instance_valid(b):
			_bodies_on_plate.remove_at(i)
			continue
		if b.is_in_group("player"):
			hero_on_plate = b
			if "growth" in b and b.growth != null:
				total_w += float(b.growth.current_mass)
			else:
				total_w += 0.25
		elif b is NonOrganicRemnant:
			total_w += (b as NonOrganicRemnant).plate_weight_value # Exact carried counterweight (Brass Weight, Coin, Iron Nail!)
		elif b is RigidBody3D:
			total_w += (b as RigidBody3D).mass * 0.4

	current_weight = total_w
	var should_activate: bool = is_activated if (latch_open and is_activated) else (total_w + 0.005 >= required_mass)

	if should_activate and not is_activated:
		is_activated = true
		plate_activated.emit(plate_title)
		if hero_on_plate != null and hero_on_plate.has_method("play_sfx"):
			hero_on_plate.play_sfx("switch")
	elif not should_activate and is_activated and not latch_open:
		is_activated = false
		plate_deactivated.emit(plate_title)

	# Animate plate depression and indicator color
	if _plate_mesh != null:
		var target_y: float = 0.025 if is_activated else (0.095 - clampf(total_w / maxf(0.05, required_mass), 0.0, 1.0) * 0.05)
		_plate_mesh.position.y = lerpf(_plate_mesh.position.y, target_y, 1.0 - exp(-10.0 * delta))
	if _ring_mat != null:
		var col: Color = Color(0.24, 1.0, 0.58) if is_activated else Color(1.0, 0.42, 0.16)
		_ring_mat.albedo_color = col
		_ring_mat.emission = col
	if _label != null:
		if is_activated:
			_label.text = "%s\nUNLOCKED!" % plate_title
			_label.modulate = Color(0.35, 1.0, 0.65)
		else:
			_label.text = "%s\n%.2f / %.2f kg (Grow or drop metal [X])" % [plate_title, total_w, required_mass]
			_label.modulate = Color(1.0, 0.78, 0.42)


func _on_body_entered(body: Node3D) -> void:
	if body != null and not _bodies_on_plate.has(body):
		_bodies_on_plate.append(body)


func _on_body_exited(body: Node3D) -> void:
	_bodies_on_plate.erase(body)


func reset_plate() -> void:
	is_activated = false
	current_weight = 0.0
	_bodies_on_plate.clear()


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(plate_size.x, 0.55, plate_size.y)
	col.shape = box
	col.position = Vector3(0.0, 0.25, 0.0)
	add_child(col)

	# Heavy rusted iron frame
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(plate_size.x + 0.18, 0.06, plate_size.y + 0.18)
	frame.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.18, 0.16, 0.15)
	fmat.metallic = 0.85
	fmat.roughness = 0.45
	frame.material_override = fmat
	frame.position = Vector3(0.0, 0.03, 0.0)
	add_child(frame)

	# Depressible inner pad
	_plate_mesh = MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(plate_size.x - 0.08, 0.08, plate_size.y - 0.08)
	_plate_mesh.mesh = pm
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(1.0, 0.42, 0.16)
	_ring_mat.metallic = 0.5
	_ring_mat.roughness = 0.35
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(1.0, 0.42, 0.16)
	_ring_mat.emission_energy_multiplier = 0.85
	_plate_mesh.material_override = _ring_mat
	_plate_mesh.position = Vector3(0.0, 0.095, 0.0)
	add_child(_plate_mesh)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 1.05, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 20
	_label.text = "%s\n0.00 / %.2f kg" % [plate_title, required_mass]
	add_child(_label)
