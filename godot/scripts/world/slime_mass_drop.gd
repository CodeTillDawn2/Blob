class_name SlimeMassDrop
extends RigidBody3D
## Recoverable glowing emerald slime globule knocked off Mote when bitten/rammed in combat!
## Mote can roll back over its own spilled slime to re-absorb the lost mass.

var mass_value: float = 0.04
var _pickup_delay: float = 0.65
var _pulse: float = 0.0
var _mesh: MeshInstance3D


static func spawn_globule(parent: Node, world_pos: Vector3, impulse: Vector3, value: float) -> SlimeMassDrop:
	var drop := SlimeMassDrop.new()
	drop.name = "SlimeMassDrop"
	# Tiny hits can split less than 0.004 kg between several drops.
	drop.mass_value = maxf(0.0, value)
	drop.add_to_group("slime_mass_drop")
	drop.collision_layer = 8
	drop.collision_mask = 1
	drop.mass = 0.15
	drop.linear_damp = 1.6
	drop.angular_damp = 2.0

	var rad: float = clampf(pow(drop.mass_value, 1.0 / 3.0) * 0.42, 0.055, 0.16)
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = rad
	col.shape = sph
	drop.add_child(col)

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 1.65
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.94, 0.62, 0.84)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.emission_enabled = true
	mat.emission = Color(0.24, 1.0, 0.68)
	mat.emission_energy_multiplier = 1.6
	mi.material_override = mat
	drop.add_child(mi)
	drop._mesh = mi

	parent.add_child(drop)
	drop.global_position = world_pos
	drop.apply_central_impulse(impulse)
	return drop


func recall_to(point: Vector3) -> void:
	# Keep the normal pickup delay and collision rules. Only redirect loose drops.
	if _pickup_delay <= 0.0:
		linear_velocity = (point - global_position).limit_length(3.0) * 5.0 + Vector3.UP * 1.35


func _physics_process(delta: float) -> void:
	_pulse += delta * 6.0
	if _mesh != null:
		var s: float = 1.0 + 0.08 * sin(_pulse)
		_mesh.scale = Vector3(s, 1.0 / sqrt(s), s)

	if _pickup_delay > 0.0:
		_pickup_delay -= delta
		return

	var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if hero == null or not is_instance_valid(hero):
		return

	var dist: float = global_position.distance_to(hero.global_position + Vector3.UP * 0.18)
	var grab_r: float = 0.42
	if "growth" in hero and hero.growth != null:
		grab_r = maxf(0.32, float(hero.growth.get_natural_cube_side()) * 0.85)
	if dist < grab_r * 1.8:
		var to_hero: Vector3 = (hero.global_position + Vector3.UP * 0.18 - global_position).normalized()
		apply_central_force(to_hero * 2.2)
	if dist < grab_r:
		if "growth" in hero and hero.growth != null:
			hero.growth.add_mass(mass_value)
		if hero.has_method("play_sfx"):
			hero.play_sfx("absorb")
		queue_free()
