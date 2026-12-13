class_name BlobTentacleController
extends Node3D
## Procedural multi-tentacle controller for Mote.
## Implements the four-phase tentacle lifecycle from the original Unity design:
##   SPAWN -> READY -> SMACK -> DESPAWN
## Tentacles sprout seamlessly from the nearest face of the cube, whip toward targets
## (or straight ahead on manual smack), impart whap impulse, and scale reach with growth!

signal tentacle_smacked(target: Node3D)

const TENTACLE_SCENE: PackedScene = preload("res://assets/models/mote_tentacle.glb")
const TENTACLE_SHADER: Shader = preload("res://shaders/slime_tentacle.gdshader")

var stats: BlobStatsResource
var growth_controller: BlobGrowthController
var hero_body: CharacterBody3D

var _cooldown_timer: float = 0.0
var _active_tentacles: Array[Dictionary] = []
var _shared_material: ShaderMaterial


func initialize(
	p_stats: BlobStatsResource,
	p_growth: BlobGrowthController,
	p_hero: CharacterBody3D
) -> void:
	stats = p_stats
	growth_controller = p_growth
	hero_body = p_hero

	_shared_material = ShaderMaterial.new()
	_shared_material.shader = TENTACLE_SHADER


func update_palette(jelly_tint: Color, rim_glow: Color) -> void:
	if _shared_material != null:
		_shared_material.set_shader_parameter("slime_color", jelly_tint)
		_shared_material.set_shader_parameter("vein_color", rim_glow)


func get_reach() -> float:
	var base := maxf(1.05, growth_controller.get_natural_cube_side() * stats.tentacle_reach_factor)
	return base * (1.35 if growth_controller.rank_of(&"reach") > 0 else 1.0)


func trigger_smack(dims: Vector3, aim: Vector3 = Vector3.ZERO) -> bool:
	if stats == null or growth_controller == null or hero_body == null:
		return false
	var reach := get_reach()
	var origin := hero_body.global_position + Vector3.UP * (dims.y * 0.55)
	if aim.is_zero_approx():
		aim = -hero_body.global_transform.basis.z
	var claimed: Array[Node3D] = []
	for active in _active_tentacles:
		if is_instance_valid(active["target"]) and not active["hit_fired"]:
			claimed.append(active["target"])
	var target := _find_best_target(reach, origin, aim.normalized(), claimed)
	# Once engaged, sample the tumbler on the input frame, not after the whip animation.
	if target is LockableSewerDoor and target.state == LockableSewerDoor.DoorState.PICKING_ACTIVE:
		target.attempt_lockpick_pin(hero_body)
		return true
	if _cooldown_timer > 0.0 or _active_tentacles.size() >= growth_controller.get_max_tentacles():
		return false

	_cooldown_timer = stats.tentacle_cooldown
	var slots := growth_controller.get_max_tentacles() - _active_tentacles.size()
	if target == null:
		# Open space shows the full fan, even when there is nothing in reach.
		for i in range(slots):
			var spread := (float(i) - float(slots - 1) * 0.5) * 0.34
			_spawn_tentacle(origin + aim.normalized().rotated(Vector3.UP, spread) * reach, null, reach)
		return true

	# Interacting with a door, valve or cargo is deliberate. Only prey start a volley.
	_spawn_tentacle(target.global_position, target, reach)
	if target.is_in_group("edible"):
		claimed.append(target)
		for i in range(1, slots):
			var extra := _find_best_target(reach, origin, aim.normalized(), claimed, true)
			if extra == null:
				break
			claimed.append(extra)
			_spawn_tentacle(extra.global_position, extra, reach)
	return true


