class_name BlobDigestionController
extends Node
## Handles Mote's gruesome slow organic dissolution AND non-organic remnant shedding:
##   1. Touching edible victims get sucked smoothly into Mote's translucent belly.
##   2. Organic flesh dissolves slowly & gruesomely (blistering, acid-foam holes,
##      twitching, rising fizz bubbles, revealing inner bones) while feeding Mote's mass.
##   3. Non-organic gear (helmets, swords, shields, spiked collars, etc.) NEVER dissolves:
##      it detaches cleanly, tumbles visibly inside Mote's belly, and is left behind on
##      the dungeon floor as physical clutter (naturally trailing behind after carry time,
##      squeezed out when Mote compresses thin through cracks, or manually purged with X!).

signal prey_engulfed(prey: Node3D)
signal prey_digested(nutrition_mass: float)
signal remnant_detached(remnant: NonOrganicRemnant)
signal remnant_left_behind(remnant: NonOrganicRemnant)
signal remnant_picked_up(remnant: NonOrganicRemnant)
signal remnant_pickup_blocked(required_mass: float, item_name: String)
signal remnant_launched(remnant: NonOrganicRemnant, launch_speed: float, profile: Dictionary)
signal projectile_hit_enemy(item_name: String, target_name: String, ptype_label: String, impact_speed: float, was_supersonic: bool)

var stats: BlobStatsResource
var growth_controller: BlobGrowthController
var stomach_area: Area3D
var stomach_shape: BoxShape3D
var hero_body: Node3D

## Active organic victims dissolving inside Mote's belly:
##   Node3D -> { "offset": Vector3, "spin": Vector3, "phase": float }
var engulfed_prey: Dictionary = {}
## Edible targets currently touching outer membrane
var touching_prey: Array[Node3D] = []
## Detached indigestible non-organic relics floating inside Mote before being left behind
var suspended_remnants: Array[NonOrganicRemnant] = []
var total_remnants_left_behind: int = 0

## 0..1 visual pulse sent to gelatinous_membrane.gdshader while actively dissolving organics
var digest_pulse_strength: float = 0.0


func initialize(
	p_stats: BlobStatsResource,
	p_growth: BlobGrowthController,
	p_area: Area3D,
	p_hero: Node3D
) -> void:
	stats = p_stats
	growth_controller = p_growth
	stomach_area = p_area
	hero_body = p_hero

	if stomach_area != null:
		var col: CollisionShape3D = stomach_area.get_node_or_null("StomachShape") as CollisionShape3D
		if col != null and col.shape is BoxShape3D:
			stomach_shape = col.shape as BoxShape3D
		stomach_area.body_entered.connect(_on_stomach_body_entered)
		stomach_area.body_exited.connect(_on_stomach_body_exited)


func sync_stomach_bounds(dims: Vector3) -> void:
	if stomach_area == null or stomach_shape == null:
		return
	stomach_shape.size = dims * 1.08
	stomach_area.position = Vector3(0.0, dims.y * 0.5, 0.0)


