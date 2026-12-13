class_name GelatinousHero
extends CharacterBody3D
## MOTE — The Unbound Gelatinous Cube Hero (Godot 4)
##
## Complete Superpower Kit (all strictly conserving total mass/volume V = M / rho):
##   1. Slip (Shift) — compress thin through narrow cracks, STRAIN THROUGH JAIL BARS
##      in parallel slime ribbons (leaving swallowed metal behind!), & FLOW THROUGH TUBES!
##   2. Flatten (Ctrl / C) — squish low & wide to slide under low portcullis gates.
##   3. Tower & Zero-Clipping L-Path Ledge Flow (E + Forward) — reach above a lip, flow
##      continuously around the 90-deg exterior stone corner, and reform on top.
##   4. Rigid Bridge (B) — harden into a crystalline beam that cantilevers across gaps
##      as long as either end rests on solid ground.
##   5. Wall Stick (V / Alt) — suction flat onto sheer vertical walls, cancel gravity,
##      crawl freely in all directions, wall-kick jump, or launch off the wall.
##   6. Rubber-Band Slingshot (Hold & Release LMB / H) — anchor front, stretch elastically
##      backward with live parabolic trajectory dots, and rocket forward on release!
##   7. Spiral-Wrapping Slime Tentacles (F), Slow Gruesome Organic Dissolution & Non-Organic
##      Remnants (X to expel), and Unbounded Continuous Growth Over Time (T / G).

signal hero_state_updated(telemetry: Dictionary)
signal hero_damaged(mass_lost: float, attacker_name: String)

@export var stats: BlobStatsResource = preload("res://resources/mote_default_stats.tres")
@export var show_starter_key_relic: bool = true

const MEMBRANE_SHADER: Shader = preload("res://shaders/gelatinous_membrane.gdshader")
const NUCLEUS_SHADER: Shader = preload("res://shaders/nucleus_core.gdshader")

@onready var body_collider: CollisionShape3D = $BodyCollider
@onready var visual_root: Node3D = $VisualRoot
@onready var model_instance: Node3D = $VisualRoot/MoteModel
@onready var stomach_area: Area3D = $StomachArea
@onready var camera_rig: HeroCameraRig = $CameraRig
@onready var core_light: OmniLight3D = $VisualRoot/CoreLight

@onready var growth: BlobGrowthController = $GrowthController
@onready var morph: BlobMorphController = $MorphController
@onready var digestion: BlobDigestionController = $DigestionController
@onready var tentacles: BlobTentacleController = $TentacleController

enum LedgeClimbState {
	NONE,
	POURING_OVER,
	REFORMING_ON_TOP,
}

enum SpecialMoveState {
	NONE,
	BAR_STRAINING,
	TUBE_FLOWING,
	WALL_STICKING,
	SLINGSHOT_CHARGING,
	SLINGSHOT_FLYING,
	SPLASHDOWN,
}

var _box_shape: BoxShape3D
var _outer_membrane: MeshInstance3D
var _nucleus_root: Node3D
var _nucleus_core_mesh: MeshInstance3D
var _nucleus_aura_mesh: MeshInstance3D
var _inner_bubbles: MeshInstance3D
var _key_relic: MeshInstance3D

var _membrane_mat: ShaderMaterial
var _nucleus_mat: ShaderMaterial
var _aura_mat: ShaderMaterial
var _pearls: MeshInstance3D
var _gaze := Vector2.ZERO

# Spring-damped jiggle & movement feel
var _prev_velocity: Vector3 = Vector3.ZERO
var _jiggle_pos: Vector3 = Vector3.ZERO
var _jiggle_vel: Vector3 = Vector3.ZERO
var _wobble_energy: float = 0.0
var _was_on_floor: bool = true
var _facing_yaw: float = 0.0
var _bubble_phase: float = 0.0
var _jump_buffer: float = 0.0
var _ground_grace: float = 0.0
var _jump_rising: bool = false
var _splash_cooldown: float = 0.0
var _landing_pulse: float = 0.0

# Zero-Clipping Arc-Length L-Path Ledge Flow state
var _ledge_state: LedgeClimbState = LedgeClimbState.NONE
var _ledge_pour_progress: float = 0.0
var _ledge_start_pos: Vector3 = Vector3.ZERO
var _ledge_target_pos: Vector3 = Vector3.ZERO
var _ledge_lip_y: float = 0.0
var _ledge_lip_height: float = 1.55
var _ledge_into_dir: Vector3 = Vector3.FORWARD
var _ledge_too_tall_hint: bool = false
var _flow_active: bool = false
var _flow_s_tail: float = 0.0
var _flow_bend_rad: float = 0.0
var _flow_stream_len: float = 2.38
var _flow_half_thick: float = 0.325
var _flow_total_arc: float = 2.1
var _flow_end_pos: Vector3 = Vector3.ZERO

# New 5 Superpowers runtime state
var _special_state: SpecialMoveState = SpecialMoveState.NONE
var _is_rigid_bridging: bool = false
var _rigid_supported: bool = false
var _shader_rigidity: float = 0.0

# 1. Jail-Bar Straining
var _active_grate: JailBarGrate = null
var _bar_strain_start: Vector3 = Vector3.ZERO
var _bar_strain_end: Vector3 = Vector3.ZERO
var _bar_strain_progress: float = 0.0
var _shader_bar_strain: float = 0.0
var _grate_cooldown: float = 0.0

# 2. Tube / Small-Hole Conduit Flow
var _active_tube: SlimeTubeConduit = null
var _tube_reverse: bool = false
var _tube_dist: float = 0.0
var _tube_total_len: float = 1.0
var _shader_tube_squeeze: float = 0.0
var _tube_cooldown: float = 0.0

# 3. Wall Stick
var _stick_wall_normal: Vector3 = Vector3.BACK
var _stick_cooldown: float = 0.0

# 4. Rubber-Band Slingshot
var _slingshot_tension: float = 0.0
var _slingshot_anchor: Vector3 = Vector3.ZERO
var _slingshot_aim_dir: Vector3 = Vector3.FORWARD
var _slingshot_from_wall: bool = false
var _trajectory_root: Node3D
var _trajectory_beads: Array[MeshInstance3D] = []
var _trajectory_bead_mat: StandardMaterial3D

# Blended tier visual colors
var _current_jelly_tint: Color = Color(0.10, 0.78, 0.54)
var _current_rim_glow: Color = Color(0.45, 1.0, 0.84)
var _current_core_color: Color = Color(0.98, 0.82, 0.22)

# Stealth, Combat & Procedural Audio state
var stealth_visibility: float = 0.25 # 0.0 = invisible, 1.0 = fully exposed
var is_stealthed: bool = true
var in_stealth_cover: bool = false
var _damage_invuln_timer: float = 0.0
var _damage_flash: float = 0.0
var _sfx: MoteSoundSynth
var _last_morph_mode: int = -1

# Non-Organic Aimed Ejection / Pressurized Spit-Launch state
var _eject_charging: bool = false
var _eject_charge_time: float = 0.0
const EJECT_HOLD_THRESHOLD: float = 0.22
const EJECT_MAX_CHARGE_TIME: float = 0.95

# Gamepad auto-detection, Rigid toggle & haptics
var using_gamepad: bool = false
var victory_open: bool = false
var _resume_guard: bool = false
var selected_form: StringName = &""
var _last_joy_device: int = 0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


func _ready() -> void:
	add_to_group("player")
	if stats == null:
		stats = BlobStatsResource.new()

	if body_collider.shape is BoxShape3D:
		_box_shape = (body_collider.shape as BoxShape3D).duplicate() as BoxShape3D
	else:
		_box_shape = BoxShape3D.new()
	body_collider.shape = _box_shape

	_sfx = MoteSoundSynth.new()
	_sfx.name = "MoteSoundSynth"
	add_child(_sfx)

	_bind_model_nodes_and_shaders()
	_build_slingshot_trajectory_beads()

	growth.upgrade_purchased.connect(_on_upgrade_purchased)
	growth.initialize(stats)
	morph.initialize(stats, growth.get_volume())
	digestion.initialize(stats, growth, stomach_area, self)
	tentacles.initialize(stats, growth, self)
	digestion.remnant_left_behind.connect(func(_r: NonOrganicRemnant) -> void: play_sfx("clink"))
	tentacles.tentacle_smacked.connect(func(_t: Node3D) -> void: play_sfx("stun"))

	_apply_dimensions(morph.current_dimensions)
	_apply_tier_colors(1.0)


func _on_upgrade_purchased(_ability: StringName, _rank: int, _cost: float) -> void:
	_wobble_energy = 1.15
	_jiggle_vel.y += 2.0
	play_sfx("rigid")


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		using_gamepad = true
		_last_joy_device = (event as InputEventJoypadButton).device
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if absf(jm.axis_value) > 0.28:
			using_gamepad = true
			_last_joy_device = jm.device
	elif event is InputEventKey or event is InputEventMouseButton:
		using_gamepad = false


func trigger_rumble(weak_mag: float, strong_mag: float, duration: float = 0.12) -> void:
	if using_gamepad and not Input.get_connected_joypads().is_empty():
		Input.start_joy_vibration(_last_joy_device, clampf(weak_mag, 0.0, 1.0), clampf(strong_mag, 0.0, 1.0), duration)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_clear_jump()
		_cancel_aim()


func prepare_for_menu() -> void:
	_cancel_aim()
	camera_rig.release_pointer()
	_clear_jump()
	_resume_guard = true


