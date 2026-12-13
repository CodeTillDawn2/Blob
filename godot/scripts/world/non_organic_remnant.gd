class_name NonOrganicRemnant
extends RigidBody3D
## Indigestible non-organic object (detached prey gear OR authored loose world prop such as
## Iron Nails, Brass Counterweights, Iron Torcs, Helmets, Swords, Shields, Coins, Rings).
##
## Scale-Driven Ballistics & Combat Projectile Archetypes:
##   - Launch speed scales strongly with `hero_mass / item_mass` (the bigger Mote is compared to
##     the projectile, the faster Mote can hurl it—up to supersonic flechette speeds!).
##   - Four distinct Projectile Combat Classes with real tactical consequences:
##       * BLUNT_HEAVY    (Brass Counterweight, Helmet, Collar): Crushes armor, long 3.8s stun,
##                         heavy knockback, & can shatter barricades at high kinetic energy.
##       * SHARP_PIERCING (Iron Nail, Steel Sword): +25% launch speed, slices deep organic flesh
##                         (2x faster dissolve / instant-splatter fragile prey), & PIERCES through
##                         targets at supersonic velocity (>= 18 m/s)!
##       * RINGING_DECOY  (Coin, Brass Ring, Tin Bit): High bounce ricochet off walls +
##                         wide 11.5 m acoustic lure (up to 2 ringing clank pings) to draw predators away!
##       * SPINNING_DISC  (Iron Torc, Buckler/Shield): Wide bowling sweep radius that knocks
##                         down charging Rats, hits multiple adjacent foes, & spins distant valves!

signal clatter_distraction(world_pos: Vector3, hear_radius: float)
signal projectile_combat_hit(item_name: String, target_name: String, ptype_label: String, impact_speed: float, was_supersonic: bool)

enum RemnantState {
	SUSPENDED_IN_BELLY,
	DROPPED_IN_WORLD,
}

enum PropKind {
	DETACHED_MESH,
	IRON_NAIL,
	BRASS_WEIGHT,
	IRON_TORC,
	BRASS_KEY,
}

enum ProjectileType {
	BLUNT_HEAVY,
	SHARP_PIERCING,
	RINGING_DECOY,
	SPINNING_DISC,
}

@export var remnant_name: String = "Metal Relic"
@export var prop_kind: PropKind = PropKind.DETACHED_MESH
@export var projectile_type: ProjectileType = ProjectileType.BLUNT_HEAVY
@export var min_hero_mass_to_carry: float = 0.03
@export var plate_weight_value: float = 0.22
@export var hold_until_ejected: bool = true
@export var distraction_radius: float = 7.5

var state: RemnantState = RemnantState.DROPPED_IN_WORLD
var belly_slot_offset: Vector3 = Vector3.ZERO
var belly_spin: Vector3 = Vector3.ZERO
var belly_phase: float = 0.0
var time_in_belly: float = 0.0
var approx_radius: float = 0.16
var held_intentionally: bool = false

var _slime_sheen_timer: float = 0.0
var _re_engulf_cooldown: float = 0.0
var _is_launched_projectile: bool = false
var _launch_flight_timer: float = 0.0
var _clatter_count: int = 0
var _max_clatters: int = 1
var _clatter_cooldown: float = 0.0
var _launched_from_stealth: bool = false
var _launch_initial_speed: float = 0.0
var _pierce_hits_remaining: int = 0
var _hit_targets: Array[int] = []
var _prompt_label: Label3D
var current_lod_band: int = ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL


func _ready() -> void:
	add_to_group("non_organic_remnant")
	contact_monitor = true
	max_contacts_reported = 4
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	if prop_kind != PropKind.DETACHED_MESH and get_child_count() == 0:
		_configure_type_from_prop_kind()
		_build_authored_prop_visuals()
		state = RemnantState.DROPPED_IN_WORLD
		held_intentionally = false
		collision_layer = 4
		collision_mask = 5
		freeze = false
	_apply_projectile_physics_material()
	_randomize_belly_motion()
	_build_prompt_label()
	call_deferred("_register_with_scale_lod")


