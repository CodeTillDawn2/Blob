class_name JailBarGrate
extends Area3D
## Multi-crack / Jail-Cell Bar Grate obstacle!
## Automatically builds solid vertical iron bars spaced by `bar_pitch` that block
## normal movement (and strain out swallowed rigid metal gear!), while allowing Mote
## to split into parallel gelatinous ribbons, slip through all cracks simultaneously,
## and reform cleanly on the other side!

@export var grate_width: float = 3.2
@export var grate_height: float = 2.8
@export var bar_pitch: float = 0.34
@export var bar_radius: float = 0.032
@export var cross_depth: float = 1.15

var _bar_blocker: StaticBody3D


func _ready() -> void:
	add_to_group("bar_grate")
	collision_layer = 0
	collision_mask = 2 # Detects Player (layer 2)
	monitoring = true
	monitorable = false
	_build_bars_and_trigger()


func get_bar_width() -> float:
	return bar_radius * 2.0


func get_strain_endpoints(hero_world_pos: Vector3) -> Dictionary:
	## Computes clean entry & exit world points perpendicular to the grate plane
	## so Mote can slip through from EITHER side!
	var forward_n: Vector3 = -global_transform.basis.z.normalized()
	var rel: Vector3 = hero_world_pos - global_position
	var side_sign: float = 1.0 if rel.dot(forward_n) >= 0.0 else -1.0
	var travel_dir: Vector3 = -forward_n * side_sign # Moves from hero's current side to opposite side!

	# Keep lateral offset clamped inside the barred opening
	var right_axis: Vector3 = global_transform.basis.x.normalized()
	var lateral: float = clampf(rel.dot(right_axis), -grate_width * 0.34, grate_width * 0.34)
	var base_pt: Vector3 = global_position + right_axis * lateral
	base_pt.y = hero_world_pos.y

	var half_span: float = cross_depth * 0.55
	return {
		"start": base_pt - travel_dir * half_span,
		"end": base_pt + travel_dir * half_span,
		"travel_dir": travel_dir,
		"near_side_normal": -travel_dir,
	}


func set_hero_passthrough(hero: PhysicsBody3D, enabled: bool) -> void:
	if _bar_blocker == null or hero == null:
		return
	if enabled:
		hero.add_collision_exception_with(_bar_blocker)
	else:
		hero.remove_collision_exception_with(_bar_blocker)


func _build_bars_and_trigger() -> void:
	# 1. Trigger Area3D spanning both sides of the bars
	var trig_col := CollisionShape3D.new()
	trig_col.name = "GrateTriggerShape"
	var trig_box := BoxShape3D.new()
	trig_box.size = Vector3(grate_width, grate_height, cross_depth * 1.15)
	trig_col.shape = trig_box
	trig_col.position = Vector3(0.0, grate_height * 0.5, 0.0)
	add_child(trig_col)

	# 2. Solid physical blocker preventing walking straight through without straining
	_bar_blocker = StaticBody3D.new()
	_bar_blocker.name = "IronBarsBlocker"
	_bar_blocker.collision_layer = 1
	_bar_blocker.collision_mask = 0
	var blk_col := CollisionShape3D.new()
	var blk_box := BoxShape3D.new()
	blk_box.size = Vector3(grate_width, grate_height, maxf(0.14, bar_radius * 3.0))
	blk_col.shape = blk_box
	blk_col.position = Vector3(0.0, grate_height * 0.5, 0.0)
	_bar_blocker.add_child(blk_col)
	add_child(_bar_blocker)

	# 3. Procedural gleaming wrought-iron jail bars & crossbars
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.17, 0.19, 0.22)
	iron_mat.metallic = 0.85
	iron_mat.roughness = 0.34

	var bar_mesh := CylinderMesh.new()
	bar_mesh.top_radius = bar_radius
	bar_mesh.bottom_radius = bar_radius
	bar_mesh.height = grate_height
	bar_mesh.radial_segments = 10

	var half_w: float = grate_width * 0.5
	var count: int = maxi(3, int(floor(grate_width / maxf(0.12, bar_pitch))))
	var actual_step: float = grate_width / float(count)
	for i in range(count + 1):
		var x_pos: float = -half_w + float(i) * actual_step
		var mi := MeshInstance3D.new()
		mi.mesh = bar_mesh
		mi.material_override = iron_mat
		mi.position = Vector3(x_pos, grate_height * 0.5, 0.0)
		add_child(mi)

	# Horizontal top & mid iron cross-rails
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(grate_width + 0.12, 0.09, 0.09)
	for ry in [grate_height - 0.08, grate_height * 0.55]:
		var rmi := MeshInstance3D.new()
		rmi.mesh = rail_mesh
		rmi.material_override = iron_mat
		rmi.position = Vector3(0.0, ry, 0.0)
		add_child(rmi)
