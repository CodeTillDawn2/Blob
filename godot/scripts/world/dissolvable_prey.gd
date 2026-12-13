class_name DissolvablePrey
extends RigidBody3D
## Organic creature / victim carrying non-organic gear (helmets, swords, shields,
## spiked collars, etc.).
##
## Slow & gruesome acid dissolution lifecycle inside Mote's translucent belly:
##   Phase 1 (FLESH MELTING, ~0..70%):
##     - OrganicFlesh blisters, twitches, turns bruised crimson, and develops
##       glowing acid-foam erosion holes via organic_acid_dissolve.gdshader.
##     - Dripping acid-fizz bubbles rise inside Mote's belly.
##     - As flesh melts away, InnerSkeleton becomes visibly exposed inside!
##     - Non-organic gear detaches cleanly once flesh weakens (~45% dissolved)
##       and floats intact as NonOrganicRemnant trophies!
##   Phase 2 (SKELETON EXPOSURE / CRUMBLE, ~70..100%):
##     - If leave_skeleton_behind is false, the exposed InnerSkeleton slowly pits
##       and dissolves in acid (~2.5x slower feel) while yielding final calcium/marrow mass.
##     - If leave_skeleton_behind is true, the bleached skeleton itself detaches
##       as a lingering non-organic relic too!

signal non_organic_detached(remnant: NonOrganicRemnant)

const DISSOLVE_SHADER: Shader = preload("res://shaders/organic_acid_dissolve.gdshader")
const ADVENTURER_GLB: PackedScene = preload("res://assets/models/prey_adventurer.glb")
const BOAR_GLB: PackedScene = preload("res://assets/models/prey_armored_boar.glb")

enum PreyArchetype {
	ADVENTURER,
	ARMORED_BOAR,
}

@export var archetype: PreyArchetype = PreyArchetype.ADVENTURER
@export var display_name: String = "Dungeon Raider"
@export var nutrition_mass: float = 2.4
## High HP / slow acid dissolution (~10–14 seconds at default digest_dps so you watch the gruesome melt!)
@export var flesh_hp: float = 110.0
@export var skeleton_hp: float = 48.0
## Base flesh tint passed into organic_acid_dissolve.gdshader
@export var flesh_color: Color = Color(0.60, 0.36, 0.30)
@export var leave_skeleton_behind: bool = false

@onready var model_holder: Node3D = $ModelHolder
@onready var col_shape: CollisionShape3D = $CollisionShape3D

var _flesh_hp_cur: float = 110.0
var _skeleton_hp_cur: float = 48.0
var _flesh_mesh: MeshInstance3D
var _skeleton_mesh: MeshInstance3D
var _non_organic_meshes: Array[MeshInstance3D] = []

var _flesh_mat: ShaderMaterial
var _skeleton_mat: ShaderMaterial
var _acid_bubbles: GPUParticles3D

var _is_engulfed: bool = false
var _gear_detached: bool = false
var _skeleton_detached: bool = false
var _twitch_phase: float = 0.0
var _base_model_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group("edible")
	_flesh_hp_cur = flesh_hp
	_skeleton_hp_cur = skeleton_hp
	_build_visual_model()
	_build_acid_fizz_particles()


func _process(delta: float) -> void:
	if not _is_engulfed or model_holder == null:
		return

	# Subtle agonized twitching while organic flesh is still dissolving!
	var flesh_frac: float = clampf(_flesh_hp_cur / maxf(1.0, flesh_hp), 0.0, 1.0)
	if flesh_frac > 0.05:
		_twitch_phase += delta * (9.0 + (1.0 - flesh_frac) * 14.0)
		var amp: float = 0.016 * flesh_frac
		model_holder.position = _base_model_pos + Vector3(
			sin(_twitch_phase * 1.7) * amp,
			cos(_twitch_phase * 2.3) * amp * 0.7,
			sin(_twitch_phase * 1.3 + 1.2) * amp
		)
	else:
		model_holder.position = _base_model_pos


func on_engulfed() -> void:
	_is_engulfed = true
	if _flesh_mat != null:
		_flesh_mat.set_shader_parameter("wetness", 1.0)
	if _skeleton_mat != null:
		_skeleton_mat.set_shader_parameter("wetness", 0.85)
	if _acid_bubbles != null:
		_acid_bubbles.emitting = true


