class_name SewerValveLever
extends Node3D
## Interactive rusted sewer valve wheel (`tentacle_interactive` group).
## Positioned inside a barred wall niche or across a hazard so Mote can Spiral-Wrap & Yank it
## with the Slime Tentacle [F] to shut off scalding steam jets or open locked sluice doors!

signal valve_pulled(valve_name: String)

@export var valve_title: String = "Spring Sluice Wheel"
@export var is_pulled: bool = false

var _wheel_root: Node3D
var _wheel_mat: StandardMaterial3D
var _label: Label3D
var _spin_vel: float = 0.0


func _ready() -> void:
	add_to_group("tentacle_interactive")
	_build_wheel_visuals()


func _process(delta: float) -> void:
	if _wheel_root != null and absf(_spin_vel) > 0.02:
		_wheel_root.rotate_z(_spin_vel * delta)
		_spin_vel = lerpf(_spin_vel, 0.0, 1.0 - exp(-2.5 * delta))


func is_interactable() -> bool:
	return not is_pulled


func on_tentacle_pull(hero: Node3D) -> void:
	if is_pulled:
		return
	is_pulled = true
	_spin_vel = 14.0
	if _wheel_mat != null:
		_wheel_mat.albedo_color = Color(0.25, 0.96, 0.62)
		_wheel_mat.emission = Color(0.22, 1.0, 0.58)
	if _label != null:
		_label.text = "%s\nSHUT OFF!" % valve_title
		_label.modulate = Color(0.38, 1.0, 0.68)
	if hero != null and hero.has_method("play_sfx"):
		hero.play_sfx("switch")
	valve_pulled.emit(valve_title)


func reset_valve() -> void:
	is_pulled = false
	_spin_vel = 0.0
	if _wheel_mat != null:
		_wheel_mat.albedo_color = Color(0.95, 0.28, 0.14)
		_wheel_mat.emission = Color(1.0, 0.34, 0.14)
	if _label != null:
		_label.text = "%s\nYANK WITH TENTACLE [F]!" % valve_title
		_label.modulate = Color(1.0, 0.72, 0.38)


func _build_wheel_visuals() -> void:
	_wheel_root = Node3D.new()
	add_child(_wheel_root)

	_wheel_mat = StandardMaterial3D.new()
	_wheel_mat.albedo_color = Color(0.95, 0.28, 0.14)
	_wheel_mat.metallic = 0.72
	_wheel_mat.roughness = 0.32
	_wheel_mat.emission_enabled = true
	_wheel_mat.emission = Color(1.0, 0.34, 0.14)
	_wheel_mat.emission_energy_multiplier = 0.95

	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.28
	torus.outer_radius = 0.36
	torus.rings = 18
	torus.ring_segments = 10
	rim.mesh = torus
	rim.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	rim.material_override = _wheel_mat
	_wheel_root.add_child(rim)

	for i in range(4):
		var spoke := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.06, 0.64, 0.06)
		spoke.mesh = bm
		spoke.rotation = Vector3(0.0, 0.0, float(i) * PI * 0.25)
		spoke.material_override = _wheel_mat
		_wheel_root.add_child(spoke)

	_label = Label3D.new()
	_label.position = Vector3(0.0, 0.72, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 20
	_label.modulate = Color(1.0, 0.72, 0.38)
	_label.text = "%s\nYANK WITH TENTACLE [F]!" % valve_title
	add_child(_label)
