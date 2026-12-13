class_name SewerEscapeController
extends Node3D
## Directs Mote's Sewer Escape proof-of-concept Stealth, Combat & Scale-Gated Physics Puzzle Game!
##
## Extreme Micro-to-Macro Scale Arc (0.008 kg / 0.20 m droplet -> 2.40+ kg / 1.34 m sewer monster!):
##   Stage 1 (0.008 -> 0.055 kg) — THE DRIP BASIN (House Flies):
##       Ultra-tiny droplet! Stay stealthy in shadow puddles & walls; catch 3 hovering House Flies via
##       Wall Stick [V] + Slingshot [LMB] or Tentacle [F]. Oversized Roaches patrol nearby as dangerous predators!
##   Stage 2 (0.055 -> 0.250 kg) — SLUICE GATE, BRICK CRACK & PIPE MAZE (Sewer Roaches):
##       Now big enough to ambush Roaches! Flatten [C] under the 0.24 m sluice gate, Slip [Shift] through
##       the narrow brick crack, & Flow [Shift] through the curved sewer pipe into the sealed vault.
##       (Scale gate: tiny Mote is physically too short to bridge the 1.85 m Flooded Sluice Chasm!)
##   Stage 3 (0.250 -> 0.900 kg) — FLOODED CHASM, WEIGHT PLATE & CISTERN (Giant Sewer Beetles):
##       Now large enough for Rigid Bridge [B] to span the 1.85 m chasm AND Tower [E] + L-Path Ledge Flow [W]
##       up the 1.15 m cistern! Combat: Giant Beetles have armored front pincers — STUN them with Slingshot
##       Slam [LMB] / Tentacle Wrap [F] or Ambush from stealth! Depress the 0.40 kg Counterweight Pressure Plate
##       (with Mote's growing mass OR dropped brass coins [X]) to raise the Cistern Portcullis!
##   Stage 4 (0.900 -> 2.400 kg) — SPRING SLUICE, STORM GRATE & RAT WARREN (Sewer Rats):
##       Yank the Spring Sluice Wheel [F Tentacle] to disable the scalding steam jet, then Jail-Bar Strain [Shift]
##       through the vertical iron bars (straining out metal coins!). Outmaneuver/stun lunging Sewer Rats
##       with multi-tentacle wraps & slingshot slams; watch slow gruesome acid dissolution expose InnerSkeleton!
##   Stage 5 (>= 2.400 kg) — ROTTED BARRICADE & SUNLIT EMERGENCE SHAFT:
##       Smash the Rotted Drain Barricade with a high-mass Slingshot [Hold LMB], climb the 5.5 m sunlit brick
##       shaft via Wall Stick [V] + Wall Slingshot [LMB], blast open the 3.5 kg cast-iron Well Cover, & EMERGE!

const SEWER_PREY_SCENE: PackedScene = preload("res://scenes/world/sewer_prey.tscn")
const TEST_GYM_SCENE_PATH: String = "res://scenes/playground/test_gym.tscn"

const ROACH_UNLOCK_MASS: float = 0.055
const BEETLE_UNLOCK_MASS: float = 0.250
const RAT_UNLOCK_MASS: float = 0.900
const EMERGE_UNLOCK_MASS: float = 2.400

@onready var hero: GelatinousHero = $GelatinousHero
@onready var hero_hud: HeroHUD = $HeroHUD
@onready var sewer_hud: SewerHUD = $SewerHUD
@onready var prey_container: Node3D = $PreyContainer
@onready var manhole_lid: RigidBody3D = $SunlitEmergence/ManholeLid
@onready var emergence_trigger: Area3D = $SunlitEmergence/EmergenceTrigger
@onready var chasm_respawn_area: Area3D = $FloodedChasmZone/ChasmHazardTrigger

