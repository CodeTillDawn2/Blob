extends CharacterBody3D
## Standalone creature. Movement in local +Z, clips in place, target opt-in.
signal state_changed(previous: StringName, current: StringName)
signal strike(victim: Node3D, amount: int)
signal died

enum Behavior { PREDATOR, TIMID, GUARD, AMBUSH, NEUTRAL }
const CLIPS := ["Idle","Walk","Run","Alert","Attack","Hit","Eat","Death"]
const CYCLES := ["Idle","Walk","Run","Eat"]
static var _material_cache: Dictionary = {}
@export var species := ""
@export var archetype := ""
@export var span := 1.0
@export var temperament := Behavior.PREDATOR
@export var hover := false
@export var stride := 0.93
@export var max_health := 15
@export var power := 3
@export var ai_enabled := true
@export var automatic_lod := true
@export var target_group: StringName = &"creature_targets"
@export var sight_spans := 7.0
@export var reach_spans := 0.91
@export var leash_spans := 10.0
@export var require_sight := true
@export var navigation: NavigationAgent3D
@export var deliver_damage := true
var health: int
var state: StringName = &"Idle"
var tier := -1
var players: Array[AnimationPlayer] = []
var target: Node3D
var home: Vector3
var destination: Vector3
var clock := 0.0
var cooldown := 0.0
var scan := 0.0
var wander := 0.0
var landed := false
var provoked := false
var returning := false
var clip := "Idle"
var elapsed := 0.0
var facing := Vector3.BACK
var _visuals: Array[Node3D] = []
var _lod_tick := 0.0

func _ready() -> void:
	home = global_position
	destination = home
	health = max_health
	scan = randf_range(0.0,0.15)
	wander = randf_range(0.5,2.0)
	for i in 3:
		var visual := get_node("LOD%d" % i) as Node3D
		_visuals.append(visual)
		var player := visual.find_child("AnimationPlayer",true,false) as AnimationPlayer
		players.append(player)
		player.active = false
		for cycle_name: String in CYCLES:
			if player.has_animation(cycle_name):
				player.get_animation(cycle_name).loop_mode = Animation.LOOP_LINEAR
		# A headless world uses physics and animation without render materials.
		if DisplayServer.get_name()=="headless":
			continue
		for mesh: MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
			mesh.extra_cull_margin = span*0.45
			for j in mesh.mesh.get_surface_count():
				var source := mesh.mesh.surface_get_material(j) as StandardMaterial3D
				if source:
					var mat := _material_cache.get(source) as StandardMaterial3D
					if mat == null:
						mat = source.duplicate() as StandardMaterial3D
						mat.vertex_color_use_as_albedo = true
						_material_cache[source] = mat
					mesh.set_surface_override_material(j,mat)
	show_lod(0)

func show_lod(index: int) -> void:
	var next := clampi(index,0,2)
	if next == tier:
		return
	if tier >= 0:
		players[tier].active = false
	tier = next
	for i in 3:
		_visuals[i].visible = i == tier
	players[tier].active = true
	_play_at_time()

func _play_at_time() -> void:
	var ap := players[tier]
	if not ap.has_animation(clip):
		push_error(species + " missing " + clip)
		return
	var length := ap.get_animation(clip).length
	ap.play(clip,0.0)
	ap.seek(fmod(elapsed,length) if clip in CYCLES else minf(elapsed,length),true)

func play_clip(name_of_clip: String, blend := 0.08) -> void:
	if name_of_clip not in CLIPS:
		return
	clip = name_of_clip
	elapsed = 0.0
	var ap := players[tier]
	if ap.current_animation == clip:
		ap.seek(0.0,true)
	else:
		ap.play(clip,blend)

func _process(dt: float) -> void:
	elapsed += dt
	if clip in CYCLES and not players[tier].is_playing():
		_play_at_time()
	_lod_tick -= dt
	if not automatic_lod or _lod_tick > 0.0:
		return
	_lod_tick = 0.14
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var dist := camera.global_position.distance_to(global_position)
	var extent := camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 2.0*dist*tan(deg_to_rad(camera.fov*0.5))
	var coverage := _unit()/maxf(0.001,extent)
	var near_cut := 0.117 if tier==0 else 0.143
	var far_cut := 0.049 if tier==2 else 0.041
	show_lod(0 if coverage>=near_cut else (1 if coverage>=far_cut else 2))

func _unit() -> float:
	var axes := global_basis.get_scale().abs()
	return span*axes[axes.max_axis_index()]

func _enter(next: StringName) -> void:
	if state == next:
		return
	var previous := state
	state = next
	clock = 0.0
	landed = false
	var motion := str(next)
	if next == &"Flee" or next == &"Chase":
		motion = "Run"
	elif next == &"Return":
		motion = "Walk"
	play_clip(motion)
	state_changed.emit(previous,state)

func take_damage(amount: int, attacker: Node3D = null) -> void:
	if health<=0 or amount<=0:
		return
	health = maxi(0,health-amount)
	if health==0:
		velocity = Vector3.ZERO
		_enter(&"Death")
		$Body.set_deferred("disabled",true)
		died.emit()
		return
	if is_instance_valid(attacker) and attacker!=self:
		target = attacker
		provoked = true
		returning = false
	_enter(&"Hit")

