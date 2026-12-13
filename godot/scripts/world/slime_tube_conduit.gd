class_name SlimeTubeConduit
extends Path3D
## Small-hole & curved-tube conduit that Mote can flow through!
## Automatically generates:
##   - Translucent glass-iron cutaway pipe visuals along its Curve3D (so you watch
##     Mote's emerald body, glowing nucleus, and bubbles stream around every bend!)
##   - Iron entrance/exit collar rings & Area3D portal triggers at both ends so Mote
##     can enter EITHER end and emerge cleanly on the far side!

@export var tube_radius: float = 0.22
@export var entry_trigger_radius: float = 0.72
@export var build_visual_pipe: bool = true

var start_portal: Area3D
var end_portal: Area3D


func _ready() -> void:
	add_to_group("slime_tube")
	if curve == null or curve.get_baked_length() < 0.2:
		return
	_build_portals()
	if build_visual_pipe:
		_build_translucent_pipe_mesh()


func get_tube_length() -> float:
	return curve.get_baked_length() if curve != null else 0.0


func sample_world_frame(dist_along: float, reverse: bool = false) -> Transform3D:
	## Returns world-space Transform3D (origin + tangent-aligned basis) at arc distance along the pipe.
	if curve == null:
		return global_transform
	var total: float = curve.get_baked_length()
	var d: float = clampf(total - dist_along if reverse else dist_along, 0.0, total)
	var pos_local: Vector3 = curve.sample_baked(d, true)
	var step: float = 0.08
	var d_next: float = clampf(d - step if reverse else d + step, 0.0, total)
	var pos_next: Vector3 = curve.sample_baked(d_next, true)
	var tang_local: Vector3 = (pos_next - pos_local)
	if tang_local.length_squared() < 1e-6:
		tang_local = Vector3.FORWARD
	else:
		tang_local = tang_local.normalized()

	var world_pos: Vector3 = to_global(pos_local)
	var world_tang: Vector3 = (global_transform.basis * tang_local).normalized()
	var up_ref: Vector3 = Vector3.UP if absf(world_tang.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var basis_w: Basis = Basis.looking_at(world_tang, up_ref)
	return Transform3D(basis_w, world_pos)


func get_exit_spawn_position(reverse: bool) -> Vector3:
	var total: float = get_tube_length()
	var xf: Transform3D = sample_world_frame(total, reverse)
	var out_dir: Vector3 = -xf.basis.z.normalized()
	return xf.origin + out_dir * 0.55 - Vector3.UP * (tube_radius * 0.85)


func _build_portals() -> void:
	var total: float = curve.get_baked_length()
	start_portal = _create_portal("TubeStartPortal", curve.sample_baked(0.0, true), false)
	end_portal = _create_portal("TubeEndPortal", curve.sample_baked(total, true), true)


func _create_portal(p_name: String, local_pos: Vector3, is_end: bool) -> Area3D:
	var area := Area3D.new()
	area.name = p_name
	area.position = local_pos
	area.collision_layer = 0
	area.collision_mask = 2 # Player
	area.monitoring = true
	area.monitorable = false
	area.set_meta("tube_conduit", self)
	area.set_meta("is_reverse", is_end)
	area.add_to_group("slime_tube_portal")

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = entry_trigger_radius
	col.shape = sph
	area.add_child(col)

	# Glowing dark-iron collar ring marking the small drainage hole entrance!
	var collar := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = tube_radius * 0.92
	torus.outer_radius = tube_radius * 1.38
	torus.rings = 16
	torus.ring_segments = 10
	collar.mesh = torus
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.22, 0.25, 0.28)
	cmat.metallic = 0.85
	cmat.roughness = 0.32
	cmat.emission_enabled = true
	cmat.emission = Color(0.18, 0.72, 0.55)
	cmat.emission_energy_multiplier = 0.45
	collar.material_override = cmat

	# Orient ring perpendicular to tube mouth tangent
	var d0: float = curve.get_baked_length() if is_end else 0.0
	var d1: float = maxf(0.0, d0 - 0.1) if is_end else minf(curve.get_baked_length(), 0.1)
	var tang: Vector3 = (curve.sample_baked(d1, true) - curve.sample_baked(d0, true)).normalized()
	if tang.length_squared() > 0.001:
		var up_ref: Vector3 = Vector3.UP if absf(tang.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		collar.basis = Basis.looking_at(tang, up_ref) * Basis(Vector3.RIGHT, PI * 0.5)
	area.add_child(collar)

	add_child(area)
	return area


func _build_translucent_pipe_mesh() -> void:
	var total: float = curve.get_baked_length()
	var steps: int = clampi(int(total * 5.0), 14, 72)
	var radial: int = 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_pts: Array = []
	for i in range(steps + 1):
		var d: float = (float(i) / float(steps)) * total
		var p: Vector3 = curve.sample_baked(d, true)
		var p_next: Vector3 = curve.sample_baked(minf(total, d + 0.06), true)
		var p_prev: Vector3 = curve.sample_baked(maxf(0.0, d - 0.06), true)
		var tang: Vector3 = (p_next - p_prev).normalized()
		if tang.length_squared() < 1e-5:
			tang = Vector3.FORWARD
		var up_ref: Vector3 = Vector3.UP if absf(tang.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
		var right_v: Vector3 = tang.cross(up_ref).normalized()
		var up_v: Vector3 = right_v.cross(tang).normalized()
		var ring: Array[Vector3] = []
		for k in range(radial):
			var ang: float = (float(k) / float(radial)) * TAU
			ring.append(p + (right_v * cos(ang) + up_v * sin(ang)) * (tube_radius * 1.06))
		ring_pts.append(ring)

	for i in range(steps):
		var r0: Array = ring_pts[i]
		var r1: Array = ring_pts[i + 1]
		for k in range(radial):
			var kn: int = (k + 1) % radial
			st.add_vertex(r0[k])
			st.add_vertex(r0[kn])
			st.add_vertex(r1[kn])
			st.add_vertex(r0[k])
			st.add_vertex(r1[kn])
			st.add_vertex(r1[k])

	st.generate_normals()
	var pipe_mi := MeshInstance3D.new()
	pipe_mi.name = "TranslucentPipeMesh"
	pipe_mi.mesh = st.commit()

	var pmat := StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.45, 0.62, 0.68, 0.24)
	pmat.roughness = 0.14
	pmat.metallic = 0.25
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pipe_mi.material_override = pmat
	add_child(pipe_mi)