func tick_digestion(delta: float, dims: Vector3) -> void:
	if stats == null or hero_body == null:
		return

	var belly_center: Vector3 = hero_body.global_position + Vector3.UP * (dims.y * 0.5)
	var is_digesting: bool = not engulfed_prey.is_empty()

	var pulse_target: float = 1.0 if is_digesting else 0.0
	digest_pulse_strength = lerpf(digest_pulse_strength, pulse_target, 1.0 - exp(-5.0 * delta))

	# 1. Suction pull on touching organic prey
	for i in range(touching_prey.size() - 1, -1, -1):
		var target: Node3D = touching_prey[i]
		if not is_instance_valid(target):
			touching_prey.remove_at(i)
			continue
		if engulfed_prey.has(target):
			continue

		if target is RigidBody3D:
			var rb := target as RigidBody3D
			var hero_mass: float = growth_controller.current_mass if growth_controller != null else 1.0
			if target.has_method("can_be_engulfed_by") and not target.can_be_engulfed_by(hero_mass):
				if target.has_method("on_engulf_blocked"):
					target.on_engulf_blocked(hero_mass, belly_center)
				continue

			var to_center: Vector3 = belly_center - rb.global_position
			var dist: float = to_center.length()
			if dist > 0.01:
				rb.apply_central_force((to_center / dist) * stats.engulf_pull_strength * rb.mass)
				rb.linear_damp = 4.5
				rb.angular_damp = 4.5

			var prey_mass: float = float(target.get("nutrition_mass")) if "nutrition_mass" in target else 1.0
			var can_engulf: bool = (dist < maxf(dims.x, dims.z) * 0.78) or (hero_mass >= prey_mass * 0.5)
			if can_engulf and dist < maxf(0.32, dims.length() * 0.72):
				_engulf_target(target)

	# 2. Slowly & gruesomely dissolve engulfed organic victims inside Mote's belly
	var finished: Array[Node3D] = []
	for target in engulfed_prey.keys():
		if not is_instance_valid(target):
			finished.append(target)
			continue

		var info: Dictionary = engulfed_prey[target]
		info["phase"] = float(info["phase"]) + delta * 1.65
		var phase: float = float(info["phase"])

		var rel_offset: Vector3 = info["offset"]
		var local_bob := Vector3(
			rel_offset.x * dims.x * 0.22 + sin(phase * 1.1) * dims.x * 0.04,
			rel_offset.y * dims.y * 0.18 + cos(phase * 1.3) * dims.y * 0.05,
			rel_offset.z * dims.z * 0.22 + sin(phase * 0.85) * dims.z * 0.04
		)
		var world_slot: Vector3 = belly_center + hero_body.global_transform.basis * local_bob
		target.global_position = target.global_position.lerp(world_slot, 1.0 - exp(-8.5 * delta))

		var spin: Vector3 = info["spin"]
		target.rotate_x(spin.x * delta)
		target.rotate_y(spin.y * delta)
		target.rotate_z(spin.z * delta)

		if target.has_method("apply_acid_digestion"):
			var digested_mass: float = target.apply_acid_digestion(stats.digest_dps * delta)
			if digested_mass > 0.0 and growth_controller != null:
				growth_controller.add_mass(digested_mass * stats.nutrition_to_mass_ratio)
			if target.has_method("is_fully_digested") and target.is_fully_digested():
				var bonus: float = float(target.get("nutrition_mass")) * 0.10 if "nutrition_mass" in target else 0.1
				if growth_controller != null:
					growth_controller.record_prey_digested(bonus)
				prey_digested.emit(bonus)
				finished.append(target)
				target.queue_free()

	for dead in finished:
		engulfed_prey.erase(dead)
		touching_prey.erase(dead)

	# 3. Tumble suspended non-organic remnants & shed them behind Mote onto the floor!
	var min_cross_section: float = minf(dims.x, dims.y)
	for i in range(suspended_remnants.size() - 1, -1, -1):
		var rem: NonOrganicRemnant = suspended_remnants[i]
		if not is_instance_valid(rem):
			suspended_remnants.remove_at(i)
			continue

		rem.tick_in_belly(delta, belly_center, hero_body.global_transform.basis, dims)

		# Shed/leave behind if:
		#  (a) Detached prey clutter carried past non_organic_carry_seconds (intentionally picked-up
		#      or hold_until_ejected props stay inside Mote until YOU eject them at will!), OR
		#  (b) Belly exceeds max_belly_remnants, OR
		#  (c) Mote squeezes razor-thin / flat so rigid metal relics pop out behind!
		var squeezed_out: bool = stats.squeeze_expels_non_organics and (min_cross_section < rem.approx_radius * 1.85)
		var timed_out: bool = (not rem.hold_until_ejected) and (not rem.held_intentionally) and (stats.non_organic_carry_seconds > 0.0) and (rem.time_in_belly >= stats.non_organic_carry_seconds)
		var over_capacity: bool = suspended_remnants.size() > stats.max_belly_remnants

		if squeezed_out or timed_out or over_capacity:
			_expel_remnant_at_index(i, dims, 2.2 if squeezed_out else 1.2)