func _register_with_scale_lod() -> void:
	var mgr: Node = get_tree().get_first_node_in_group("scale_lod_manager")
	if mgr != null and mgr.has_method("register_entity"):
		mgr.register_entity(self, maxf(0.10, approx_radius * 2.2))


func apply_scale_lod(band: int, _rel_scale: float) -> void:
	# Never cull or hibernate while carried inside Mote's belly or mid-flight!
	if state == RemnantState.SUSPENDED_IN_BELLY or _is_launched_projectile:
		return
	current_lod_band = band
	match band:
		ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL:
			visible = true
			_set_shadows(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			freeze = false
			collision_layer = 4
			collision_mask = 5
			set_physics_process(true)
		ScaleLODManager.ScaleLODBand.LOD1_MID_SIMPLIFIED:
			visible = true
			_set_shadows(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			if _prompt_label != null:
				_prompt_label.visible = false
			freeze = false
			collision_layer = 4
			collision_mask = 5
			set_physics_process(true)
		ScaleLODManager.ScaleLODBand.LOD2_MICRO_SPECK:
			visible = true
			_set_shadows(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			if _prompt_label != null:
				_prompt_label.visible = false
			freeze = true
			set_physics_process(false)
		ScaleLODManager.ScaleLODBand.LOD3_HIBERNATED_CULLED:
			visible = false
			if _prompt_label != null:
				_prompt_label.visible = false
			freeze = true
			collision_layer = 0
			collision_mask = 0
			set_physics_process(false)


func _set_shadows(mode: GeometryInstance3D.ShadowCastingSetting) -> void:
	for c in find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).cast_shadow = mode


static func create_from_detached_mesh(
	source_mesh_node: MeshInstance3D,
	world_transform_snapshot: Transform3D,
	p_name: String
) -> NonOrganicRemnant:
	var rem := NonOrganicRemnant.new()
	rem.name = "Remnant_" + p_name
	rem.remnant_name = p_name
	rem.prop_kind = PropKind.DETACHED_MESH
	rem.state = RemnantState.SUSPENDED_IN_BELLY
	rem.hold_until_ejected = false
	rem.held_intentionally = false
	rem.add_to_group("non_organic_remnant")

	# Assign combat archetype, carry threshold & effective projectile mass by detached gear type
	var lower_n: String = p_name.to_lower()
	if "sword" in lower_n or "blade" in lower_n or "nail" in lower_n:
		rem.projectile_type = ProjectileType.SHARP_PIERCING
		rem.min_hero_mass_to_carry = 0.25
		rem.plate_weight_value = 0.22
		rem.distraction_radius = 6.5
	elif "tin" in lower_n or "cap" in lower_n or "bottle" in lower_n or "ring" in lower_n:
		rem.projectile_type = ProjectileType.RINGING_DECOY
		rem.min_hero_mass_to_carry = 0.03 if "tin" in lower_n else (0.14 if "cap" in lower_n else 0.35)
		rem.plate_weight_value = 0.10 if "tin" in lower_n else (0.20 if "cap" in lower_n else 0.28)
		rem.distraction_radius = 11.5
	elif "shield" in lower_n or "buckler" in lower_n or "torc" in lower_n:
		rem.projectile_type = ProjectileType.SPINNING_DISC
		rem.min_hero_mass_to_carry = 0.35
		rem.plate_weight_value = 0.34
		rem.distraction_radius = 8.5
	else:
		rem.projectile_type = ProjectileType.BLUNT_HEAVY
		rem.min_hero_mass_to_carry = 0.25
		rem.plate_weight_value = 0.36
		rem.distraction_radius = 8.0

	rem.collision_layer = 0
	rem.collision_mask = 0
	rem.mass = maxf(0.4, rem.plate_weight_value * 3.5)
	rem.freeze = true

	var mi := MeshInstance3D.new()
	mi.name = "RemnantMesh"
	mi.mesh = source_mesh_node.mesh
	for s_idx in range(source_mesh_node.get_surface_override_material_count()):
		var smat: Material = source_mesh_node.get_surface_override_material(s_idx)
		if smat != null:
			mi.set_surface_override_material(s_idx, smat.duplicate())
	rem.add_child(mi)

	var aabb: AABB = mi.mesh.get_aabb() if mi.mesh != null else AABB(Vector3(-0.15, -0.15, -0.15), Vector3(0.3, 0.3, 0.3))
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(
		maxf(0.08, aabb.size.x),
		maxf(0.08, aabb.size.y),
		maxf(0.08, aabb.size.z)
	)
	col.shape = box
	col.position = aabb.get_center()
	rem.add_child(col)

	rem.approx_radius = maxf(0.09, aabb.size.length() * 0.36)
	rem.global_transform = world_transform_snapshot
	return rem


func _configure_type_from_prop_kind() -> void:
	match prop_kind:
		PropKind.IRON_NAIL:
			projectile_type = ProjectileType.SHARP_PIERCING
			distraction_radius = 7.2
		PropKind.BRASS_WEIGHT:
			projectile_type = ProjectileType.BLUNT_HEAVY
			distraction_radius = 8.5
		PropKind.IRON_TORC:
			projectile_type = ProjectileType.SPINNING_DISC
			distraction_radius = 9.0
		PropKind.BRASS_KEY:
			projectile_type = ProjectileType.RINGING_DECOY
			distraction_radius = 11.5


func _apply_projectile_physics_material() -> void:
	var pm := PhysicsMaterial.new()
	if projectile_type == ProjectileType.RINGING_DECOY:
		pm.bounce = 0.68 # Skips & ricochets around stone corners to ring loudly!
		pm.friction = 0.35
		_max_clatters = 2
	elif projectile_type == ProjectileType.SPINNING_DISC:
		pm.bounce = 0.42
		pm.friction = 0.40
		_max_clatters = 2
	else:
		pm.bounce = 0.18
		pm.friction = 0.65
		_max_clatters = 1
	physics_material_override = pm


func get_projectile_type_label() -> String:
	match projectile_type:
		ProjectileType.BLUNT_HEAVY:
			return "HEAVY CRUSH"
		ProjectileType.SHARP_PIERCING:
			return "PIERCE"
		ProjectileType.RINGING_DECOY:
			return "DECOY RICOCHET"
		ProjectileType.SPINNING_DISC:
			return "SWEEP DISC"
	return "METAL"


func get_projectile_color() -> Color:
	match projectile_type:
		ProjectileType.BLUNT_HEAVY:
			return Color(1.0, 0.72, 0.22) # Heavy Brass Gold
		ProjectileType.SHARP_PIERCING:
			return Color(0.45, 0.96, 1.0) # Razor Cyan-Steel
		ProjectileType.RINGING_DECOY:
			return Color(0.95, 0.98, 0.55) # Bright Ringing Silver-Lemon
		ProjectileType.SPINNING_DISC:
			return Color(0.55, 1.0, 0.65) # Emerald Sweep
	return Color(1.0, 0.85, 0.35)


func compute_launch_profile(hero_mass: float, charge_fraction: float) -> Dictionary:
	## Computes exact ballistic speed based on how much BIGGER Mote is than this projectile!
	## Bigger hero_mass / item_mass -> dramatically faster muzzle velocity & flatter trajectory!
	var item_m: float = maxf(0.04, plate_weight_value)
	var ratio: float = maxf(0.25, hero_mass / item_m)
	# Smooth physical power law:
	#   ratio = 0.5  -> 0.78x (heavy lob)
	#   ratio = 1.0  -> 1.00x (baseline throw)
	#   ratio = 4.0  -> 1.62x (fast cannon)
	#   ratio = 15.0 -> 2.55x (supersonic rail-slime!)
	var scale_mult: float = clampf(pow(ratio, 0.35), 0.55, 2.75)

	var type_speed_bonus: float = 1.0
	match projectile_type:
		ProjectileType.SHARP_PIERCING:
			type_speed_bonus = 1.24 # Aerodynamic needle/blade flies fastest!
		ProjectileType.RINGING_DECOY:
			type_speed_bonus = 1.12
		ProjectileType.SPINNING_DISC:
			type_speed_bonus = 0.96
		ProjectileType.BLUNT_HEAVY:
			type_speed_bonus = 0.84 # Heavier punch, slightly slower arc!

	var base_spd: float = lerpf(5.8, 14.2, clampf(charge_fraction, 0.0, 1.0))
	var final_spd: float = clampf(base_spd * scale_mult * type_speed_bonus, 4.0, 38.0)
	var is_supersonic: bool = final_spd >= 18.0
	return {
		"speed": final_spd,
		"mass_ratio": ratio,
		"scale_mult": scale_mult,
		"is_supersonic": is_supersonic,
		"type_label": get_projectile_type_label(),
		"color": Color(1.0, 0.42, 0.16) if is_supersonic else get_projectile_color(),
	}


func _randomize_belly_motion() -> void:
	if belly_slot_offset == Vector3.ZERO:
		belly_slot_offset = Vector3(
			randf_range(-0.62, 0.62),
			randf_range(-0.40, 0.40),
			randf_range(-0.62, 0.62)
		)
		belly_spin = Vector3(
			randf_range(-0.9, 0.9),
			randf_range(-1.1, 1.1),
			randf_range(-0.8, 0.8)
		)
		belly_phase = randf_range(0.0, TAU)


func can_be_carried_by(hero_mass: float) -> bool:
	return hero_mass + 0.002 >= min_hero_mass_to_carry


func is_pickup_ready() -> bool:
	return state == RemnantState.DROPPED_IN_WORLD and _re_engulf_cooldown <= 0.0


func pickup_into_belly() -> void:
	state = RemnantState.SUSPENDED_IN_BELLY
	held_intentionally = true
	hold_until_ejected = true
	time_in_belly = 0.0
	_is_launched_projectile = false
	_clatter_count = 0
	_hit_targets.clear()
	freeze = true
	collision_layer = 0
	collision_mask = 0
	if _prompt_label != null:
		_prompt_label.visible = false


func _physics_process(delta: float) -> void:
	if _re_engulf_cooldown > 0.0:
		_re_engulf_cooldown = maxf(0.0, _re_engulf_cooldown - delta)
	if _slime_sheen_timer > 0.0:
		_slime_sheen_timer = maxf(0.0, _slime_sheen_timer - delta)
	if _clatter_cooldown > 0.0:
		_clatter_cooldown = maxf(0.0, _clatter_cooldown - delta)

	if _is_launched_projectile:
		_launch_flight_timer += delta
		_check_projectile_proximity_hits()
		if _launch_flight_timer > 3.5 or (linear_velocity.length() < 1.2 and _launch_flight_timer > 0.25):
			_is_launched_projectile = false

	_update_prompt_label()


func tick_in_belly(delta: float, belly_center: Vector3, hero_basis: Basis, dims: Vector3) -> void:
	time_in_belly += delta
	belly_phase += delta * 1.4
	var local_slot := Vector3(
		belly_slot_offset.x * dims.x * 0.28 + sin(belly_phase * 0.9) * dims.x * 0.04,
		belly_slot_offset.y * dims.y * 0.24 + cos(belly_phase * 1.1) * dims.y * 0.04,
		belly_slot_offset.z * dims.z * 0.28 + sin(belly_phase * 0.8) * dims.z * 0.04
	)
	var target_pos: Vector3 = belly_center + hero_basis * local_slot
	global_position = global_position.lerp(target_pos, 1.0 - exp(-8.5 * delta))
	rotate_x(belly_spin.x * delta)
	rotate_y(belly_spin.y * delta)
	rotate_z(belly_spin.z * delta)


func expel_to_world(exit_pos: Vector3, eject_impulse: Vector3, launched: bool = false, from_stealth: bool = false) -> void:
	state = RemnantState.DROPPED_IN_WORLD
	_re_engulf_cooldown = 0.85 if not launched else 1.1
	_slime_sheen_timer = 4.5
	_is_launched_projectile = launched
	_launch_flight_timer = 0.0
	_clatter_count = 0
	_clatter_cooldown = 0.0
	_hit_targets.clear()
	_launched_from_stealth = from_stealth
	_launch_initial_speed = eject_impulse.length() / maxf(0.05, mass)
	# Supersonic SHARP_PIERCING projectiles can pierce cleanly through up to 2 targets!
	_pierce_hits_remaining = 2 if (launched and projectile_type == ProjectileType.SHARP_PIERCING and _launch_initial_speed >= 18.0) else (2 if (launched and projectile_type == ProjectileType.SPINNING_DISC) else 1)

	global_position = exit_pos
	collision_layer = 4
	collision_mask = 5
	freeze = false
	linear_velocity = Vector3.ZERO
	if projectile_type == ProjectileType.SPINNING_DISC and launched:
		angular_velocity = Vector3(0.0, 22.0, 0.0) # High-RPM Frisbee / Chakram spin!
	else:
		angular_velocity = Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))
	apply_central_impulse(eject_impulse)


