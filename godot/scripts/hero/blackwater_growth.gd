extends BlobGrowthController
## Blackwater uses grams for a 1 cm droplet and kilograms for the same animal at 1 ft.
## Prices are fractions of the body available at the current meal milestone.
const PRICES := {
	&"tentacles": [0.06, 0.10, 0.14, 0.18],
	&"splashdown": [0.08],
	&"reach": [0.10],
	&"quick_draw": [0.12],
}
var full_mass := 0.001


func sync_body(limit: float, kg: float) -> void:
	full_mass = limit
	current_mass = kg
	target_mass = kg
	current_tier_index = _compute_tier_index(kg)


func upgrade_cost(ability: StringName) -> float:
	var costs: Array = PRICES.get(ability, [])
	var rank := rank_of(ability)
	return full_mass * float(costs[rank]) if rank < costs.size() else 0.0


func reserve_mass() -> float:
	return maxf(0.001, full_mass * 0.5)


func mass_text(kg: float) -> String:
	if kg >= 1.0:
		return "%.3f kg" % kg
	if kg < 0.001:
		return "%.1f mg" % (kg * 1000000.0)
	return "%.3f g" % (kg * 1000.0)


func body_label(kg: float) -> String:
	return "%.2f cm" % pow(kg * 1000.0, 1.0 / 3.0)


func spending_hint() -> String:
	return "Spare meals and passive growth restore spent mass."
