class_name LockableSewerDoor
extends Node3D
## Scale-Adaptive Locked Door (`tentacle_interactive` group):
##   - SMALL / STEALTH MOTE (hero_mass < rip_door_mass):
##       Use your Slime Tentacle [F / X] to pick the 3-pin brass lock SILENTLY!
##       First tentacle tap engages the keyhole; a glowing timing cursor sweeps smoothly across
##       the brass tumbler bar—tap [F / X] inside the emerald sweet-spot to set each pin (1/3 -> 3/3)!
##       Picking succeeds silently (preserves stealth!), drops the Brass Padlock as a carryable
##       NonOrganicRemnant, and swings the door smoothly open on its hinges!
##       (Missing a pin rattles the lock and makes a faint clink nearby predators can hear!)
##   - LARGE / MONSTER MOTE (hero_mass >= rip_door_mass):
##       No finesse needed—tap [F / X] (or Slingshot-slam) to VIOLENTLY RIP THE ENTIRE DOOR
##       OFF ITS HINGES! The detached iron door becomes a heavy flying RigidBody3D that bowls over
##       & stuns enemies behind it, pops the padlock loose, and triggers a loud 11m crash!

signal lock_pin_set(door_name: String, pins_set: int, pins_total: int)
signal lock_picked_open(door_name: String)
signal door_ripped_off_hinges(door_name: String)
signal lockpick_fumbled(door_name: String)

enum DoorState {
	LOCKED,
	PICKING_ACTIVE,
	UNLOCKED_SWINGING,
	RIPPED_OFF,
}

@export var door_name: String = "Locked Maintenance Door"
@export var door_size: Vector3 = Vector3(2.2, 2.5, 0.22)
@export var pins_required: int = 3
@export var rip_door_mass: float = 1.15
@export var swing_angle_deg: float = 96.0
@export var pick_sweep_speed: float = 1.55
@export var sweet_spot_half_width: float = 0.22

var state: DoorState = DoorState.LOCKED
var pins_set: int = 0

var _hinge_pivot: Node3D
var _door_body: StaticBody3D
var _door_col: CollisionShape3D
var _door_mesh: MeshInstance3D
var _lock_mesh: MeshInstance3D
var _lock_mat: StandardMaterial3D
var _prompt_label: Label3D
var _tumbler_bar_root: Node3D
var _cursor_mesh: MeshInstance3D
var _sweet_spot_mesh: MeshInstance3D

var _sweep_phase: float = 0.0
var _cursor_pos: float = 0.0 # -1.0 .. +1.0
var _sweet_center: float = 0.0 # -0.55 .. +0.55
var _swing_progress: float = 0.0
var _ripped_rb: RigidBody3D = null
var _dropped_padlock: NonOrganicRemnant = null


func _ready() -> void:
	add_to_group("tentacle_interactive")
	add_to_group("lockable_door")
	_build_door_assembly()
	_randomize_sweet_spot()


func _process(delta: float) -> void:
	match state:
		DoorState.PICKING_ACTIVE:
			_sweep_phase += delta * pick_sweep_speed * (1.0 + float(pins_set) * 0.18)
			_cursor_pos = sin(_sweep_phase * PI)
			if _cursor_mesh != null:
				_cursor_mesh.position.x = _cursor_pos * 0.52
			# Auto-cancel lockpicking if Mote wanders away
			var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
			if hero == null or hero.global_position.distance_to(global_position) > 3.6:
				state = DoorState.LOCKED
				if _tumbler_bar_root != null:
					_tumbler_bar_root.visible = false
		DoorState.UNLOCKED_SWINGING:
			if _swing_progress < 1.0:
				_swing_progress = minf(1.0, _swing_progress + delta * 1.9)
				var s: float = _swing_progress * _swing_progress * (3.0 - 2.0 * _swing_progress)
				if _hinge_pivot != null:
					_hinge_pivot.rotation.y = deg_to_rad(swing_angle_deg) * s

	_update_prompt()


func is_interactable() -> bool:
	return state == DoorState.LOCKED or state == DoorState.PICKING_ACTIVE