func _check_projectile_proximity_hits() -> void:
	var spd: float = linear_velocity.length()
	if spd < 3.5:
		return

	var sweep_bonus: float = 0.28 if projectile_type == ProjectileType.SPINNING_DISC else 0.0
	var hit_rad: float = approx_radius + 0.42 + sweep_bonus

	# 1. Check combat hits against all edible creatures (SewerPrey & DissolvablePrey!)
	for node in get_tree().get_nodes_in_group("edible"):
		var prey := node as Node3D
		if prey == null or not is_instance_valid(prey):
			continue
		if _hit_targets.has(prey.get_instance_id()):
			continue
		if prey is RigidBody3D and (prey as RigidBody3D).freeze:
			continue
		if global_position.distance_to(prey.global_position) <= hit_rad:
			_apply_typed_combat_impact(prey, spd)
			_hit_targets.append(prey.get_instance_id())
			_pierce_hits_remaining -= 1
			if _pierce_hits_remaining <= 0:
				_is_launched_projectile = false
				return
			elif projectile_type == ProjectileType.SHARP_PIERCING:
				# Retain 78% velocity when piercing cleanly through first enemy!
				linear_velocity *= 0.78

	# 2. Check remote-triggering Tentacle Valves with an aimed shot!
	for node in get_tree().get_nodes_in_group("tentacle_interactive"):
		var valve := node as Node3D
		if valve != null and is_instance_valid(valve) and global_position.distance_to(valve.global_position) <= approx_radius + 0.55:
			if valve.has_method("on_tentacle_pull"):
				var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
				valve.on_tentacle_pull(hero)
				_is_launched_projectile = false
				return


