class_name BreakableDrainPlank
extends StaticBody3D
## Scale + Kinetic Slingshot physics barricade!
## Rotted wooden sewer planks blocking a passage — tiny Mote bounces right off,
## while a larger Mote (>= min_mass_to_break) firing a Rubber-Band Slingshot [Hold LMB]
## shatters the barricade into flying tumbling wooden splinters!

signal plank_shattered(barricade_name: String)
signal break_blocked(min_mass: float, barricade_name: String)

@export var barricade_name: String = "Rotted Drain Barricade"
@export var min_mass_to_break: float = 0.85
@export var min_impact_speed: float = 8.5
@export var barrier_size: Vector3 = Vector3(3.4, 2.2, 0.26)

var is_broken: bool = false

var _col: CollisionShape3D
var _visual_root: Node3D
var _label: Label3D
var _shards: Array[RigidBody3D] = []


func _ready() -> void:
	add_to_group("slingshot_breakable")
	collision_layer = 1
	collision_mask = 0
	_build_barricade()


func on_slingshot_impact(hero: Node3D, impact_speed: float, hero_mass: float) -> bool:
	if is_broken:
		return false
	if hero_mass + 0.01 < min_mass_to_break or impact_speed < min_impact_speed:
		break_blocked.emit(min_mass_to_break, barricade_name)
		if hero != null and hero.has_method("play_sfx"):
			hero.play_sfx("stun")
		return false

	_shatter(hero.global_position if hero != null else global_position)
	if hero != null and hero.has_method("play_sfx"):
		hero.play_sfx("shatter")
	plank_shattered.emit(barricade_name)
	return true


func reset_barricade() -> void:
	is_broken = false
	for s in _shards:
		if is_instance_valid(s):
			s.queue_free()
	_shards.clear()
	if _col != null:
		_col.disabled = false
	if _visual_root != null:
		_visual_root.visible = true
	if _label != null:
		_label.visible = true


func _shatter(hit_from: Vector3) -> void:
	is_broken = true
	if _col != null:
		_col.disabled = true
	if _visual_root != null:
		_visual_root.visible = false
	if _label != null:
		_label.visible = false

	var blast_dir: Vector3 = (global_position - hit_from).normalized()
	if blast_dir.length_squared() < 0.01:
		blast_dir = Vector3.FORWARD

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.24, 0.14)
	mat.roughness = 0.88

	for i in range(6):
		var rb := RigidBody3D.new()
		rb.collision_layer = 8
		rb.collision_mask = 1
		rb.mass = 0.65
		var c := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(barrier_size.x * 0.42, 0.24, 0.16)
		c.shape = bs
		rb.add_child(c)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = bs.size
		mi.mesh = bm
		mi.material_override = mat
		rb.add_child(mi)

		get_parent().add_child(rb)
		var off := Vector3(randf_range(-0.9, 0.9), 0.35 + float(i) * 0.30, randf_range(-0.08, 0.08))
		rb.global_position = global_position + off
		rb.apply_central_impulse((blast_dir * randf_range(5.5, 9.5) + Vector3(randf_range(-2.2, 2.2), randf_range(2.0, 5.2), 0.0)) * rb.mass)
		rb.apply_torque_impulse(Vector3(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0)))
		_shards.append(rb)


func _build_barricade() -> void:
	_col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = barrier_size
	_col.shape = box
	_col.position = Vector3(0.0, barrier_size.y * 0.5, 0.0)
	add_child(_col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.38, 0.25, 0.14)
	wood_mat.roughness = 0.86

	# 4 cracked horizontal planks + 2 cross-braces
	for i in range(4):
		var plank := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(barrier_size.x, 0.34, 0.14)
		plank.mesh = bm
		plank.material_override = wood_mat
		plank.position = Vector3(0.0, 0.28 + float(i) * 0.50, 0.0)
		plank.rotation.z = randf_range(-0.04, 0.04)
		_visual_root.add_child(plank)

	for sx in [-0.95, 0.95]:
		var brace := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(0.24, barrier_size.y * 0.95, 0.18)
		brace.mesh = bm2
		brace.material_override = wood_mat
		brace.position = Vector3(sx, barrier_size.y * 0.5, 0.06)
		_visual_root.add_child(brace)

	_label = Label3D.new()
	_label.position = Vector3(0.0, barrier_size.y + 0.45, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 20
	_label.modulate = Color(1.0, 0.82, 0.44)
	_label.text = "%s\nSLINGSHOT [Hold LMB] at >= %.2f kg to SMASH!" % [barricade_name, min_mass_to_break]
	add_child(_label)
