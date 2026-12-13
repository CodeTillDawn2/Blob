class_name BlobMorphController
extends Node
## Exact volume-conserving reshaping controller for Mote.
##
## Mathematical guarantee:
##   Instead of interpolating raw dimensions (which drifts volume during transitions),
##   we store log-scale ratios u = (u_x, u_y, u_z) on the zero-sum plane:
##       u_x + u_y + u_z = 0
##   Every linear interpolation, projection, or spring step on this plane satisfies:
##       r_x * r_y * r_z = exp(u_x + u_y + u_z) = exp(0) = 1.000000
##   Therefore, for ANY mass M(t) and density rho, world dimensions are:
##       dims = s * (exp(u_x), exp(u_y), exp(u_z)),   where s = (M / rho)^(1/3)
##   so dims.x * dims.y * dims.z == V == M / rho EXACTLY on every physics frame!
##
## Environment Clearance Safety:
##   Before expanding into a wider/taller shape (e.g. relaxing inside a narrow crack,
##   or growing passively inside a low tunnel), we probe world geometry in Mote's local
##   axes and clamp constrained axes while redistributing volume into free axes!

signal morph_mode_changed(mode_name: String)
signal dimensions_changed(dims: Vector3, ratios: Vector3, volume: float)

enum MorphMode {
	CUBE,
	SLIP,
	FLATTEN,
	TOWER,
	RIGID_BRIDGE,
	WALL_STICK,
	SLINGSHOT,
	CUSTOM,
}

const MODE_NAMES: Dictionary = {
	MorphMode.CUBE: "Balanced Cube",
	MorphMode.SLIP: "Slip (Narrow Crack / Bars)",
	MorphMode.FLATTEN: "Flatten (Low Gap)",
	MorphMode.TOWER: "Tower (Reach Above Lip)",
	MorphMode.RIGID_BRIDGE: "Rigid Bridge (Cross Gaps)",
	MorphMode.WALL_STICK: "Wall Suction (Stick to Wall)",
	MorphMode.SLINGSHOT: "Rubber-Band Slingshot",
	MorphMode.CUSTOM: "Custom Sculpt",
}

var stats: BlobStatsResource
var current_mode: MorphMode = MorphMode.CUBE

## Current & desired log-ratios (always satisfy x + y + z == 0.0)
var current_log_ratios: Vector3 = Vector3.ZERO
var target_log_ratios: Vector3 = Vector3.ZERO
## Manual custom target stored when using fine Q/Z adjustments
var custom_log_ratios: Vector3 = Vector3.ZERO

## Current world dimensions (W, H, D) in meters
var current_dimensions: Vector3 = Vector3.ONE
var current_ratios: Vector3 = Vector3.ONE
var is_environment_constrained: bool = false

## Smoothed organic blendshape weights mapped to mote_hero.glb shape keys
var blend_flatten: float = 0.0
var blend_tower: float = 0.0
var blend_slip: float = 0.0


func initialize(p_stats: BlobStatsResource, initial_volume: float) -> void:
	stats = p_stats
	current_mode = MorphMode.CUBE
	current_log_ratios = Vector3.ZERO
	target_log_ratios = Vector3.ZERO
	custom_log_ratios = Vector3.ZERO
	_recompute_dimensions(initial_volume)
	morph_mode_changed.emit(get_mode_name())


func set_mode(mode: MorphMode) -> void:
	if stats == null:
		return
	var changed: bool = (mode != current_mode)
	current_mode = mode
	match mode:
		MorphMode.CUBE:
			target_log_ratios = Vector3.ZERO
			custom_log_ratios = Vector3.ZERO
		MorphMode.SLIP:
			# Compress width X sharply; split extra volume between length Z (65%) and height Y (35%)
			target_log_ratios = _log_ratios_from_single_axis(
				0,
				stats.slip_width_ratio,
				stats.slip_height_share
			)
		MorphMode.FLATTEN:
			# Compress height Y sharply; spread width X & depth Z equally like a puddle
			target_log_ratios = _log_ratios_from_single_axis(
				1,
				stats.flatten_height_ratio,
				0.5
			)
		MorphMode.TOWER:
			# Stretch height Y tall; pull X & Z inward equally to form a climbing spire
			target_log_ratios = _log_ratios_from_single_axis(
				1,
				stats.tower_height_ratio,
				0.5
			)
		MorphMode.RIGID_BRIDGE:
			# Harden & elongate forward along Z into a taut bridge beam (conserving volume!)
			# Keeps width slightly wider than height (45% X / 55% Y share) for stable bridge deck
			target_log_ratios = _log_ratios_from_single_axis(
				2,
				stats.rigid_length_ratio,
				0.45
			)
		MorphMode.WALL_STICK:
			# Flatten depth Z against wall face while spreading X & Y wide for sticky suction!
			target_log_ratios = _log_ratios_from_single_axis(
				2,
				stats.wall_stick_depth_ratio,
				0.5
			)
		MorphMode.SLINGSHOT:
			# Driven dynamically via set_slingshot_tension() so stretch tracks exact elastic draw!
			pass
		MorphMode.CUSTOM:
			target_log_ratios = _clamp_log_ratios(custom_log_ratios)

	if changed:
		morph_mode_changed.emit(get_mode_name())


