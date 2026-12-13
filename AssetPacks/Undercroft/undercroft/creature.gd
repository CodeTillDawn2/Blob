@tool
extends Area3D

static var _material_cache: Dictionary = {}

@export var span := 1.0
@export var automatic_lod := true
var tier := -1
var _lod_tick := 0.0

func _ready() -> void:
	for mesh: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if source:
				var mat := _material_cache.get(source) as StandardMaterial3D
				if mat == null:
					mat = source.duplicate() as StandardMaterial3D
					mat.vertex_color_use_as_albedo = true
					_material_cache[source] = mat
				mesh.set_surface_override_material(i,mat)
	show_lod(0)

func show_lod(index: int) -> void:
	tier = clampi(index,0,2)
	$LOD0.visible = tier == 0
	$LOD1.visible = tier == 1
	$LOD2.visible = tier == 2

func _process(delta: float) -> void:
	if not automatic_lod or Engine.is_editor_hint():
		return
	_lod_tick -= delta
	if _lod_tick > 0.0:
		return
	_lod_tick = 0.14
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var axes := global_basis.get_scale().abs()
	var size := span * axes[axes.max_axis_index()]
	var distance := camera.global_position.distance_to(global_position)
	var extent := camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 2.0 * distance * tan(deg_to_rad(camera.fov * 0.5))
	var coverage := size / maxf(0.001,extent)
	var near_cut := 0.117 if tier == 0 else 0.143
	var far_cut := 0.049 if tier == 2 else 0.041
	var next := 0 if coverage >= near_cut else (1 if coverage >= far_cut else 2)
	if next != tier:
		show_lod(next)