func _cancel_aim() -> void:
	if _special_state == SpecialMoveState.SLINGSHOT_CHARGING:
		global_position = _slingshot_anchor
		_special_state = SpecialMoveState.NONE
		_slingshot_tension = 0.0
		if _slingshot_from_wall and selected_form == &"wall_stick":
			_enter_wall_stick(_stick_wall_normal)
		else:
			morph.set_mode(BlobMorphController.MorphMode.CUBE)
	_eject_charging = false
	_eject_charge_time = 0.0
	_hide_slingshot_trajectory_beads()
	camera_rig.set_aiming(false)


func play_sfx(sfx_name: String) -> void:
	if _sfx != null:
		_sfx.play(sfx_name)


func apply_combat_damage(mass_loss: float, knockback: Vector3, attacker_name: String = "Predator") -> void:
	if _damage_invuln_timer > 0.0:
		return
	_damage_invuln_timer = 0.95
	_damage_flash = 1.0
	_wobble_energy = 1.5
	_jiggle_vel += Vector3(randf_range(-3.0, 3.0), -4.0, randf_range(-3.0, 3.0))
	_clear_jump()

	# Detach from wall stick / slingshot if hit hard
	_cancel_aim()
	if _special_state in [SpecialMoveState.WALL_STICKING, SpecialMoveState.SLINGSHOT_CHARGING, SpecialMoveState.SPLASHDOWN]:
		_hide_slingshot_trajectory_beads()
		_special_state = SpecialMoveState.NONE
		_slingshot_tension = 0.0
		morph.set_mode(BlobMorphController.MorphMode.CUBE)

	velocity = knockback + Vector3.UP * 2.8
	var lost: float = growth.remove_mass(mass_loss)
	play_sfx("damage")
	trigger_rumble(0.55, 0.85, 0.22)

	# Burst 2–3 recoverable emerald slime globules onto the sewer floor!
	if lost > 0.002 and get_parent() != null:
		var count: int = 3 if lost >= 0.04 else 2
		var per_drop: float = lost / float(count)
		for i in range(count):
			var ang: float = (float(i) / float(count)) * TAU + randf_range(-0.4, 0.4)
			var imp := Vector3(cos(ang) * 1.4, 2.2 + randf_range(0.0, 0.8), sin(ang) * 1.4) * 0.22
			SlimeMassDrop.spawn_globule(get_parent(), global_position + Vector3.UP * 0.22, imp, per_drop)

	hero_damaged.emit(lost, attacker_name)


func _update_stealth_state(delta: float, cube_side: float) -> void:
	# Check if overlapping any shadow stealth puddle
	in_stealth_cover = false
	for node in get_tree().get_nodes_in_group("stealth_cover"):
		var area := node as Area3D
		if area != null and area.overlaps_body(self):
			in_stealth_cover = true
			break

	# Base visibility scales strongly with Mote's physical size (tiny = naturally stealthy!)
	var scale_vis: float = clampf((cube_side - 0.16) / 1.05, 0.14, 1.0)
	var speed_ratio: float = clampf(Vector2(velocity.x, velocity.z).length() / maxf(1.0, stats.base_move_speed), 0.0, 1.4)
	var vis: float = scale_vis * (0.58 + 0.55 * speed_ratio)

	# Morph camouflage bonuses!
	if morph.current_mode == BlobMorphController.MorphMode.FLATTEN:
		vis *= 0.35 # Flat translucent puddle is super hard to spot!
	elif _special_state == SpecialMoveState.WALL_STICKING:
		vis *= 0.42 # Clinging up on dark walls breaks line of sight!
	elif morph.current_mode == BlobMorphController.MorphMode.SLIP:
		vis *= 0.72

	if in_stealth_cover:
		vis *= 0.40
	if speed_ratio < 0.08:
		vis *= 0.62
	if _special_state in [SpecialMoveState.SLINGSHOT_FLYING, SpecialMoveState.SPLASHDOWN] or _slingshot_tension > 0.2:
		vis = maxf(vis, 0.85)
	if digestion.get_engulfed_count() > 0:
		vis = maxf(vis, 0.65)

	stealth_visibility = lerpf(stealth_visibility, clampf(vis, 0.05, 1.0), 1.0 - exp(-7.0 * delta))
	is_stealthed = stealth_visibility < 0.36


func _physics_process(delta: float) -> void:
	if _resume_guard:
		# Consume the close click/button before gameplay samples actions again.
		_resume_guard = false
		return
	_grate_cooldown = maxf(0.0, _grate_cooldown - delta)
	_tube_cooldown = maxf(0.0, _tube_cooldown - delta)
	_stick_cooldown = maxf(0.0, _stick_cooldown - delta)
	_damage_invuln_timer = maxf(0.0, _damage_invuln_timer - delta)
	_damage_flash = maxf(0.0, _damage_flash - delta * 2.8)
	_splash_cooldown = maxf(0.0, _splash_cooldown - delta)
	_landing_pulse = maxf(0.0, _landing_pulse - delta * 3.6)
	if _ledge_state != LedgeClimbState.NONE or _special_state != SpecialMoveState.NONE:
		_clear_jump()
	elif Input.is_action_just_pressed("jump_climb"):
		_jump_buffer = stats.jump_buffer_time + delta
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	# 1. Handle morph & action inputs
	_handle_morph_and_action_inputs(delta)
	var cur_mode_i: int = int(morph.current_mode)
	if _last_morph_mode != -1 and cur_mode_i != _last_morph_mode:
		if morph.current_mode == BlobMorphController.MorphMode.RIGID_BRIDGE:
			play_sfx("rigid")
		elif morph.current_mode != BlobMorphController.MorphMode.CUBE:
			play_sfx("morph")
	_last_morph_mode = cur_mode_i

	# 2. Continuous growth over time + digestion catch-up
	growth.tick_growth(delta)
	var volume: float = growth.get_volume()
	var cube_side: float = growth.get_natural_cube_side()

	# 3. Exact volume-conserving morphing (+ wall/ceiling clearance protection in normal mode)
	var can_squeeze: bool = _special_state in [SpecialMoveState.NONE, SpecialMoveState.SPLASHDOWN]
	var world_mask: int = 1 if can_squeeze and _ledge_state == LedgeClimbState.NONE else 0
	var dims: Vector3 = morph.tick_morph(delta, volume, self, world_mask)
	if _special_state != SpecialMoveState.TUBE_FLOWING:
		_apply_dimensions(dims)

	# 4. Movement & Special Superpower state dispatch
	_process_movement_and_powers(delta, dims, cube_side)
	_update_stealth_state(delta, cube_side)

	# 5. Stomach engulfing, slow gruesome acid digestion, and wrapping tentacles
	digestion.tick_digestion(delta, dims)
	tentacles.tick_tentacles(delta, dims)

	# 6. Living gelatinous visuals & shader parameters
	_update_gelatinous_visuals(delta, dims, cube_side)

	# 7. Scale orbit camera smoothly as Mote grows
	if camera_rig != null:
		camera_rig.set_hero_scale(cube_side, dims.y)
		var aiming: bool = _special_state == SpecialMoveState.SLINGSHOT_CHARGING or (_eject_charging and _eject_charge_time >= EJECT_HOLD_THRESHOLD)
		camera_rig.set_aiming(aiming and not using_gamepad)

	# 8. Emit telemetry for HUD
	hero_state_updated.emit(get_telemetry())


func get_telemetry() -> Dictionary:
	var tier: Dictionary = growth.get_current_tier()
	var dims: Vector3 = morph.current_dimensions
	var eject_prof: Dictionary = {}
	if _eject_charging:
		var echg: float = clampf((_eject_charge_time - EJECT_HOLD_THRESHOLD) / (EJECT_MAX_CHARGE_TIME - EJECT_HOLD_THRESHOLD), 0.0, 1.0)
		eject_prof = digestion.preview_eject_profile(echg)
	var lod_counts: Dictionary = {}
	var lod_mgr: Node = get_tree().get_first_node_in_group("scale_lod_manager")
	if lod_mgr != null and lod_mgr.has_method("get_band_counts"):
		lod_counts = lod_mgr.get_band_counts()
	return {
		"mass": growth.current_mass,
		"target_mass": growth.target_mass,
		"volume_expected": growth.get_volume(),
		"volume_actual": morph.get_actual_volume(),
		"dimensions": dims,
		"ratios": morph.current_ratios,
		"cube_side": growth.get_natural_cube_side(),
		"morph_mode": morph.get_mode_name(),
		"constrained": morph.is_environment_constrained,
		"tier_name": String(tier["name"]),
		"stealth_label": String(tier["stealth_label"]),
		"threat": growth.get_threat_level(),
		"max_tentacles": growth.get_max_tentacles(),
		"passive_growth": growth.passive_growth_enabled,
		"engulfed_count": digestion.get_engulfed_count(),
		"carried_remnants": digestion.get_carried_remnant_count(),
		"remnants_left_behind": digestion.total_remnants_left_behind,
		"digested_total": growth.total_prey_digested,
		"ledge_state": _ledge_state,
		"ledge_pour_progress": _ledge_pour_progress,
		"ledge_too_tall": _ledge_too_tall_hint,
		"special_state": _special_state,
		"is_rigid": _is_rigid_bridging,
		"rigid_supported": _rigid_supported,
		"bar_strain_pct": int(round(_bar_strain_progress * 100.0)),
		"tube_flow_pct": int(round((_tube_dist / maxf(0.01, _tube_total_len)) * 100.0)) if _special_state == SpecialMoveState.TUBE_FLOWING else 0,
		"slingshot_pct": int(round(_slingshot_tension * 100.0)),
		"splash_cooldown": _splash_cooldown,
		"can_splash": _can_splashdown(),
		"splash_unlocked": growth.rank_of(&"splashdown") > 0,
		"upgrade_available": growth.has_affordable_upgrade(),
		"stealth_visibility": stealth_visibility,
		"is_stealthed": is_stealthed,
		"in_stealth_cover": in_stealth_cover,
		"carried_names": digestion.get_carried_remnant_names(),
		"eject_charge_pct": int(round(clampf((_eject_charge_time - EJECT_HOLD_THRESHOLD) / (EJECT_MAX_CHARGE_TIME - EJECT_HOLD_THRESHOLD), 0.0, 1.0) * 100.0)) if _eject_charging else 0,
		"eject_preview": eject_prof,
		"using_gamepad": using_gamepad,
		"scale_lod": lod_counts,
	}