func set_slingshot_tension(tension_01: float) -> void:
	if stats == null:
		return
	var changed: bool = (current_mode != MorphMode.SLINGSHOT)
	current_mode = MorphMode.SLINGSHOT
	var ratio_z: float = lerpf(1.0, stats.slingshot_max_stretch_ratio, clampf(tension_01, 0.0, 1.0))
	target_log_ratios = _log_ratios_from_single_axis(2, ratio_z, 0.5)
	if changed:
		morph_mode_changed.emit(get_mode_name())


func adjust_fine_width(delta_log_x: float) -> void:
	if stats == null or is_zero_approx(delta_log_x):
		return
	if current_mode != MorphMode.CUSTOM:
		custom_log_ratios = current_log_ratios
		current_mode = MorphMode.CUSTOM
		morph_mode_changed.emit(get_mode_name())

	# Shift X by delta_log_x, counter-balance Y (35%) and Z (65%) so sum stays 0
	var next_u: Vector3 = custom_log_ratios + Vector3(
		delta_log_x,
		-delta_log_x * 0.35,
		-delta_log_x * 0.65
	)
	custom_log_ratios = _clamp_log_ratios(next_u)
	target_log_ratios = custom_log_ratios


func tick_morph(delta: float, volume: float, body: CharacterBody3D, world_collision_mask: int = 1) -> Vector3:
	if stats == null:
		return current_dimensions

	var cube_side: float = pow(maxf(0.001, volume), 1.0 / 3.0)
	var desired_u: Vector3 = _clamp_log_ratios(target_log_ratios)

	# Environment clearance check: prevent expanding through walls/ceilings!
	var safe_u: Vector3 = _apply_environment_clearance(desired_u, cube_side, body, world_collision_mask)

	# Smooth exponential damping directly on the zero-sum log-ratio manifold!
	var blend: float = 1.0 - exp(-stats.morph_response_speed * delta)
	current_log_ratios = current_log_ratios.lerp(safe_u, blend)
	# Re-project exact zero sum to eliminate any floating-point epsilon drift
	var mean_u: float = (current_log_ratios.x + current_log_ratios.y + current_log_ratios.z) / 3.0
	current_log_ratios -= Vector3(mean_u, mean_u, mean_u)

	_recompute_dimensions(volume)
	_update_blendshape_weights(delta)
	return current_dimensions


func get_mode_name() -> String:
	return String(MODE_NAMES.get(current_mode, "Balanced Cube"))


func get_actual_volume() -> float:
	return current_dimensions.x * current_dimensions.y * current_dimensions.z


func _recompute_dimensions(volume: float) -> void:
	var cube_side: float = pow(maxf(0.001, volume), 1.0 / 3.0)
	current_ratios = Vector3(
		exp(current_log_ratios.x),
		exp(current_log_ratios.y),
		exp(current_log_ratios.z)
	)
	current_dimensions = current_ratios * cube_side
	dimensions_changed.emit(current_dimensions, current_ratios, get_actual_volume())


func _update_blendshape_weights(delta: float) -> void:
	# Drive Blender shape keys organically from current deformation ratios
	var target_flat: float = clampf(inverse_lerp(0.88, 0.35, current_ratios.y), 0.0, 1.0)
	var target_tower: float = clampf(inverse_lerp(1.18, 2.20, current_ratios.y), 0.0, 1.0)
	var target_slip: float = clampf(inverse_lerp(0.82, 0.36, current_ratios.x), 0.0, 1.0)
	var s: float = 1.0 - exp(-10.0 * delta)
	blend_flatten = lerpf(blend_flatten, target_flat, s)
	blend_tower = lerpf(blend_tower, target_tower, s)
	blend_slip = lerpf(blend_slip, target_slip, s)


func _log_ratios_from_single_axis(axis_idx: int, desired_ratio: float, split_first: float) -> Vector3:
	var u_min: float = log(stats.min_axis_ratio)
	var u_max: float = log(stats.max_axis_ratio)
	var u_primary: float = clampf(log(maxf(0.05, desired_ratio)), u_min, u_max)
	var u_a: float = -u_primary * split_first
	var u_b: float = -u_primary * (1.0 - split_first)
	var out := Vector3.ZERO
	match axis_idx:
		0:
			out = Vector3(u_primary, u_a, u_b)
		1:
			out = Vector3(u_a, u_primary, u_b)
		_:
			out = Vector3(u_a, u_b, u_primary)
	return _clamp_log_ratios(out)


