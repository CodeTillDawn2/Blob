extends RefCounted
## Each district uses its starting cube side as one world unit. Distance and speed
## stay independent of mass, so no morph or launch can skip a lock or its meals.
const LENGTH := 48.0
const SPEED := 3.0
const LOCKS := 40
const MEALS := 3
const DISTRICTS := ["Mortar Cracks", "Millet Wash", "Hatchery", "Silt Gardens",
	"Spore Steps", "Iron Gut", "Ember Run", "Root Cellar", "Blind Canal", "The Last Sump"]
# Green gap, low lintel, hot grate, sliding gap. Additional crossings teach
# narrow bars, pipe, tower, bridge, wall, dash, valve, lock, metal and stealth.
const COURSE := [
	"GLN GHV NLG VHL", "LTG BNL TGB NBL", "GHW DWH BHD WTG", "VMP KGV MPL NKV",
	"GSC SBG CSD WPS", "LKM SLG GLK MPS", "SHD GHC SHS WDM", "LHS HSL KTW CPL",
	"SPM HSS BLC SWH", "VKL TMD HBP WCS"]
const FOOD_Z: Array[float] = [3.3, 14., 24., 34., 42.]
const BARS: Array[float] = [9., 19., 29.]
const DIET := [
	[106,131,132], [107,132,131], [108,133,134], [134,133,108], [135,136,134],
	[136,135,133], [137,138,136], [138,137,135], [139,140,138], [140,139,137]]
var live_food := {}
var lock := 0
var eaten := 0
var taken: Array[bool] = [false,false,false,false,false]
var x := 0.0
var z := 0.0
var height := 0.0
var vertical := 0.0
var elapsed := 0.0
var flat := false
var won := false
var pulse := 0.0
var blocked := -1
var spent_kg := 0.0
var regrow := false
var width := 1.0
var slipping := false
var tower := false
var bridge := false
var stick := false
var clinging := false
var in_pipe := false
var ledge := false
var launch_time := 0.0
var launch_x := 0.0
var launched := false
var diving := false
var splash_time := 0.0
var splash_unlocked := false
var landing := 0.0
var opened: Array[bool] = [false, false, false]
var pins := 0
var carrying := false
var cargo := Vector2.ZERO
var cargo_gate := -1
var _jump_held := false
var _jump_buffer := 0.0
var _was_flatten := false
var _can_cut := false
var _pipe_start := -1.0
var loose_kg := 0.0
var loose_at := Vector2.ZERO
var hit_time := 0.0


func district() -> int:
	return lock >> 2


func full_kg() -> float:
	return 0.001 * pow(30.48, 3.0 * (lock * MEALS + eaten) / (LOCKS * MEALS))


func size_cm() -> float:
	return pow((full_kg() - spent_kg) * 1000.0, 1.0 / 3.0)


func units_per_cm() -> float:
	return 1.0 / pow(30.48, district() / 10.0)


func side() -> float:
	return size_cm() * units_per_cm()


func food_z(i: int) -> float:
	if live_food.has(i):
		return live_food[i].y
	# A shoal at the entrance of every second lock rewards a multi-cast.
	if lock % 2 == 1:
		return 3.4 + 0.45 * absf(i - 2)
	return FOOD_Z[i]


func food_x(i: int) -> float:
	if live_food.has(i):
		return live_food[i].x
	if lock % 2 == 1:
		return (i - 2) * 1.35
	if i == 0 and lock == 0:
		return 0.0
	return 1.45 * (((i * 3 + lock * 2 + district() + i * i * lock) % 5) - 2)


func food_available(i: int) -> bool:
	return not taken[i] and (eaten < MEALS or spent_kg > 0.0)


func eat(i: int) -> bool:
	if not food_available(i):
		return false
	taken[i] = true
	if eaten < MEALS:
		eaten += 1
		spent_kg = maxf(0.0, spent_kg - full_kg() * 0.04)
	else:
		spent_kg = maxf(0.0, spent_kg - full_kg() * 0.25)
	pulse = 1.0
	return true