# Interactive Scale & Ability Puzzle Nodes
@onready var cistern_plate: SewerPressurePlate = $FloodedChasmZone/CisternCounterweightPlate
@onready var cistern_security_gate: CSGBox3D = $FloodedChasmZone/CisternSecurityGate
@onready var steam_valve: SewerValveLever = $RatWarrenZone/SteamShutoffValve
@onready var steam_jet: SteamHazardJet = $RatWarrenZone/SteamHazardJet
@onready var shaft_barricade: BreakableDrainPlank = $SunlitEmergence/ShaftWoodBarricade

var _counts: Array[int] = [0, 0, 0, 0] # Flies, Roaches, Beetles, Rats digested
var _stealth_ambushes: int = 0
var _times_damaged: int = 0
var _elapsed_sec: float = 0.0
var _demo_completed: bool = false
var _lid_opened: bool = false
var _gate_open: bool = false
var _gate_closed_y: float = 2.55
var _last_stage: int = -1
var _props_container: Node3D
var _doors_container: Node3D
var _locked_doors: Array[LockableSewerDoor] = []

var _prop_specs: Array[Dictionary] = [
	# Zone 2: Lightweight Iron Nails for stealth distraction & roach bonks!
	{"pos": Vector3(-1.6, 0.22, -2.0), "kind": NonOrganicRemnant.PropKind.IRON_NAIL, "name": "Iron Nail", "min_mass": 0.03, "weight": 0.12},
	{"pos": Vector3(1.7, 0.22, -3.2), "kind": NonOrganicRemnant.PropKind.IRON_NAIL, "name": "Iron Nail", "min_mass": 0.03, "weight": 0.12},
	# Zone 3: Heavy Brass Counterweight (carry up the cistern & drop [Tap X] onto the 0.40 kg Pressure Plate!)
	{"pos": Vector3(-2.1, 0.28, -14.8), "kind": NonOrganicRemnant.PropKind.BRASS_WEIGHT, "name": "Brass Counterweight", "min_mass": 0.24, "weight": 0.42},
	# Zone 4: Heavy Iron Torcs for distracting & bonk-stunning Sewer Rats!
	{"pos": Vector3(-2.6, 1.45, -23.0), "kind": NonOrganicRemnant.PropKind.IRON_TORC, "name": "Iron Torc", "min_mass": 0.80, "weight": 0.35},
	{"pos": Vector3(2.4, 1.45, -24.1), "kind": NonOrganicRemnant.PropKind.IRON_TORC, "name": "Iron Torc", "min_mass": 0.80, "weight": 0.35},
]

