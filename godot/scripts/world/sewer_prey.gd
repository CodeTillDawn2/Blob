class_name SewerPrey
extends RigidBody3D
## Tiered stealth & combat creature for Mote's Sewer Escape physics-puzzle game:
##   Tier 0 — FLY    : Erratic hovering house fly (engulf >= 0.007 kg). Snare via Wall Stick + Slingshot or Tentacle!
##   Tier 1 — ROACH  : Skittish sewer cockroach (engulf >= 0.055 kg). Bites tiny Micro-Motes if spotted; ambushed via Flatten/Slip/Tube!
##   Tier 2 — BEETLE : Armored Giant Sewer Beetle (engulf >= 0.25 kg). Front pincer armor! Stun with Slingshot/Tentacle or Stealth Rear Ambush!
##   Tier 3 — RAT    : Aggressive Warren Sewer Rat (engulf >= 0.90 kg). Hunts tiny Mote on sight! Telegraphed lunge bite; stun & engulf!
##
## Features:
##   - Live translucent 3D ground Vision Cones (teal = unaware, amber = ?, crimson = !)
##   - Dynamic Stealth detection driven by Mote's scale, Flatten/Wall-Stick camouflage & Stealth Puddles
##   - Predator-to-Prey Reversal as Mote grows larger
##   - Stealth Ambush Crits (+25% bonus nutrition & instant stun!)
##   - Slow gruesome organic acid dissolution exposing InnerSkeleton & dropping NonOrganic metal relics!

signal non_organic_detached(remnant: NonOrganicRemnant)
signal prey_fully_digested(tier: int, prey_name: String)
signal engulf_blocked(required_mass: float, prey_name: String, reason: String)
signal stealth_ambush_triggered(prey_name: String)
signal predator_spotted_hero(prey_name: String)

const DISSOLVE_SHADER: Shader = preload("res://shaders/organic_acid_dissolve.gdshader")
const FLY_GLB: PackedScene = preload("res://assets/models/prey_fly.glb")
const ROACH_GLB: PackedScene = preload("res://assets/models/prey_roach.glb")
const BEETLE_GLB: PackedScene = preload("res://assets/models/prey_beetle.glb")
const RAT_GLB: PackedScene = preload("res://assets/models/prey_rat.glb")

enum SewerPreyTier {
	FLY = 0,
	ROACH = 1,
	BEETLE = 2,
	RAT = 3,
}

enum AlertState {
	UNAWARE,
	SUSPICIOUS,
	ALERTED,
	STUNNED,
}

@export var tier: SewerPreyTier = SewerPreyTier.FLY
@export var display_name: String = "House Fly"
@export var min_hero_mass_to_engulf: float = 0.007
@export var nutrition_mass: float = 0.017
@export var flesh_hp: float = 24.0
@export var skeleton_hp: float = 0.0
@export var patrol_radius: float = 1.4
@export var move_speed: float = 1.6
@export var hover_height_amp: float = 0.22
@export var vision_range: float = 4.2
@export var vision_half_angle_deg: float = 48.0
@export var leave_skeleton_behind: bool = false

@onready var model_holder: Node3D = $ModelHolder
@onready var col_shape: CollisionShape3D = $CollisionShape3D

var alert_state: AlertState = AlertState.UNAWARE
var suspicion: float = 0.0 # 0..1

var _flesh_hp_cur: float = 24.0
var _skeleton_hp_cur: float = 0.0
var _flesh_mesh: MeshInstance3D
var _skeleton_mesh: MeshInstance3D
var _non_organic_meshes: Array[MeshInstance3D] = []
var _extra_organic_meshes: Array[MeshInstance3D] = []

var _flesh_mat: ShaderMaterial
var _skeleton_mat: ShaderMaterial
var _acid_bubbles: GPUParticles3D
var _status_ring: MeshInstance3D
var _status_ring_mat: StandardMaterial3D
var _vision_cone: MeshInstance3D
var _vision_cone_mat: StandardMaterial3D
var _alert_label: Label3D

var _is_engulfed: bool = false
var _gear_detached: bool = false
var _skeleton_detached: bool = false
var _notified_digested: bool = false
var _was_ambushed: bool = false
var _twitch_phase: float = 0.0
var _ai_phase: float = 0.0
var _home_pos: Vector3 = Vector3.ZERO
var _base_model_pos: Vector3 = Vector3.ZERO
var _block_hint_cooldown: float = 0.0
var _stun_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _lunge_windup: float = 0.0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _distraction_timer: float = 0.0
var _distraction_pos: Vector3 = Vector3.ZERO
var _armor_cracked: bool = false
var _flesh_tint: Color = Color(0.24, 0.26, 0.30)

# Scale-Aware LOD state (full detail when Mote is tiny -> speck -> hibernated when Mote is huge!)
var current_lod_band: int = ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL
var _speck_proxy: MeshInstance3D
var _ai_tick_counter: int = 0
var _saved_collision_layer: int = 4
var _saved_collision_mask: int = 5