func _apply_typed_combat_impact(prey: Node3D, impact_speed: float) -> void:
	## Computes real physics-driven combat consequences from (item_mass, impact_speed, projectile_type)!
	var item_m: float = maxf(0.06, plate_weight_value)
	var ke: float = 0.5 * item_m * impact_speed * impact_speed
	var is_supersonic: bool = impact_speed >= 18.0

	var stun_dur: float = 1.4
	var organic_dmg: float = 10.0
	var knock_mult: float = 1.0
	var armor_crushed: bool = false

	match projectile_type:
		ProjectileType.BLUNT_HEAVY:
			# Crushing impact: massive stun, armor shatter, huge knockback!
			stun_dur = clampf(1.8 + impact_speed * 0.14, 1.8, 5.2)
			organic_dmg = clampf(12.0 + ke * 0.42, 12.0, 95.0)
			knock_mult = 1.85
			armor_crushed = impact_speed >= 6.0

		ProjectileType.SHARP_PIERCING:
			# Razor flechette/sword: lethal organic flesh damage (pre-softens for instant dissolve!)
			stun_dur = clampf(1.2 + impact_speed * 0.08, 1.2, 3.2)
			organic_dmg = clampf(22.0 + ke * 1.15, 22.0, 180.0)
			knock_mult = 0.75
			armor_crushed = is_supersonic # Supersonic piercing punches straight through chitin!

		ProjectileType.RINGING_DECOY:
			# Light stun, loud disorienting clank that pulls nearby foes!
			stun_dur = clampf(1.4 + impact_speed * 0.07, 1.4, 2.8)
			organic_dmg = clampf(6.0 + ke * 0.25, 6.0, 45.0)
			knock_mult = 0.55
			armor_crushed = false

		ProjectileType.SPINNING_DISC:
			# Broad sweeping knockdown: interrupts lunges & bowls creatures sideways!
			stun_dur = clampf(2.0 + impact_speed * 0.11, 2.0, 4.4)
			organic_dmg = clampf(16.0 + ke * 0.55, 16.0, 110.0)
			knock_mult = 1.65
			armor_crushed = impact_speed >= 7.5

	if prey.has_method("apply_projectile_hit"):
		prey.apply_projectile_hit(organic_dmg, stun_dur, armor_crushed, is_supersonic, _launched_from_stealth, get_projectile_type_label())
	else:
		if prey.has_method("apply_combat_stun"):
			prey.apply_combat_stun(stun_dur, _launched_from_stealth)
		if prey.has_method("apply_tentacle_whap"):
			prey.apply_tentacle_whap(organic_dmg)

	if prey is RigidBody3D:
		var push_dir: Vector3 = (linear_velocity.normalized() + Vector3.UP * 0.24).normalized()
		(prey as RigidBody3D).apply_central_impulse(push_dir * clampf(item_m * impact_speed * 0.9 * knock_mult, 1.2, 14.0))

	var pname: String = String(prey.get("display_name")) if "display_name" in prey else prey.name
	projectile_combat_hit.emit(remnant_name, pname, get_projectile_type_label(), impact_speed, is_supersonic)

	var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if hero != null and hero.has_method("play_sfx"):
		hero.play_sfx("shatter" if is_supersonic else "stun")
	_emit_clatter_distraction()