func on_tentacle_pull(hero: Node3D) -> void:
	## Called when Mote taps [F / X] Tentacle on this door!
	if not is_interactable():
		return

	var hero_mass: float = float(hero.growth.current_mass) if (hero != null and "growth" in hero and hero.growth != null) else 0.5

	# BIG MOTE -> RIP THE ENTIRE DOOR OFF ITS HINGES!!
	if hero_mass + 0.01 >= rip_door_mass:
		_rip_door_off_hinges(hero)
		return

	# SMALL MOTE -> DELICATE SILENT TENTACLE LOCKPICKING!
	if state == DoorState.LOCKED:
		state = DoorState.PICKING_ACTIVE
		_sweep_phase = 0.0
		_randomize_sweet_spot()
		if _tumbler_bar_root != null:
			_tumbler_bar_root.visible = true
		if hero != null and hero.has_method("play_sfx"):
			hero.play_sfx("clink")
		return

	if state == DoorState.PICKING_ACTIVE:
		if absf(_cursor_pos - _sweet_center) <= sweet_spot_half_width:
			pins_set += 1
			if hero != null and hero.has_method("play_sfx"):
				hero.play_sfx("switch")
			if hero != null and hero.has_method("trigger_rumble"):
				hero.trigger_rumble(0.25, 0.15, 0.08)
			lock_pin_set.emit(door_name, pins_set, pins_required)
			if pins_set >= pins_required:
				_complete_silent_unlock(hero)
			else:
				_randomize_sweet_spot()
		else:
			# Rattled the lock! Faint clink alerts nearby predators within 4.5 m
			if hero != null and hero.has_method("play_sfx"):
				hero.play_sfx("clink")
			if hero != null and hero.has_method("trigger_rumble"):
				hero.trigger_rumble(0.4, 0.2, 0.12)
			_emit_noise(4.5)
			lockpick_fumbled.emit(door_name)


func attempt_lockpick_pin(hero: Node3D, force_sweet_spot: bool = false) -> bool:
	## Helper for scripted / automated testing of pin timing.
	if force_sweet_spot and state == DoorState.PICKING_ACTIVE:
		_cursor_pos = _sweet_center
	var before: int = pins_set
	on_tentacle_pull(hero)
	return pins_set > before or state == DoorState.UNLOCKED_SWINGING or state == DoorState.RIPPED_OFF


func _complete_silent_unlock(hero: Node3D) -> void:
	state = DoorState.UNLOCKED_SWINGING
	_swing_progress = 0.0
	if _tumbler_bar_root != null:
		_tumbler_bar_root.visible = false
	if _lock_mesh != null:
		_lock_mesh.visible = false
	_spawn_dropped_padlock()
	if hero != null and hero.has_method("play_sfx"):
		hero.play_sfx("absorb")
	lock_picked_open.emit(door_name)


func _rip_door_off_hinges(hero: Node3D) -> void:
	state = DoorState.RIPPED_OFF
	if _tumbler_bar_root != null:
		_tumbler_bar_root.visible = false
	if _door_col != null:
		_door_col.disabled = true
	if _door_mesh != null:
		_door_mesh.visible = false
	if _lock_mesh != null:
		_lock_mesh.visible = false
	if _prompt_label != null:
		_prompt_label.visible = false

	_spawn_dropped_padlock()

	# Launch the torn-off iron door slab as a massive physical RigidBody3D!
	var blast_dir: Vector3 = -global_transform.basis.z.normalized()
	if hero != null:
		var away: Vector3 = (global_position - hero.global_position)
		away.y = 0.0
		if away.length_squared() > 0.01:
			blast_dir = away.normalized()

	var rb := RigidBody3D.new()
	rb.name = "RippedDoorSlab"
	rb.collision_layer = 4
	rb.collision_mask = 5
	rb.mass = 4.2
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = door_size
	col.shape = bs
	rb.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = door_size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.22, 0.20)
	mat.metallic = 0.82
	mat.roughness = 0.42
	mi.material_override = mat
	rb.add_child(mi)

	get_parent().add_child(rb)
	rb.global_position = global_position + Vector3.UP * (door_size.y * 0.5) + blast_dir * 0.35
	rb.global_rotation = global_rotation
	rb.apply_central_impulse((blast_dir * 9.5 + Vector3.UP * 3.4) * rb.mass)
	rb.apply_torque_impulse(Vector3(randf_range(-8.0, 8.0), randf_range(-10.0, 10.0), randf_range(-6.0, 6.0)))
	_ripped_rb = rb

	# Bowl over & stun any creature standing directly behind the ripped door!
	for node in get_tree().get_nodes_in_group("edible"):
		var prey := node as Node3D
		if prey == null or not is_instance_valid(prey):
			continue
		var rel: Vector3 = prey.global_position - global_position
		if rel.length() < 4.5 and rel.normalized().dot(blast_dir) > 0.15:
			if prey.has_method("apply_projectile_hit"):
				prey.apply_projectile_hit(48.0, 3.8, true, true, false, "RIPPED IRON DOOR")
			elif prey.has_method("apply_combat_stun"):
				prey.apply_combat_stun(3.5, false)
			if prey is RigidBody3D:
				(prey as RigidBody3D).apply_central_impulse((blast_dir * 7.5 + Vector3.UP * 2.5))

	# Loud crash alerts predators within 11.5 m!
	_emit_noise(11.5)
	if hero != null:
		if hero.has_method("play_sfx"):
			hero.play_sfx("shatter")
		if hero.has_method("trigger_rumble"):
			hero.trigger_rumble(0.80, 1.0, 0.28)
	door_ripped_off_hinges.emit(door_name)