func select_form(diving: bool) -> void:
	if Input.is_action_just_pressed("morph_reset") or Input.get_axis("morph_narrow_fine", "morph_widen_fine") != 0.0:
		selected_form = &""
		return
	for action: StringName in [&"morph_slip", &"morph_flatten", &"morph_tower", &"morph_rigid", &"morph_rigid_toggle", &"wall_stick"]:
		if Input.is_action_just_pressed(action):
			if action == &"morph_flatten" and diving:
				return
			var form: StringName = &"morph_rigid" if action == &"morph_rigid_toggle" else action
			selected_form = &"" if selected_form == form else form
			return


func _handle_morph_and_action_inputs(delta: float) -> void:
	select_form(_can_splashdown())
	if Input.is_action_just_pressed("morph_reset") and (_eject_charging or _special_state == SpecialMoveState.SLINGSHOT_CHARGING):
		_cancel_aim()
		return
	# Do not override morph while locked in bar strain, tube flow, wall stick, or slingshot draw!
	var locked_special: bool = _special_state in [
		SpecialMoveState.BAR_STRAINING,
		SpecialMoveState.TUBE_FLOWING,
		SpecialMoveState.WALL_STICKING,
		SpecialMoveState.SLINGSHOT_CHARGING,
		SpecialMoveState.SLINGSHOT_FLYING,
		SpecialMoveState.SPLASHDOWN,
	]

	_is_rigid_bridging = false
	if not locked_special:
		if _can_splashdown() and Input.is_action_just_pressed("morph_flatten"):
			_clear_jump()
			_special_state = SpecialMoveState.SPLASHDOWN
			morph.set_mode(BlobMorphController.MorphMode.FLATTEN)
		elif selected_form == &"morph_slip":
			morph.set_mode(BlobMorphController.MorphMode.SLIP)
		elif selected_form == &"morph_flatten":
			morph.set_mode(BlobMorphController.MorphMode.FLATTEN)
		elif selected_form == &"morph_tower":
			morph.set_mode(BlobMorphController.MorphMode.TOWER)
		elif Input.is_action_just_pressed("morph_reset"):
			morph.set_mode(BlobMorphController.MorphMode.CUBE)
		elif selected_form == &"morph_rigid":
			_is_rigid_bridging = true
			morph.set_mode(BlobMorphController.MorphMode.RIGID_BRIDGE)
		elif Input.is_action_pressed("morph_narrow_fine"):
			morph.adjust_fine_width(-stats.fine_morph_rate * delta)
		elif Input.is_action_pressed("morph_widen_fine"):
			morph.adjust_fine_width(stats.fine_morph_rate * delta)
		elif morph.current_mode != BlobMorphController.MorphMode.CUSTOM:
			morph.set_mode(BlobMorphController.MorphMode.CUBE)

	if Input.is_action_just_pressed("tentacle_attack"):
		var aim := _get_camera_move_dir()
		if aim.length_squared() < 0.01:
			aim = -camera_rig.get_flat_basis().z
		if tentacles.trigger_smack(morph.current_dimensions, aim):
			play_sfx("tentacle")

	if Input.is_action_just_pressed("toggle_passive_growth"):
		growth.toggle_passive_growth()

	if Input.is_action_just_pressed("debug_feed_burst"):
		var meal: float = maxf(1.2, growth.current_mass * 0.35)
		growth.add_mass(meal)
		_wobble_energy = minf(1.4, _wobble_energy + 0.65)

	if Input.is_action_just_pressed("pickup_non_organic"):
		var picked: NonOrganicRemnant = digestion.try_pickup_nearest_remnant(morph.current_dimensions)
		if picked != null:
			_wobble_energy = minf(1.3, _wobble_energy + 0.45)
			play_sfx("absorb")

	# Non-Organic Ejection At Will:
	#   Tap [X] (< 0.22s) -> Gentle drop/place right in front of Mote (ideal for Pressure Plates!)
	#   Hold & Release [X] -> Pressurized Slime-Spit Cannon along live aimed parabolic arc!
	if not locked_special and Input.is_action_just_pressed("expel_non_organics") and digestion.get_carried_remnant_count() > 0:
		_eject_charging = true
		_eject_charge_time = 0.0

	if _eject_charging:
		if digestion.get_carried_remnant_count() == 0:
			_eject_charging = false
			_eject_charge_time = 0.0
			if _special_state != SpecialMoveState.SLINGSHOT_CHARGING:
				_hide_slingshot_trajectory_beads()
		elif Input.is_action_pressed("expel_non_organics"):
			_eject_charge_time = minf(EJECT_MAX_CHARGE_TIME, _eject_charge_time + delta)
			if _eject_charge_time >= EJECT_HOLD_THRESHOLD and _special_state != SpecialMoveState.SLINGSHOT_CHARGING:
				var aim: Vector3 = _get_eject_aim_dir(true)
				var chg: float = clampf((_eject_charge_time - EJECT_HOLD_THRESHOLD) / (EJECT_MAX_CHARGE_TIME - EJECT_HOLD_THRESHOLD), 0.0, 1.0)
				var prof: Dictionary = digestion.preview_eject_profile(chg)
				var spd: float = float(prof.get("speed", 10.0))
				var bead_col: Color = prof.get("color", Color(0.45, 0.96, 1.0))
				var start_p := digestion.get_eject_origin(morph.current_dimensions, aim, digestion.peek_next_eject_remnant())
				_update_slingshot_trajectory_beads(start_p, aim * spd, bead_col, 1.0)
		else:
			var is_spit: bool = _eject_charge_time >= EJECT_HOLD_THRESHOLD
			var chg: float = clampf((_eject_charge_time - EJECT_HOLD_THRESHOLD) / (EJECT_MAX_CHARGE_TIME - EJECT_HOLD_THRESHOLD), 0.0, 1.0)
			var aim: Vector3 = _get_eject_aim_dir(is_spit)
			var ejected: NonOrganicRemnant = digestion.eject_one_remnant(morph.current_dimensions, aim, chg, is_spit, is_stealthed)
			_eject_charging = false
			_eject_charge_time = 0.0
			if _special_state != SpecialMoveState.SLINGSHOT_CHARGING:
				_hide_slingshot_trajectory_beads()
			if ejected != null:
				_wobble_energy = minf(1.4, _wobble_energy + (0.75 if is_spit else 0.35))
				play_sfx("slingshot" if is_spit else "morph")
				if is_spit:
					trigger_rumble(0.35, 0.55, 0.12)


func _get_camera_move_dir() -> Vector3:
	## Preserves analog Left-Stick magnitude (0..1) so gentle stick tilt lets Mote tiptoe stealthily!
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var cam_basis: Basis = camera_rig.get_flat_basis() if camera_rig != null else Basis.IDENTITY
	var move_dir: Vector3 = (cam_basis.x * input_vec.x + cam_basis.z * input_vec.y)
	move_dir.y = 0.0
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()
	return move_dir


func _get_eject_aim_dir(high_arc: bool) -> Vector3:
	var cam_fwd: Vector3 = -camera_rig.get_flat_basis().z.normalized() if camera_rig != null else -global_transform.basis.z.normalized()
	var up_lift: float = 0.34 if high_arc else 0.14
	if high_arc and camera_rig != null:
		return camera_rig.get_launch_direction(cam_fwd, up_lift)
	return (cam_fwd + Vector3.UP * up_lift).normalized()


