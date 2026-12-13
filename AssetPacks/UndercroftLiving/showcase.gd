extends Node3D

const Agent = preload("res://living/agent.gd")
var actor: Agent
var camera := Camera3D.new()
var marker := Node3D.new()
var pick := OptionButton.new()
var detail := Label.new()
var lod := OptionButton.new()
var mode := CheckButton.new()
var clips := HBoxContainer.new()
var keys: Array[String] = []
var hits := 0
var flash := 0.0
var angle := -0.43
var zoom := 1.0

func button(parent: Control,title: String,fn: Callable) -> Button:
	var b := Button.new()
	b.text=title
	b.pressed.connect(fn)
	b.custom_minimum_size=Vector2(87,40)
	parent.add_child(b)
	return b

func _ready() -> void:
	add_child(camera)
	camera.near=0.002
	camera.far=350.0
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("0c1c27")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cee1ed")
	env.ambient_light_energy=0.73
	camera.environment=env
	var key_light := DirectionalLight3D.new()
	add_child(key_light)
	key_light.rotation_degrees=Vector3(-46,-32,0)
	key_light.light_energy=1.5
	key_light.shadow_enabled=true
	var floor_body:=StaticBody3D.new()
	add_child(floor_body)
	var ground:=CollisionShape3D.new()
	ground.shape=WorldBoundaryShape3D.new()
	floor_body.add_child(ground)
	if DisplayServer.get_name()!="headless":
		var plane:=MeshInstance3D.new()
		var tile:=PlaneMesh.new()
		tile.size=Vector2(320,320)
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("1b3039")
		tile.material=mat
		plane.mesh=tile
		add_child(plane)
		var bead:=SphereMesh.new()
		var glow:=StandardMaterial3D.new()
		glow.albedo_color=Color("ffad47")
		glow.emission_enabled=true
		glow.emission=Color("ffb563")
		bead.material=glow
		var orb:=MeshInstance3D.new()
		orb.mesh=bead
		marker.add_child(orb)
	add_child(marker)
	marker.add_to_group("creature_targets")
	var ui:=CanvasLayer.new()
	add_child(ui)
	var bar:=HBoxContainer.new()
	ui.add_child(bar)
	bar.position=Vector2(24,22)
	button(bar,"Previous",func(): choose(posmod(pick.selected-1,keys.size())))
	bar.add_child(pick)
	pick.custom_minimum_size=Vector2(295,42)
	button(bar,"Next",func(): choose((pick.selected+1)%keys.size()))
	bar.add_child(lod)
	for i in 3:lod.add_item("LOD %d"%i)
	lod.item_selected.connect(func(i:int): actor.show_lod(i))
	bar.add_child(mode)
	mode.text="Live AI"
	mode.toggled.connect(func(_value:bool): choose(pick.selected))
	button(bar,"Damage",func():
		if not mode.button_pressed:mode.button_pressed=true
		actor.take_damage(maxi(1,actor.max_health/4),marker))
	button(bar,"Reset",func(): choose(pick.selected))
	ui.add_child(detail)
	detail.position=Vector2(26,78)
	detail.add_theme_color_override("font_color",Color("8df8d1"))
	detail.add_theme_font_size_override("font_size",20)
	ui.add_child(clips)
	clips.position=Vector2(24,644)
	for key in Agent.CLIPS:
		button(clips,key,preview.bind(key))
	var note:=Label.new()
	ui.add_child(note)
	note.position=Vector2(24,605)
	note.text="Right-drag to rotate     •     Wheel to zoom     •     Live AI  /  Left-click the ground to move the gold target"
	for file in DirAccess.get_files_at("res://living"):
		if file.ends_with(".tscn"):
			keys.append(file)
			pick.add_item(file.get_basename().capitalize())
	pick.item_selected.connect(choose)
	choose(maxi(keys.find("goblin_minion.tscn"),0))

func preview(motion:String) -> void:
	if mode.button_pressed:
		mode.button_pressed=false
	if actor.health<=0:
		choose(pick.selected)
	actor.play_clip(motion,0.06)

func choose(index:int) -> void:
	pick.select(index)
	if is_instance_valid(actor):
		actor.free()
	actor=load("res://living/"+keys[index]).instantiate()
	actor.ai_enabled=mode.button_pressed
	actor.automatic_lod=false
	add_child(actor)
	actor.show_lod(lod.selected)
	angle=-0.43
	zoom=1.0
	hits=0
	flash=0.0
	marker.visible=actor.ai_enabled
	marker.position=Vector3(2.3,0.0,0.32)*actor.span
	actor.strike.connect(func(_other:Node3D,_damage:int):
		hits+=1
		flash=0.19
	)

func _process(dt:float) -> void:
	var live:=mode.button_pressed
	flash=maxf(0.0,flash-dt)
	marker.scale=Vector3.ONE*actor.span*(0.32+flash)
	var focus:=Vector3.UP*actor.span*0.39
	if live:
		focus=actor.position.lerp(marker.position,0.5)
		camera.position=focus+Vector3(0,6.3,4.5).rotated(Vector3.UP,angle)*actor.span*zoom
	else:
		camera.position=focus+Vector3(0,0.52,1.49).rotated(Vector3.UP,angle)*actor.span*zoom
	camera.look_at(focus)
	detail.text="%s   /   %s    •    %s    •    %s    •    HP %d/%d    •    Strikes %d" % [actor.species,actor.archetype,Agent.Behavior.keys()[actor.temperament],str(actor.state) if live else actor.clip,actor.health,actor.max_health,hits]

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		angle-=event.relative.x*0.009
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(0.55,zoom*0.9)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(3.0,zoom*1.1)
		if event.button_index==MOUSE_BUTTON_LEFT and mode.button_pressed:
			var pos=Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(event.position),camera.project_ray_normal(event.position))
			if pos!=null:marker.position=pos.limit_length(actor.span*6.5)