func _ready() -> void:
	add_to_group("edible")
	add_to_group("sewer_prey")
	_home_pos = global_position
	_ai_phase = randf_range(0.0, TAU)
	_apply_tier_defaults()
	_flesh_hp_cur = flesh_hp
	_skeleton_hp_cur = skeleton_hp
	_saved_collision_layer = collision_layer
	_saved_collision_mask = collision_mask
	if tier == SewerPreyTier.FLY:
		gravity_scale = 0.0
		linear_damp = 4.0
		angular_damp = 6.0
	else:
		gravity_scale = 1.0
		linear_damp = 2.6
		angular_damp = 5.0
	_build_visual_model()
	_build_speck_proxy()
	# Floor status rings omitted to keep prey natural and un-gamified.
	_build_vision_cone()
	_build_alert_label()
	_build_acid_fizz_particles()
	call_deferred("_register_with_scale_lod")


func get_characteristic_size() -> float:
	match tier:
		SewerPreyTier.FLY:
			return 0.14
		SewerPreyTier.ROACH:
			return 0.26
		SewerPreyTier.BEETLE:
			return 0.48
		SewerPreyTier.RAT:
			return 0.72
	return 0.25


func _register_with_scale_lod() -> void:
	var mgr: Node = get_tree().get_first_node_in_group("scale_lod_manager")
	if mgr != null and mgr.has_method("register_entity"):
		mgr.register_entity(self, get_characteristic_size())