func _process_movement_and_powers(delta: float, dims: Vector3, cube_side: float) -> void:
	_ledge_too_tall_hint = false
	_rigid_supported = false
	var move_dir: Vector3 = _get_camera_move_dir()

	# Priority 1: Active L-Path Ledge Flow
	if _ledge_state == LedgeClimbState.POURING_OVER:
		_tick_ledge_pouring(delta, dims, move_dir)
		return
	elif _ledge_state == LedgeClimbState.REFORMING_ON_TOP:
		_tick_ledge_reforming(delta, dims)
		return

	# Priority 2: Active Special Superpowers
	match _special_state:
		SpecialMoveState.BAR_STRAINING:
			_tick_bar_straining(delta, dims)
			return
		SpecialMoveState.TUBE_FLOWING:
			_tick_tube_flowing(delta, cube_side)
			return
		SpecialMoveState.WALL_STICKING:
			_tick_wall_sticking(delta, dims, cube_side)
			return
		SpecialMoveState.SLINGSHOT_CHARGING:
			_tick_slingshot_charging(delta, dims, cube_side)
			return
		SpecialMoveState.SLINGSHOT_FLYING:
			_tick_slingshot_flying(delta, dims, cube_side)
			return
		SpecialMoveState.SPLASHDOWN:
			_tick_splashdown(delta, cube_side)
			return

	# Check entering Rubber-Band Slingshot Charge (hold LMB or H on ground!)
	if is_on_floor() and not _eject_charging and Input.is_action_just_pressed("slingshot_charge"):
		_begin_slingshot_charge(false)
		return

	# Check entering Jail-Bar Straining or Curved Tube Flow when near a grate/tube & moving/slipping!
	if _grate_cooldown <= 0.0 and (selected_form == &"morph_slip" or move_dir.length_squared() > 0.08):
		if _try_enter_bar_grate(dims, move_dir):
			return
	if _tube_cooldown <= 0.0 and (selected_form == &"morph_slip" or move_dir.length_squared() > 0.08):
		if _try_enter_tube_conduit(dims, move_dir):
			return

	# Standard Locomotion + Rigid Bridge Cantilevering!
	var size_speed_mult: float = clampf(pow(cube_side, 0.32), 0.75, 2.6)
	var stance_speed_mult: float = 1.0
	if _is_rigid_bridging:
		stance_speed_mult = stats.rigid_move_speed_mult
	elif morph.current_mode == BlobMorphController.MorphMode.SLIP:
		stance_speed_mult = 1.12
	elif morph.current_mode == BlobMorphController.MorphMode.FLATTEN:
		stance_speed_mult = 1.08
	elif morph.current_mode == BlobMorphController.MorphMode.TOWER:
		stance_speed_mult = 0.85

	var max_speed: float = stats.base_move_speed * size_speed_mult * stance_speed_mult

	if move_dir.length_squared() > 0.01:
		var target_yaw: float = atan2(-move_dir.x, -move_dir.z)
		var turn_rate: float = stats.turn_speed * (0.35 if _is_rigid_bridging else (0.45 if morph.is_environment_constrained else 1.0))
		_facing_yaw = lerp_angle(_facing_yaw, target_yaw, 1.0 - exp(-turn_rate * delta))
		rotation.y = _facing_yaw

	# Rigid Bridge Cantilever Check:
	# While holding Rigid (B), cast downward from front tip, center, and rear tip of Mote's
	# elongated beam! Because beam length scales strictly with Mote's cube_side = mass^(1/3),
	# a tiny Mote is physically too short to bridge wide chasms until it grows larger!
	if _is_rigid_bridging and velocity.y <= 0.0:
		_rigid_supported = _check_rigid_bridge_support(dims)

	var grounded_or_bridged: bool = is_on_floor() or _rigid_supported
	var accel: float = stats.ground_acceleration if grounded_or_bridged else stats.air_acceleration
	velocity.x = lerpf(velocity.x, move_dir.x * max_speed, 1.0 - exp(-accel * delta))
	velocity.z = lerpf(velocity.z, move_dir.z * max_speed, 1.0 - exp(-accel * delta))

	if grounded_or_bridged and velocity.y <= 0.0:
		_ground_grace = stats.coyote_time
		velocity.y = 0.0
	else:
		_ground_grace = maxf(0.0, _ground_grace - delta)
		velocity.y -= _gravity * stats.gravity_multiplier * delta

	if _jump_buffer > 0.0 and (grounded_or_bridged or _ground_grace > 0.0) and velocity.y <= 0.0:
		_clear_jump()
		_jump_rising = true
		velocity.y = stats.base_jump_velocity * clampf(pow(cube_side, 0.35), 0.85, 2.2)
		_wobble_energy = minf(1.4, _wobble_energy + 0.65)
		play_sfx("hop")
	if _jump_rising and (velocity.y <= 0.0 or not Input.is_action_pressed("jump_climb")):
		_jump_rising = false
		if velocity.y > 0.0:
			velocity.y *= stats.jump_release_multiplier

	var pre_vel: Vector3 = velocity
	move_and_slide()

	# Check Wall Adhesion / Wall-Stick (hold V or Alt against any vertical wall!)
	if _stick_cooldown <= 0.0 and selected_form == &"wall_stick":
		var wall_n: Vector3 = _detect_stickable_wall(dims)
		if wall_n != Vector3.ZERO:
			_enter_wall_stick(wall_n)
			return

	# Check physical L-Path Ledge Flow when pushing into a ledge whose lip is below Mote's crown
	if move_dir.length_squared() > 0.05 and (is_on_floor() or velocity.y > -2.0) and not _is_rigid_bridging and not _jump_rising:
		_check_start_ledge_pour(dims, move_dir)

	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor and pre_vel.y < -2.0:
		var impact: float = clampf(absf(pre_vel.y) / 10.0, 0.15, 1.3)
		_landing_pulse = minf(impact, 1.0)
		_jiggle_vel.y -= impact * 4.5
		_wobble_energy = minf(1.5, _wobble_energy + impact * 0.9)
	_was_on_floor = on_floor_now


func _clear_jump() -> void:
	_jump_buffer = 0.0
	_ground_grace = 0.0
	_jump_rising = false


func return_to_ground(point: Vector3) -> void:
	# Respawning in the chasm must also end a dive, pour, or charged shot.
	_cancel_aim()
	_clear_jump()
	_ledge_state = LedgeClimbState.NONE
	_flow_active = false
	_special_state = SpecialMoveState.NONE
	selected_form = &""
	_is_rigid_bridging = false
	_rigid_supported = false
	_splash_cooldown = 0.0
	_landing_pulse = 0.0
	velocity = Vector3.ZERO
	global_position = point
	morph.set_mode(BlobMorphController.MorphMode.CUBE)


func _can_splashdown() -> bool:
	return (growth.rank_of(&"splashdown") > 0 and _ledge_state == LedgeClimbState.NONE and _special_state == SpecialMoveState.NONE
		and _splash_cooldown <= 0.0 and not is_on_floor() and not _rigid_supported
		and not _eject_charging and (_jump_rising or not is_zero_approx(velocity.y)))


func _tick_splashdown(delta: float, cube_side: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, delta * 16.0)
	velocity.z = move_toward(velocity.z, 0.0, delta * 16.0)
	velocity.y = minf(velocity.y, -stats.splashdown_speed)
	move_and_slide()
	if not is_on_floor():
		return

	_special_state = SpecialMoveState.NONE
	_splash_cooldown = stats.splashdown_cooldown
	_was_on_floor = true
	_landing_pulse = 1.0
	_wobble_energy = 1.4
	_jiggle_vel.y -= 3.0
	stealth_visibility = 1.0
	is_stealthed = false
	play_sfx("splash")
	trigger_rumble(0.42, 0.62, 0.15)
	var radius: float = clampf(cube_side * stats.splashdown_radius_factor, 0.85, 3.0)
	var origin: Vector3 = global_position + Vector3.UP * 0.12
	var space := get_world_3d().direct_space_state
	for group in ["edible", "slime_mass_drop"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as RigidBody3D
			if body == null or body.freeze or origin.distance_squared_to(body.global_position) > radius * radius:
				continue
			var ray := PhysicsRayQueryParameters3D.create(origin, body.global_position, 1, [get_rid()])
			if not space.intersect_ray(ray).is_empty():
				continue
			if body is SlimeMassDrop:
				body.recall_to(origin)
			elif body is SewerPrey and body.within_mass_limit(growth.current_mass):
				body.apply_combat_stun(0.85)
			elif body is DissolvablePrey or body is EdibleMorsel:
				# Sandbox prey have no stun state. Pull them inward with the returning wave.
				body.apply_central_impulse((origin - body.global_position).limit_length(1.0) * 3.5 * body.mass)
	_show_splash_ripple(radius)


func _show_splash_ripple(radius: float) -> void:
	var ripple := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.93
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = _current_rim_glow
	ring.material = mat
	ripple.mesh = ring
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ripple.top_level = true
	add_child(ripple)
	ripple.global_position = global_position + Vector3.UP * 0.035
	ripple.scale = Vector3(radius * 0.38, 0.35, radius * 0.38)
	var tween := ripple.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ripple, "scale", Vector3(radius, 0.25, radius), 0.32)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.24).set_delay(0.08)
	tween.chain().tween_callback(ripple.queue_free)


