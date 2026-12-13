extends "res://scripts/world/non_organic_remnant.gd"
## The pack's visible mesh level is independent of the item's physical weight.

func _register_with_scale_lod() -> void:
	# A camera change must not sleep or remove a counterweight from a switch.
	# Use only the visual scheduler on the Model child for these ten relics.
	pass
