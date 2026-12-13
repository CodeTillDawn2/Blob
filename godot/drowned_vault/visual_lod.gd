extends Node3D
## Only swap visuals. The root, its physics shapes, and gameplay scripts never move.

const Scheduler = preload("res://drowned_vault/lod_scheduler.gd")
@export var local_center: Vector3
@export var span := 1.0
@export var allow_cull := false
@export var keep_shadows := false
var current_tier := -1
var _scheduler: Node


func _enter_tree() -> void:
	call_deferred("_attach")


func _attach() -> void:
	if not is_inside_tree() or is_instance_valid(_scheduler):
		return
	var viewport := get_viewport()
	_scheduler = viewport.get_node_or_null("DrownedVaultMeshLOD")
	if _scheduler == null:
		_scheduler = Scheduler.new()
		_scheduler.name = "DrownedVaultMeshLOD"
		viewport.add_child(_scheduler)
	_scheduler.register_visual(self)
	for mesh in $LOD2.find_children("*", "MeshInstance3D", true, false):
		if not keep_shadows:
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _exit_tree() -> void:
	if is_instance_valid(_scheduler):
		_scheduler.unregister_visual(self)
	_scheduler = null


func update_detail(eye: Vector3, view_factor: float, perspective: bool, cube_side: float) -> void:
	var scale_abs := global_basis.get_scale().abs()
	var width := span * scale_abs[scale_abs.max_axis_index()]
	var distance := maxf(0.0001, eye.distance_to(to_global(local_center))) if perspective else 1.0
	var coverage := width / (view_factor * distance)
	# Keep insect-sized props crisp beside tiny Mote. Zooming in always wins
	# over size bias, even after growing through multiple orders of magnitude.
	if cube_side > 0.0:
		var relative := width / cube_side
		coverage *= lerpf(1.0, 1.75, smoothstep(0.075, 0.45, relative))
	var tier := 0
	var cutoffs := Vector3(0.09, 0.0225, 0.006) if width < 0.08 else Vector3(0.18, 0.045, 0.006)
	for index in range(3):
		if tier == 2 and not allow_cull:
			break
		var margin := 1.0
		if current_tier >= 0:
			margin = 0.9 if current_tier <= tier else 1.1
		if coverage >= cutoffs[index] * margin:
			break
		tier += 1
	if tier == current_tier:
		return
	current_tier = tier
	$LOD0.visible = tier == 0
	$LOD1.visible = tier == 1
	$LOD2.visible = tier == 2