func _usable(other: Node3D) -> bool:
	return is_instance_valid(other) and other!=self and other.is_inside_tree() and not other.is_queued_for_deletion() and (not other.has_method("is_defeated") or not other.call("is_defeated"))

func is_defeated() -> bool:
	return health<=0

func _visible_target(other: Node3D) -> bool:
	if not require_sight:
		return true
	var lift := Vector3.UP*_unit()*0.27
	var ray := PhysicsRayQueryParameters3D.create(global_position+lift,other.global_position+lift,collision_mask,[get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.collider == other or other.is_ancestor_of(hit.collider)

func _sense() -> void:
	if returning or (temperament==Behavior.NEUTRAL and not provoked):
		target = null
		return
	var radius := _unit()*sight_spans
	if temperament==Behavior.AMBUSH:
		radius = _unit()*reach_spans
	if _usable(target) and global_position.distance_to(target.global_position)<radius*1.16 and _visible_target(target):
		return
	target = null
	provoked = false
	if temperament==Behavior.NEUTRAL or target_group==&"":
		return
	for item in get_tree().get_nodes_in_group(target_group):
		var other := item as Node3D
		if _usable(other):
			var dist := global_position.distance_to(other.global_position)
			if dist<=radius and _visible_target(other):
				target = other
				radius = dist

func _attack() -> void:
	if not landed and clock>=0.4:
		landed = true
		if _usable(target) and global_position.distance_to(target.global_position)<=reach_spans*_unit()*1.12 and _visible_target(target):
			var victim := target
			strike.emit(victim,power)
			if deliver_damage and _usable(victim) and victim.has_method("take_damage"):
				if victim.get_script()==get_script():
					victim.call("take_damage",power,self)
				else:
					victim.call("take_damage",power)
	if clock>=0.8:
		cooldown = 0.64
		_enter(&"Idle")

func _think(dt: float) -> Vector3:
	var unit := _unit()
	var delta_home := home-global_position
	if state==&"Hit" and clock<0.38:
		return Vector3.ZERO
	if state==&"Attack":
		_attack()
		return Vector3.ZERO
	if state==&"Alert" and clock<0.52:
		return Vector3.ZERO
	var leash := leash_spans*unit*(0.48 if temperament==Behavior.GUARD else 1.0)
	if delta_home.length()>leash:
		returning = true
		target = null
	if returning or (not _usable(target) and temperament==Behavior.GUARD and delta_home.length()>0.22*unit):
		returning = delta_home.length()>0.21*unit
		if returning:
			_enter(&"Return")
			return _drive(home,stride)
	scan -= dt
	if scan<=0:
		scan=0.16
		var had_target:=_usable(target)
		_sense()
		if not had_target and _usable(target):
			facing = target.global_position-global_position
			_enter(&"Alert")
			return Vector3.ZERO
	if _usable(target):
		var offset := target.global_position-global_position
		facing = offset
		if temperament==Behavior.TIMID:
			_enter(&"Flee")
			var escape: Vector3 = -offset.normalized() if offset.length_squared()>0.00001 else Vector3.RIGHT
			return _drive(global_position+escape*unit*2.0,stride*1.66)
		if offset.length()<=unit*reach_spans and _visible_target(target):
			_enter(&"Attack" if cooldown<=0 else &"Idle")
			return Vector3.ZERO
		if temperament!=Behavior.AMBUSH:
			_enter(&"Chase")
			return _drive(target.global_position,stride*1.68)
	if temperament in [Behavior.GUARD,Behavior.AMBUSH]:
		_enter(&"Idle")
		return Vector3.ZERO
	wander-=dt
	if wander<=0:
		wander=randf_range(2.0,4.3)
		if state==&"Walk":
			destination=global_position
			_enter(&"Eat" if randf()<0.29 else &"Idle")
		else:
			destination=home+Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)*unit*randf_range(0.9,2.3)
	if global_position.distance_to(destination)>unit*0.14:
		_enter(&"Walk")
		return _drive(destination,stride*0.58)
	if state!=&"Eat":
		_enter(&"Idle")
	return Vector3.ZERO

func _drive(goal: Vector3, speed: float) -> Vector3:
	var next := goal
	if is_instance_valid(navigation) and NavigationServer3D.map_get_iteration_id(navigation.get_navigation_map())>0:
		if navigation.target_position.distance_to(goal)>_unit()*0.1:
			navigation.target_position=goal
		next=navigation.get_next_path_position()
	facing = next-global_position
	facing.y = 0
	return facing.normalized()*speed*_unit()

func _physics_process(dt: float) -> void:
	if not ai_enabled or health<=0:
		return
	clock+=dt
	cooldown-=dt
	var desired := _think(dt)
	velocity.x=desired.x
	velocity.z=desired.z
	if hover:
		velocity.y=clampf((home.y-global_position.y)*3.0,-_unit(),_unit())
	elif not is_on_floor():
		velocity.y-=9.8*dt
	else:
		velocity.y=0.0
	if facing.x*facing.x+facing.z*facing.z>0.00001:
		rotation.y=lerp_angle(rotation.y,atan2(facing.x,facing.z),minf(dt*10,1.0))
	move_and_slide()