func try_pickup_nearest_remnant(dims: Vector3) -> NonOrganicRemnant:
	## Picks up the nearest loose NonOrganicRemnant in the world into Mote's translucent belly!
	if hero_body == null or stats == null:
		return null
	if suspended_remnants.size() >= stats.max_belly_remnants:
		remnant_pickup_blocked.emit(0.0, "Belly Full (%d/%d) — Eject [X] first!" % [suspended_remnants.size(), stats.max_belly_remnants])
		return null

	var hero_mass: float = growth_controller.current_mass if growth_controller != null else 1.0
	var reach: float = maxf(1.15, dims.length() * 1.15)
	var origin: Vector3 = hero_body.global_position + Vector3.UP * (dims.y * 0.45)
	var best: NonOrganicRemnant = null
	var best_d: float = reach

	for node in hero_body.get_tree().get_nodes_in_group("non_organic_remnant"):
		var rem := node as NonOrganicRemnant
		if rem == null or not is_instance_valid(rem) or not rem.is_pickup_ready():
			continue
		var d: float = origin.distance_to(rem.global_position)
		if d < best_d:
			best_d = d
			best = rem

	if best == null:
		return null
	if not best.can_be_carried_by(hero_mass):
		remnant_pickup_blocked.emit(best.min_hero_mass_to_carry, best.remnant_name)
		return null

	return absorb_remnant(best)


func absorb_remnant(rem: NonOrganicRemnant) -> NonOrganicRemnant:
	if rem == null or not is_instance_valid(rem):
		return null
	if suspended_remnants.has(rem):
		return rem
	if stats != null and suspended_remnants.size() >= stats.max_belly_remnants:
		return null
	if not rem.projectile_combat_hit.is_connected(_on_remnant_combat_hit):
		rem.projectile_combat_hit.connect(_on_remnant_combat_hit)
	rem.pickup_into_belly()
	suspended_remnants.append(rem)
	remnant_picked_up.emit(rem)
	return rem


func peek_next_eject_remnant() -> NonOrganicRemnant:
	for i in range(suspended_remnants.size() - 1, -1, -1):
		if is_instance_valid(suspended_remnants[i]):
			return suspended_remnants[i]
	return null


func preview_eject_profile(charge_fraction: float) -> Dictionary:
	var rem: NonOrganicRemnant = peek_next_eject_remnant()
	if rem == null:
		return {}
	var hero_mass: float = growth_controller.current_mass if growth_controller != null else 1.0
	var prof: Dictionary = rem.compute_launch_profile(hero_mass, charge_fraction)
	prof["item_name"] = rem.remnant_name
	return prof


func get_eject_origin(dims: Vector3, aim_dir: Vector3, rem: NonOrganicRemnant) -> Vector3:
	var horizontal := Vector3(aim_dir.x, 0.0, aim_dir.z).normalized()
	if horizontal.is_zero_approx():
		horizontal = -hero_body.global_transform.basis.z
	var offset: float = dims.z * 0.56 + (rem.approx_radius if rem != null else 0.0) + 0.06
	return hero_body.global_position + Vector3.UP * maxf(0.22, dims.y * 0.52) + horizontal * offset


func eject_one_remnant(dims: Vector3, aim_dir: Vector3, charge_fraction: float, is_spit_launch: bool = false, from_stealth: bool = false) -> NonOrganicRemnant:
	## Ejects the most recently absorbed non-organic out Mote's FRONT face!
	## Low charge / Tap [X] = gentle drop/place (2.2 m/s).
	## Hold & Release [X] = scale-driven ballistic Slime-Spit Cannon (speed scales with hero_mass / item_mass!).
	if suspended_remnants.is_empty() or hero_body == null:
		return null
	var idx: int = suspended_remnants.size() - 1
	var rem: NonOrganicRemnant = suspended_remnants[idx]
	suspended_remnants.remove_at(idx)
	if not is_instance_valid(rem):
		return null
	if not rem.projectile_combat_hit.is_connected(_on_remnant_combat_hit):
		rem.projectile_combat_hit.connect(_on_remnant_combat_hit)

	var hero_mass: float = growth_controller.current_mass if growth_controller != null else 1.0
	var profile: Dictionary = rem.compute_launch_profile(hero_mass, charge_fraction)
	var launch_speed: float = float(profile["speed"]) if is_spit_launch else 2.2

	var dir: Vector3 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else -hero_body.global_transform.basis.z.normalized()
	var exit_pos: Vector3 = get_eject_origin(dims, dir, rem)
	var impulse: Vector3 = dir * launch_speed * rem.mass
	rem.expel_to_world(exit_pos, impulse, is_spit_launch, from_stealth)
	total_remnants_left_behind += 1
	remnant_left_behind.emit(rem)
	remnant_launched.emit(rem, launch_speed, profile)
	return rem