func kind(i: int) -> String:
	return COURSE[district()][(lock % 4) * 4 + i]


func gap(i: int) -> float:
	if kind(i) == "S":
		return 2.65 * sin(elapsed * (0.85 + district() * 0.065) + i)
	if kind(i) == "N":
		return 0.0
	return 2.45 * (((lock + i * 2 + district()) % 3) - 1)


func next_bar() -> int:
	for i in 3:
		if z < BARS[i]:
			return i
	return -1


func path_clear(destination_z: float) -> bool:
	var i := next_bar()
	return i < 0 or destination_z < BARS[i] or opened[i]


func pin_lit() -> bool:
	return fmod(elapsed, 1.15) < 0.55


func pull(i: int) -> void:
	if i < 0 or i >= 3 or opened[i]:
		return
	if kind(i) == "V":
		opened[i] = true
	elif kind(i) == "K":
		if side() >= 1.22:
			opened[i] = true
		elif pin_lit():
			pins += 1
			opened[i] = pins >= 3


func set_cargo() -> void:
	carrying = false
	cargo_gate = -1
	for i in 3:
		if kind(i) == "M":
			cargo_gate = i
			cargo = Vector2(-1.35, BARS[i] - 4.0)
			break


func drop_cargo(point: Vector2) -> void:
	if cargo_gate < 0:
		return
	carrying = false
	cargo = Vector2(clampf(point.x, -3.7, 3.7), clampf(point.y, 0.5, BARS[cargo_gate] - 0.7))
	if cargo.distance_to(Vector2(0.0, BARS[cargo_gate] - 1.0)) <= 1.15:
		opened[cargo_gate] = true
		cargo = Vector2(0.0, BARS[cargo_gate] - 1.0)


func can_pass(i: int) -> bool:
	if opened[i]:
		return true
	match kind(i):
		"L": return flat
		"H": return height >= 0.64
		"N": return absf(x) < 0.46 and (slipping or width <= 0.5)
		"P": return slipping and absf(x) < 0.82
		"T": return tower or clinging
		"W": return height >= 1.65 and (clinging or launched or vertical > 0.0)
		"B": return bridge or clinging or launched
		"D": return launched
		"C": return flat or clinging or splash_time > 0.0
		"V", "K", "M": return false
	return absf(x - gap(i)) <= 1.72 - side() * (0.72 if flat else width * 0.5)


func launch(direction: float, strength: float) -> void:
	launch_time = 0.45 + 0.62 * strength
	launch_x = direction * 4.0
	launched = strength >= 0.60
	vertical = 4.0 + strength * 4.0
	clinging = false
	_can_cut = false


func _watch_hit() -> void:
	if hit_time > 0.0 or loose_kg > 0.0:
		return
	hit_time = 1.0
	loose_kg = maxf(0.0, minf(0.05 * full_kg(), full_kg() * 0.5 - spent_kg))
	spent_kg += loose_kg
	loose_at = Vector2(clampf(x + (1.1 if x <= 0.0 else -1.1),-4.0,4.0), z - 1.0)