# ==============================================================================
# POWER 1: MULTI-CRACK / JAIL-BAR STRAINING
# ==============================================================================
func _try_enter_bar_grate(dims: Vector3, move_dir: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group("bar_grate"):
		var grate := node as JailBarGrate
		if grate == null or not grate.overlaps_body(self):
			continue
		var info: Dictionary = grate.get_strain_endpoints(global_position)
		var travel_dir: Vector3 = info["travel_dir"]
		# Require player pushing generally toward the bars (or holding Slip directly against them)
		if move_dir.length_squared() > 0.05 and move_dir.dot(travel_dir) < 0.25:
			continue
		if move_dir.length_squared() <= 0.05 and selected_form != &"morph_slip":
			continue

		_special_state = SpecialMoveState.BAR_STRAINING
		_active_grate = grate
		_bar_strain_start = info["start"]
		_bar_strain_end = info["end"]
		_bar_strain_progress = 0.0
		_active_grate.set_hero_passthrough(self, true)

		# Align perpendicular to the jail bars so parallel ribbons slice cleanly between bars!
		_facing_yaw = atan2(-travel_dir.x, -travel_dir.z)
		rotation.y = _facing_yaw
		velocity = Vector3.ZERO

		# Awesome gelatinous physics: swallowed rigid metal relics CANNOT fit through narrow
		# jail bars — strain them out onto the near side before oozing through!
		if digestion.get_carried_remnant_count() > 0:
			digestion.expel_all_remnants(dims)
		return true
	return false


func _tick_bar_straining(delta: float, _dims: Vector3) -> void:
	if _active_grate == null or not is_instance_valid(_active_grate):
		_special_state = SpecialMoveState.NONE
		_shader_bar_strain = 0.0
		return

	_bar_strain_progress = minf(1.0, _bar_strain_progress + stats.bar_strain_speed * delta)
	var s: float = _bar_strain_progress * _bar_strain_progress * (3.0 - 2.0 * _bar_strain_progress)
	global_position = _bar_strain_start.lerp(_bar_strain_end, s)
	velocity = Vector3.ZERO

	# Peak parallel-ribbon slicing right as Mote passes through the plane of the iron bars!
	_shader_bar_strain = sin(_bar_strain_progress * PI)
	if _membrane_mat != null:
		_membrane_mat.set_shader_parameter("bar_pitch", _active_grate.bar_pitch)
		_membrane_mat.set_shader_parameter("bar_width", _active_grate.get_bar_width())

	if _bar_strain_progress >= 1.0:
		_active_grate.set_hero_passthrough(self, false)
		_active_grate = null
		_special_state = SpecialMoveState.NONE
		_shader_bar_strain = 0.0
		_bar_strain_progress = 0.0
		_grate_cooldown = 0.65
		_wobble_energy = minf(1.3, _wobble_energy + 0.65)
		morph.set_mode(BlobMorphController.MorphMode.CUBE)


# ==============================================================================
# POWER 2: RIGID BRIDGE CANTILEVER SUPPORT
# ==============================================================================
func _check_rigid_bridge_support(dims: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space == null:
		return false
	var exclude: Array[RID] = [get_rid()]
	var fwd: Vector3 = -global_transform.basis.z.normalized()
	var half_len: float = maxf(0.35, dims.z * 0.46)
	var probe_offsets: Array[float] = [-half_len, 0.0, half_len]
	var check_depth: float = 0.32

	for off in probe_offsets:
		var start_p: Vector3 = global_position + fwd * off + Vector3.UP * 0.14
		var end_p: Vector3 = start_p - Vector3.UP * check_depth
		var q := PhysicsRayQueryParameters3D.create(start_p, end_p, 1, exclude)
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.6:
			# Snap smoothly to the supporting deck plane so cantilever stays dead-level!
			var support_y: float = (hit["position"] as Vector3).y
			if absf(global_position.y - support_y) < 0.20:
				global_position.y = lerpf(global_position.y, support_y, 0.35)
			return true
	return false


# ==============================================================================
# POWER 3: SMALL-HOLE & CURVED TUBE CONDUIT FLOW
# ==============================================================================
func _try_enter_tube_conduit(dims: Vector3, move_dir: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group("slime_tube_portal"):
		var portal := node as Area3D
		if portal == null or not portal.overlaps_body(self):
			continue
		var conduit := portal.get_meta("tube_conduit") as SlimeTubeConduit
		if conduit == null or conduit.get_tube_length() < 0.2:
			continue
		var is_rev: bool = bool(portal.get_meta("is_reverse"))

		# Require holding Slip OR pushing toward the pipe mouth
		var to_mouth: Vector3 = (portal.global_position - global_position)
		to_mouth.y = 0.0
		if selected_form != &"morph_slip" and to_mouth.length() > 0.15 and move_dir.dot(to_mouth.normalized()) < 0.3:
			continue

		_special_state = SpecialMoveState.TUBE_FLOWING
		_active_tube = conduit
		_tube_reverse = is_rev
		_tube_dist = 0.0
		_tube_total_len = conduit.get_tube_length()
		velocity = Vector3.ZERO
		body_collider.disabled = true

		# Strain out rigid metal relics larger than the small pipe opening!
		if digestion.get_carried_remnant_count() > 0:
			digestion.expel_all_remnants(dims)
		return true
	return false


func _tick_tube_flowing(delta: float, cube_side: float) -> void:
	if _active_tube == null or not is_instance_valid(_active_tube):
		_exit_tube_flow()
		return

	_tube_dist += stats.tube_flow_speed * delta
	var xf: Transform3D = _active_tube.sample_world_frame(_tube_dist, _tube_reverse)
	var pipe_d: float = _active_tube.tube_radius * 1.92
	var vol: float = growth.get_volume()
	# Exact volume-conserving cylindrical slug length inside the tube (clamped neatly for tight bends!)
	var slug_len: float = clampf(vol / maxf(0.05, PI * _active_tube.tube_radius * _active_tube.tube_radius), pipe_d * 1.6, minf(_tube_total_len * 0.72, cube_side * 3.4))

	global_position = xf.origin - Vector3.UP * (pipe_d * 0.5)
	visual_root.global_transform = Transform3D(xf.basis, xf.origin - xf.basis.y * (pipe_d * 0.5))
	visual_root.scale = Vector3(pipe_d, pipe_d, slug_len)
	_shader_tube_squeeze = lerpf(_shader_tube_squeeze, 1.0, 1.0 - exp(-14.0 * delta))

	if _tube_dist >= _tube_total_len:
		var exit_pos: Vector3 = _active_tube.get_exit_spawn_position(_tube_reverse)
		global_position = exit_pos
		_exit_tube_flow()


func _exit_tube_flow() -> void:
	body_collider.disabled = false
	visual_root.position = Vector3.ZERO
	visual_root.rotation = Vector3.ZERO
	_active_tube = null
	_special_state = SpecialMoveState.NONE
	_shader_tube_squeeze = 0.0
	_tube_cooldown = 0.85
	_wobble_energy = minf(1.4, _wobble_energy + 0.75)
	morph.set_mode(BlobMorphController.MorphMode.CUBE)


# ==============================================================================
# POWER 4: WALL ADHESION / WALL-STICK & FREE WALL CRAWLING
# ==============================================================================
func _detect_stickable_wall(dims: Vector3) -> Vector3:
	if is_on_wall():
		var wn: Vector3 = get_wall_normal()
		if absf(wn.y) < 0.35:
			return Vector3(wn.x, 0.0, wn.z).normalized()

	# Also raycast slightly around Mote's waist so pressing V/Alt right beside a wall sticks cleanly!
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space == null:
		return Vector3.ZERO
	var exclude: Array[RID] = [get_rid()]
	var origin: Vector3 = global_position + Vector3.UP * (dims.y * 0.5)
	var reach: float = maxf(dims.x, dims.z) * 0.55 + 0.25
	var dirs: Array[Vector3] = [
		-global_transform.basis.z,
		global_transform.basis.x,
		-global_transform.basis.x,
		global_transform.basis.z,
	]
	for d in dirs:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + d * reach, 1, exclude)
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit["normal"]
			if absf(n.y) < 0.35:
				return Vector3(n.x, 0.0, n.z).normalized()
	return Vector3.ZERO


func _enter_wall_stick(wall_normal: Vector3) -> void:
	_special_state = SpecialMoveState.WALL_STICKING
	_stick_wall_normal = wall_normal
	velocity = Vector3.ZERO
	morph.set_mode(BlobMorphController.MorphMode.WALL_STICK)
	# Face straight into the stuck wall so flat suction base hugs the stone!
	var into_wall: Vector3 = -wall_normal
	_facing_yaw = atan2(-into_wall.x, -into_wall.z)
	rotation.y = _facing_yaw
	_wobble_energy = minf(1.2, _wobble_energy + 0.45)
	play_sfx("wall_stick")


func _tick_wall_sticking(delta: float, dims: Vector3, cube_side: float) -> void:
	# Switching forms releases suction.
	if selected_form != &"wall_stick":
		_special_state = SpecialMoveState.NONE
		_stick_cooldown = 0.25
		morph.set_mode(BlobMorphController.MorphMode.CUBE)
		return

	# Can launch straight off a stuck wall like a rubber band!
	if not _eject_charging and Input.is_action_just_pressed("slingshot_charge"):
		_begin_slingshot_charge(true)
		return

	# Wall-kick jump off the stuck wall!
	if Input.is_action_just_pressed("jump_climb"):
		_special_state = SpecialMoveState.NONE
		_stick_cooldown = 0.35
		morph.set_mode(BlobMorphController.MorphMode.CUBE)
		var j_mult: float = clampf(pow(cube_side, 0.3), 0.85, 2.0)
		velocity = _stick_wall_normal * (stats.wall_jump_push_speed * j_mult) + Vector3.UP * (stats.wall_jump_up_speed * j_mult)
		_wobble_energy = minf(1.4, _wobble_energy + 0.7)
		return

	# Verify wall is still behind/in front of Mote; if we crawled above the lip, pop cleanly onto top!
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	var into_wall: Vector3 = -_stick_wall_normal
	var center: Vector3 = global_position + Vector3.UP * (dims.y * 0.5)
	var probe_len: float = dims.z * 0.65 + 0.40
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(center, center + into_wall * probe_len, 1, exclude))
	if hit.is_empty():
		# Check if we crested the top edge of the wall -> smoothly pull onto top ledge!
		var down_start: Vector3 = center + into_wall * (dims.z * 0.5 + 0.35)
		var down_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(down_start, down_start - Vector3.UP * (dims.y + 0.6), 1, exclude))
		if not down_hit.is_empty():
			global_position = (down_hit["position"] as Vector3) + into_wall * 0.25 + Vector3.UP * 0.02
		_special_state = SpecialMoveState.NONE
		_stick_cooldown = 0.30
		morph.set_mode(BlobMorphController.MorphMode.CUBE)
		return

	# Update normal smoothly for curved/corner walls
	var n_hit: Vector3 = hit["normal"]
	if absf(n_hit.y) < 0.35:
		_stick_wall_normal = Vector3(n_hit.x, 0.0, n_hit.z).normalized()
		into_wall = -_stick_wall_normal
		_facing_yaw = atan2(-into_wall.x, -into_wall.z)
		rotation.y = _facing_yaw

	# 360-degree wall crawling: W/S = Up/Down on wall, A/D = Left/Right along wall tangent!
	var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var wall_right: Vector3 = Vector3.UP.cross(_stick_wall_normal).normalized()
	var crawl_spd: float = stats.wall_stick_crawl_speed * clampf(pow(cube_side, 0.28), 0.8, 2.0)
	var crawl_vel: Vector3 = (Vector3.UP * (-iv.y) + wall_right * iv.x) * crawl_spd + into_wall * 2.2
	velocity = velocity.lerp(crawl_vel, 1.0 - exp(-14.0 * delta))
	move_and_slide()