func apply_scale_lod(band: int, _rel_scale: float) -> void:
	if _is_engulfed:
		return
	current_lod_band = band
	match band:
		ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL:
			visible = true
			if model_holder != null:
				model_holder.visible = true
			if _speck_proxy != null:
				_speck_proxy.visible = false
			_set_mesh_shadows(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			if _status_ring != null:
				_status_ring.visible = true
			if _vision_cone != null:
				_vision_cone.visible = (alert_state != AlertState.STUNNED)
			if _alert_label != null:
				_alert_label.visible = true
			freeze = false
			collision_layer = _saved_collision_layer
			collision_mask = _saved_collision_mask
			set_physics_process(true)
			set_process(true)

		ScaleLODManager.ScaleLODBand.LOD1_MID_SIMPLIFIED:
			visible = true
			if model_holder != null:
				model_holder.visible = true
			if _speck_proxy != null:
				_speck_proxy.visible = false
			_set_mesh_shadows(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			# Cull tiny UI rings, labels & vision cones so screen stays clean as Mote grows!
			if _status_ring != null:
				_status_ring.visible = false
			if _vision_cone != null:
				_vision_cone.visible = false
			if _alert_label != null:
				_alert_label.visible = false
			freeze = false
			collision_layer = _saved_collision_layer
			collision_mask = _saved_collision_mask
			set_physics_process(true)
			set_process(true)

		ScaleLODManager.ScaleLODBand.LOD2_MICRO_SPECK:
			visible = true
			if model_holder != null:
				model_holder.visible = false
			if _speck_proxy != null:
				_speck_proxy.visible = true
			if _status_ring != null:
				_status_ring.visible = false
			if _vision_cone != null:
				_vision_cone.visible = false
			if _alert_label != null:
				_alert_label.visible = false
			# Freeze RigidBody physics at ant-scale to save CPU while keeping cheap ambient speck!
			freeze = true
			collision_layer = _saved_collision_layer
			collision_mask = 0
			set_physics_process(true)
			set_process(false)

		ScaleLODManager.ScaleLODBand.LOD3_HIBERNATED_CULLED:
			# Completely invisible & hibernated — zero draw calls, zero physics, zero AI!
			visible = false
			if model_holder != null:
				model_holder.visible = false
			if _speck_proxy != null:
				_speck_proxy.visible = false
			if _status_ring != null:
				_status_ring.visible = false
			if _vision_cone != null:
				_vision_cone.visible = false
			if _alert_label != null:
				_alert_label.visible = false
			freeze = true
			collision_layer = 0
			collision_mask = 0
			set_physics_process(false)
			set_process(false)


func _set_mesh_shadows(mode: GeometryInstance3D.ShadowCastingSetting) -> void:
	if model_holder == null:
		return
	for c in model_holder.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).cast_shadow = mode


func _build_speck_proxy() -> void:
	_speck_proxy = MeshInstance3D.new()
	_speck_proxy.name = "MicroSpeckProxy"
	var sm := SphereMesh.new()
	var r: float = get_characteristic_size() * 0.36
	sm.radius = r
	sm.height = r * 1.4
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _flesh_tint
	mat.roughness = 0.65
	sm.material = mat
	_speck_proxy.mesh = sm
	_speck_proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_speck_proxy.visible = false
	add_child(_speck_proxy)


func _apply_tier_defaults() -> void:
	match tier:
		SewerPreyTier.FLY:
			_flesh_tint = Color(0.18, 0.20, 0.24)
			vision_range = 2.4
			vision_half_angle_deg = 55.0
		SewerPreyTier.ROACH:
			_flesh_tint = Color(0.38, 0.19, 0.09)
			vision_range = 3.6
			vision_half_angle_deg = 46.0
		SewerPreyTier.BEETLE:
			_flesh_tint = Color(0.16, 0.29, 0.21)
			vision_range = 4.6
			vision_half_angle_deg = 44.0
		SewerPreyTier.RAT:
			_flesh_tint = Color(0.42, 0.36, 0.33)
			vision_range = 5.8
			vision_half_angle_deg = 52.0


func _physics_process(delta: float) -> void:
	if _block_hint_cooldown > 0.0:
		_block_hint_cooldown = maxf(0.0, _block_hint_cooldown - delta)
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _distraction_timer > 0.0:
		_distraction_timer = maxf(0.0, _distraction_timer - delta)

	if _is_engulfed:
		return

	# Throttle simulation cadence automatically at lower Scale-LOD bands!
	_ai_tick_counter += 1
	if current_lod_band == ScaleLODManager.ScaleLODBand.LOD2_MICRO_SPECK:
		if _ai_tick_counter % 12 != 0:
			return
		_ai_phase += delta * 12.0
		var speck_off := Vector3(sin(_ai_phase * 1.6) * patrol_radius * 0.5, 0.0, cos(_ai_phase * 1.2) * patrol_radius * 0.5)
		global_position = _home_pos + speck_off
		return
	elif current_lod_band == ScaleLODManager.ScaleLODBand.LOD1_MID_SIMPLIFIED and _ai_tick_counter % 4 != 0:
		return

	_ai_phase += delta * (4.0 if current_lod_band == ScaleLODManager.ScaleLODBand.LOD1_MID_SIMPLIFIED else 1.0)
	var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	var hero_mass: float = 0.008
	var hero_vis: float = 0.5
	var hero_pos: Vector3 = _home_pos + Vector3(0.0, 0.0, 99.0)
	if hero != null:
		hero_pos = hero.global_position + Vector3.UP * 0.14
		if "growth" in hero and hero.growth != null:
			hero_mass = float(hero.growth.current_mass)
		if "stealth_visibility" in hero:
			hero_vis = float(hero.stealth_visibility)

	# 1. Stun timer takes top priority (spin in daze — 100% open to engulfing!)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		alert_state = AlertState.STUNNED
		linear_velocity.x = lerpf(linear_velocity.x, 0.0, 1.0 - exp(-8.0 * delta))
		linear_velocity.z = lerpf(linear_velocity.z, 0.0, 1.0 - exp(-8.0 * delta))
		if model_holder != null:
			model_holder.rotation.z = sin(_ai_phase * 18.0) * 0.22
		if _stun_timer <= 0.0:
			alert_state = AlertState.SUSPICIOUS
			suspicion = 0.45
			if model_holder != null:
				model_holder.rotation.z = 0.0
		_update_visual_indicators(hero_mass)
		return

	# 2. Stealth Vision Cone Detection
	var to_hero: Vector3 = hero_pos - global_position
	var dist_hero: float = to_hero.length()
	var is_predator_over_hero: bool = hero_mass + 0.002 < min_hero_mass_to_engulf
	var can_see_hero: bool = _evaluate_vision(to_hero, dist_hero, hero_vis)

	var prev_state: AlertState = alert_state
	if can_see_hero:
		var detect_rate: float = lerpf(0.65, 2.8, hero_vis) * (1.35 if dist_hero < 1.8 else 0.95)
		suspicion = minf(1.0, suspicion + detect_rate * delta)
	else:
		suspicion = maxf(0.0, suspicion - 0.42 * delta)

	if suspicion >= 0.95:
		alert_state = AlertState.ALERTED
		_distraction_timer = 0.0
		if prev_state != AlertState.ALERTED and tier != SewerPreyTier.FLY:
			predator_spotted_hero.emit(display_name)
			if hero != null and hero.has_method("play_sfx"):
				hero.play_sfx("alert")
	elif suspicion >= 0.25 or _distraction_timer > 0.0:
		alert_state = AlertState.SUSPICIOUS
	else:
		alert_state = AlertState.UNAWARE

	_update_visual_indicators(hero_mass)

	# 2B. Metallic Clatter Distraction: walk over to investigate thrown non-organics!
	if _distraction_timer > 0.0 and alert_state != AlertState.ALERTED and tier != SewerPreyTier.FLY:
		var to_snd := Vector3(_distraction_pos.x - global_position.x, 0.0, _distraction_pos.z - global_position.z)
		if to_snd.length() > 0.65:
			_drive_ground(to_snd, move_speed * 0.95, delta)
		else:
			linear_velocity.x = lerpf(linear_velocity.x, 0.0, 1.0 - exp(-6.0 * delta))
			linear_velocity.z = lerpf(linear_velocity.z, 0.0, 1.0 - exp(-6.0 * delta))
			rotation.y += sin(_ai_phase * 2.5) * delta * 0.9
		return

	# 3. Tier-specific Stealth & Combat Movement AI
	match tier:
		SewerPreyTier.FLY:
			var target := _home_pos + Vector3(
				sin(_ai_phase * 2.1) * patrol_radius,
				sin(_ai_phase * 3.7) * hover_height_amp,
				cos(_ai_phase * 1.45) * patrol_radius * 0.75
			)
			if alert_state == AlertState.ALERTED and dist_hero < 1.8:
				var evade: Vector3 = (global_position - hero_pos).normalized()
				target += Vector3(evade.x, 0.45, evade.z) * 0.70
			var desired_vel: Vector3 = (target - global_position) * move_speed * 2.2
			linear_velocity = linear_velocity.lerp(desired_vel.limit_length(move_speed * 1.8), 1.0 - exp(-6.0 * delta))
			_face_horizontal_velocity(delta)

		SewerPreyTier.ROACH:
			var target_pt: Vector3 = _home_pos + Vector3(cos(_ai_phase * 1.35) * patrol_radius, 0.0, sin(_ai_phase * 1.8) * patrol_radius)
			var dir_xz := Vector3(target_pt.x - global_position.x, 0.0, target_pt.z - global_position.z)
			var spd: float = move_speed * 0.85
			if alert_state == AlertState.ALERTED and dist_hero < 3.6:
				if is_predator_over_hero:
					# To an ultra-tiny 0.008 kg droplet, even a Sewer Roach is a nipping predator!
					dir_xz = Vector3(to_hero.x, 0.0, to_hero.z)
					spd = move_speed * 1.15
					_try_melee_attack(hero, dist_hero, 0.004, 4.2)
				else:
					# Once Mote grows >= 0.055 kg, Roaches panic and flee!
					var flee := Vector3(-to_hero.x, 0.0, -to_hero.z).normalized()
					dir_xz = flee * 1.5 + Vector3(_home_pos.x - global_position.x, 0.0, _home_pos.z - global_position.z) * 0.35
					spd = move_speed * 1.45
			_drive_ground(dir_xz, spd, delta)

		SewerPreyTier.BEETLE:
			var wp: Vector3 = _home_pos + Vector3(sin(_ai_phase * 0.80) * patrol_radius, 0.0, cos(_ai_phase * 0.62) * patrol_radius * 0.6)
			var dir_xz := Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
			var spd: float = move_speed
			if alert_state == AlertState.ALERTED and dist_hero < 4.5:
				# Armored Giant Beetle faces & charges Mote with heavy stag pincers!
				dir_xz = Vector3(to_hero.x, 0.0, to_hero.z)
				spd = move_speed * (1.35 if is_predator_over_hero else 1.10)
				_try_melee_attack(hero, dist_hero, 0.06 if not is_predator_over_hero else 0.035, 6.2)
			elif alert_state == AlertState.SUSPICIOUS:
				# Turns slowly toward suspicious rustling!
				_face_direction(Vector3(to_hero.x, 0.0, to_hero.z), delta, 4.0)
				spd = move_speed * 0.35
			_drive_ground(dir_xz, spd, delta)

		SewerPreyTier.RAT:
			# Telegraphed Lunge Windup!
			if _lunge_windup > 0.0:
				_lunge_windup -= delta
				linear_velocity.x = lerpf(linear_velocity.x, 0.0, 1.0 - exp(-12.0 * delta))
				linear_velocity.z = lerpf(linear_velocity.z, 0.0, 1.0 - exp(-12.0 * delta))
				_face_direction(_lunge_dir, delta, 14.0)
				if model_holder != null:
					model_holder.scale = Vector3(1.12, 0.82, 1.12) # Crouch telegraph!
				if _lunge_windup <= 0.0:
					if model_holder != null:
						model_holder.scale = Vector3.ONE
					linear_velocity = _lunge_dir * (move_speed * 3.2) + Vector3.UP * 1.4
					_attack_cooldown = 1.65
				return

			var wp: Vector3 = _home_pos + Vector3(sin(_ai_phase * 1.15) * patrol_radius, 0.0, cos(_ai_phase * 0.90) * patrol_radius)
			var dir_xz := Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
			var spd: float = move_speed
			if alert_state == AlertState.ALERTED and dist_hero < 5.8:
				if hero_mass >= 2.20:
					# Predator Reversal climax: massive Juggernaut Mote terrifies Sewer Rats!
					dir_xz = Vector3(-to_hero.x, 0.0, -to_hero.z).normalized() + Vector3(_home_pos.x - global_position.x, 0.0, _home_pos.z - global_position.z) * 0.3
					spd = move_speed * 1.35
				else:
					dir_xz = Vector3(to_hero.x, 0.0, to_hero.z)
					spd = move_speed * (1.35 if is_predator_over_hero else 1.18)
					if dist_hero < 2.25 and _attack_cooldown <= 0.0:
						# Start crisp 0.42s telegraphed crouch-lunge!
						_lunge_windup = 0.42
						_lunge_dir = Vector3(to_hero.x, 0.0, to_hero.z).normalized()
						return
					_try_melee_attack(hero, dist_hero, 0.14 if not is_predator_over_hero else 0.06, 7.2)
			elif alert_state == AlertState.SUSPICIOUS:
				_face_direction(Vector3(to_hero.x, 0.0, to_hero.z), delta, 5.0)
				spd = move_speed * 0.4
			_drive_ground(dir_xz, spd, delta)


func _process(delta: float) -> void:
	if not _is_engulfed or model_holder == null:
		return

	var flesh_frac: float = clampf(_flesh_hp_cur / maxf(1.0, flesh_hp), 0.0, 1.0)
	if flesh_frac > 0.05:
		_twitch_phase += delta * (11.0 + (1.0 - flesh_frac) * 16.0)
		var amp: float = 0.014 * flesh_frac
		model_holder.position = _base_model_pos + Vector3(
			sin(_twitch_phase * 1.8) * amp,
			cos(_twitch_phase * 2.4) * amp * 0.7,
			sin(_twitch_phase * 1.4 + 1.1) * amp
		)
	else:
		model_holder.position = _base_model_pos


func within_mass_limit(hero_mass: float) -> bool:
	return hero_mass + 0.002 >= min_hero_mass_to_engulf


func can_be_engulfed_by(hero_mass: float) -> bool:
	if not within_mass_limit(hero_mass):
		return false
	# Combat Armor Gate: Alert Giant Beetles block frontal engulfing until ARMOR CRACKED, STUNNED, or AMBUSHED!
	if tier == SewerPreyTier.BEETLE and not _armor_cracked and alert_state == AlertState.ALERTED and _stun_timer <= 0.0:
		var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if hero != null:
			var to_h: Vector3 = (hero.global_position - global_position)
			to_h.y = 0.0
			var fwd: Vector3 = -global_transform.basis.z
			fwd.y = 0.0
			if to_h.length_squared() > 0.001 and fwd.normalized().dot(to_h.normalized()) > 0.25:
				return false
	return true


func on_engulf_blocked(hero_mass: float, belly_center: Vector3) -> void:
	var away: Vector3 = global_position - belly_center
	away.y = 0.12
	if away.length_squared() > 0.0001:
		apply_central_impulse(away.normalized() * 1.9 * mass)
	if _block_hint_cooldown <= 0.0:
		_block_hint_cooldown = 1.6
		var reason: String = "size"
		if hero_mass + 0.002 >= min_hero_mass_to_engulf and tier == SewerPreyTier.BEETLE:
			reason = "armor"
		engulf_blocked.emit(min_hero_mass_to_engulf, display_name, reason)


func hear_distraction_sound(sound_pos: Vector3, hear_radius: float) -> void:
	## Called when Mote spits a non-organic metal object and it clanks on the floor!
	## Unaware/suspicious predators turn and walk over to investigate the sound.
	if _is_engulfed or _stun_timer > 0.0 or alert_state == AlertState.ALERTED or tier == SewerPreyTier.FLY:
		return
	if global_position.distance_to(sound_pos) <= hear_radius:
		_distraction_pos = sound_pos
		_distraction_timer = 4.6
		suspicion = maxf(suspicion, 0.35)
		alert_state = AlertState.SUSPICIOUS


func apply_projectile_hit(
	organic_dmg: float,
	stun_duration: float,
	crushes_armor: bool,
	is_supersonic: bool,
	from_stealth: bool,
	_ptype_label: String
) -> void:
	## Applies typed non-organic projectile impact:
	##   - Crushing blows permanently crack Giant Beetle front armor!
	##   - Sharp piercing / supersonic shots shred flesh so prey dissolves rapidly (or pops fragile flies/roaches!)
	##   - Sweeping discs & heavy hits interrupt charging Rat lunges!
	if crushes_armor:
		_armor_cracked = true
	_flesh_hp_cur = maxf(flesh_hp * 0.10, _flesh_hp_cur - organic_dmg)
	_update_dissolve_uniforms()
	apply_combat_stun(stun_duration * (1.25 if is_supersonic else 1.0), from_stealth)


func apply_combat_stun(duration: float, from_stealth: bool = false) -> void:
	var was_unaware: bool = (alert_state == AlertState.UNAWARE) or from_stealth
	_stun_timer = maxf(_stun_timer, duration * (1.35 if was_unaware else 1.0))
	_lunge_windup = 0.0
	alert_state = AlertState.STUNNED
	if was_unaware and not _was_ambushed:
		_was_ambushed = true
		nutrition_mass *= 1.25
		stealth_ambush_triggered.emit(display_name)
		var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if hero != null and hero.has_method("play_sfx"):
			hero.play_sfx("ambush")


func on_engulfed() -> void:
	if alert_state == AlertState.UNAWARE and not _was_ambushed:
		_was_ambushed = true
		nutrition_mass *= 1.25
		stealth_ambush_triggered.emit(display_name)
		var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if hero != null and hero.has_method("play_sfx"):
			hero.play_sfx("ambush")
	_is_engulfed = true
	if _status_ring != null:
		_status_ring.visible = false
	if _vision_cone != null:
		_vision_cone.visible = false
	if _alert_label != null:
		_alert_label.visible = false
	if _flesh_mat != null:
		_flesh_mat.set_shader_parameter("wetness", 1.0)
	if _skeleton_mat != null:
		_skeleton_mat.set_shader_parameter("wetness", 0.85)
	if _acid_bubbles != null:
		_acid_bubbles.emitting = true


func apply_tentacle_whap(dmg: float) -> void:
	_flesh_hp_cur = maxf(flesh_hp * 0.25, _flesh_hp_cur - dmg * 0.35)
	_update_dissolve_uniforms()


func apply_acid_digestion(acid_damage: float) -> float:
	if is_fully_digested():
		return 0.0

	var mult: float = 1.6 if _was_ambushed else 1.0
	var dmg: float = acid_damage * mult
	var mass_gained: float = 0.0
	var total_organic_hp: float = flesh_hp + (0.0 if (leave_skeleton_behind or _skeleton_mesh == null) else skeleton_hp)

	if _flesh_hp_cur > 0.0:
		var applied: float = minf(_flesh_hp_cur, dmg)
		_flesh_hp_cur -= applied
		mass_gained += (applied / maxf(1.0, total_organic_hp)) * nutrition_mass

		var flesh_progress: float = 1.0 - (_flesh_hp_cur / maxf(1.0, flesh_hp))
		if not _gear_detached and flesh_progress >= 0.45:
			_detach_all_non_organics()

		if _flesh_hp_cur <= 0.0:
			if _flesh_mesh != null:
				_flesh_mesh.visible = false
			for extra in _extra_organic_meshes:
				if is_instance_valid(extra):
					extra.visible = false
	else:
		if not _gear_detached:
			_detach_all_non_organics()
		if _skeleton_mesh != null:
			if leave_skeleton_behind:
				if not _skeleton_detached:
					_detach_skeleton_as_relic()
			elif _skeleton_hp_cur > 0.0:
				var applied_bone: float = minf(_skeleton_hp_cur, dmg * 0.62)
				_skeleton_hp_cur -= applied_bone
				mass_gained += (applied_bone / maxf(1.0, total_organic_hp)) * nutrition_mass
				if _skeleton_hp_cur <= 0.0:
					_skeleton_mesh.visible = false

	_update_dissolve_uniforms()
	if is_fully_digested() and not _notified_digested:
		_notified_digested = true
		prey_fully_digested.emit(int(tier), display_name)
	return mass_gained


func is_fully_digested() -> bool:
	if _flesh_hp_cur > 0.01:
		return false
	if _skeleton_mesh == null:
		return true
	if leave_skeleton_behind:
		return _skeleton_detached
	return _skeleton_hp_cur <= 0.01


func _evaluate_vision(to_hero: Vector3, dist_hero: float, hero_vis: float) -> bool:
	var eff_range: float = vision_range * lerpf(0.28, 1.15, hero_vis)
	if dist_hero > eff_range:
		return false
	# Vertical blindness: clinging high on a brick wall above the creature breaks line of sight!
	if to_hero.y > 1.35 and tier != SewerPreyTier.FLY:
		return false
	# Very close proximity detection if Mote isn't stealth-flattened
	if dist_hero < 0.85 and hero_vis > 0.42:
		return true
	var flat_to := Vector3(to_hero.x, 0.0, to_hero.z)
	var fwd := Vector3(-global_transform.basis.z.x, 0.0, -global_transform.basis.z.z)
	if flat_to.length_squared() < 0.001 or fwd.length_squared() < 0.001:
		return false
	var cos_ang: float = fwd.normalized().dot(flat_to.normalized())
	return cos_ang >= cos(deg_to_rad(vision_half_angle_deg))


func _try_melee_attack(hero: Node3D, dist_hero: float, mass_dmg: float, knock_spd: float) -> void:
	if hero == null or _attack_cooldown > 0.0 or _stun_timer > 0.0:
		return
	var strike_r: float = 0.55 + float(tier) * 0.16
	if dist_hero <= strike_r:
		_attack_cooldown = 1.35
		var push: Vector3 = (hero.global_position - global_position)
		push.y = 0.0
		if push.length_squared() < 0.001:
			push = Vector3.BACK
		if hero.has_method("apply_combat_damage"):
			hero.apply_combat_damage(mass_dmg, push.normalized() * knock_spd, display_name)


func _drive_ground(dir_xz: Vector3, spd: float, delta: float) -> void:
	dir_xz.y = 0.0
	if dir_xz.length_squared() > 0.01:
		var vel_xz: Vector3 = dir_xz.normalized() * spd
		linear_velocity.x = lerpf(linear_velocity.x, vel_xz.x, 1.0 - exp(-7.5 * delta))
		linear_velocity.z = lerpf(linear_velocity.z, vel_xz.z, 1.0 - exp(-7.5 * delta))
	_face_horizontal_velocity(delta)


func _face_horizontal_velocity(delta: float) -> void:
	var flat_v := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	if flat_v.length_squared() > 0.04:
		_face_direction(flat_v, delta, 8.0)


func _face_direction(dir: Vector3, delta: float, rate: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.001:
		var target_yaw: float = atan2(-flat.x, -flat.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-rate * delta))


func _detach_all_non_organics() -> void:
	_gear_detached = true
	for mi in _non_organic_meshes:
		if not is_instance_valid(mi) or not mi.visible:
			continue
		var clean_name: String = mi.name.replace("NonOrganic_", "")
		var rem: NonOrganicRemnant = NonOrganicRemnant.create_from_detached_mesh(
			mi,
			mi.global_transform,
			clean_name
		)
		mi.visible = false
		non_organic_detached.emit(rem)
	_non_organic_meshes.clear()


func _detach_skeleton_as_relic() -> void:
	_skeleton_detached = true
	if is_instance_valid(_skeleton_mesh) and _skeleton_mesh.visible:
		var bone_mat := StandardMaterial3D.new()
		bone_mat.albedo_color = Color(0.88, 0.84, 0.74)
		bone_mat.roughness = 0.52
		_skeleton_mesh.material_override = null
		_skeleton_mesh.set_surface_override_material(0, bone_mat)
		var rem: NonOrganicRemnant = NonOrganicRemnant.create_from_detached_mesh(
			_skeleton_mesh,
			_skeleton_mesh.global_transform,
			display_name + "_Bones"
		)
		_skeleton_mesh.visible = false
		non_organic_detached.emit(rem)


func _update_dissolve_uniforms() -> void:
	if _flesh_mat != null:
		var fp: float = clampf(1.0 - (_flesh_hp_cur / maxf(1.0, flesh_hp)), 0.0, 1.05)
		_flesh_mat.set_shader_parameter("dissolve_amount", fp)
	if _skeleton_mat != null and not leave_skeleton_behind and skeleton_hp > 0.01:
		var bp: float = clampf(1.0 - (_skeleton_hp_cur / maxf(1.0, skeleton_hp)), 0.0, 1.05)
		_skeleton_mat.set_shader_parameter("dissolve_amount", bp)


func _build_visual_model() -> void:
	if model_holder == null:
		return
	for c in model_holder.get_children():
		c.queue_free()

	var scene_to_use: PackedScene = FLY_GLB
	match tier:
		SewerPreyTier.FLY:
			scene_to_use = FLY_GLB
		SewerPreyTier.ROACH:
			scene_to_use = ROACH_GLB
		SewerPreyTier.BEETLE:
			scene_to_use = BEETLE_GLB
		SewerPreyTier.RAT:
			scene_to_use = RAT_GLB

	var inst: Node3D = scene_to_use.instantiate() as Node3D
	model_holder.add_child(inst)
	_base_model_pos = model_holder.position

	_flesh_mesh = inst.find_child("OrganicFlesh", true, false) as MeshInstance3D
	_skeleton_mesh = inst.find_child("InnerSkeleton", true, false) as MeshInstance3D
	_non_organic_meshes.clear()
	_extra_organic_meshes.clear()

	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi == null:
			continue
		if mi.name.begins_with("NonOrganic_"):
			_non_organic_meshes.append(mi)
		elif mi != _flesh_mesh and mi != _skeleton_mesh:
			_extra_organic_meshes.append(mi)

	if _flesh_mesh != null:
		_flesh_mat = ShaderMaterial.new()
		_flesh_mat.shader = DISSOLVE_SHADER
		_flesh_mat.set_shader_parameter("base_color", _flesh_tint)
		_flesh_mat.set_shader_parameter("dissolve_amount", 0.0)
		_flesh_mat.set_shader_parameter("wetness", 0.0)
		_flesh_mesh.material_override = _flesh_mat

	if _skeleton_mesh != null:
		_skeleton_mat = ShaderMaterial.new()
		_skeleton_mat.shader = DISSOLVE_SHADER
		_skeleton_mat.set_shader_parameter("base_color", Color(0.86, 0.82, 0.72))
		_skeleton_mat.set_shader_parameter("bruised_flesh_color", Color(0.62, 0.60, 0.46))
		_skeleton_mat.set_shader_parameter("raw_interior_color", Color(0.42, 0.38, 0.28))
		_skeleton_mat.set_shader_parameter("acid_foam_color", Color(0.72, 1.0, 0.34))
		_skeleton_mat.set_shader_parameter("blister_strength", 0.006)
		_skeleton_mat.set_shader_parameter("melt_sag", 0.025)
		_skeleton_mat.set_shader_parameter("dissolve_amount", 0.0)
		_skeleton_mesh.material_override = _skeleton_mat

	if col_shape != null and col_shape.shape is SphereShape3D:
		var sph := (col_shape.shape as SphereShape3D).duplicate() as SphereShape3D
		match tier:
			SewerPreyTier.FLY:
				sph.radius = 0.14
			SewerPreyTier.ROACH:
				sph.radius = 0.20
			SewerPreyTier.BEETLE:
				sph.radius = 0.27
			SewerPreyTier.RAT:
				sph.radius = 0.35
		col_shape.shape = sph


func _build_status_ring() -> void:
	_status_ring = MeshInstance3D.new()
	_status_ring.name = "EdibleBeaconRing"
	var torus := TorusMesh.new()
	var r_base: float = 0.16 + float(tier) * 0.075
	torus.inner_radius = r_base
	torus.outer_radius = r_base + 0.026
	torus.rings = 16
	torus.ring_segments = 8
	_status_ring.mesh = torus
	_status_ring.position = Vector3(0.0, 0.04, 0.0)

	_status_ring_mat = StandardMaterial3D.new()
	_status_ring_mat.albedo_color = Color(0.25, 1.0, 0.65, 0.75)
	_status_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_status_ring_mat.emission_enabled = true
	_status_ring_mat.emission = Color(0.25, 1.0, 0.65)
	_status_ring_mat.emission_energy_multiplier = 1.5
	_status_ring.material_override = _status_ring_mat
	_status_ring.visible = false
	add_child(_status_ring)


func _build_vision_cone() -> void:
	if tier == SewerPreyTier.FLY:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 12
	var half_rad: float = deg_to_rad(vision_half_angle_deg)
	var y_off: float = 0.06
	for i in range(segs):
		var a0: float = lerpf(-half_rad, half_rad, float(i) / float(segs))
		var a1: float = lerpf(-half_rad, half_rad, float(i + 1) / float(segs))
		var p0 := Vector3(0.0, y_off, 0.0)
		var p1 := Vector3(sin(a0) * vision_range, y_off, -cos(a0) * vision_range)
		var p2 := Vector3(sin(a1) * vision_range, y_off, -cos(a1) * vision_range)
		st.set_normal(Vector3.UP)
		st.add_vertex(p0)
		st.add_vertex(p2)
		st.add_vertex(p1)
	_vision_cone = MeshInstance3D.new()
	_vision_cone.name = "VisionCone"
	_vision_cone.mesh = st.commit()
	_vision_cone_mat = StandardMaterial3D.new()
	_vision_cone_mat.albedo_color = Color(0.25, 0.85, 0.75, 0.14)
	_vision_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vision_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vision_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vision_cone.material_override = _vision_cone_mat
	add_child(_vision_cone)


func _build_alert_label() -> void:
	_alert_label = Label3D.new()
	_alert_label.position = Vector3(0.0, 0.42 + float(tier) * 0.14, 0.0)
	_alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_label.font_size = 24
	_alert_label.text = ""
	add_child(_alert_label)


func _update_visual_indicators(hero_mass: float) -> void:
	if current_lod_band != ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL:
		return
	var oversized: bool = hero_mass + 0.002 < min_hero_mass_to_engulf
	if _status_ring != null and _status_ring_mat != null:
		var col: Color
		if alert_state == AlertState.STUNNED:
			col = Color(1.0, 0.92, 0.25) # Yellow stun!
		elif oversized:
			col = Color(1.0, 0.24, 0.16) # Crimson predator danger!
		else:
			col = Color(0.22, 1.0, 0.62) # Emerald edible!
		_status_ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.76)
		_status_ring_mat.emission = col
		var pulse: float = 1.0 + 0.10 * sin(_ai_phase * 5.0)
		_status_ring.scale = Vector3(pulse, 1.0, pulse)

	if _vision_cone != null and _vision_cone_mat != null:
		_vision_cone.visible = (alert_state != AlertState.STUNNED)
		match alert_state:
			AlertState.UNAWARE:
				_vision_cone_mat.albedo_color = Color(0.95, 0.35, 0.20, 0.16) if oversized else Color(0.22, 0.86, 0.76, 0.11)
			AlertState.SUSPICIOUS:
				_vision_cone_mat.albedo_color = Color(1.0, 0.76, 0.18, 0.24)
			AlertState.ALERTED:
				_vision_cone_mat.albedo_color = Color(1.0, 0.18, 0.14, 0.32)

	if _alert_label != null:
		match alert_state:
			AlertState.STUNNED:
				_alert_label.text = "* STUNNED — ENGULF! *"
				_alert_label.modulate = Color(1.0, 0.94, 0.30)
			AlertState.ALERTED:
				if _lunge_windup > 0.0:
					_alert_label.text = "!! LUNGE !!"
					_alert_label.modulate = Color(1.0, 0.15, 0.15)
				elif oversized:
					_alert_label.text = "! HUNTER (%.2f kg) !" % min_hero_mass_to_engulf
					_alert_label.modulate = Color(1.0, 0.26, 0.18)
				elif tier == SewerPreyTier.BEETLE:
					_alert_label.text = "! ARMORED — STUN [F/LMB] !"
					_alert_label.modulate = Color(1.0, 0.62, 0.20)
				else:
					_alert_label.text = "!"
					_alert_label.modulate = Color(1.0, 0.35, 0.20)
			AlertState.SUSPICIOUS:
				_alert_label.text = "?! CLANK" if _distraction_timer > 0.0 else "?"
				_alert_label.modulate = Color(1.0, 0.85, 0.25)
			AlertState.UNAWARE:
				if oversized:
					_alert_label.text = "DANGER (>= %.2f kg)" % min_hero_mass_to_engulf
					_alert_label.modulate = Color(1.0, 0.48, 0.36)
				else:
					_alert_label.text = ""


func _build_acid_fizz_particles() -> void:
	_acid_bubbles = GPUParticles3D.new()
	_acid_bubbles.name = "AcidFizzBubbles"
	_acid_bubbles.emitting = false
	_acid_bubbles.amount = 18
	_acid_bubbles.lifetime = 0.75
	_acid_bubbles.local_coords = true

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.14 + float(tier) * 0.04
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 35.0
	pmat.initial_velocity_min = 0.16
	pmat.initial_velocity_max = 0.45
	pmat.gravity = Vector3(0.0, 0.30, 0.0)
	pmat.scale_min = 0.015
	pmat.scale_max = 0.042
	_acid_bubbles.process_material = pmat

	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.68, 1.0, 0.28, 0.85)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.emission_enabled = true
	bmat.emission = Color(0.58, 1.0, 0.24)
	bmat.emission_energy_multiplier = 1.8
	sphere.material = bmat
	_acid_bubbles.draw_pass_1 = sphere
	add_child(_acid_bubbles)