var _prey_specs: Array[Dictionary] = [
	# Zone 1: Drip Basin — 4 House Flies (0.008 -> 0.068 kg after 3–4 flies!)
	{"pos": Vector3(-1.3, 0.72, 3.8), "tier": SewerPrey.SewerPreyTier.FLY, "name": "Drip Basin Fly", "min_mass": 0.006, "nut": 0.017, "fhp": 22.0, "shp": 0.0, "rad": 1.0, "spd": 1.35},
	{"pos": Vector3(1.5, 1.15, 3.0), "tier": SewerPrey.SewerPreyTier.FLY, "name": "Wall-Buzz Fly", "min_mass": 0.006, "nut": 0.017, "fhp": 22.0, "shp": 0.0, "rad": 0.95, "spd": 1.45},
	{"pos": Vector3(0.0, 1.35, 1.8), "tier": SewerPrey.SewerPreyTier.FLY, "name": "Lantern Fly", "min_mass": 0.006, "nut": 0.017, "fhp": 22.0, "shp": 0.0, "rad": 1.15, "spd": 1.50},
	{"pos": Vector3(-2.1, 1.10, 2.2), "tier": SewerPrey.SewerPreyTier.FLY, "name": "Drain Fly", "min_mass": 0.006, "nut": 0.018, "fhp": 22.0, "shp": 0.0, "rad": 0.85, "spd": 1.40},

	# Zone 2: Under-Gate, Brick Crack & Curved Pipe Alcove — 4 Sewer Roaches (0.055 -> 0.30 kg!)
	{"pos": Vector3(0.0, 0.25, -4.4), "tier": SewerPrey.SewerPreyTier.ROACH, "name": "Sluice Gate Roach", "min_mass": ROACH_UNLOCK_MASS, "nut": 0.068, "fhp": 38.0, "shp": 0.0, "rad": 1.1, "spd": 1.85},
	{"pos": Vector3(-4.4, 0.25, -5.6), "tier": SewerPrey.SewerPreyTier.ROACH, "name": "Brick-Crack Roach", "min_mass": ROACH_UNLOCK_MASS, "nut": 0.068, "fhp": 38.0, "shp": 0.0, "rad": 0.9, "spd": 1.9},
	{"pos": Vector3(5.6, 0.25, -6.2), "tier": SewerPrey.SewerPreyTier.ROACH, "name": "Pipe-Vault Roach", "min_mass": ROACH_UNLOCK_MASS, "nut": 0.068, "fhp": 38.0, "shp": 0.0, "rad": 0.85, "spd": 1.8},
	{"pos": Vector3(0.8, 0.25, -7.8), "tier": SewerPrey.SewerPreyTier.ROACH, "name": "Culvert Roach", "min_mass": ROACH_UNLOCK_MASS, "nut": 0.072, "fhp": 38.0, "shp": 0.0, "rad": 1.15, "spd": 1.95},

	# Zone 3: Flooded Sluice Chasm & Raised Cistern — 3 Giant Sewer Beetles (0.25 -> 1.02 kg!)
	{"pos": Vector3(0.0, 0.30, -14.8), "tier": SewerPrey.SewerPreyTier.BEETLE, "name": "Chasm-Side Beetle", "min_mass": BEETLE_UNLOCK_MASS, "nut": 0.24, "fhp": 68.0, "shp": 26.0, "rad": 1.05, "spd": 1.30},
	{"pos": Vector3(-1.3, 1.45, -17.6), "tier": SewerPrey.SewerPreyTier.BEETLE, "name": "Cistern Stag Beetle", "min_mass": BEETLE_UNLOCK_MASS, "nut": 0.25, "fhp": 68.0, "shp": 26.0, "rad": 1.0, "spd": 1.25},
	{"pos": Vector3(1.5, 1.45, -18.2), "tier": SewerPrey.SewerPreyTier.BEETLE, "name": "Buckler Beetle", "min_mass": BEETLE_UNLOCK_MASS, "nut": 0.25, "fhp": 68.0, "shp": 26.0, "rad": 1.0, "spd": 1.25},

	# Zone 4: Storm Grate & Rat Warren — 3 Sewer Rats (0.90 -> 2.55+ kg!)
	{"pos": Vector3(-1.6, 1.45, -24.4), "tier": SewerPrey.SewerPreyTier.RAT, "name": "Warren Sewer Rat", "min_mass": RAT_UNLOCK_MASS, "nut": 0.52, "fhp": 100.0, "shp": 42.0, "rad": 1.35, "spd": 2.15},
	{"pos": Vector3(1.8, 1.45, -25.2), "tier": SewerPrey.SewerPreyTier.RAT, "name": "Brass-Ring Rat", "min_mass": RAT_UNLOCK_MASS, "nut": 0.52, "fhp": 100.0, "shp": 42.0, "rad": 1.35, "spd": 2.25},
	{"pos": Vector3(0.0, 1.45, -26.8), "tier": SewerPrey.SewerPreyTier.RAT, "name": "Alpha Drain Rat", "min_mass": RAT_UNLOCK_MASS, "nut": 0.58, "fhp": 115.0, "shp": 46.0, "rad": 1.45, "spd": 2.35},
]