# ==============================================================================
# POWER 5: RUBBER-BAND SLINGSHOT LAUNCH
# ==============================================================================
func _begin_slingshot_charge(from_wall: bool) -> void:
	_special_state = SpecialMoveState.SLINGSHOT_CHARGING
	_slingshot_from_wall = from_wall
	_slingshot_tension = 0.08
	_slingshot_anchor = global_position
	velocity = Vector3.ZERO
	morph.set_slingshot_tension(_slingshot_tension)


func _tick_slingshot_charging(delta: float, dims: Vector3, cube_side: float) -> void:
	# Aim direction follows camera look (or away from stuck wall + camera pitch!)
	var cam_fwd: Vector3 = -camera_rig.get_flat_basis().z.normalized() if camera_rig != null else -global_transform.basis.z
	if _slingshot_from_wall:
		# Ensure launch aims outward away from the wall we're anchored to!
		if cam_fwd.dot(_stick_wall_normal) < 0.25:
			cam_fwd = (_stick_wall_normal + cam_fwd * 0.45).normalized()
	_slingshot_aim_dir = camera_rig.get_launch_direction(cam_fwd, stats.slingshot_upward_arc)

	# Face straight along aim direction!
	_facing_yaw = atan2(-cam_fwd.x, -cam_fwd.z)
	rotation.y = _facing_yaw

	# Ramp elastic tension while held (pulling S / backward speeds up draw!)
	var pull_boost: float = 1.45 if Input.is_action_pressed("move_backward") else 1.0
	if growth.rank_of(&"quick_draw") > 0:
		pull_boost *= 1.5
	_slingshot_tension = minf(1.0, _slingshot_tension + stats.slingshot_charge_rate * pull_boost * delta)
	morph.set_slingshot_tension(_slingshot_tension)

	# Keep front face anchored while body stretches elastically backward!
	var pullback_dist: float = (dims.z - cube_side) * 0.42
	global_position = _slingshot_anchor - cam_fwd * maxf(0.0, pullback_dist)
	velocity = Vector3.ZERO

	# Update live glowing parabolic trajectory preview beads!
	var launch_spd: float = lerpf(stats.slingshot_min_speed, stats.slingshot_max_speed, _slingshot_tension) * clampf(pow(cube_side, 0.22), 0.85, 1.8)
	var launch_origin := _slingshot_anchor + Vector3.UP * 0.08
	_update_slingshot_trajectory_beads(launch_origin + Vector3.UP * (dims.y * 0.5), _slingshot_aim_dir * launch_spd)

	# Release LMB / H -> SNAP & FIRE LIKE A RUBBER BAND!
	if not Input.is_action_pressed("slingshot_charge"):
		_hide_slingshot_trajectory_beads()
		global_position = launch_origin
		velocity = _slingshot_aim_dir * launch_spd
		_special_state = SpecialMoveState.SLINGSHOT_FLYING
		_stick_cooldown = 0.14 if _slingshot_from_wall else 0.0
		_wobble_energy = minf(1.5, 0.65 + _slingshot_tension * 0.85)
		_slingshot_tension = 0.0
		morph.set_mode(BlobMorphController.MorphMode.SLIP) # Sleek aerodynamic bolt in mid-air!
		play_sfx("slingshot")
		trigger_rumble(0.45, 0.70, 0.16)


func _tick_slingshot_flying(delta: float, dims: Vector3, _cube_side: float) -> void:
	velocity.y -= _gravity * stats.gravity_multiplier * delta
	var pre_vel: Vector3 = velocity
	move_and_slide()

	# Align yaw smoothly along horizontal flight path
	var hvel := Vector3(velocity.x, 0.0, velocity.z)
	if hvel.length_squared() > 0.5:
		_facing_yaw = atan2(-hvel.x, -hvel.z)
		rotation.y = _facing_yaw

	# Check kinetic smash against BreakableDrainPlanks and shockwave Stun Slam on creatures!
	var smashed_through: bool = false
	var speed_pre: float = pre_vel.length()
	for ci in range(get_slide_collision_count()):
		var col: KinematicCollision3D = get_slide_collision(ci)
		var hit_obj: Object = col.get_collider()
		if hit_obj != null and hit_obj.has_method("on_slingshot_impact"):
			if bool(hit_obj.on_slingshot_impact(self, speed_pre, growth.current_mass)):
				smashed_through = true
				velocity = pre_vel * 0.72

	# Kinetic Slingshot Slam stuns & cracks armor of nearby edible creatures mid-flight / on impact!
	if speed_pre >= 6.5:
		var hit_r: float = maxf(0.55, dims.length() * 0.95)
		for node in get_tree().get_nodes_in_group("edible"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node is RigidBody3D and (node as RigidBody3D).freeze:
				continue
			if global_position.distance_to((node as Node3D).global_position) <= hit_r:
				if node is SewerPrey and node.within_mass_limit(growth.current_mass) and node.alert_state != SewerPrey.AlertState.STUNNED:
					node.apply_combat_stun(3.2, is_stealthed)
					play_sfx("stun")

	# Mid-air wall catch! Holding V / Alt while flying into a wall sticks Mote on impact!
	if _stick_cooldown <= 0.0 and selected_form == &"wall_stick":
		var wall_n: Vector3 = _detect_stickable_wall(dims)
		if wall_n != Vector3.ZERO:
			_enter_wall_stick(wall_n)
			return

	# Impact landing splat!
	if not smashed_through and (is_on_floor() or is_on_wall()):
		var impact: float = clampf(speed_pre / 12.0, 0.35, 1.5)
		_jiggle_vel.y -= impact * 5.2
		_wobble_energy = minf(1.5, impact * 1.1)
		_special_state = SpecialMoveState.NONE
		morph.set_mode(BlobMorphController.MorphMode.CUBE)


func _build_slingshot_trajectory_beads() -> void:
	_trajectory_root = Node3D.new()
	_trajectory_root.name = "SlingshotTrajectory"
	_trajectory_root.top_level = true
	add_child(_trajectory_root)

	var bead_mesh := SphereMesh.new()
	bead_mesh.radius = 0.065
	bead_mesh.height = 0.13
	bead_mesh.radial_segments = 10
	bead_mesh.rings = 6
	_trajectory_bead_mat = StandardMaterial3D.new()
	_trajectory_bead_mat.albedo_color = Color(1.0, 0.86, 0.30, 0.92)
	_trajectory_bead_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trajectory_bead_mat.emission_enabled = true
	_trajectory_bead_mat.emission = Color(1.0, 0.78, 0.22)
	_trajectory_bead_mat.emission_energy_multiplier = 2.4
	bead_mesh.material = _trajectory_bead_mat

	for i in range(12):
		var mi := MeshInstance3D.new()
		mi.mesh = bead_mesh
		mi.visible = false
		var s: float = lerpf(1.15, 0.45, float(i) / 11.0)
		mi.scale = Vector3(s, s, s)
		_trajectory_root.add_child(mi)
		_trajectory_beads.append(mi)


func _update_slingshot_trajectory_beads(start_pos: Vector3, launch_vel: Vector3, bead_color: Color = Color(1.0, 0.82, 0.24), gravity_scale: float = -1.0) -> void:
	if _trajectory_bead_mat != null:
		_trajectory_bead_mat.albedo_color = Color(bead_color.r, bead_color.g, bead_color.b, 0.92)
		_trajectory_bead_mat.emission = bead_color
	var g: float = _gravity * (stats.gravity_multiplier if gravity_scale < 0.0 else gravity_scale)
	var space := get_world_3d().direct_space_state
	var previous := start_pos
	var blocked: bool = false
	var size: float = clampf(growth.get_natural_cube_side(), 0.32, 1.5)
	var dt: float = minf(0.09, maxf(0.4, size * 1.15) / maxf(1.0, launch_vel.length()))
	for i in range(_trajectory_beads.size()):
		var bead := _trajectory_beads[i]
		bead.visible = not blocked
		if blocked:
			continue
		var t: float = float(i + 1) * dt
		var p: Vector3 = start_pos + launch_vel * t + Vector3(0.0, -0.5 * g * t * t, 0.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(previous, p, 1, [get_rid()]))
		blocked = not hit.is_empty()
		bead.global_position = hit["position"] if blocked else p
		bead.scale = Vector3.ONE * size * (1.68 if blocked else lerpf(1.05, 0.43, float(i) / 11.0))
		previous = p


func _hide_slingshot_trajectory_beads() -> void:
	for b in _trajectory_beads:
		b.visible = false


# ==============================================================================
# ZERO-CLIPPING C1 ARC-LENGTH L-PATH LEDGE FLOW (REACH -> POUR -> REFORM)
# ==============================================================================
func _check_start_ledge_pour(dims: Vector3, move_dir: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space == null:
		return

	var exclude: Array[RID] = [get_rid()]
	var probe_dist: float = maxf(dims.x, dims.z) * 0.55 + 0.24

	var low_origin: Vector3 = global_position + Vector3.UP * minf(0.18, dims.y * 0.22)
	var low_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(low_origin, low_origin + move_dir * probe_dist, 1, exclude))
	if low_hit.is_empty():
		return

	var wall_n: Vector3 = low_hit["normal"]
	if wall_n.y > 0.65:
		return

	var into_wall: Vector3 = Vector3(-wall_n.x, 0.0, -wall_n.z).normalized()
	if move_dir.dot(into_wall) < 0.35:
		return

	var crown_check_y: float = global_position.y + dims.y - 0.06
	var crown_origin := Vector3(global_position.x, crown_check_y, global_position.z)
	var lip_probe_dist: float = probe_dist + maxf(0.28, dims.z * 0.38)
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(crown_origin, crown_origin + into_wall * lip_probe_dist, 1, exclude)).is_empty():
		_ledge_too_tall_hint = true
		return

	var down_start: Vector3 = crown_origin + into_wall * lip_probe_dist
	var down_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(down_start, Vector3(down_start.x, global_position.y + 0.05, down_start.z), 1, exclude))
	if down_hit.is_empty():
		return

	var top_y: float = (down_hit["position"] as Vector3).y
	var rise_needed: float = top_y - global_position.y
	if rise_needed < 0.14:
		return
	if rise_needed > dims.y - stats.min_lip_clearance:
		_ledge_too_tall_hint = true
		return

	_ledge_state = LedgeClimbState.POURING_OVER
	_ledge_pour_progress = 0.02
	_ledge_lip_y = top_y
	_ledge_lip_height = rise_needed
	_ledge_into_dir = into_wall

	var hit_pt: Vector3 = low_hit["position"]
	_flow_half_thick = dims.z * 0.5
	var corner_r: float = _flow_half_thick + 0.015
	_ledge_start_pos = Vector3(hit_pt.x - into_wall.x * corner_r, global_position.y, hit_pt.z - into_wall.z * corner_r)
	global_position = _ledge_start_pos

	_flow_active = true
	_flow_s_tail = 0.0
	_flow_bend_rad = 0.0
	_flow_stream_len = dims.y
	_flow_total_arc = _ledge_lip_height + corner_r * (PI * 0.5) + 0.12
	var cube_side: float = growth.get_natural_cube_side()
	_flow_end_pos = Vector3(hit_pt.x + into_wall.x * (0.12 + cube_side * 0.52), top_y + 0.01, hit_pt.z + into_wall.z * (0.12 + cube_side * 0.52))
	_ledge_target_pos = _flow_end_pos

	_facing_yaw = atan2(-into_wall.x, -into_wall.z)
	rotation.y = _facing_yaw
	velocity = Vector3.ZERO