func tick_tentacles(delta: float, dims: Vector3) -> void:
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

	for i in range(_active_tentacles.size() - 1, -1, -1):
		var t: Dictionary = _active_tentacles[i]
		var node: Node3D = t["node"]
		if not is_instance_valid(node):
			_active_tentacles.remove_at(i)
			continue

		t["age"] = float(t["age"]) + delta
		var age: float = float(t["age"])
		var target: Node3D = t["target"] as Node3D if is_instance_valid(t["target"]) else null
		var base_thickness: float = clampf(minf(dims.x, dims.y) * 0.54, 0.14, 1.35)

		# Re-anchor smoothly to Mote's current face as Mote moves or morphs
		var local_anchor: Vector3 = t["local_anchor"]
		node.position = Vector3(
			local_anchor.x * dims.x * 0.39,
			clampf(local_anchor.y, 0.25, 0.85) * dims.y,
			local_anchor.z * dims.z * 0.39
		)

		# 4-phase coil-grab animation curve:
		#   0.00..0.14s: SPAWN (shoot out to target exterior)
		#   0.14..0.30s: COIL-WRAP (wrap 300 deg around target torso instead of poking through!)
		#   0.30..0.46s: YANK (pull wrapped prey straight toward Mote's belly!)
		#   0.46..0.68s: DESPAWN (uncoil & retract smoothly back into cube)
		var ext: float = 1.0
		var whip_yaw: float = 0.0
		var wrap_w: float = 0.0

		if age < 0.14:
			var p: float = age / 0.14
			ext = ease(p, 0.4) * 0.92
			whip_yaw = lerpf(-0.18, 0.0, p)
			wrap_w = 0.0
		elif age < 0.30:
			var p: float = (age - 0.14) / 0.16
			ext = lerpf(0.92, 1.0, p)
			whip_yaw = 0.0
			wrap_w = ease(p, 0.5)
		elif age < 0.46:
			var p: float = (age - 0.30) / 0.16
			ext = lerpf(1.0, 0.28, ease(p, 0.6))
			whip_yaw = 0.0
			wrap_w = lerpf(1.0, 0.65, p)
			if not bool(t["hit_fired"]) and p >= 0.15:
				t["hit_fired"] = true
				if t.has("on_contact"):
					if target != null:
						t["on_contact"].call(target)
				else:
					_apply_smack_hit(t)
		elif age < 0.68:
			var p: float = (age - 0.46) / 0.22
			ext = lerpf(0.28, 0.02, ease(p, 1.8))
			wrap_w = lerpf(0.65, 0.0, p)
		else:
			node.queue_free()
			_active_tentacles.remove_at(i)
			continue

		# Track a moving fly until contact. Assigning basis after scale would erase reach.
		if target != null and not bool(t["hit_fired"]):
			t["aim_point"] = target.global_position
		var direction: Vector3 = to_local(t["aim_point"]) - node.position
		var length: float = clampf(direction.length(), 0.05, float(t["reach"]) * 1.35)
		if direction.length_squared() < 0.0001:
			direction = Vector3.FORWARD
		var up := Vector3.RIGHT if absf(direction.normalized().y) > 0.99 else Vector3.UP
		node.basis = Basis.looking_at(direction, up) * Basis(Vector3.UP, whip_yaw)
		node.scale = Vector3(base_thickness, base_thickness, maxf(0.025, length * ext))
		var material: ShaderMaterial = t["material"]
		material.set_shader_parameter("wrap_amount", wrap_w if target != null else 0.0)
		if target != null:
			var radius: float = 0.52 * base_thickness
			if target is SewerPrey:
				radius = target.get_characteristic_size() * 0.48
			elif target is NonOrganicRemnant:
				radius = target.approx_radius
			elif target is EdibleMorsel:
				radius = target.morsel_radius
			material.set_shader_parameter("wrap_radius", clampf(radius / base_thickness, 0.28, 1.35))


# Course targets use local lock coordinates and have no physics bodies.
func cast_at(point: Vector3, target: Node3D, reach: float, on_contact: Callable) -> void:
	_spawn_tentacle(point, target, reach)
	_active_tentacles.back()["on_contact"] = on_contact


func _spawn_tentacle(aim_point: Vector3, target: Node3D, reach: float) -> void:
	var inst: Node3D = TENTACLE_SCENE.instantiate() as Node3D
	add_child(inst)

	# Simultaneous whips are at different points on the coil curve.
	var material := _shared_material.duplicate() as ShaderMaterial
	material.set_shader_parameter("whip_phase", float(_active_tentacles.size()) * 1.25)
	if inst is MeshInstance3D:
		inst.material_override = material
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_override = material

	var local_aim: Vector3 = to_local(aim_point)
	var horiz := Vector3(local_aim.x, 0.0, local_aim.z)
	var local_anchor := Vector3(0.0, 0.55, -1.0)
	if horiz.length_squared() > 0.001:
		var dir_h: Vector3 = horiz.normalized()
		# Pick the nearest cube face anchor
		if absf(dir_h.x) > absf(dir_h.z):
			local_anchor = Vector3(signf(dir_h.x), 0.55, dir_h.z * 0.75)
		else:
			local_anchor = Vector3(dir_h.x * 0.75, 0.55, signf(dir_h.z))

	_active_tentacles.append({
		"node": inst,
		"local_anchor": local_anchor,
		"material": material,
		"reach": reach,
		"target": target,
		"aim_point": aim_point,
		"age": 0.0,
		"hit_fired": false,
	})


