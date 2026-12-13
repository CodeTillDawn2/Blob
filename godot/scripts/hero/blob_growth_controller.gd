class_name BlobGrowthController
extends Node
## Manages Mote's biological mass, volume, continuous growth over time,
## active nutrition absorption, and Stealth-to-Titan growth tiers.
##
## Physical invariant:
##   current_volume = current_mass / density
##   natural_cube_side = current_volume^(1/3)
## Growth has no hard upper bound unless stats.max_mass_cap > 0.

signal mass_changed(current_mass: float, target_mass: float, volume: float)
signal growth_tier_changed(tier_index: int, tier_info: Dictionary)
signal passive_growth_toggled(enabled: bool)

signal upgrade_purchased(ability: StringName, rank: int, cost: float)

# Purchases persist through damage and tier changes. Resetting a run clears them.
const RESERVE_KG := 0.008
const UPGRADES := {
	&"tentacles": {
		"name": "Extra tentacle", "costs": [0.012, 0.060, 0.220, 0.550],
		"description": "Catch one more prey per cast. Up to five at once.",
	},
	&"splashdown": {
		"name": "Splashdown", "costs": [0.015],
		"description": "Tap Flatten in the air to stun prey and recall loose slime.",
	},
	&"reach": {
		"name": "Long reach", "costs": [0.040],
		"description": "Stretch every tentacle 35% farther.",
	},
	&"quick_draw": {
		"name": "Quick draw", "costs": [0.120],
		"description": "Charge the slingshot 50% faster.",
	},
}
var _ranks: Dictionary = {}


## Tier table reflecting extreme micro-to-macro Stealth -> Predator Reversal -> Titan arc.
const GROWTH_TIERS: Array[Dictionary] = [
	{
		"name": "Micro-Mote",
		"min_mass": 0.0,
		"stealth_label": "MICROSCOPIC (High Stealth)",
		"threat": 0.0,
		"jelly_tint": Color(0.08, 0.74, 0.56),
		"rim_glow": Color(0.42, 1.0, 0.86),
		"core_color": Color(0.98, 0.84, 0.24),
	},
	{
		"name": "Oozelet",
		"min_mass": 0.055,
		"stealth_label": "SHADOWY (Ambush Ready)",
		"threat": 0.16,
		"jelly_tint": Color(0.11, 0.80, 0.48),
		"rim_glow": Color(0.50, 1.0, 0.74),
		"core_color": Color(1.0, 0.78, 0.18),
	},
	{
		"name": "Stalker",
		"min_mass": 0.25,
		"stealth_label": "CREEPING (Tactical Combat)",
		"threat": 0.38,
		"jelly_tint": Color(0.20, 0.84, 0.34),
		"rim_glow": Color(0.68, 1.0, 0.48),
		"core_color": Color(1.0, 0.68, 0.14),
	},
	{
		"name": "Predator",
		"min_mass": 0.90,
		"stealth_label": "EXPOSED (Apex Hunter!)",
		"threat": 0.65,
		"jelly_tint": Color(0.40, 0.85, 0.22),
		"rim_glow": Color(0.88, 1.0, 0.34),
		"core_color": Color(1.0, 0.54, 0.10),
	},
	{
		"name": "Juggernaut",
		"min_mass": 2.40,
		"stealth_label": "SEWER MONSTER (Unstoppable)",
		"threat": 0.88,
		"jelly_tint": Color(0.56, 0.84, 0.14),
		"rim_glow": Color(1.0, 0.88, 0.26),
		"core_color": Color(1.0, 0.40, 0.08),
	},
	{
		"name": "Titan",
		"min_mass": 12.0,
		"stealth_label": "APEX TITAN (World-Eater)",
		"threat": 1.0,
		"jelly_tint": Color(0.68, 0.80, 0.12),
		"rim_glow": Color(1.0, 0.74, 0.22),
		"core_color": Color(1.0, 0.26, 0.06),
	},
]

var stats: BlobStatsResource
var current_mass: float = 1.0
var target_mass: float = 1.0
var passive_growth_enabled: bool = true
var current_tier_index: int = 0
var elapsed_growth_time: float = 0.0
var total_prey_digested: int = 0


func initialize(p_stats: BlobStatsResource) -> void:
	stats = p_stats
	_ranks.clear()
	# Unlock every ability from the start while testing; upgrade progression comes later.
	for ability: StringName in UPGRADES:
		var costs: Array = UPGRADES[ability]["costs"]
		_ranks[ability] = costs.size()
	current_mass = maxf(0.005, stats.starting_mass)
	target_mass = current_mass
	passive_growth_enabled = stats.passive_growth_enabled
	elapsed_growth_time = 0.0
	current_tier_index = _compute_tier_index(current_mass)
	mass_changed.emit(current_mass, target_mass, get_volume())
	growth_tier_changed.emit(current_tier_index, get_current_tier())