func _tick_ledge_pouring(delta: float, dims: Vector3, move_dir: Vector3) -> void:
	var forward_input: float = move_dir.dot(_ledge_into_dir)
	var still_clears_lip: bool = (_ledge_start_pos.y + dims.y) >= (_ledge_lip_y + stats.min_lip_clearance * 0.55)

	if not still_clears_lip:
		_ledge_pour_progress = maxf(0.0, _ledge_pour_progress - stats.ledge_pour_speed * 1.2 * delta)
	elif forward_input > 0.12:
		_ledge_pour_progress = minf(1.0, _ledge_pour_progress + forward_input * (stats.ledge_pour_speed * 0.65) * delta)
	elif forward_input < -0.15:
		_ledge_pour_progress = maxf(0.0, _ledge_pour_progress + forward_input * (stats.ledge_pour_speed * 0.85) * delta)
	else:
		_ledge_pour_progress = maxf(0.0, _ledge_pour_progress - 0.25 * delta)

	global_position = _ledge_start_pos
	velocity = Vector3.ZERO
	_update_lpath_flow_params(dims)

	if _ledge_pour_progress <= 0.001:
		_ledge_state = LedgeClimbState.NONE
		_flow_active = false
		_flow_bend_rad = 0.0
		_flow_s_tail = 0.0
	elif _ledge_pour_progress >= stats.ledge_commit_threshold:
		_ledge_state = LedgeClimbState.REFORMING_ON_TOP


func _tick_ledge_reforming(delta: float, dims: Vector3) -> void:
	_ledge_pour_progress = minf(1.0, _ledge_pour_progress + (stats.ledge_reform_speed * 0.34) * delta)
	global_position = _ledge_start_pos
	velocity = Vector3.ZERO
	_update_lpath_flow_params(dims)

	if _ledge_pour_progress >= 1.0:
		global_position = _flow_end_pos
		_ledge_state = LedgeClimbState.NONE
		_ledge_pour_progress = 0.0
		_flow_active = false
		_flow_bend_rad = 0.0
		_flow_s_tail = 0.0
		morph.set_mode(BlobMorphController.MorphMode.CUBE)
		_jiggle_vel.y -= 2.2
		_wobble_energy = minf(1.2, _wobble_energy + 0.55)


func _update_lpath_flow_params(dims: Vector3) -> void:
	var bend_t: float = clampf(_ledge_pour_progress / 0.26, 0.0, 1.0)
	_flow_bend_rad = (bend_t * bend_t * (3.0 - 2.0 * bend_t)) * (PI * 0.5)
	var s_t: float = _ledge_pour_progress
	_flow_s_tail = lerpf(0.0, _flow_total_arc, s_t * s_t * (3.0 - 2.0 * s_t))
	_flow_stream_len = dims.y
	_flow_half_thick = dims.z * 0.5


func _eval_lpath_point_local(h_norm: float, dims: Vector3) -> Vector3:
	var corner_r: float = _flow_half_thick + 0.015
	var s: float = _flow_s_tail + h_norm * _flow_stream_len
	var arc_len: float = corner_r * _flow_bend_rad
	var f_m: float = 0.0
	var y_m: float = 0.0
	if s <= _ledge_lip_height:
		f_m = 0.0
		y_m = s
	elif s <= _ledge_lip_height + arc_len and _flow_bend_rad > 0.0001:
		var alpha: float = (s - _ledge_lip_height) / corner_r
		f_m = corner_r * (1.0 - cos(alpha))
		y_m = _ledge_lip_height + corner_r * sin(alpha)
	else:
		var s_rem: float = s - (_ledge_lip_height + arc_len)
		var ca: float = cos(_flow_bend_rad)
		var sa: float = sin(_flow_bend_rad)
		f_m = corner_r * (1.0 - ca) + sa * s_rem
		y_m = _ledge_lip_height + corner_r * sa + ca * s_rem
	return Vector3(0.0, y_m / maxf(0.20, dims.y), -f_m / maxf(0.20, dims.z))


# ==============================================================================
# DIMENSIONS, VISUALS & SHADER SYNC
# ==============================================================================
func _apply_dimensions(dims: Vector3) -> void:
	if _box_shape != null:
		_box_shape.size = dims
		body_collider.position = Vector3(0.0, dims.y * 0.5, 0.0)
	if visual_root != null:
		visual_root.position = Vector3.ZERO
		visual_root.rotation = Vector3.ZERO
		visual_root.scale = dims
	if digestion != null:
		digestion.sync_stomach_bounds(dims)