func _clamp_log_ratios(u: Vector3) -> Vector3:
	var u_min: float = log(stats.min_axis_ratio)
	var u_max: float = log(stats.max_axis_ratio)
	var v: Vector3 = u
	# Iterative alternating projection onto box [u_min, u_max]^3 intersect {x+y+z = 0}
	for _i in range(6):
		var mean: float = (v.x + v.y + v.z) / 3.0
		v -= Vector3(mean, mean, mean)
		v.x = clampf(v.x, u_min, u_max)
		v.y = clampf(v.y, u_min, u_max)
		v.z = clampf(v.z, u_min, u_max)
	var final_mean: float = (v.x + v.y + v.z) / 3.0
	v -= Vector3(final_mean, final_mean, final_mean)
	return v


func _apply_environment_clearance(
	desired_u: Vector3,
	cube_side: float,
	body: CharacterBody3D,
	world_mask: int
) -> Vector3:
	is_environment_constrained = false
	if body == null or not body.is_inside_tree():
		return desired_u

	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	if space == null:
		return desired_u

	var desired_dims := Vector3(
		exp(desired_u.x) * cube_side,
		exp(desired_u.y) * cube_side,
		exp(desired_u.z) * cube_side
	)

	var basis: Basis = body.global_transform.basis
	var center: Vector3 = body.global_position + Vector3.UP * (current_dimensions.y * 0.5)
	var margin: float = 0.04
	var exclude: Array[RID] = [body.get_rid()]

	# Probe available width along local X (left + right from center)
	var avail_x: float = _probe_axis_span(space, center, basis.x, desired_dims.x * 0.5 + 0.15, world_mask, exclude) - margin
	# Probe available height upward from bottom (floor at global_position.y)
	var floor_probe_origin: Vector3 = body.global_position + Vector3.UP * 0.08
	var avail_y: float = _probe_ray_distance(space, floor_probe_origin, Vector3.UP, desired_dims.y + 0.15, world_mask, exclude) + 0.08 - margin
	# Probe available depth along local Z (front + back from center)
	var avail_z: float = _probe_axis_span(space, center, basis.z, desired_dims.z * 0.5 + 0.15, world_mask, exclude) - margin

	var min_dim: float = stats.min_axis_ratio * cube_side
	var cap_x: float = maxf(min_dim, avail_x)
	var cap_y: float = maxf(min_dim, avail_y)
	var cap_z: float = maxf(min_dim, avail_z)

	var u_out: Vector3 = desired_u
	var clamped_x: bool = desired_dims.x > cap_x
	var clamped_y: bool = desired_dims.y > cap_y
	var clamped_z: bool = desired_dims.z > cap_z

	if not (clamped_x or clamped_y or clamped_z):
		return desired_u

	is_environment_constrained = true

	# Clamp constrained axes and redistribute conserved volume into free axes!
	var ux_cap: float = log(cap_x / cube_side)
	var uy_cap: float = log(cap_y / cube_side)
	var uz_cap: float = log(cap_z / cube_side)

	if clamped_x:
		u_out.x = minf(u_out.x, ux_cap)
	if clamped_y:
		u_out.y = minf(u_out.y, uy_cap)
	if clamped_z:
		u_out.z = minf(u_out.z, uz_cap)

	# Redistribute deficit -(u_x + u_y + u_z) evenly across unconstrained axes
	var free_axes: Array[int] = []
	if not clamped_x:
		free_axes.append(0)
	if not clamped_y:
		free_axes.append(1)
	if not clamped_z:
		free_axes.append(2)

	if free_axes.size() > 0:
		var deficit: float = -(u_out.x + u_out.y + u_out.z)
		var share: float = deficit / float(free_axes.size())
		for ax in free_axes:
			match ax:
				0: u_out.x += share
				1: u_out.y += share
				2: u_out.z += share

	return _clamp_log_ratios(u_out)


func _probe_ray_distance(
	space: PhysicsDirectSpaceState3D,
	origin: Vector3,
	dir: Vector3,
	max_dist: float,
	mask: int,
	exclude: Array[RID]
) -> float:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist, mask, exclude)
	var result: Dictionary = space.intersect_ray(query)
	if result.is_empty():
		return max_dist
	return origin.distance_to(result["position"])


func _probe_axis_span(
	space: PhysicsDirectSpaceState3D,
	center: Vector3,
	axis_dir: Vector3,
	half_max: float,
	mask: int,
	exclude: Array[RID]
) -> float:
	var d_pos: float = _probe_ray_distance(space, center, axis_dir, half_max, mask, exclude)
	var d_neg: float = _probe_ray_distance(space, center, -axis_dir, half_max, mask, exclude)
	# Symmetric clearance around body center ensures safe expansion without wall clipping
	return minf(d_pos, d_neg) * 2.0
