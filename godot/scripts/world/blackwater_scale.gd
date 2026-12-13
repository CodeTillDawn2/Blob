extends Node3D
## Survey objects are authored in centimetres. Only the conversion to course
## coordinates changes between districts. They never resize with a purchase.
const Course = preload("res://scripts/world/blackwater_run.gd")
const COPPER := Color("d38a44")
const BRASS := Color("f9c675")
var _surfaces := {}


func _part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if not _surfaces.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 0.36
		paint.metallic = 0.38 if color in [COPPER,BRASS] else 0.06
		_surfaces[color] = paint
	mesh.material = _surfaces[color]
	node.mesh = mesh
	parent.add_child(node)
	node.position = at
	return node


func _cylinder(parent: Node3D, y: float, radius: float, height: float, color: Color, top := -1.0) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top if top > 0.0 else radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 40
	cylinder.rings = 1
	return _part(parent,cylinder,Vector3.UP*y,color)


func _rim(parent: Node3D, y: float, radius: float, tube: float, color: Color) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - tube
	ring.outer_radius = radius + tube
	ring.rings = 36
	ring.ring_segments = 8
	return _part(parent,ring,Vector3.UP*y,color)


func _coin(root: Node3D) -> void:
	_cylinder(root,0.085,1.25,0.17,COPPER)
	_rim(root,0.169,1.18,0.048,BRASS)
	_rim(root,0.17,0.93,0.022,BRASS)
	# Raised lozenge and four bosses on a hammered copper penny.
	var stamp := BoxMesh.new()
	stamp.size = Vector3(0.66,0.055,0.66)
	_part(root,stamp,Vector3(0,0.19,0),BRASS).rotation.y = PI/4
	for n in 4:
		var boss := _cylinder(root,0.19,0.095,0.05,BRASS)
		boss.position += Vector3.RIGHT.rotated(Vector3.UP,n*PI/2)*0.70


func _anchor(at: Vector3, units: float) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.scale = Vector3.ONE * units
	return root


func build(level: Node3D, run: Course) -> void:
	var u := run.units_per_cm()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4357 + run.lock
	# Real-size worn mortar in the first districts. Later the wider towpath
	# reveals a full pavement made of the same 20 cm courses.
	if run.district() <= 2:
		var half := ceili(5.0 / (6.0*u))
		for row in range(-2,ceili(54.0 / (4.0*u))):
			for col in range(-half,half):
				level.call("model",self,"109_mortar_run_lod1",Vector3((col+0.5)*6*u,-0.018,-row*4*u),Vector3.ONE * 100*u)
	else:
		var rows := ceili(54.0/(20.0*u))
		var half := ceili(5.0/(10.0*u))
		for row in range(-2,rows):
			for col in range(-half,half):
				level.call("model",self,"118_silted_towpath_lod1",Vector3((col+0.5)*10*u,-0.045,-row*20*u),Vector3(5.0*u,0.9,10.0*u))
	# The same 20 × 6 cm masonry continues along both banks. Stagger joints.
	var brick := BoxMesh.new()
	brick.size = Vector3(9.8, 5.75, 19.65) * u
	var brick_mat := StandardMaterial3D.new()
	brick_mat.albedo_texture = load("res://drowned_vault/models/blackwater.png") as Texture2D
	brick_mat.vertex_color_use_as_albedo = true
	brick_mat.roughness = 0.76
	brick_mat.metallic = 0.06
	brick_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	brick_mat.uv1_offset = Vector3(0.025, 0.025, 0.0)
	brick.material = brick_mat
	var row_end := ceili(55.0 / (20.0 * u)) + 1
	var wall_mm := MultiMesh.new()
	wall_mm.transform_format = MultiMesh.TRANSFORM_3D
	wall_mm.use_colors = true
	wall_mm.mesh = brick
	wall_mm.instance_count = 2 * 4 * (row_end + 2)
	var wall_node := MultiMeshInstance3D.new()
	wall_node.multimesh = wall_mm
	add_child(wall_node)
	var mortar := BoxMesh.new()
	mortar.size = Vector3(9.6 * u, 25.0 * u, 68.0)
	var palette_bricks: Array[Color] = [Color("673e32"), Color("844c38"), Color("623c36"), Color("7d493b")]
	var idx := 0
	for bank in [-1, 1]:
		var center: float = bank * (5.18 + 5 * u + (14.0 * u if bank == 1 else 0.0))
		_part(self, mortar, Vector3(center, 11.0 * u, -23.0), Color("30352f"))
		for course in 4:
			for row in range(-2, row_end):
				var z := (row * 20 + (course % 2) * 10) * u
				var color: Color = palette_bricks[rng.randi_range(0, 3)]
				wall_mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, Vector3(center, (course * 6 + 2.6) * u, -z)))
				wall_mm.set_instance_color(idx, color)
				idx += 1
	# A small coin in the open lane, a coopered travelling keg at the bank,
	# and scraps of twine and rivets at the same scale throughout.
	for section in 2:
		var z := -section*30.0
		_coin(_anchor(Vector3(-2.2,0.062,z-1.35),u))
		# An 18 cm travelling keg from the tavern set. Local Y is its long axis.
		var keg_scale := 18.0*u / 1.143
		var radius := 0.46*keg_scale
		var keg: Node3D = level.call("model",self,"036_spiced_ale_barrel",Vector3(4.05+radius,radius,-1.9+z),Vector3.ONE*keg_scale)
		keg.rotation.x = -PI/2
		for i in 6:
			var id: String = ["104_lost_rivet","103_drain_moss","105_frayed_twine","101_condensation_pearls","102_brick_spall","103_drain_moss"][i]
			var pos := Vector3(-4.0 if i%2 == 0 else 3.65,0.044,z-0.35-i*2.36)
			var detail: Node3D = level.call("model",self,id+"_lod1",pos,Vector3.ONE*100*u)
			detail.rotation.y = rng.randf_range(-1.5,1.5)

