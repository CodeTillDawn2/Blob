class_name StealthPuddle
extends Area3D
## Damp shadow puddle stealth zone!
## Entering and especially Flattening [C] or holding still inside this puddle masks Mote's
## silhouette & dims its bioluminescent glow so patrolling predators walk right past!

@export var puddle_size: Vector2 = Vector2(2.6, 2.2)


func _ready() -> void:
	add_to_group("stealth_cover")
	collision_layer = 0
	collision_mask = 2 # Player
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(puddle_size.x, 0.85, puddle_size.y)
	col.shape = box
	col.position = Vector3(0.0, 0.40, 0.0)
	add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(puddle_size.x, 0.025, puddle_size.y)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.04, 0.14, 0.13, 0.86)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.25
	mat.emission_enabled = true
	mat.emission = Color(0.03, 0.18, 0.16)
	mat.emission_energy_multiplier = 0.35
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.015, 0.0)
	add_child(mi)
