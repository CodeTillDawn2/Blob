class_name MicroDetailCluster
extends Node3D
## Procedural micro-scale environmental detail (damp sewer pebbles, moss tufts, brick chips,
## and glistening water beads) rendered via a single MultiMeshInstance3D!
## Visible and detailed when Mote is a tiny 0.20 m droplet (LOD0/LOD1), and cleanly culled
## (zero draw calls!) once Mote grows into a giant monster on the exact same map!

@export var cluster_area: Vector2 = Vector2(7.0, 6.0)
@export var item_count: int = 36
@export var detail_scale: float = 0.12 # Characteristic micro-feature size in meters

var current_lod_band: int = ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL
var _mmi: MultiMeshInstance3D


func _ready() -> void:
	_build_multimesh()
	call_deferred("_register_with_scale_lod")


func _register_with_scale_lod() -> void:
	var mgr: Node = get_tree().get_first_node_in_group("scale_lod_manager")
	if mgr != null and mgr.has_method("register_entity"):
		mgr.register_entity(self, detail_scale)


func apply_scale_lod(band: int, _rel_scale: float) -> void:
	current_lod_band = band
	match band:
		ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL:
			visible = true
			if _mmi != null:
				_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		ScaleLODManager.ScaleLODBand.LOD1_MID_SIMPLIFIED:
			visible = true
			if _mmi != null:
				_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_:
			# Micro-pebbles & moss tufts vanish cleanly once Mote is large!
			visible = false


func _build_multimesh() -> void:
	_mmi = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = item_count

	var rock := SphereMesh.new()
	rock.radius = 0.045
	rock.height = 0.055
	rock.radial_segments = 6
	rock.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.72
	rock.material = mat
	mm.mesh = rock

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name) ^ 0x5EED
	for i in range(item_count):
		var px: float = rng.randf_range(-cluster_area.x * 0.5, cluster_area.x * 0.5)
		var pz: float = rng.randf_range(-cluster_area.y * 0.5, cluster_area.y * 0.5)
		var sx: float = rng.randf_range(0.65, 1.85)
		var sy: float = rng.randf_range(0.45, 1.20)
		var sz: float = rng.randf_range(0.65, 1.85)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz))
		mm.set_instance_transform(i, Transform3D(b, Vector3(px, 0.018 * sy, pz)))
		var moss: bool = rng.randf() < 0.42
		var col: Color = Color(0.14, 0.34, 0.20) if moss else Color(0.28, 0.25, 0.22)
		mm.set_instance_color(i, col)

	_mmi.multimesh = mm
	add_child(_mmi)
