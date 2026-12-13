class_name SteamHazardJet
extends Area3D
## Scalding sewer steam jet blocking a passage until its paired SewerValveLever is yanked!
## Blasts Mote backward & knocks off a tiny recoverable slime globule if touched while active.

@export var jet_active: bool = true
@export var push_direction: Vector3 = Vector3(0.0, 0.35, 1.0)
@export var jet_size: Vector3 = Vector3(4.2, 2.4, 1.3)

var _particles: GPUParticles3D
var _hit_cooldown: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player
	monitoring = true
	monitorable = false
	_build_jet()


func _physics_process(delta: float) -> void:
	if _hit_cooldown > 0.0:
		_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	if not jet_active or _hit_cooldown > 0.0:
		return

	for b in get_overlapping_bodies():
		if b != null and b.is_in_group("player"):
			_hit_cooldown = 1.15
			var dir: Vector3 = push_direction.normalized()
			if b.has_method("apply_combat_damage"):
				b.apply_combat_damage(0.04, dir * 8.5, "Scalding Steam Jet")
			break


func set_jet_active(enabled: bool) -> void:
	jet_active = enabled
	if _particles != null:
		_particles.emitting = enabled


func _build_jet() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = jet_size
	col.shape = box
	col.position = Vector3(0.0, jet_size.y * 0.5, 0.0)
	add_child(col)

	_particles = GPUParticles3D.new()
	_particles.emitting = jet_active
	_particles.amount = 48
	_particles.lifetime = 0.65
	_particles.local_coords = true
	_particles.position = Vector3(-jet_size.x * 0.48, 0.9, 0.0)

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.15, 0.55, 0.25)
	pmat.direction = Vector3(1.0, 0.05, 0.0)
	pmat.spread = 10.0
	pmat.initial_velocity_min = 5.5
	pmat.initial_velocity_max = 7.5
	pmat.gravity = Vector3(0.0, 0.6, 0.0)
	pmat.scale_min = 0.16
	pmat.scale_max = 0.42
	_particles.process_material = pmat

	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 8
	sph.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.92, 0.96, 0.98, 0.46)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = Color(0.85, 0.94, 1.0)
	smat.emission_energy_multiplier = 0.65
	sph.material = smat
	_particles.draw_pass_1 = sph
	add_child(_particles)
