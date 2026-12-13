extends SceneTree

var errors: Array[String] = []
var hits := 0
func _initialize() -> void:
	call_deferred("run_all")

func run_all() -> void:
	var count := 0
	for file in DirAccess.get_files_at("res://living"):
		if not file.ends_with(".tscn"):continue
		var actor = load("res://living/"+file).instantiate()
		actor.ai_enabled=false
		actor.automatic_lod=false
		root.add_child(actor)
		for lod in 3:
			actor.show_lod(lod)
			var visual = actor.get_node("LOD%d"%lod)
			var ap = actor.players[lod]
			var skeleton = visual.find_children("*","Skeleton3D",true,false)[0]
			var mesh = visual.find_children("*","MeshInstance3D",true,false)[0]
			if skeleton.get_bone_count()<3 or mesh.skin==null:
				errors.append(file+" missing skeleton or skin")
			for animation in actor.CLIPS:
				if not ap.has_animation(animation):
					errors.append(file+" missing "+animation)
					continue
				actor.play_clip(animation,0)
				ap.advance(ap.get_animation(animation).length*0.48)
				if not skeleton.get_bone_global_pose(1).is_finite():
					errors.append(file+" invalid pose")
			actor.play_clip("Walk",0)
			actor._process(0.31)
			actor.show_lod((lod+1)%3)
			if abs(actor.players[actor.tier].current_animation_position-0.31)>0.01:
				errors.append(file+" LOD time lost")
		count+=1
		actor.free()
		if count%20==0:await process_frame
	print("LIVING_CHECK actors=",count," lods=",count*3," clips=",count*24)
	if count!=178:errors.append("roster count")
	var a = load("res://living/goblin_warrior.tscn").instantiate()
	var b = load("res://living/giant_rat.tscn").instantiate()
	a.hover=true
	b.hover=true
	a.require_sight=false
	b.require_sight=false
	b.ai_enabled=false
	a.strike.connect(func(_who,_amount):hits+=1)
	root.add_child(a)
	root.add_child(b)
	b.add_to_group("creature_targets")
	b.position.z=2.8
	await physics_frame
	a.set_physics_process(false)
	a.scan=0.0
	a._physics_process(0.02)
	if a.state!=&"Alert":errors.append("alert")
	a._physics_process(0.53)
	if a.state!=&"Chase":errors.append("chase")
	b.position=a.position+Vector3(0,0,0.84)
	a._physics_process(0.01)
	if a.state!=&"Attack":errors.append("attack")
	a._physics_process(0.41)
	a._physics_process(0.22)
	if hits!=1 or b.health!=b.max_health-a.power:errors.append("damage or duplicate strike")
	b.target=a
	b._physics_process(0.65)
	b.ai_enabled=true
	b._physics_process(0.65)
	if b.state!=&"Flee":errors.append("flee")
	a.take_damage(999)
	if a.health!=0 or a.state!=&"Death":errors.append("death")
	a.free()
	b.free()
	var lab = load("res://showcase.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	lab.mode.button_pressed=true
	for example in ["goblin_minion","mimic","guard","druid","giant_rat"]:
		lab.choose(lab.keys.find(example+".tscn"))
		var agent=lab.actor
		agent.set_physics_process(false)
		agent.require_sight=false
		agent.hover=true
		agent.scan=0.0
		lab.marker.position=Vector3.RIGHT*agent.span*1.9
		agent._physics_process(0.05)
		if example=="mimic":
			if agent.state!=&"Idle":errors.append("ambush moved")
			lab.marker.position=Vector3.RIGHT*agent.span*0.55
			agent._physics_process(0.2)
			if agent.state!=&"Alert":errors.append("ambush detection")
			agent._physics_process(0.55)
			if agent.state!=&"Attack":errors.append("ambush strike")
		elif example=="druid":
			if agent.state==&"Alert":errors.append("neutral aggression")
			agent.take_damage(1,lab.marker)
			agent._physics_process(0.45)
			if agent.state!=&"Chase":errors.append("neutral retaliation")
		else:
			if agent.state!=&"Alert":errors.append("no alert "+example)
			agent._physics_process(0.6)
			if agent.state!=(&"Flee" if example=="giant_rat" else &"Chase"):errors.append("decision "+example)
			agent.position=Vector3.RIGHT*agent.span*14.0
			agent._physics_process(0.1)
			if agent.state!=&"Return":errors.append("leash "+example)
	lab.preview("Eat")
	await process_frame
	if lab.actor.clip!="Eat":errors.append("showcase preview")
	lab.free()
	print("AI_CHECK strikes=",hits," errors=",errors.size())
	for err in errors.slice(0,10):push_error(err)
	if errors.is_empty():print("GODOT_SMOKE_TEST_PASSED")
	quit(0 if errors.is_empty() else 1)
