class_name HeroCameraRig
extends Node3D
## Smooth 3rd-person orbit camera rig supporting BOTH Mouse+Keyboard and Dual-Stick Gamepad!
##   - Keyboard/Mouse: Hold Right-Mouse-Button + Drag to orbit; Scroll Wheel to zoom.
##   - Gamepad: Right Stick orbits smoothly (quadratic deadzone curve); R3 cycles Close/Normal/Wide zoom!
## Automatically pulls close when Mote is a tiny 0.20 m droplet and zooms dramatically back as Mote grows!

@export var base_distance: float = 4.9
@export var min_zoom_mult: float = 0.58
@export var max_zoom_mult: float = 2.6
@export var mouse_sensitivity: float = 0.0045
@export var gamepad_yaw_speed: float = 2.65
@export var gamepad_pitch_speed: float = 1.95
@export var pitch_min_deg: float = -72.0
@export var pitch_max_deg: float = 18.0
@export var follow_smooth: float = 10.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _yaw: float = 0.0
const REST_PITCH: float = -24.0 * PI / 180.0
var _pitch: float = REST_PITCH
var _zoom_mult: float = 1.0
var _zoom_presets: Array[float] = [0.75, 1.05, 1.48]
var _zoom_preset_idx: int = 1
var _hero_cube_side: float = 1.0
var _hero_height: float = 1.0
var _orbiting: bool = false
var _aiming: bool = false
var _sun_light: DirectionalLight3D = null


func _ready() -> void:
	top_level = true
	if get_parent() is Node3D:
		global_position = (get_parent() as Node3D).global_position + Vector3.UP * 0.45
	call_deferred("_cache_sun_light")
	_apply_rig_transform(1.0)


func _cache_sun_light() -> void:
	if get_tree().current_scene != null:
		_sun_light = get_tree().current_scene.find_child("SunLight", true, false) as DirectionalLight3D


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
			_sync_capture()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_mult = clampf(_zoom_mult - 0.12, min_zoom_mult, max_zoom_mult)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_mult = clampf(_zoom_mult + 0.12, min_zoom_mult, max_zoom_mult)
	elif event is InputEventMouseMotion and (_orbiting or _aiming):
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * mouse_sensitivity
		_pitch = clampf(
			_pitch - mm.relative.y * mouse_sensitivity,
			deg_to_rad(pitch_min_deg),
			deg_to_rad(pitch_max_deg)
		)


func set_aiming(active: bool) -> void:
	if _aiming != active:
		_aiming = active
		_sync_capture()


func _sync_capture() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _orbiting or _aiming else Input.MOUSE_MODE_VISIBLE


func _exit_tree() -> void:
	if _orbiting or _aiming:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func release_pointer() -> void:
	_orbiting = false
	_aiming = false
	_sync_capture()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_pointer()


func get_launch_direction(forward: Vector3, lift: float) -> Vector3:
	# The usual orbit keeps the original arc. Tilt above/below it for loft or a low skim.
	var angle: float = clampf(atan(lift) + (_pitch - REST_PITCH), 0.06, 1.25)
	return forward.normalized() * cos(angle) + Vector3.UP * sin(angle)


func _process(delta: float) -> void:
	if _orbiting and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_orbiting = false
		_sync_capture()
	# Smooth Right-Stick gamepad camera orbit with quadratic precision curve
	if InputMap.has_action("camera_look_left"):
		var look_vec: Vector2 = Input.get_vector("camera_look_left", "camera_look_right", "camera_look_up", "camera_look_down")
		if look_vec.length_squared() > 0.002:
			var mag: float = look_vec.length()
			var curved: Vector2 = look_vec.normalized() * (mag * mag)
			_yaw -= curved.x * gamepad_yaw_speed * delta
			_pitch = clampf(
				_pitch - curved.y * gamepad_pitch_speed * delta,
				deg_to_rad(pitch_min_deg),
				deg_to_rad(pitch_max_deg)
			)

	if InputMap.has_action("camera_zoom_cycle") and Input.is_action_just_pressed("camera_zoom_cycle"):
		_zoom_preset_idx = (_zoom_preset_idx + 1) % _zoom_presets.size()
		_zoom_mult = _zoom_presets[_zoom_preset_idx]

	var target_node: Node3D = get_parent() as Node3D
	if target_node == null:
		return

	var focus_height: float = maxf(0.24, _hero_height * 0.58)
	var desired_pos: Vector3 = target_node.global_position + Vector3.UP * focus_height
	global_position = global_position.lerp(desired_pos, 1.0 - exp(-follow_smooth * delta))
	# Limit follow lag so a launch cannot outrun the camera at droplet scale.
	global_position = desired_pos + (global_position - desired_pos).limit_length(maxf(0.24, _hero_cube_side * 0.7))
	_apply_rig_transform(1.0 - exp(-8.0 * delta))


func set_hero_scale(cube_side: float, current_height: float) -> void:
	_hero_cube_side = maxf(0.20, cube_side)
	_hero_height = maxf(0.14, current_height)


func get_flat_basis() -> Basis:
	return Basis(Vector3.UP, _yaw)


func _apply_rig_transform(blend: float) -> void:
	rotation = Vector3(_pitch, _yaw, 0.0)
	if spring_arm != null:
		# Smoothly pull close for microscopic 0.20 m droplet, then zoom out as Mote grows massive!
		var target_len: float = clampf(base_distance * pow(_hero_cube_side, 0.78) * _zoom_mult, 1.15, 42.0)
		spring_arm.spring_length = lerpf(spring_arm.spring_length, target_len, blend)

	# Scale-Adaptive Frustum & Shadow Cascade Precision:
	#   - Tiny 0.20 m droplet: razor-close near clip (0.015 m) so towering insects never clip, crisp 18 m shadows!
	#   - Giant 8.0 m Titan: wider near clip (0.28 m) for rock-solid Z-precision, 180+ m far shadows & 1000 m horizon!
	if camera != null:
		var target_near: float = clampf(_hero_cube_side * 0.06, 0.015, 0.40)
		var target_far: float = clampf(160.0 + _hero_cube_side * 85.0, 180.0, 1400.0)
		camera.near = lerpf(camera.near, target_near, blend)
		camera.far = lerpf(camera.far, target_far, blend)

	if _sun_light != null and is_instance_valid(_sun_light):
		var target_shadow_dist: float = clampf(16.0 + _hero_cube_side * 24.0, 18.0, 260.0)
		_sun_light.directional_shadow_max_distance = lerpf(_sun_light.directional_shadow_max_distance, target_shadow_dist, blend)