func _on_body_entered(body: Node) -> void:
	if state != RemnantState.DROPPED_IN_WORLD:
		return
	var spd: float = linear_velocity.length()

	# High-energy BLUNT_HEAVY or SPINNING_DISC shots can smash rotted barricades from afar!
	if _is_launched_projectile and body != null and body.has_method("on_slingshot_impact"):
		var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		var bonus: float = 3.2 if projectile_type == ProjectileType.BLUNT_HEAVY else (2.4 if projectile_type == ProjectileType.SPINNING_DISC else 1.4)
		body.on_slingshot_impact(hero, spd * 1.15, plate_weight_value * bonus)

	# Audible metallic CLANK distraction on hard landing (RINGING_DECOY pings twice across bounces!)
	if _is_launched_projectile and _clatter_count < _max_clatters and _clatter_cooldown <= 0.0 and spd >= 2.4:
		_emit_clatter_distraction()


func _emit_clatter_distraction() -> void:
	if _clatter_count >= _max_clatters:
		return
	_clatter_count += 1
	_clatter_cooldown = 0.30
	var eff_radius: float = distraction_radius * (1.25 if _launch_initial_speed >= 18.0 else 1.0)
	clatter_distraction.emit(global_position, eff_radius)
	var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if hero != null and hero.has_method("play_sfx"):
		hero.play_sfx("clink")
	for node in get_tree().get_nodes_in_group("sewer_prey"):
		if node != null and is_instance_valid(node) and node.has_method("hear_distraction_sound"):
			node.hear_distraction_sound(global_position, eff_radius)