func _spawn_dropped_padlock() -> void:
	if _dropped_padlock != null and is_instance_valid(_dropped_padlock):
		return
	var pad := NonOrganicRemnant.new()
	pad.remnant_name = "Brass Padlock"
	pad.prop_kind = NonOrganicRemnant.PropKind.BRASS_KEY
	pad.projectile_type = NonOrganicRemnant.ProjectileType.RINGING_DECOY
	pad.min_hero_mass_to_carry = 0.04
	pad.plate_weight_value = 0.18
	pad.hold_until_ejected = true
	get_parent().add_child(pad)
	pad.global_position = global_position + Vector3.UP * 0.95 + global_transform.basis.z * 0.45
	_dropped_padlock = pad


func _emit_noise(radius: float) -> void:
	for node in get_tree().get_nodes_in_group("sewer_prey"):
		if node != null and is_instance_valid(node) and node.has_method("hear_distraction_sound"):
			node.hear_distraction_sound(global_position, radius)


func _randomize_sweet_spot() -> void:
	_sweet_center = randf_range(-0.52, 0.52)
	if _sweet_spot_mesh != null:
		_sweet_spot_mesh.position.x = _sweet_center * 0.52


func reset_door() -> void:
	state = DoorState.LOCKED
	pins_set = 0
	_swing_progress = 0.0
	if _ripped_rb != null and is_instance_valid(_ripped_rb):
		_ripped_rb.queue_free()
		_ripped_rb = null
	if _dropped_padlock != null and is_instance_valid(_dropped_padlock):
		_dropped_padlock.queue_free()
		_dropped_padlock = null
	if _hinge_pivot != null:
		_hinge_pivot.rotation = Vector3.ZERO
	if _door_col != null:
		_door_col.disabled = false
	if _door_mesh != null:
		_door_mesh.visible = true
	if _lock_mesh != null:
		_lock_mesh.visible = true
	if _tumbler_bar_root != null:
		_tumbler_bar_root.visible = false


func _update_prompt() -> void:
	if _prompt_label == null:
		return
	if not is_interactable():
		_prompt_label.visible = false
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if hero == null or not is_instance_valid(hero):
		_prompt_label.visible = false
		return
	if hero.global_position.distance_to(global_position) > 4.2:
		_prompt_label.visible = false
		return

	var hero_mass: float = float(hero.growth.current_mass) if ("growth" in hero and hero.growth != null) else 0.5
	var is_gp: bool = bool(hero.get("using_gamepad")) if "using_gamepad" in hero else false
	var btn: String = "[X / Square]" if is_gp else "[F]"
	_prompt_label.visible = true

	if hero_mass + 0.01 >= rip_door_mass:
		_prompt_label.text = "%s\n%s RIP DOOR OFF HINGES! (Loud!)" % [door_name, btn]
		_prompt_label.modulate = Color(1.0, 0.36, 0.18)
		if _lock_mat != null:
			_lock_mat.emission = Color(1.0, 0.30, 0.12)
	elif state == DoorState.PICKING_ACTIVE:
		_prompt_label.text = "LOCKPICKING (%d/%d Pins)\nTap %s in GREEN SWEET-SPOT!" % [pins_set, pins_required, btn]
		_prompt_label.modulate = Color(0.45, 1.0, 0.72)
	else:
		_prompt_label.text = "%s\n%s Pick Lock with Tentacle (Silent • %d Pins)\n(Or grow >= %.2f kg to RIP OFF HINGES!)" % [
			door_name, btn, pins_required, rip_door_mass
		]
		_prompt_label.modulate = Color(0.98, 0.86, 0.38)
		if _lock_mat != null:
			_lock_mat.emission = Color(0.95, 0.72, 0.18)