func apply_tentacle_whap(dmg: float) -> void:
	# Softens outer flesh slightly on smack!
	_flesh_hp_cur = maxf(flesh_hp * 0.25, _flesh_hp_cur - dmg * 0.5)
	_update_dissolve_uniforms()


func apply_projectile_hit(
	organic_dmg: float,
	_stun_duration: float,
	_crushes_armor: bool,
	_is_supersonic: bool,
	_from_stealth: bool,
	_ptype_label: String
) -> void:
	_flesh_hp_cur = maxf(flesh_hp * 0.12, _flesh_hp_cur - organic_dmg)
	_update_dissolve_uniforms()


func apply_acid_digestion(acid_damage: float) -> float:
	if is_fully_digested():
		return 0.0

	var mass_gained: float = 0.0
	var total_organic_hp: float = flesh_hp + (0.0 if leave_skeleton_behind else skeleton_hp)

	# Stage 1: Dissolve organic flesh slowly & gruesomely first!
	if _flesh_hp_cur > 0.0:
		var applied: float = minf(_flesh_hp_cur, acid_damage)
		_flesh_hp_cur -= applied
		mass_gained += (applied / maxf(1.0, total_organic_hp)) * nutrition_mass

		# Once flesh is ~45% eaten away, non-organic metal gear loses its grip and detaches!
		var flesh_progress: float = 1.0 - (_flesh_hp_cur / maxf(1.0, flesh_hp))
		if not _gear_detached and flesh_progress >= 0.45:
			_detach_all_non_organics()

		if _flesh_hp_cur <= 0.0 and _flesh_mesh != null:
			_flesh_mesh.visible = false
	else:
		# Stage 2: Exposed skeleton either detaches as a bleached relic OR slowly crumbles in acid!
		if not _gear_detached:
			_detach_all_non_organics()

		if leave_skeleton_behind:
			if not _skeleton_detached:
				_detach_skeleton_as_relic()
		elif _skeleton_hp_cur > 0.0:
			# Bones resist acid longer (~60% speed) for a lingering gruesome finish
			var applied_bone: float = minf(_skeleton_hp_cur, acid_damage * 0.62)
			_skeleton_hp_cur -= applied_bone
			mass_gained += (applied_bone / maxf(1.0, total_organic_hp)) * nutrition_mass
			if _skeleton_hp_cur <= 0.0 and _skeleton_mesh != null:
				_skeleton_mesh.visible = false

	_update_dissolve_uniforms()
	return mass_gained


func is_fully_digested() -> bool:
	if _flesh_hp_cur > 0.01:
		return false
	if leave_skeleton_behind:
		return _skeleton_detached
	return _skeleton_hp_cur <= 0.01


func get_dissolve_progress() -> float:
	var total: float = flesh_hp + (0.0 if leave_skeleton_behind else skeleton_hp)
	var rem: float = _flesh_hp_cur + (0.0 if leave_skeleton_behind else _skeleton_hp_cur)
	return clampf(1.0 - (rem / maxf(1.0, total)), 0.0, 1.0)


func _detach_all_non_organics() -> void:
	_gear_detached = true
	for mi in _non_organic_meshes:
		if not is_instance_valid(mi) or not mi.visible:
			continue
		var clean_name: String = mi.name.replace("NonOrganic_", "")
		var rem: NonOrganicRemnant = NonOrganicRemnant.create_from_detached_mesh(
			mi,
			mi.global_transform,
			clean_name
		)
		mi.visible = false
		non_organic_detached.emit(rem)
	_non_organic_meshes.clear()


func _detach_skeleton_as_relic() -> void:
	_skeleton_detached = true
	if is_instance_valid(_skeleton_mesh) and _skeleton_mesh.visible:
		# Restore clean bleached ivory material before detaching
		var bone_mat := StandardMaterial3D.new()
		bone_mat.albedo_color = Color(0.88, 0.84, 0.74)
		bone_mat.roughness = 0.52
		_skeleton_mesh.material_override = null
		_skeleton_mesh.set_surface_override_material(0, bone_mat)
		var rem: NonOrganicRemnant = NonOrganicRemnant.create_from_detached_mesh(
			_skeleton_mesh,
			_skeleton_mesh.global_transform,
			display_name + "_Bones"
		)
		_skeleton_mesh.visible = false
		non_organic_detached.emit(rem)