func _build_prompt_label() -> void:
	_prompt_label = Label3D.new()
	_prompt_label.name = "PickupPrompt"
	_prompt_label.position = Vector3(0.0, approx_radius + 0.34, 0.0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.font_size = 18
	_prompt_label.visible = false
	add_child(_prompt_label)


func _update_prompt_label() -> void:
	if _prompt_label == null:
		return
	if state != RemnantState.DROPPED_IN_WORLD or current_lod_band != ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL:
		_prompt_label.visible = false
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if hero == null or not is_instance_valid(hero):
		_prompt_label.visible = false
		return
	var dist: float = global_position.distance_to(hero.global_position)
	if dist > 2.2:
		_prompt_label.visible = false
		return

	var hero_mass: float = float(hero.growth.current_mass) if ("growth" in hero and hero.growth != null) else 0.5
	var is_gp: bool = bool(hero.get("using_gamepad")) if "using_gamepad" in hero else false
	var btn_tag: String = "[D-Pad Down / X]" if is_gp else "[Tab/MMB]"
	_prompt_label.visible = true
	if can_be_carried_by(hero_mass):
		var prof: Dictionary = compute_launch_profile(hero_mass, 1.0)
		_prompt_label.text = "%s %s [%s]\n%.2f kg • Max Hurl: %.0f m/s" % [
			btn_tag, remnant_name, String(prof["type_label"]), plate_weight_value, float(prof["speed"])
		]
		_prompt_label.modulate = get_projectile_color()
	else:
		_prompt_label.text = "%s [%s] — Grow to %.2f kg to Carry" % [remnant_name, get_projectile_type_label(), min_hero_mass_to_carry]
		_prompt_label.modulate = Color(1.0, 0.65, 0.30)


func _build_authored_prop_visuals() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "RemnantMesh"
	var col := CollisionShape3D.new()
	var mat := StandardMaterial3D.new()
	mat.metallic = 0.88
	mat.roughness = 0.28

	match prop_kind:
		PropKind.IRON_NAIL:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.012
			cyl.bottom_radius = 0.068
			cyl.height = 0.19
			cyl.radial_segments = 4 # Forged square nail!
			mi.mesh = cyl
			mat.albedo_color = Color(0.76, 0.86, 0.92)
			mat.emission_enabled = true
			mat.emission = Color(0.28, 0.68, 0.82)
			mat.emission_energy_multiplier = 0.42
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.14, 0.19, 0.14)
			col.shape = bs
			approx_radius = 0.09
			mass = 0.55

		PropKind.BRASS_WEIGHT:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.16
			cyl.bottom_radius = 0.20
			cyl.height = 0.26
			cyl.radial_segments = 14
			mi.mesh = cyl
			mat.albedo_color = Color(0.92, 0.70, 0.22)
			mat.emission_enabled = true
			mat.emission = Color(0.65, 0.45, 0.10)
			mat.emission_energy_multiplier = 0.42
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.36, 0.26, 0.36)
			col.shape = bs
			approx_radius = 0.19
			mass = 1.65

		PropKind.IRON_TORC:
			var tor := TorusMesh.new()
			tor.inner_radius = 0.11
			tor.outer_radius = 0.22
			tor.rings = 16
			tor.ring_segments = 10
			mi.mesh = tor
			mat.albedo_color = Color(0.46, 0.58, 0.54)
			mat.emission_enabled = true
			mat.emission = Color(0.25, 0.62, 0.48)
			mat.emission_energy_multiplier = 0.40
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.42, 0.14, 0.42)
			col.shape = bs
			approx_radius = 0.20
			mass = 1.45

		_:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.14, 0.32)
			mi.mesh = bm
			mat.albedo_color = Color(0.94, 0.78, 0.28)
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.22, 0.14, 0.32)
			col.shape = bs
			approx_radius = 0.15
			mass = 0.9

	mi.material_override = mat
	add_child(mi)
	add_child(col)
