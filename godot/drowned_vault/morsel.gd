extends RigidBody3D
## Implements the stomach's edible protocol. The hero manages engulfing and removal.

@export var nutrition_mass := 0.1
@export var max_hp := 12.0
@export var minimum_cube_mass := 0.0
@export var display_name := "Vault morsel"
@onready var _remaining: float = max_hp


func can_be_engulfed_by(hero_mass: float) -> bool:
	return hero_mass >= minimum_cube_mass


func apply_acid_digestion(damage: float) -> float:
	var consumed := clampf(damage, 0.0, _remaining)
	_remaining -= consumed
	var fraction := _remaining / max_hp
	$Model.scale = Vector3.ONE * lerpf(0.16, 1.0, fraction)
	return nutrition_mass * (consumed / max_hp)


func is_fully_digested() -> bool:
	return _remaining <= 0.0