func _ready() -> void:
	if hero != null:
		hero.add_to_group("hero")
		if hero_hud != null:
			hero.hero_state_updated.connect(hero_hud.update_telemetry)
		hero.hero_damaged.connect(_on_hero_damaged)
		if hero.digestion != null:
			hero.digestion.remnant_picked_up.connect(_on_remnant_picked_up)
			hero.digestion.remnant_pickup_blocked.connect(_on_remnant_pickup_blocked)
			hero.digestion.remnant_launched.connect(_on_remnant_launched)
			hero.digestion.projectile_hit_enemy.connect(_on_projectile_combat_hit)
	_props_container = Node3D.new()
	_props_container.name = "PropsContainer"
	add_child(_props_container)
	_doors_container = Node3D.new()
	_doors_container.name = "LockedDoorsContainer"
	add_child(_doors_container)

	# Host seamless same-map Scale-Aware LOD Manager + micro-world sewer rubble/moss detail layers!
	var lod_mgr := ScaleLODManager.new()
	lod_mgr.name = "ScaleLODManager"
	add_child(lod_mgr)
	_spawn_micro_world_details()
	if sewer_hud != null:
		sewer_hud.replay_requested.connect(_reset_sewer_run)
		sewer_hud.open_test_gym_requested.connect(_open_test_gym)
	if emergence_trigger != null:
		emergence_trigger.body_entered.connect(_on_emergence_trigger_entered)
	if chasm_respawn_area != null:
		chasm_respawn_area.body_entered.connect(_on_chasm_fell_in)
	if manhole_lid != null:
		manhole_lid.freeze = true
	if cistern_security_gate != null:
		_gate_closed_y = cistern_security_gate.position.y
	if cistern_plate != null:
		cistern_plate.plate_activated.connect(_on_cistern_plate_activated)
	if steam_valve != null:
		steam_valve.valve_pulled.connect(_on_steam_valve_pulled)
	if shaft_barricade != null:
		shaft_barricade.plank_shattered.connect(_on_barricade_shattered)
		shaft_barricade.break_blocked.connect(_on_barricade_blocked)

	_spawn_all_prey()
	_spawn_all_props()
	_spawn_locked_doors()
	_refresh_mission_hud()
	if sewer_hud != null:
		sewer_hud.show_toast("You wake as a microscopic 0.008 kg droplet. Hide in puddles [C] and hunt House Flies to grow!", 4.8)


func _process(delta: float) -> void:
	if not _demo_completed:
		_elapsed_sec += delta
	if cistern_security_gate != null:
		var target_y: float = (_gate_closed_y + 2.6) if _gate_open else _gate_closed_y
		cistern_security_gate.position.y = lerpf(cistern_security_gate.position.y, target_y, 1.0 - exp(-4.5 * delta))
	_check_manhole_lid_unlock()
	_refresh_mission_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_level"):
		_reset_sewer_run()
	elif event.is_action_pressed("switch_mode"):
		_open_test_gym()


func _spawn_all_prey() -> void:
	if prey_container == null:
		return
	for c in prey_container.get_children():
		c.queue_free()

	for spec in _prey_specs:
		var p: SewerPrey = SEWER_PREY_SCENE.instantiate() as SewerPrey
		p.tier = spec["tier"]
		p.display_name = String(spec["name"])
		p.min_hero_mass_to_engulf = float(spec["min_mass"])
		p.nutrition_mass = float(spec["nut"])
		p.flesh_hp = float(spec["fhp"])
		p.skeleton_hp = float(spec["shp"])
		p.patrol_radius = float(spec["rad"])
		p.move_speed = float(spec["spd"])
		p.position = spec["pos"]
		p.prey_fully_digested.connect(_on_prey_digested)
		p.engulf_blocked.connect(_on_prey_engulf_blocked)
		p.stealth_ambush_triggered.connect(_on_stealth_ambush)
		p.predator_spotted_hero.connect(_on_predator_spotted)
		prey_container.add_child(p)


func _spawn_all_props() -> void:
	if _props_container == null:
		return
	for c in _props_container.get_children():
		c.queue_free()
	for spec in _prop_specs:
		var rem := NonOrganicRemnant.new()
		rem.remnant_name = String(spec["name"])
		rem.prop_kind = spec["kind"]
		rem.min_hero_mass_to_carry = float(spec["min_mass"])
		rem.plate_weight_value = float(spec["weight"])
		rem.hold_until_ejected = true
		rem.position = spec["pos"]
		_props_container.add_child(rem)