func _apply_smack_hit(t: Dictionary) -> void:
	if not is_instance_valid(t["target"]):
		return
	var target := t["target"] as Node3D
	if target is RigidBody3D and target.freeze:
		return

	var max_r: float = get_reach() * 1.35
	var origin := to_global(t["node"].position)
	if origin.distance_to(target.global_position) > max_r or not _can_reach(origin, target):
		return

	# Interactive puzzle mechanisms (e.g., SewerValveLever behind jail bars!)
	if target.has_method("on_tentacle_pull"):
		target.on_tentacle_pull(hero_body)
		tentacle_smacked.emit(target)
		return

	# Remote Non-Organic Grab: Tentacle scoops loose carryable metal props right into Mote's belly!
	if target is NonOrganicRemnant:
		var rem := target as NonOrganicRemnant
		if rem.is_pickup_ready() and rem.can_be_carried_by(growth_controller.current_mass):
			if "digestion" in hero_body and hero_body.digestion != null:
				if hero_body.digestion.absorb_remnant(rem) != null:
					if hero_body.has_method("play_sfx"):
						hero_body.play_sfx("absorb")
					tentacle_smacked.emit(target)
					return
		elif rem.is_pickup_ready() and "digestion" in hero_body and hero_body.digestion != null:
			hero_body.digestion.remnant_pickup_blocked.emit(rem.min_hero_mass_to_carry, rem.remnant_name)
		return

	# Pull & whap creature toward Mote (scales gently by hero mass so tiny Mote can't fling a giant Rat!)
	var hero_mass: float = growth_controller.current_mass
	var is_stealthed: bool = bool(hero_body.get("is_stealthed")) if "is_stealthed" in hero_body else false
	var can_pull: bool = true
	if target is SewerPrey:
		can_pull = target.within_mass_limit(hero_mass)
	elif target.has_method("can_be_engulfed_by"):
		can_pull = target.can_be_engulfed_by(hero_mass)
	if not can_pull:
		return

	if target is RigidBody3D:
		var rb := target as RigidBody3D
		var pull_velocity := ((hero_body.global_position + Vector3.UP * 0.12) - rb.global_position) * 6.0
		pull_velocity = pull_velocity.limit_length(stats.tentacle_whap_impulse)
		rb.apply_central_impulse((pull_velocity - rb.linear_velocity) * rb.mass)

	if target.has_method("apply_combat_stun"):
		target.apply_combat_stun(2.6 if is_stealthed else 1.8, is_stealthed)
	if target.has_method("apply_tentacle_whap"):
		target.apply_tentacle_whap(stats.tentacle_damage * (1.8 if is_stealthed else 1.0))
	tentacle_smacked.emit(target)


func _can_reach(origin: Vector3, target: Node3D) -> bool:
	# Valves are intentionally operable through grates, doors contain their own solid panel.
	if target.has_method("on_tentacle_pull"):
		return true
	var query := PhysicsRayQueryParameters3D.create(origin, target.global_position, 1, [hero_body.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _find_best_target(reach: float, origin: Vector3, aim: Vector3, claimed: Array[Node3D], prey_only: bool = false) -> Node3D:
	var best: Node3D = null
	var best_score: float = INF
	for group in ["tentacle_interactive", "edible", "non_organic_remnant"]:
		if prey_only and group != "edible":
			continue
		for node in get_tree().get_nodes_in_group(group):
			var target := node as Node3D
			if target == null or target.is_queued_for_deletion() or claimed.has(target):
				continue
			if target is RigidBody3D and target.freeze:
				continue
			if target.has_method("is_interactable") and not target.is_interactable():
				continue
			if target is NonOrganicRemnant and not target.is_pickup_ready():
				continue
			if target is SewerPrey:
				if not target.within_mass_limit(growth_controller.current_mass):
					continue
			elif target.has_method("can_be_engulfed_by") and not target.can_be_engulfed_by(growth_controller.current_mass):
				continue
			var offset := target.global_position - origin
			if offset.length_squared() > reach * reach:
				continue
			if target is LockableSewerDoor and target.state == LockableSewerDoor.DoorState.PICKING_ACTIVE:
				return target
			# Steer toward the intended target, keeping close sideways catches possible.
			var score := offset.length() / reach - aim.dot(offset.normalized()) * 0.66
			if target is NonOrganicRemnant and not target.can_be_carried_by(growth_controller.current_mass):
				score += 2.5
			if score < best_score and _can_reach(origin, target):
				best_score = score
				best = target
	return best
