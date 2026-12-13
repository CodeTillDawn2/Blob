extends Node
## One camera and growth lookup per viewport per sweep. The existing ScaleLODManager
## manages simulation and can sleep bodies, which is inappropriate for level collision.

var _visuals: Dictionary = {}
var _time_left := 0.0


func register_visual(visual: Node3D) -> void:
	_visuals[visual] = true
	set_process(true)
	_time_left = 0.0


func unregister_visual(visual: Node3D) -> void:
	_visuals.erase(visual)
	if _visuals.is_empty():
		set_process(false)


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left = 0.10
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var hero := get_tree().get_first_node_in_group("player")
	var cube_side := 0.0
	if hero != null and "growth" in hero and hero.growth != null:
		cube_side = hero.growth.get_natural_cube_side()
	var perspective := camera.projection != Camera3D.PROJECTION_ORTHOGONAL
	var factor := 2.0 * tan(deg_to_rad(camera.fov) * 0.5) if perspective else camera.size
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		var screen := get_viewport().get_visible_rect().size
		factor *= screen.y / maxf(1.0, screen.x)
	for visual in _visuals:
		visual.update_detail(camera.global_position, maxf(0.0001, factor), perspective, cube_side)