func _update_dissolve_uniforms() -> void:
	if _flesh_mat != null:
		var fp: float = clampf(1.0 - (_flesh_hp_cur / maxf(1.0, flesh_hp)), 0.0, 1.05)
		_flesh_mat.set_shader_parameter("dissolve_amount", fp)
	if _skeleton_mat != null and not leave_skeleton_behind:
		var bp: float = clampf(1.0 - (_skeleton_hp_cur / maxf(1.0, skeleton_hp)), 0.0, 1.05)
		_skeleton_mat.set_shader_parameter("dissolve_amount", bp)


func _build_visual_model() -> void:
	if model_holder == null:
		return
	for c in model_holder.get_children():
		c.queue_free()

	var scene_to_use: PackedScene = ADVENTURER_GLB if archetype == PreyArchetype.ADVENTURER else BOAR_GLB
	var inst: Node3D = scene_to_use.instantiate() as Node3D
	model_holder.add_child(inst)
	_base_model_pos = model_holder.position

	_flesh_mesh = inst.find_child("OrganicFlesh", true, false) as MeshInstance3D
	_skeleton_mesh = inst.find_child("InnerSkeleton", true, false) as MeshInstance3D
	_non_organic_meshes.clear()

	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi != null and mi.name.begins_with("NonOrganic_"):
			_non_organic_meshes.append(mi)

	# Bind gruesome acid-dissolve shader to organic flesh
	if _flesh_mesh != null:
		_flesh_mat = ShaderMaterial.new()
		_flesh_mat.shader = DISSOLVE_SHADER
		_flesh_mat.set_shader_parameter("base_color", flesh_color)
		_flesh_mat.set_shader_parameter("dissolve_amount", 0.0)
		_flesh_mat.set_shader_parameter("wetness", 0.0)
		_flesh_mesh.material_override = _flesh_mat

	# Bind bleached-bone variant of dissolve shader to InnerSkeleton
	if _skeleton_mesh != null:
		_skeleton_mat = ShaderMaterial.new()
		_skeleton_mat.shader = DISSOLVE_SHADER
		_skeleton_mat.set_shader_parameter("base_color", Color(0.86, 0.82, 0.72))
		_skeleton_mat.set_shader_parameter("bruised_flesh_color", Color(0.62, 0.60, 0.46))
		_skeleton_mat.set_shader_parameter("raw_interior_color", Color(0.42, 0.38, 0.28))
		_skeleton_mat.set_shader_parameter("acid_foam_color", Color(0.72, 1.0, 0.34))
		_skeleton_mat.set_shader_parameter("blister_strength", 0.008)
		_skeleton_mat.set_shader_parameter("melt_sag", 0.03)
		_skeleton_mat.set_shader_parameter("dissolve_amount", 0.0)
		_skeleton_mesh.material_override = _skeleton_mat

	# Fit physics collider to archetype
	if col_shape != null and col_shape.shape is CapsuleShape3D:
		var cap := (col_shape.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		if archetype == PreyArchetype.ADVENTURER:
			cap.radius = 0.24
			cap.height = 0.78
			col_shape.rotation = Vector3.ZERO
		else:
			cap.radius = 0.22
			cap.height = 0.66
			col_shape.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		col_shape.shape = cap


func _build_acid_fizz_particles() -> void:
	# Rising frothy acid-green fizz bubbles emitted while flesh melts inside Mote's belly!
	_acid_bubbles = GPUParticles3D.new()
	_acid_bubbles.name = "AcidFizzBubbles"
	_acid_bubbles.emitting = false
	_acid_bubbles.amount = 24
	_acid_bubbles.lifetime = 0.9
	_acid_bubbles.local_coords = true

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.22
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 35.0
	pmat.initial_velocity_min = 0.18
	pmat.initial_velocity_max = 0.55
	pmat.gravity = Vector3(0.0, 0.35, 0.0) # Bubbles rise upward through jelly!
	pmat.scale_min = 0.02
	pmat.scale_max = 0.055
	_acid_bubbles.process_material = pmat

	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.68, 1.0, 0.28, 0.85)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.emission_enabled = true
	bmat.emission = Color(0.58, 1.0, 0.24)
	bmat.emission_energy_multiplier = 1.8
	bmat.roughness = 0.08
	sphere.material = bmat
	_acid_bubbles.draw_pass_1 = sphere

	add_child(_acid_bubbles)