func _spawn_micro_world_details() -> void:
	## Scatters damp pebbles & moss tufts that look huge and rich when Mote is 0.20 m tiny,
	## then automatically cull to zero draw calls once Mote grows into a multi-meter monster!
	for spec in [
		{"name": "BasinMicroRubble", "pos": Vector3(0.0, 0.0, 3.6), "area": Vector2(6.8, 5.6), "n": 42},
		{"name": "MazeMicroRubble", "pos": Vector3(0.0, 0.0, -5.2), "area": Vector2(8.0, 7.6), "n": 48},
		{"name": "CisternMicroMoss", "pos": Vector3(0.0, 1.15, -18.0), "area": Vector2(6.5, 4.6), "n": 32},
	]:
		var cl := MicroDetailCluster.new()
		cl.name = String(spec["name"])
		cl.position = spec["pos"]
		cl.cluster_area = spec["area"]
		cl.item_count = int(spec["n"])
		cl.detail_scale = 0.11
		add_child(cl)


func _spawn_locked_doors() -> void:
	if _doors_container == null:
		return
	for c in _doors_container.get_children():
		c.queue_free()
	_locked_doors.clear()

	# Door 1 (Zone 2 Roach Maze): Locked Sewer Maintenance Door — pick silently when tiny (< 0.85 kg)
	# OR come back huge and rip it clean off its hinges!
	var d1 := LockableSewerDoor.new()
	d1.name = "MaintenanceDoor"
	d1.door_name = "Maintenance Locker Door"
	d1.door_size = Vector3(2.2, 2.5, 0.22)
	d1.pins_required = 3
	d1.rip_door_mass = 0.85
	d1.position = Vector3(1.55, 0.0, -5.8)
	d1.rotation.y = PI * 0.5
	_connect_door(d1)
	_doors_container.add_child(d1)
	_locked_doors.append(d1)

	# Door 2 (Zone 4 Rat Warren -> Emergence Approach): Heavy Iron Gatehouse Door —
	# pick quietly at 0.90-1.15 kg to stay stealthed, OR grow >= 1.15 kg and RIP IT OFF ITS HINGES!
	var d2 := LockableSewerDoor.new()
	d2.name = "WarrenGatehouseDoor"
	d2.door_name = "Warren Iron Door"
	d2.door_size = Vector3(3.4, 2.7, 0.26)
	d2.pins_required = 3
	d2.rip_door_mass = 1.15
	d2.position = Vector3(0.0, 1.15, -28.6)
	_connect_door(d2)
	_doors_container.add_child(d2)
	_locked_doors.append(d2)


func _connect_door(door: LockableSewerDoor) -> void:
	door.lock_pin_set.connect(func(dn: String, p: int, tot: int) -> void:
		if sewer_hud != null:
			sewer_hud.show_toast("Tentacle Lockpick: %s pin %d/%d set!" % [dn, p, tot], 1.8)
	)
	door.lock_picked_open.connect(func(dn: String) -> void:
		if sewer_hud != null:
			sewer_hud.show_toast("SILENTLY PICKED %s! Brass Padlock dropped on floor!" % dn, 3.2)
	)
	door.door_ripped_off_hinges.connect(func(dn: String) -> void:
		if sewer_hud != null:
			sewer_hud.show_toast("RIPPED %s CLEAN OFF ITS HINGES! (Loud crash — predators alerted!)" % dn, 3.6)
	)
	door.lockpick_fumbled.connect(func(dn: String) -> void:
		if sewer_hud != null:
			sewer_hud.show_toast("Rattled %s lock! Tap [F / X] inside the glowing green sweet-spot!" % dn, 2.4)
	)


func _on_remnant_picked_up(rem: NonOrganicRemnant) -> void:
	if sewer_hud != null and rem != null:
		var hero_m: float = hero.growth.current_mass if (hero != null and hero.growth != null) else 0.5
		var prof: Dictionary = rem.compute_launch_profile(hero_m, 1.0)
		sewer_hud.show_toast("Absorbed %s [%s]! Max Hurl: %.0f m/s (%.1fx mass) — Tap [X] Drop / Hold [X] Hurl!" % [
			rem.remnant_name, String(prof["type_label"]), float(prof["speed"]), float(prof["mass_ratio"])
		], 3.4)