func _air(dt: float, forward: float, crouch: bool, jump: bool) -> void:
	var i := next_bar()
	var on_wall: bool = i >= 0 and kind(i) in ["W","T"] and BARS[i] - z < 0.85
	var on_bank := absf(x) > 3.55
	clinging = stick and (on_wall or on_bank) and launch_time <= 0.0 and not diving
	if jump and not _jump_held:
		_jump_buffer = 0.13
	_jump_held = jump
	flat = crouch and not jump and height <= 0.0 and not clinging and launch_time <= 0.0
	if crouch and not _was_flatten and height > 0.0 and splash_unlocked and splash_time <= 0.0:
		diving = true
		clinging = false
		launch_time = 0.0
		launched = false
	_was_flatten = crouch
	if _jump_buffer > 0.0 and (height <= 0.0 or clinging) and not flat and not diving:
		vertical = 6.8
		_can_cut = true
		_jump_buffer = 0.0
		if clinging:
			if on_bank:
				x -= signf(x) * 0.6
			clinging = false
			launch_time = 0.32
			launch_x = -signf(x) * 3.0 if on_bank else 0.0
	_jump_buffer = maxf(0.0, _jump_buffer - dt)
	if _can_cut and not jump:
		vertical = minf(vertical, vertical * 0.5)
		_can_cut = false
	if clinging:
		vertical = 0.0
		height = clampf(height + forward * dt * 3.8, 0.0, 2.45)
	else:
		vertical = -14.0 if diving else vertical - dt * 17.0
		height = maxf(0.0, height + vertical * dt)
	if height <= 0.0:
		if vertical < -2.5:
			landing = 1.0
		vertical = 0.0
		if diving:
			diving = false
			splash_time = 1.4
			var here := Vector2(x,z)
			for n in 5:
				if path_clear(food_z(n)) and here.distance_to(Vector2(food_x(n),food_z(n))) < 2.9:
					eat(n)
			if i >= 0 and kind(i) == "C" and BARS[i] - z < 2.9:
				opened[i] = true


func step(dt: float, motion: Vector2, crouch: bool, jump: bool) -> void:
	if won:
		return
	elapsed += dt
	pulse = maxf(0.0, pulse - dt * 3.0)
	landing = maxf(0.0, landing - dt * 4.0)
	splash_time = maxf(0.0, splash_time - dt)
	hit_time = maxf(0.0, hit_time - dt)
	if regrow:
		spent_kg = maxf(0.0, spent_kg - dt * full_kg() * 0.035)
	var move := motion.limit_length()
	_air(dt, move.y, crouch, jump)
	if launch_time > 0.0:
		move = Vector2(launch_x / 5.0, 1.0)
		launch_time = maxf(0.0, launch_time - dt)
	else:
		launched = false
	x = clampf(x + move.x * dt * 5.0, -4.0, 4.0)
	var next := maxf(0.0, z + move.y * dt * SPEED)
	blocked = -1
	for i in 3:
		var d: float = BARS[i]
		if z < d and next >= d:
			if not can_pass(i):
				next = d - 0.001
				blocked = i
				if kind(i) == "C":
					_watch_hit()
			else:
				if kind(i) == "P":
					_pipe_start = d
				if kind(i) in ["W","T"]:
					ledge = true
					height = maxf(height, 1.65)
				if kind(i) in ["D","C"]:
					opened[i] = true
	z = next
	if loose_kg > 0.0 and Vector2(x,z).distance_to(loose_at) < (2.9 if splash_time > 1.1 else 0.68):
		spent_kg = maxf(0.0, spent_kg - loose_kg)
		loose_kg = 0.0
	in_pipe = _pipe_start >= 0.0 and z >= _pipe_start and z < _pipe_start + 2.8
	if in_pipe:
		x = 1.15 * sin(PI * (z - _pipe_start) / 2.8)
	else:
		_pipe_start = -1.0
	ledge = ledge and height > 0.0
	for i in 5:
		if absf(z - food_z(i)) < 0.94 and absf(x - food_x(i)) < side() * 0.55 + 0.48 and height < 0.7:
			eat(i)
	# All five can be revisited. Passive regrowth always resolves a late purchase.
	if eaten < MEALS or absf(x) > 1.6 or (lock == LOCKS - 1 and spent_kg > 0.0):
		z = minf(z, LENGTH - 1.0)
	if z >= LENGTH:
		if lock == LOCKS - 1:
			won = true
			z = LENGTH
		else:
			loose_kg = 0.0
			live_food.clear()
			lock += 1
			eaten = 0
			taken.fill(false)
			opened.fill(false)
			pins = 0
			set_cargo()
			z -= LENGTH
