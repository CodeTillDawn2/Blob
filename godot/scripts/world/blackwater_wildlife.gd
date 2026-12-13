extends Node3D
## The imported actors retain their animation controllers, collision bodies and AI.
## Keep their local patrols inside one section of the course.
const Agent = preload("res://living/agent.gd")
const Course = preload("res://scripts/world/blackwater_run.gd")
const HUNTERS := [
	preload("res://living/giant_crab.tscn"), preload("res://living/giant_wolf_spider.tscn"),
	preload("res://living/giant_bat.tscn"), preload("res://living/giant_spider.tscn")
]
const FORAGERS := [preload("res://living/giant_rat.tscn"), preload("res://living/giant_frog.tscn")]
var run: Course
var player: GelatinousHero
var hunters: Array[Agent] = []
var foragers := {}
var _shock := false


func _spawn(scene: PackedScene, at: Vector3) -> Agent:
	var actor := scene.instantiate() as Agent
	actor.position = at
	actor.collision_layer = 0
	actor.collision_mask = 32
	actor.target_group = &"blackwater_mote"
	actor.deliver_damage = false
	add_child(actor)
	return actor


func setup(course: Course, mote: GelatinousHero) -> void:
	run = course
	player = mote
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 32
	floor_body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12, 1, 52)
	col.shape = box
	floor_body.add_child(col)
	floor_body.position = Vector3(0,-0.46,-24)
	add_child(floor_body)
	for n in 2:
		var species := (run.lock + n) % HUNTERS.size()
		var actor := _spawn(HUNTERS[species], Vector3(2.65 if n == 0 else -2.65, 0.98 if species == 2 else 0.08,  -6.2 if n == 0 else -38.0))
		actor.stride = 0.84
		actor.sight_spans = 5.5 / actor.span
		actor.reach_spans = 1.55 / actor.span
		actor.leash_spans = 6.0 / actor.span
		actor.strike.connect(_strike.bind(actor))
		hunters.append(actor)
	process_mode = Node.PROCESS_MODE_DISABLED


func add_prey(i: int) -> void:
	var actor := _spawn(FORAGERS[(run.district() + (i >> 2)) % 2], Vector3(run.food_x(i),0.08,-run.food_z(i)))
	actor.stride = 0.62
	actor.leash_spans = 1.35 / actor.span
	actor.sight_spans = 3.0 / actor.span
	foragers[i] = actor


func _strike(victim: Node3D, _amount: int, actor: Agent) -> void:
	if victim == player and not player.call("is_defeated") and run.hit_time <= 0.0 and run.loose_kg <= 0.0:
		run._watch_hit()
		player.play_sfx("damage")
		player.trigger_rumble(0.3, 0.4)
		actor.returning = true


func update_actors(active: bool) -> void:
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if not active:
		return
	for i: int in foragers:
		var prey: Agent = foragers[i]
		prey.visible = run.food_available(i)
		prey.process_mode = Node.PROCESS_MODE_INHERIT if prey.visible else Node.PROCESS_MODE_DISABLED
		if prey.visible:
			prey.position.x = clampf(prey.position.x,-3.95,3.95)
			run.live_food[i] = Vector2(prey.position.x,-prey.position.z)
	for actor in hunters:
		actor.position.x = clampf(actor.position.x,-4.0,4.0)
		actor.position.z = clampf(actor.position.z,-8.1,-0.5) if actor.home.z > -9 else clampf(actor.position.z,-45.0,-30.5)
		if actor.health <= 0:
			continue
		var distance: float = actor.position.distance_to(player.position)
		if (run.launched and distance < 1.55) or (run.splash_time > 0.0 and not _shock and distance < 2.9):
			actor.take_damage(actor.max_health if run.launched else maxi(1,actor.max_health / 2),player)
			actor.cooldown = 1.65
			player.play_sfx("stun")
	_shock = run.splash_time > 0.0