func _on_remnant_pickup_blocked(required_mass: float, item_name: String) -> void:
	if sewer_hud != null:
		if required_mass > 0.001:
			sewer_hud.show_toast("Too small to carry %s! Grow to %.2f kg first." % [item_name, required_mass], 2.8)
		else:
			sewer_hud.show_toast(item_name, 2.6)


func _on_remnant_launched(rem: NonOrganicRemnant, speed: float, profile: Dictionary) -> void:
	if sewer_hud != null and rem != null and speed >= 5.0:
		var super_tag: String = "SUPERSONIC " if bool(profile.get("is_supersonic", false)) else ""
		sewer_hud.show_toast("%s%s HURL! %s at %.0f m/s (%.1fx mass ratio)!" % [
			super_tag, String(profile.get("type_label", "METAL")), rem.remnant_name, speed, float(profile.get("mass_ratio", 1.0))
		], 2.6)


func _on_projectile_combat_hit(item_name: String, target_name: String, ptype_label: String, impact_speed: float, was_supersonic: bool) -> void:
	if sewer_hud != null:
		var prefix: String = "SUPERSONIC CRIT! " if was_supersonic else ""
		sewer_hud.show_toast("%s%s [%s @ %.0f m/s] nailed %s!" % [prefix, item_name, ptype_label, impact_speed, target_name], 3.0)


func _on_prey_digested(tier_idx: int, prey_name: String) -> void:
	if tier_idx >= 0 and tier_idx < _counts.size():
		_counts[tier_idx] += 1
	if sewer_hud != null:
		sewer_hud.show_toast("Dissolved %s! Mote grows larger & deadlier!" % prey_name, 2.4)


func _on_prey_engulf_blocked(required_mass: float, prey_name: String, reason: String) -> void:
	if sewer_hud == null:
		return
	if reason == "armor":
		sewer_hud.show_toast("%s's front pincers are ARMORED! Stun with Slingshot [LMB] / Tentacle [F] or Ambush from stealth!" % prey_name, 3.4)
	else:
		sewer_hud.show_toast("Too tiny for %s! Grow to %.3f kg first (hide with Flatten [C] or Wall Stick [V]!)." % [prey_name, required_mass], 3.0)


func _on_stealth_ambush(prey_name: String) -> void:
	_stealth_ambushes += 1
	if sewer_hud != null:
		sewer_hud.show_toast("STEALTH AMBUSH on %s! Instant Stun + 25%% Bonus Growth!" % prey_name, 2.8)


func _on_predator_spotted(prey_name: String) -> void:
	if sewer_hud != null:
		sewer_hud.show_toast("SPOTTED by %s! Flatten [C] in a shadow puddle, climb a wall [V], or stun [F/LMB]!" % prey_name, 2.8)


func _on_hero_damaged(mass_lost: float, attacker_name: String) -> void:
	_times_damaged += 1
	if sewer_hud != null:
		var hint := "Roll over the loose slime to recover it."
		if hero.growth.rank_of(&"splashdown") > 0:
			hint = "Jump and tap [C] to draw loose slime in."
		sewer_hud.show_toast("%s knocked off %.3f kg. %s" % [attacker_name, mass_lost, hint], 3.2)


func _on_cistern_plate_activated(_plate_name: String) -> void:
	_gate_open = true
	if sewer_hud != null:
		sewer_hud.show_toast("COUNTERWEIGHT TRIGGERED! Cistern Portcullis raised!", 3.4)


func _on_steam_valve_pulled(_valve_name: String) -> void:
	if steam_jet != null:
		steam_jet.set_jet_active(false)
	if sewer_hud != null:
		sewer_hud.show_toast("SPRING SEALED! You can now strain through the Iron Storm Grate [Shift]!", 3.6)


func _on_barricade_shattered(_name: String) -> void:
	if sewer_hud != null:
		sewer_hud.show_toast("BARRICADE SHATTERED! Ascend the Sunlit Emergence Shaft!", 3.4)