func _build_door_assembly() -> void:
	# Hinge pivot sits at the left edge (-door_size.x * 0.5) so door swings realistically!
	_hinge_pivot = Node3D.new()
	_hinge_pivot.name = "HingePivot"
	_hinge_pivot.position = Vector3(-door_size.x * 0.5, 0.0, 0.0)
	add_child(_hinge_pivot)

	_door_body = StaticBody3D.new()
	_door_body.name = "LockedDoorBody"
	_door_body.collision_layer = 1
	_door_body.collision_mask = 0
	_door_body.position = Vector3(door_size.x * 0.5, door_size.y * 0.5, 0.0)
	_hinge_pivot.add_child(_door_body)

	_door_col = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = door_size
	_door_col.shape = bs
	_door_body.add_child(_door_col)

	_door_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = door_size
	_door_mesh.mesh = bm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.24, 0.22, 0.21)
	dmat.metallic = 0.80
	dmat.roughness = 0.44
	_door_mesh.material_override = dmat
	_door_body.add_child(_door_mesh)

	# Heavy brass hinges along left seam
	var hinge_mat := StandardMaterial3D.new()
	hinge_mat.albedo_color = Color(0.75, 0.56, 0.20)
	hinge_mat.metallic = 0.90
	hinge_mat.roughness = 0.30
	for hy in [-door_size.y * 0.32, door_size.y * 0.32]:
		var hm := MeshInstance3D.new()
		var hbox := BoxMesh.new()
		hbox.size = Vector3(0.22, 0.28, door_size.z + 0.08)
		hm.mesh = hbox
		hm.material_override = hinge_mat
		hm.position = Vector3(-door_size.x * 0.46, hy, 0.0)
		_door_body.add_child(hm)

	# Gleaming Brass Padlock / Keyhole Cylinder on right handle edge
	_lock_mesh = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.24, 0.30, door_size.z + 0.16)
	_lock_mesh.mesh = lm
	_lock_mat = StandardMaterial3D.new()
	_lock_mat.albedo_color = Color(0.95, 0.74, 0.22)
	_lock_mat.metallic = 0.92
	_lock_mat.roughness = 0.22
	_lock_mat.emission_enabled = true
	_lock_mat.emission = Color(0.95, 0.72, 0.18)
	_lock_mat.emission_energy_multiplier = 0.75
	_lock_mesh.material_override = _lock_mat
	_lock_mesh.position = Vector3(door_size.x * 0.34, -0.05, 0.0)
	_door_body.add_child(_lock_mesh)

	# Diegetic 3D Floating Pin-Tumbler Bar (shown while lockpicking!)
	_tumbler_bar_root = Node3D.new()
	_tumbler_bar_root.position = Vector3(0.0, door_size.y + 0.28, 0.0)
	_tumbler_bar_root.visible = false
	add_child(_tumbler_bar_root)

	var track := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.16, 0.12, 0.05)
	track.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.08, 0.12, 0.14)
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	track.material_override = tmat
	_tumbler_bar_root.add_child(track)

	_sweet_spot_mesh = MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(sweet_spot_half_width * 1.04, 0.15, 0.07)
	_sweet_spot_mesh.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.22, 1.0, 0.56)
	smat.emission_enabled = true
	smat.emission = Color(0.22, 1.0, 0.56)
	smat.emission_energy_multiplier = 1.6
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sweet_spot_mesh.material_override = smat
	_tumbler_bar_root.add_child(_sweet_spot_mesh)

	_cursor_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.08, 0.24, 0.10)
	_cursor_mesh.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.94, 0.35)
	cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.92, 0.30)
	cmat.emission_energy_multiplier = 2.2
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cursor_mesh.material_override = cmat
	_tumbler_bar_root.add_child(_cursor_mesh)

	_prompt_label = Label3D.new()
	_prompt_label.position = Vector3(0.0, door_size.y + 0.72, 0.0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.font_size = 20
	add_child(_prompt_label)