func _on_remnant_combat_hit(item_name: String, target_name: String, ptype_label: String, impact_speed: float, was_supersonic: bool) -> void:
	projectile_hit_enemy.emit(item_name, target_name, ptype_label, impact_speed, was_supersonic)


func get_carried_remnant_names() -> PackedStringArray:
	var names := PackedStringArray()
	for rem in suspended_remnants:
		if is_instance_valid(rem):
			names.append(rem.remnant_name)
	return names


func expel_all_remnants(dims: Vector3) -> int:
	var count: int = suspended_remnants.size()
	for i in range(suspended_remnants.size() - 1, -1, -1):
		_expel_remnant_at_index(i, dims, 3.0)
	return count


func get_engulfed_count() -> int:
	return engulfed_prey.size()


func get_carried_remnant_count() -> int:
	return suspended_remnants.size()


func _expel_remnant_at_index(idx: int, dims: Vector3, push_force: float) -> void:
	var rem: NonOrganicRemnant = suspended_remnants[idx]
	suspended_remnants.remove_at(idx)
	if not is_instance_valid(rem) or hero_body == null:
		return

	# Slide out the rear face of Mote onto the dungeon floor!
	var back_dir: Vector3 = hero_body.global_transform.basis.z.normalized()
	var side_jitter: Vector3 = hero_body.global_transform.basis.x * randf_range(-0.22, 0.22)
	var exit_pos: Vector3 = (
		hero_body.global_position
		+ Vector3.UP * maxf(0.24, dims.y * 0.35)
		+ back_dir * (dims.z * 0.56 + rem.approx_radius)
		+ side_jitter
	)
	var impulse: Vector3 = (back_dir * push_force + Vector3.UP * 1.1 + side_jitter * 2.0) * rem.mass
	rem.expel_to_world(exit_pos, impulse)
	total_remnants_left_behind += 1
	remnant_left_behind.emit(rem)


func _engulf_target(target: Node3D) -> void:
	if engulfed_prey.has(target):
		return
	if target is RigidBody3D:
		var rb := target as RigidBody3D
		rb.freeze = true
		rb.collision_layer = 0
		rb.collision_mask = 0
	if target.has_signal("non_organic_detached"):
		if not target.is_connected("non_organic_detached", _on_prey_non_organic_detached):
			target.connect("non_organic_detached", _on_prey_non_organic_detached)
	if target.has_method("on_engulfed"):
		target.on_engulfed()

	engulfed_prey[target] = {
		"offset": Vector3(randf_range(-0.55, 0.55), randf_range(-0.25, 0.35), randf_range(-0.55, 0.55)),
		"spin": Vector3(randf_range(-0.7, 0.7), randf_range(-0.9, 0.9), randf_range(-0.6, 0.6)),
		"phase": randf_range(0.0, TAU),
	}
	prey_engulfed.emit(target)


func _on_prey_non_organic_detached(remnant: NonOrganicRemnant) -> void:
	if hero_body == null or not is_instance_valid(remnant):
		return
	var world_root: Node = hero_body.get_tree().current_scene
	if world_root == null:
		world_root = hero_body.get_parent()
	world_root.add_child(remnant)
	suspended_remnants.append(remnant)
	remnant_detached.emit(remnant)


func _on_stomach_body_entered(body: Node3D) -> void:
	if body == hero_body or not body.is_in_group("edible"):
		return
	if not touching_prey.has(body):
		touching_prey.append(body)


func _on_stomach_body_exited(body: Node3D) -> void:
	if not engulfed_prey.has(body):
		touching_prey.erase(body)
		if body is RigidBody3D:
			var rb := body as RigidBody3D
			rb.linear_damp = 0.0
			rb.angular_damp = 0.0