func _on_barricade_blocked(min_mass: float, bname: String) -> void:
	if sewer_hud != null:
		sewer_hud.show_toast("%s held firm! Grow to %.2f kg & charge a Rubber-Band Slingshot [Hold LMB]!" % [bname, min_mass], 3.4)


func _check_manhole_lid_unlock() -> void:
	if _lid_opened or hero == null or manhole_lid == null:
		return
	var mass: float = hero.growth.current_mass if hero.growth != null else 0.0
	if mass >= EMERGE_UNLOCK_MASS:
		if hero.global_position.distance_to(manhole_lid.global_position) < 2.2:
			_lid_opened = true
			manhole_lid.freeze = false
			manhole_lid.apply_central_impulse(Vector3(2.8, 7.8, -2.0) * manhole_lid.mass)
			manhole_lid.apply_torque_impulse(Vector3(3.0, 1.5, -2.5))
			hero.play_sfx("victory")
			if sewer_hud != null:
				sewer_hud.show_toast("IRON WELL COVER SHATTERED! Flow out into the sunlight!", 4.2)


func _on_emergence_trigger_entered(body: Node3D) -> void:
	if _demo_completed or body != hero:
		return
	var mass: float = hero.growth.current_mass if hero.growth != null else 0.0
	if mass < EMERGE_UNLOCK_MASS:
		if sewer_hud != null:
			sewer_hud.show_toast("Too light to budge the 3.5 kg cast-iron lid! Grow to %.2f kg in the Rat Warren!" % EMERGE_UNLOCK_MASS, 3.6)
		return

	_demo_completed = true
	hero.play_sfx("victory")
	if sewer_hud != null:
		sewer_hud.show_victory({
			"elapsed_sec": _elapsed_sec,
			"final_mass": mass,
			"flies": _counts[0],
			"roaches": _counts[1],
			"beetles": _counts[2],
			"rats": _counts[3],
			"ambushes": _stealth_ambushes,
			"hits_taken": _times_damaged,
			"remnants_left": hero.digestion.total_remnants_left_behind if hero.digestion != null else 0,
		})


func _on_chasm_fell_in(body: Node3D) -> void:
	if body != hero:
		return
	var mass: float = hero.growth.current_mass if hero.growth != null else 0.0
	hero.return_to_ground(Vector3(0.0, 0.25, -9.8))
	if sewer_hud != null:
		if mass < BEETLE_UNLOCK_MASS:
			sewer_hud.show_toast("You're still too small (%.3f kg) for your Rigid Bridge to span 1.85 m! Eat Roaches until %.2f kg!" % [mass, BEETLE_UNLOCK_MASS], 4.2)
		else:
			sewer_hud.show_toast("Swept back by the sluice current! Tap [B] RIGID BRIDGE to cantilever across!", 3.6)