func _update_gelatinous_visuals(delta: float, dims: Vector3, cube_side: float) -> void:
	var accel_world: Vector3 = (velocity - _prev_velocity) / maxf(0.001, delta)
	_prev_velocity = velocity
	var accel_local: Vector3 = global_transform.basis.inverse() * accel_world
	var impulse: Vector3 = (-accel_local * 0.018).limit_length(0.65)
	_jiggle_vel += (impulse - _jiggle_pos * stats.jiggle_stiffness - _jiggle_vel * stats.jiggle_damping) * delta
	_jiggle_pos += _jiggle_vel * delta
	_jiggle_pos = _jiggle_pos.limit_length(stats.jiggle_max_offset)

	_wobble_energy = maxf(0.0, _wobble_energy - delta * 1.4)
	_bubble_phase += delta

	# Smoothly blend rigidity sheen
	var rigid_target: float = 1.0 if _is_rigid_bridging else 0.0
	_shader_rigidity = lerpf(_shader_rigidity, rigid_target, 1.0 - exp(-10.0 * delta))

	if _outer_membrane != null:
		_set_blend_shape_safe(_outer_membrane, "Squish_Flatten", morph.blend_flatten)
		_set_blend_shape_safe(_outer_membrane, "Stretch_Tower", morph.blend_tower)
		_set_blend_shape_safe(_outer_membrane, "Squeeze_Slip", morph.blend_slip)
		_set_blend_shape_safe(_outer_membrane, "Digest_Pulse", digestion.digest_pulse_strength)

	if _nucleus_root != null:
		var safe_dims: Vector3 = visual_root.scale.max(Vector3.ONE * 0.01)
		var inv_aspect := Vector3(cube_side / safe_dims.x, cube_side / safe_dims.y, cube_side / safe_dims.z)
		var max_inner_scale: float = minf(safe_dims.x, minf(safe_dims.y, safe_dims.z)) / maxf(0.01, cube_side)
		var core_uniform: float = clampf(sqrt(max_inner_scale), 0.32, 1.0)
		_nucleus_root.scale = inv_aspect * core_uniform

		var hover_bob: float = sin(_bubble_phase * 2.2) * 0.035 * (1.0 - _shader_rigidity * 0.85)
		var slosh := Vector3(
			clampf(_jiggle_pos.x * 0.45, -0.14, 0.14),
			hover_bob + clampf(_jiggle_pos.y * 0.35, -0.10, 0.10),
			clampf(_jiggle_pos.z * 0.45, -0.14, 0.14)
		) * (1.0 - _shader_rigidity * 0.85)

		if _flow_active:
			_nucleus_root.position = _eval_lpath_point_local(0.62, dims) + slosh * 0.25
		else:
			_nucleus_root.position = Vector3(0.0, 0.50, 0.0) + slosh

		var tilt_x: float = (-0.32 if _flow_active else clampf(-_jiggle_pos.z * 1.1, -0.28, 0.28))
		var tilt_z: float = clampf(_jiggle_pos.x * 1.1, -0.28, 0.28)
		_nucleus_root.rotation = _nucleus_root.rotation.lerp(Vector3(tilt_x, sin(_bubble_phase * 0.9) * 0.08, tilt_z), 1.0 - exp(-8.0 * delta))

	if _pearls != null:
		# The three pearls orbit in a tilted plane, closing around the lens on charge.
		_pearls.rotation = Vector3(0.24, _bubble_phase * 0.82, sin(_bubble_phase * 1.35) * 0.28)
		_pearls.scale = Vector3.ONE * (1.14 - 0.18 * _slingshot_tension)

	if _inner_bubbles != null:
		if _flow_active:
			_inner_bubbles.position = _eval_lpath_point_local(0.50, dims) - Vector3(0.0, 0.50, 0.0)
			_inner_bubbles.scale = Vector3(0.65, 0.45, 0.65)
		else:
			_inner_bubbles.position = Vector3(0.0, sin(_bubble_phase * 1.5) * 0.025, 0.0)
			_inner_bubbles.scale = Vector3.ONE
			_inner_bubbles.rotation.y = sin(_bubble_phase * 0.4) * 0.08

	if _key_relic != null:
		_key_relic.visible = show_starter_key_relic
		if show_starter_key_relic:
			if _flow_active:
				_key_relic.position = _eval_lpath_point_local(0.32, dims) + Vector3(0.14, 0.0, 0.0)
			else:
				_key_relic.position = Vector3(0.20, 0.27 + sin(_bubble_phase * 1.2 + 1.1) * 0.03, -0.16)
			_key_relic.rotation = Vector3(0.78 + 0.22 * sin(_bubble_phase * 0.84), _bubble_phase * 0.28, 0.80)

	_apply_tier_colors(1.0 - exp(-3.5 * delta))

	if _membrane_mat != null:
		_membrane_mat.set_shader_parameter("body_dimensions", dims)
		_membrane_mat.set_shader_parameter("jiggle_offset", _jiggle_pos)
		_membrane_mat.set_shader_parameter("wobble_amount", _wobble_energy)
		_membrane_mat.set_shader_parameter("landing_pulse", _landing_pulse)
		_membrane_mat.set_shader_parameter("diving", 1.0 if _special_state == SpecialMoveState.SPLASHDOWN else 0.0)
		_membrane_mat.set_shader_parameter("digest_pulse", digestion.digest_pulse_strength)
		_membrane_mat.set_shader_parameter("ledge_flow_active", 1.0 if _flow_active else 0.0)
		_membrane_mat.set_shader_parameter("ledge_flow_s_tail", _flow_s_tail)
		_membrane_mat.set_shader_parameter("ledge_flow_lip_height", _ledge_lip_height)
		_membrane_mat.set_shader_parameter("ledge_flow_bend_rad", _flow_bend_rad)
		_membrane_mat.set_shader_parameter("ledge_flow_stream_len", _flow_stream_len)
		_membrane_mat.set_shader_parameter("ledge_flow_half_thick", _flow_half_thick)
		_membrane_mat.set_shader_parameter("bar_strain_amount", _shader_bar_strain)
		_membrane_mat.set_shader_parameter("rigidity_amount", _shader_rigidity)
		_membrane_mat.set_shader_parameter("tube_squeeze_amount", _shader_tube_squeeze)
		_membrane_mat.set_shader_parameter("slingshot_tension", _slingshot_tension)

	var draw: float = _slingshot_tension
	if _eject_charging:
		draw = clampf(inverse_lerp(EJECT_HOLD_THRESHOLD, EJECT_MAX_CHARGE_TIME, _eject_charge_time), 0.0, 1.0)
	if _aura_mat != null:
		_aura_mat.set_shader_parameter("charge", draw)
	if _nucleus_mat != null:
		var view_motion: Vector3 = camera_rig.get_flat_basis().inverse() * velocity
		var look := Vector2(view_motion.x, view_motion.y - view_motion.z * 0.32) * 0.062
		if draw > 0.0:
			look = Vector2(0.0, 0.18)
		elif look.length_squared() < 0.001:
			var heading: Vector3 = camera_rig.get_flat_basis().inverse() * -global_basis.z
			look = Vector2(heading.x, -heading.z) * 0.19 + Vector2(sin(_bubble_phase * 1.2), cos(_bubble_phase * 1.7)) * 0.035
		_gaze = _gaze.lerp(look.limit_length(0.29), 1.0 - exp(-13.0 * delta))
		_nucleus_mat.set_shader_parameter("gaze", _gaze)
		_nucleus_mat.set_shader_parameter("focus", draw)
		_nucleus_mat.set_shader_parameter("flinch", maxf(_damage_flash, _landing_pulse))
		_nucleus_mat.set_shader_parameter("threat_blend", growth.get_threat_level())

	if core_light != null:
		var dmg_col := Color(1.0, 0.18, 0.12)
		var base_col: Color = _current_core_color.lerp(_current_rim_glow, 0.35).lerp(dmg_col, _damage_flash)
		core_light.light_color = base_col
		core_light.omni_range = clampf(cube_side * 2.75, 0.5, 24.0)
		var stealth_dim: float = 0.42 if is_stealthed else 1.0
		var pulse := 0.92 + digestion.digest_pulse_strength * 0.65 + _slingshot_tension * 0.62
		core_light.light_energy = (pulse + _damage_flash * 1.2 + sin(_bubble_phase * 2.5) * 0.10) * stealth_dim


func _apply_tier_colors(blend: float) -> void:
	var tier: Dictionary = growth.get_current_tier()
	_current_jelly_tint = _current_jelly_tint.lerp(tier["jelly_tint"], blend)
	_current_rim_glow = _current_rim_glow.lerp(tier["rim_glow"], blend)
	_current_core_color = _current_core_color.lerp(tier["core_color"], blend)

	if _membrane_mat != null:
		var dmg_tint := _current_jelly_tint.lerp(Color(0.95, 0.16, 0.14), _damage_flash * 0.75)
		var stealth_rim := _current_rim_glow.darkened(0.22 if is_stealthed else 0.0)
		_membrane_mat.set_shader_parameter("jelly_tint", dmg_tint)
		_membrane_mat.set_shader_parameter("deep_color", dmg_tint.darkened(0.62))
		_membrane_mat.set_shader_parameter("rim_glow_color", stealth_rim.lerp(Color(1.0, 0.25, 0.18), _damage_flash))

	if _nucleus_mat != null:
		_nucleus_mat.set_shader_parameter("core_color", _current_core_color)
		_nucleus_mat.set_shader_parameter("pulse_color", _current_rim_glow)

	if _aura_mat != null:
		_aura_mat.set_shader_parameter("glow", _current_rim_glow.lerp(Color.CORAL, _damage_flash))

	if tentacles != null:
		tentacles.update_palette(_current_jelly_tint, _current_rim_glow)


func _bind_model_nodes_and_shaders() -> void:
	if model_instance == null:
		return

	_outer_membrane = model_instance.find_child("OuterMembrane", true, false) as MeshInstance3D
	_nucleus_root = model_instance.find_child("NucleusRoot", true, false) as Node3D
	_pearls = model_instance.find_child("SensoryPearls", true, false) as MeshInstance3D
	_nucleus_core_mesh = model_instance.find_child("NucleusCore", true, false) as MeshInstance3D
	_nucleus_aura_mesh = model_instance.find_child("NucleusAura", true, false) as MeshInstance3D
	_inner_bubbles = model_instance.find_child("InnerBubbles", true, false) as MeshInstance3D
	_key_relic = model_instance.find_child("SuspendedKeyRelic", true, false) as MeshInstance3D

	if _outer_membrane != null:
		_membrane_mat = ShaderMaterial.new()
		_membrane_mat.shader = MEMBRANE_SHADER
		_membrane_mat.render_priority = 2
		_outer_membrane.material_override = _membrane_mat
		_outer_membrane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	if _nucleus_core_mesh != null:
		_nucleus_mat = ShaderMaterial.new()
		_nucleus_mat.shader = NUCLEUS_SHADER
		_nucleus_core_mesh.material_override = _nucleus_mat

	if _nucleus_aura_mesh != null:
		_aura_mat = ShaderMaterial.new()
		_aura_mat.shader = preload("res://shaders/nucleus_aura.gdshader")
		_nucleus_aura_mesh.material_override = _aura_mat

	if _pearls != null:
		var pearl_mat := StandardMaterial3D.new()
		pearl_mat.albedo_color = Color(0.68, 1.0, 0.92)
		pearl_mat.emission_enabled = true
		pearl_mat.emission = Color(0.42, 0.92, 0.85)
		pearl_mat.roughness = 0.14
		_pearls.material_override = pearl_mat

	if _inner_bubbles != null:
		var b_mat := ShaderMaterial.new()
		b_mat.shader = preload("res://shaders/inner_bubbles.gdshader")
		b_mat.render_priority = 1
		_inner_bubbles.material_override = b_mat


func _set_blend_shape_safe(mi: MeshInstance3D, shape_name: String, weight: float) -> void:
	var idx: int = mi.find_blend_shape_by_name(shape_name)
	if idx >= 0:
		mi.set_blend_shape_value(idx, clampf(weight, 0.0, 1.0))
