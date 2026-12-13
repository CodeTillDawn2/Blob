extends Area3D
## Connect these signals to a level-specific gate or other mechanism.

signal plate_activated(plate_name: String)
signal plate_deactivated(plate_name: String)

@export var required_mass := 0.4
@export var latch_open := true
var current_weight := 0.0
var is_activated := false


func _physics_process(delta: float) -> void:
	current_weight = 0.0
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and "growth" in body and body.growth != null:
			current_weight += body.growth.current_mass
		elif "plate_weight_value" in body:
			current_weight += body.plate_weight_value
		elif body is RigidBody3D:
			current_weight += body.mass * 0.4

	var pressed := (latch_open and is_activated) or current_weight >= required_mass
	if pressed != is_activated:
		is_activated = pressed
		if pressed:
			plate_activated.emit(str(name))
		else:
			plate_deactivated.emit(str(name))
	$Model.position.y = move_toward($Model.position.y, -0.1 if pressed else 0.0, 0.55 * delta)