func _refresh_mission_hud() -> void:
	if hero == null or sewer_hud == null:
		return
	var mass: float = hero.growth.current_mass if hero.growth != null else 0.0
	var side_m: float = hero.growth.get_natural_cube_side() if hero.growth != null else 0.2
	var stage: int = 1
	var title: String = ""
	var desc: String = ""
	var tip: String = ""
	var unlock_lbl: String = ""
	var pct: float = 0.0

	if mass < ROACH_UNLOCK_MASS:
		stage = 1
		title = "STAGE 1 — MICRO-DROPLET (%.2f m) • HOUSE FLIES" % side_m
		desc = "You are tiny! Hide from bigger creatures and snatch hovering House Flies until %.3f kg." % ROACH_UNLOCK_MASS
		tip = "Hide in puddles [C]. Jump or climb [V] toward a fly and tap [F] to pull it in."
		pct = (mass / ROACH_UNLOCK_MASS) * 100.0
		unlock_lbl = "Scale to Roach Tier: %.3f / %.3f kg" % [mass, ROACH_UNLOCK_MASS]
	elif mass < BEETLE_UNLOCK_MASS:
		stage = 2
		title = "STAGE 2 — OOZELET (%.2f m) • SEWER ROACHES" % side_m
		desc = "Ambush Sewer Roaches past the low gate, brick crack & curved pipe — too small to bridge the chasm yet!"
		tip = "Flatten [C] under the gate. Tap [Shift] to slip through the crack and pipe."
		pct = ((mass - ROACH_UNLOCK_MASS) / (BEETLE_UNLOCK_MASS - ROACH_UNLOCK_MASS)) * 100.0
		unlock_lbl = "Scale to Bridge Chasm & Beetles: %.3f / %.3f kg" % [mass, BEETLE_UNLOCK_MASS]
	elif mass < RAT_UNLOCK_MASS:
		stage = 3
		title = "STAGE 3 — STALKER (%.2f m) • GIANT BEETLES" % side_m
		desc = "Bridge the chasm, climb the cistern, weigh down the 0.40 kg plate & stun armored Beetles!"
		tip = "Bridge [B] the gap. Tap [E] and move forward to climb. Stun beetles with [F]."
		pct = ((mass - BEETLE_UNLOCK_MASS) / (RAT_UNLOCK_MASS - BEETLE_UNLOCK_MASS)) * 100.0
		unlock_lbl = "Scale to Rat Warren & Smash Planks: %.2f / %.2f kg" % [mass, RAT_UNLOCK_MASS]
	elif mass < EMERGE_UNLOCK_MASS:
		stage = 4
		title = "STAGE 4 — PREDATOR (%.2f m) • SEWER RATS" % side_m
		desc = "Yank the Sluice Wheel [F], strain through the Storm Grate [Shift], & hunt lunging Sewer Rats!"
		tip = "Watch for red eyes. Cling to the wall [V] or interrupt a lunge with [F/LMB]."
		pct = ((mass - RAT_UNLOCK_MASS) / (EMERGE_UNLOCK_MASS - RAT_UNLOCK_MASS)) * 100.0
		unlock_lbl = "Scale to Break Well Cover: %.2f / %.2f kg" % [mass, EMERGE_UNLOCK_MASS]
	else:
		stage = 5
		title = "STAGE 5 — SEWER MONSTER (%.2f m) • EMERGE!" % side_m
		desc = "Massive enough to smash the rotted planks & burst the cast-iron well cover into sunlight!"
		tip = "Charge [LMB] to break the barricade. Stick [V] to the shaft and aim upward to launch."
		pct = 100.0
		unlock_lbl = "EMERGENCE READY! (%.2f kg >= %.2f kg)" % [mass, EMERGE_UNLOCK_MASS]

	if stage != _last_stage and _last_stage != -1:
		sewer_hud.show_toast("SCALE UNLOCKED: %s" % title, 3.8)
	_last_stage = stage

	var f_mark: String = "[x]" if _counts[0] >= 3 else "[ ]"
	var r_mark: String = "[x]" if _counts[1] >= 3 else "[ ]"
	var b_mark: String = "[x]" if _counts[2] >= 3 else "[ ]"
	var rat_mark: String = "[x]" if _counts[3] >= 3 else "[ ]"
	var checklist: String = "%s Flies: %d/3   %s Roaches: %d/3\n%s Giant Beetles: %d/3   %s Sewer Rats: %d/3   |  Ambushes: %d" % [
		f_mark, _counts[0], r_mark, _counts[1], b_mark, _counts[2], rat_mark, _counts[3], _stealth_ambushes
	]

	sewer_hud.update_mission({
		"using_gamepad": hero.using_gamepad,
		"stage_title": title,
		"objective_desc": desc,
		"ability_tip": tip,
		"checklist": checklist,
		"mass_progress_pct": pct,
		"unlock_label": unlock_lbl,
	})


func _reset_sewer_run() -> void:
	# Recreate the player as well as the world. No active moves, swallowed prey or drops carry over.
	get_tree().reload_current_scene()


func _open_test_gym() -> void:
	get_tree().change_scene_to_file(TEST_GYM_SCENE_PATH)
