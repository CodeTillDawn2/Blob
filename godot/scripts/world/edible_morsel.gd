class_name EdibleMorsel
extends RigidBody3D
## Biological prey / dungeon morsel that Mote can swat with tentacles, engulf into
## its translucent stomach, suspend visibly inside its jelly, and digest for mass!

@export var display_name: String = "Dungeon Morsel"
@export var nutrition_mass: float = 1.6
@export var max_hp: float = 28.0
@export var morsel_color: Color = Color(0.86, 0.42, 0.34)
@export var morsel_radius: float = 0.28

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var col_shape: CollisionShape3D = $CollisionShape3D

var _hp: float = 28.0
var _initial_scale: Vector3 = Vector3.ONE
var _mat: StandardMaterial3D
var _is_engulfed: bool = false


func _ready() -> void:
	add_to_group("edible")
	_hp = max_hp
	_initial_scale = scale

	if mesh_instance != null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = morsel_color
		_mat.roughness = 0.45
		_mat.metallic = 0.05
		mesh_instance.material_override = _mat

	# Scale mesh & sphere shape proportionally to morsel_radius
	if mesh_instance != null and mesh_instance.mesh is SphereMesh:
		var sm := (mesh_instance.mesh as SphereMesh).duplicate() as SphereMesh
		sm.radius = morsel_radius
		sm.height = morsel_radius * 2.0
		mesh_instance.mesh = sm
	if col_shape != null and col_shape.shape is SphereShape3D:
		var cs := (col_shape.shape as SphereShape3D).duplicate() as SphereShape3D
		cs.radius = morsel_radius
		col_shape.shape = cs


func on_engulfed() -> void:
	_is_engulfed = true
	if _mat != null:
		# Subtle acid-fizz sheen once trapped inside Mote's belly
		_mat.emission_enabled = true
		_mat.emission = Color(0.28, 0.85, 0.42)
		_mat.emission_energy_multiplier = 0.4


func apply_tentacle_whap(dmg: float) -> void:
	_hp = maxf(1.0, _hp - dmg)
	if _mat != null:
		_mat.albedo_color = morsel_color.lightened(0.35)
		var tw := create_tween()
		tw.tween_property(_mat, "albedo_color", morsel_color, 0.25)


func apply_acid_digestion(acid_damage: float) -> float:
	if _hp <= 0.0:
		return 0.0
	var actual_dmg: float = minf(_hp, acid_damage)
	_hp -= actual_dmg

	var frac_remaining: float = clampf(_hp / maxf(0.01, max_hp), 0.0, 1.0)
	var visual_scale: float = lerpf(0.18, 1.0, pow(frac_remaining, 0.55))
	scale = _initial_scale * visual_scale

	if _mat != null:
		_mat.albedo_color = morsel_color.lerp(Color(0.32, 0.92, 0.48), 1.0 - frac_remaining)

	# Return incremental nutrition mass converted into Mote's volume!
	return (actual_dmg / maxf(0.01, max_hp)) * nutrition_mass


func is_fully_digested() -> bool:
	return _hp <= 0.01