func tick_growth(delta: float) -> void:
	if stats == null:
		return

	if passive_growth_enabled:
		elapsed_growth_time += delta
		var linear_gain: float = stats.passive_growth_linear_per_sec * delta
		var pct_gain: float = target_mass * stats.passive_growth_percent_per_sec * delta
		target_mass += linear_gain + pct_gain

	if stats.max_mass_cap > 0.0:
		target_mass = minf(target_mass, stats.max_mass_cap)

	var prev_mass: float = current_mass
	var blend: float = 1.0 - exp(-stats.growth_lerp_speed * delta)
	current_mass = lerpf(current_mass, target_mass, blend)
	current_mass = maxf(0.005, current_mass)

	if absf(current_mass - prev_mass) > 0.000001:
		mass_changed.emit(current_mass, target_mass, get_volume())
		var new_tier: int = _compute_tier_index(current_mass)
		if new_tier != current_tier_index:
			current_tier_index = new_tier
			growth_tier_changed.emit(current_tier_index, get_current_tier())


func add_mass(amount: float) -> void:
	if amount <= 0.0:
		return
	target_mass += amount
	if stats != null and stats.max_mass_cap > 0.0:
		target_mass = minf(target_mass, stats.max_mass_cap)
	mass_changed.emit(current_mass, target_mass, get_volume())


func remove_mass(amount: float) -> float:
	## Called when predators bite/ram Mote — sheds recoverable slime mass down to safe floor.
	if amount <= 0.0:
		return 0.0
	var floor_mass: float = minf(RESERVE_KG, maxf(0.006, stats.starting_mass * 0.75))
	var lost: float = maxf(0.0, minf(amount, target_mass - floor_mass))
	target_mass = maxf(floor_mass, target_mass - lost)
	current_mass = maxf(floor_mass, current_mass - lost * 0.65)
	mass_changed.emit(current_mass, target_mass, get_volume())
	var new_tier: int = _compute_tier_index(current_mass)
	if new_tier != current_tier_index:
		current_tier_index = new_tier
		growth_tier_changed.emit(current_tier_index, get_current_tier())
	return lost


func record_prey_digested(nutrition_mass: float) -> void:
	total_prey_digested += 1
	var ratio: float = stats.nutrition_to_mass_ratio if stats != null else 1.0
	add_mass(nutrition_mass * ratio)


func toggle_passive_growth() -> bool:
	passive_growth_enabled = not passive_growth_enabled
	passive_growth_toggled.emit(passive_growth_enabled)
	return passive_growth_enabled


func reset_mass() -> void:
	if stats != null:
		initialize(stats)
		total_prey_digested = 0


func rank_of(ability: StringName) -> int:
	return int(_ranks.get(ability, 0))


func upgrade_cost(ability: StringName) -> float:
	if not UPGRADES.has(ability):
		return 0.0
	var costs: Array = UPGRADES[ability]["costs"]
	var rank := rank_of(ability)
	return float(costs[rank]) if rank < costs.size() else 0.0


func reserve_mass() -> float:
	return RESERVE_KG


func mass_text(kg: float) -> String:
	return "%.3f kg" % kg


func body_label(kg: float) -> String:
	return String(GROWTH_TIERS[_compute_tier_index(kg)]["name"])


func spending_hint() -> String:
	return "Spending mass can put a size gate out of reach."


func available_mass() -> float:
	# Pending nutrition is not spendable. Damage can leave target_mass below current_mass.
	return maxf(0.0, minf(current_mass, target_mass) - reserve_mass())


func can_purchase(ability: StringName) -> bool:
	var cost := upgrade_cost(ability)
	return cost > 0.0 and cost <= available_mass() + 0.0000001


func has_affordable_upgrade() -> bool:
	for ability: StringName in UPGRADES:
		if can_purchase(ability):
			return true
	return false


func purchase(ability: StringName) -> bool:
	if not can_purchase(ability):
		return false
	var cost := upgrade_cost(ability)
	current_mass = maxf(reserve_mass(), current_mass - cost)
	target_mass = maxf(reserve_mass(), target_mass - cost)
	_ranks[ability] = rank_of(ability) + 1
	var old_tier := current_tier_index
	current_tier_index = _compute_tier_index(current_mass)
	mass_changed.emit(current_mass, target_mass, get_volume())
	if current_tier_index != old_tier:
		growth_tier_changed.emit(current_tier_index, get_current_tier())
	upgrade_purchased.emit(ability, rank_of(ability), cost)
	return true


func tier_after(ability: StringName) -> String:
	return body_label(current_mass - upgrade_cost(ability))


func get_volume() -> float:
	var rho: float = maxf(0.05, stats.density) if stats != null else 1.0
	return current_mass / rho


func get_natural_cube_side() -> float:
	return pow(get_volume(), 1.0 / 3.0)


func get_current_tier() -> Dictionary:
	return GROWTH_TIERS[clampi(current_tier_index, 0, GROWTH_TIERS.size() - 1)]


func get_max_tentacles() -> int:
	return 1 + rank_of(&"tentacles")


func get_threat_level() -> float:
	# Smooth continuous threat interpolation between tiers
	var cur_tier: Dictionary = get_current_tier()
	if current_tier_index >= GROWTH_TIERS.size() - 1:
		return 1.0
	var next_tier: Dictionary = GROWTH_TIERS[current_tier_index + 1]
	var t: float = inverse_lerp(
		float(cur_tier["min_mass"]),
		float(next_tier["min_mass"]),
		current_mass
	)
	return lerpf(float(cur_tier["threat"]), float(next_tier["threat"]), clampf(t, 0.0, 1.0))


func _compute_tier_index(mass_val: float) -> int:
	var idx: int = 0
	for i in range(GROWTH_TIERS.size()):
		if mass_val >= float(GROWTH_TIERS[i]["min_mass"]):
			idx = i
	return idx
