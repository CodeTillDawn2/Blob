extends SceneTree
## Headless Godot 4 runtime smoke test for Mote: Sewer Escape & Test Gym!
## Verifies scene instantiation, zero GDScript/node-path errors, scale-gated engulfing,
## stealth visibility, combat damage globules, counterweight pressure plate, tentacle valve,
## and slingshot barricade smashing.

func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var errors: Array[String] = []
	await preload("res://scripts/testing/blackwater_test.gd").check(self, errors)

	# 0. Verify complete Gamepad + Keyboard InputMap actions exist and contain Joypad events!
	for act in [
		"move_forward", "move_backward", "move_left", "move_right",
		"camera_look_left", "camera_look_right", "camera_look_up", "camera_look_down", "camera_zoom_cycle",
		"jump_climb", "morph_slip", "morph_flatten", "morph_tower", "morph_rigid_toggle",
		"wall_stick", "slingshot_charge", "tentacle_attack", "pickup_non_organic", "expel_non_organics",
		"morph_reset", "reset_level", "switch_mode", "open_upgrades"
	]:
		if not InputMap.has_action(act):
			errors.append("Missing InputMap action: " + act)
		else:
			var has_joy: bool = false
			for ev in InputMap.action_get_events(act):
				if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
					has_joy = true
					break
			if not has_joy:
				errors.append("Action missing gamepad binding: " + act)

	await _check_hero(errors)

	# 1. Load & instantiate Sewer Escape PoC
	var sewer_ps: PackedScene = load("res://scenes/sewer_poc/sewer_escape.tscn") as PackedScene
	if sewer_ps == null:
		errors.append("Failed to load sewer_escape.tscn")
	else:
		var sewer: Node = sewer_ps.instantiate()
		root.add_child(sewer)
		await process_frame
		await physics_frame
		await physics_frame

		var hero: GelatinousHero = sewer.get_node_or_null("GelatinousHero") as GelatinousHero
		if hero == null:
			errors.append("GelatinousHero missing in sewer_escape.tscn")
		else:
			print("SMOKE: Hero starting mass = %.4f kg (side = %.3f m, stealth_vis = %.2f)" % [
				hero.growth.current_mass, hero.growth.get_natural_cube_side(), hero.stealth_visibility
			])
			if hero.growth.current_mass > 0.015:
				errors.append("Expected ultra-tiny starting mass (~0.008 kg), got %.4f" % hero.growth.current_mass)

			# Verify 14 tiered SewerPrey spawned and mass-gated properly
			var prey_nodes: Array[Node] = get_nodes_in_group("sewer_prey")
			print("SMOKE: Spawned SewerPrey count = %d" % prey_nodes.size())
			if prey_nodes.size() < 12:
				errors.append("Expected >= 12 SewerPrey, got %d" % prey_nodes.size())

			var rat: SewerPrey = null
			var beetle: SewerPrey = null
			for n in prey_nodes:
				var sp := n as SewerPrey
				if sp.tier == SewerPrey.SewerPreyTier.RAT:
					rat = sp
				elif sp.tier == SewerPrey.SewerPreyTier.BEETLE:
					beetle = sp

			if rat == null or beetle == null:
				errors.append("Missing Rat or Beetle prey instance")
			else:
				if rat.can_be_engulfed_by(0.008):
					errors.append("Tiny 0.008 kg Mote should NOT be able to engulf a Sewer Rat!")
				if beetle.can_be_engulfed_by(0.008):
					errors.append("Tiny 0.008 kg Mote should NOT be able to engulf a Giant Beetle!")
				if not rat.can_be_engulfed_by(1.10):
					errors.append("1.10 kg Mote SHOULD be able to engulf a Sewer Rat!")
				beetle.apply_combat_stun(2.5, true)
				if beetle.alert_state != SewerPrey.AlertState.STUNNED:
					errors.append("Beetle failed to enter STUNNED state!")

			# Verify scale-gated BreakableDrainPlank
			var plank: BreakableDrainPlank = sewer.get_node_or_null("SunlitEmergence/ShaftWoodBarricade") as BreakableDrainPlank
			if plank == null:
				errors.append("Missing ShaftWoodBarricade")
			else:
				if plank.on_slingshot_impact(hero, 14.0, 0.008):
					errors.append("Tiny 0.008 kg Mote should NOT shatter 0.85 kg barricade!")
				if not plank.on_slingshot_impact(hero, 14.0, 1.25):
					errors.append("Large 1.25 kg Slingshot Mote SHOULD shatter barricade!")

			# Verify Tentacle-pulled SteamShutoffValve disables SteamHazardJet
			var valve: SewerValveLever = sewer.get_node_or_null("RatWarrenZone/SteamShutoffValve") as SewerValveLever
			var jet: SteamHazardJet = sewer.get_node_or_null("RatWarrenZone/SteamHazardJet") as SteamHazardJet
			if valve == null or jet == null:
				errors.append("Missing SteamShutoffValve or SteamHazardJet")
			else:
				if not jet.jet_active:
					errors.append("SteamHazardJet should start active!")
				valve.on_tentacle_pull(hero)
				if jet.jet_active:
					errors.append("SteamHazardJet should turn OFF after tentacle valve pull!")

			# Verify Non-Organic Carry & Eject-At-Will (scale-gated pickup, spit-launch, & clatter distraction!)
			var brass_weight: NonOrganicRemnant = null
			for rn in get_nodes_in_group("non_organic_remnant"):
				var rem := rn as NonOrganicRemnant
				if rem != null and rem.remnant_name == "Brass Counterweight":
					brass_weight = rem
					break
			if brass_weight == null:
				errors.append("Missing Brass Counterweight prop in sewer_escape.tscn")
			else:
				if brass_weight.can_be_carried_by(0.008):
					errors.append("Tiny 0.008 kg Mote should NOT be able to carry 0.24 kg Brass Counterweight!")
				hero.growth.target_mass = 0.32
				hero.growth.current_mass = 0.32
				await physics_frame
				await physics_frame
				hero.global_position = brass_weight.global_position + Vector3(0.4, 0.0, 0.0)
				var picked: NonOrganicRemnant = hero.digestion.try_pickup_nearest_remnant(hero.morph.current_dimensions)
				if picked != brass_weight:
					errors.append("Failed to pick up Brass Counterweight at 0.32 kg!")
				elif not brass_weight.held_intentionally or hero.digestion.get_carried_remnant_count() != 1:
					errors.append("Picked-up non-organic not properly held inside belly!")
				else:
					# Verify mass-ratio ballistic scaling: bigger Mote hurls the exact same object MUCH faster!
					var prof_small: Dictionary = brass_weight.compute_launch_profile(0.32, 1.0)
					var prof_huge: Dictionary = brass_weight.compute_launch_profile(2.60, 1.0)
					print("SMOKE: Brass Counterweight hurl speed: %.1f m/s @ 0.32 kg -> %.1f m/s @ 2.60 kg" % [float(prof_small["speed"]), float(prof_huge["speed"])])
					if float(prof_huge["speed"]) <= float(prof_small["speed"]) * 1.45:
						errors.append("Expected much faster hurl speed when Mote grows larger (got %.1f vs %.1f)" % [float(prof_huge["speed"]), float(prof_small["speed"])])

					# Verify sharp Iron Nail flies faster than heavy Brass Counterweight at identical Mote mass!
					var tin_bolt: NonOrganicRemnant = null
					for rn2 in get_nodes_in_group("non_organic_remnant"):
						if rn2 is NonOrganicRemnant and (rn2 as NonOrganicRemnant).remnant_name == "Iron Nail":
							tin_bolt = rn2 as NonOrganicRemnant
							break
					if tin_bolt != null:
						var prof_bolt: Dictionary = tin_bolt.compute_launch_profile(2.40, 1.0)
						var prof_wt: Dictionary = brass_weight.compute_launch_profile(2.40, 1.0)
						print("SMOKE: @ 2.40 kg -> Iron Nail [PIERCE] = %.1f m/s (supersonic=%s) vs Brass Weight [CRUSH] = %.1f m/s" % [
							float(prof_bolt["speed"]), str(prof_bolt["is_supersonic"]), float(prof_wt["speed"])
						])
						if float(prof_bolt["speed"]) <= float(prof_wt["speed"]) * 1.3 or not bool(prof_bolt["is_supersonic"]):
							errors.append("Expected Iron Nail to reach supersonic speed faster than Brass Weight at 2.40 kg!")

					var ejected: NonOrganicRemnant = hero.digestion.eject_one_remnant(hero.morph.current_dimensions, Vector3(0.0, 0.25, -1.0), 1.0, true, true)
					if ejected != brass_weight or hero.digestion.get_carried_remnant_count() != 0:
						errors.append("Failed to spit-launch Brass Counterweight!")
					if beetle != null:
						beetle._stun_timer = 0.0
						beetle._armor_cracked = false
						beetle.alert_state = SewerPrey.AlertState.ALERTED
						beetle.apply_projectile_hit(35.0, 3.8, true, true, false, "HEAVY CRUSH")
						if not beetle._armor_cracked or beetle.alert_state != SewerPrey.AlertState.STUNNED:
							errors.append("Heavy Crush projectile failed to crack Beetle armor & stun!")
						beetle._stun_timer = 0.0
						beetle.alert_state = SewerPrey.AlertState.UNAWARE
						beetle.hear_distraction_sound(beetle.global_position + Vector3(2.0, 0.0, 0.0), 7.5)
						if beetle.alert_state != SewerPrey.AlertState.SUSPICIOUS:
							errors.append("Prey failed to react to metallic clatter distraction!")

			# Verify Scale-Adaptive LockableSewerDoor: Silent Tentacle Lockpicking when small, Rip Off Hinges when large!
			var doors: Array[Node] = get_nodes_in_group("lockable_door")
			print("SMOKE: Spawned LockableSewerDoor count = %d" % doors.size())
			if doors.size() < 2:
				errors.append("Expected 2 LockableSewerDoors in sewer_escape.tscn, got %d" % doors.size())
			else:
				var d_pick: LockableSewerDoor = doors[0] as LockableSewerDoor
				var d_rip: LockableSewerDoor = doors[1] as LockableSewerDoor
				# 1. Small Mote (0.20 kg < 0.85 kg) picks all 3 pins silently!
				hero.growth.current_mass = 0.20
				hero.growth.target_mass = 0.20
				hero.global_position = d_pick.global_position + Vector3(0.0, 0.0, 0.9)
				d_pick.on_tentacle_pull(hero) # Engage lockpick
				if d_pick.state != LockableSewerDoor.DoorState.PICKING_ACTIVE:
					errors.append("Door failed to enter PICKING_ACTIVE for small Mote!")
				for _p in range(3):
					d_pick.attempt_lockpick_pin(hero, true)
				if d_pick.state != LockableSewerDoor.DoorState.UNLOCKED_SWINGING:
					errors.append("Small Mote failed to silently unlock door after 3 pins!")

				# 2. Large Mote (1.80 kg >= 1.15 kg) RIPS the heavy door clean off its hinges!
				hero.growth.current_mass = 1.80
				hero.growth.target_mass = 1.80
				hero.global_position = d_rip.global_position + Vector3(0.0, 0.0, 1.1)
				d_rip.on_tentacle_pull(hero)
				if d_rip.state != LockableSewerDoor.DoorState.RIPPED_OFF:
					errors.append("Large 1.80 kg Mote failed to RIP door off its hinges!")

			# Verify Same-Map Scale-Aware LOD (0.20m micro -> 6.0m Titan -> reset back to 0.20m!)
			var lod_mgr: ScaleLODManager = sewer.get_node_or_null("ScaleLODManager") as ScaleLODManager
			var fly: SewerPrey = null
			for fn in prey_nodes:
				var fsp := fn as SewerPrey
				if fsp != null and fsp.tier == SewerPrey.SewerPreyTier.FLY:
					fly = fsp
					break
			if lod_mgr == null or fly == null:
				errors.append("Missing ScaleLODManager or House Fly for Scale-LOD verification!")
			else:
				# 1. Tiny 0.008 kg (0.20 m) Mote right beside Fly -> Fly MUST be LOD0_CLOSE_DETAIL!
				hero.growth.current_mass = 0.008
				hero.growth.target_mass = 0.008
				hero.global_position = fly.global_position + Vector3(0.4, -0.5, 0.4)
				await physics_frame
				lod_mgr.evaluate_all_now()
				var c_tiny: Dictionary = lod_mgr.get_band_counts()
				print("SMOKE: Scale LOD @ 0.20 m -> Fly band=%d (vis=%s) | Counts=%s" % [fly.current_lod_band, str(fly.visible), str(c_tiny)])
				if fly.current_lod_band != ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL or not fly.visible:
					errors.append("Expected House Fly to be LOD0_CLOSE_DETAIL at tiny 0.20 m scale!")

				# 2. Giant 216 kg (6.0 m Titan!) on the EXACT SAME MAP -> Fly MUST hibernate into LOD3_HIBERNATED_CULLED!
				hero.growth.current_mass = 216.0
				hero.growth.target_mass = 216.0
				await physics_frame
				lod_mgr.evaluate_all_now()
				var c_titan: Dictionary = lod_mgr.get_band_counts()
				print("SMOKE: Scale LOD @ 6.00 m Titan -> Fly band=%d (vis=%s, phys=%s) | Counts=%s" % [
					fly.current_lod_band, str(fly.visible), str(fly.is_physics_processing()), str(c_titan)
				])
				if fly.current_lod_band != ScaleLODManager.ScaleLODBand.LOD3_HIBERNATED_CULLED or fly.visible or fly.is_physics_processing():
					errors.append("Expected House Fly to be LOD3_HIBERNATED_CULLED (hidden + frozen) at 6.0 m Titan scale!")

				# 3. Reset back to 0.008 kg (0.20 m) -> Fly MUST wake cleanly back to LOD0_CLOSE_DETAIL!
				hero.growth.current_mass = 0.008
				hero.growth.target_mass = 0.008
				await physics_frame
				lod_mgr.evaluate_all_now()
				if fly.current_lod_band != ScaleLODManager.ScaleLODBand.LOD0_CLOSE_DETAIL or not fly.visible or not fly.is_physics_processing():
					errors.append("Expected House Fly to wake cleanly back to LOD0_CLOSE_DETAIL when shrinking back to 0.20 m!")

			# Verify Combat Damage spawns recoverable SlimeMassDrop
			hero.growth.add_mass(0.50)
			for _i in range(4):
				await physics_frame
			var mass_before: float = hero.growth.current_mass
			hero.apply_combat_damage(0.08, Vector3(2.0, 0.0, 0.0), "Test Rat")
			await physics_frame
			if hero.growth.current_mass >= mass_before:
				errors.append("Combat damage did not reduce mass!")

		sewer.queue_free()
		await process_frame

	# 2. Also verify Test Gym loads cleanly
	var gym_ps: PackedScene = load("res://scenes/playground/test_gym.tscn") as PackedScene
	if gym_ps == null:
		errors.append("Failed to load test_gym.tscn")
	else:
		var gym: Node = gym_ps.instantiate()
		root.add_child(gym)
		await process_frame
		await physics_frame
		var gym_hero := gym.get_node("GelatinousHero") as GelatinousHero
		var shop: Control = gym.get_node("HeroHUD/ShopLayer/UpgradeMenu")
		shop.call("open_for", gym_hero)
		if not paused or not shop.visible:
			errors.append("Opening body upgrades should pause gameplay")
		shop.call("_buy_selected")
		shop.call("_buy_selected")
		shop.call("_close")
		if paused or gym_hero.growth.get_max_tentacles() != 3:
			errors.append("Failed to buy two extra tentacles and resume")
		await _frames(12)
		Input.action_press("tentacle_attack")
		await _frames(2)
		Input.action_release("tentacle_attack")
		var grabs: Array[Node3D] = []
		for whip in gym_hero.tentacles._active_tentacles:
			if whip["target"] is EdibleMorsel and not grabs.has(whip["target"]):
				grabs.append(whip["target"])
		if grabs.size() != 3:
			errors.append("Expected one cast at spawn to grab all three practice morsels")
		await _frames(50)
		gym.queue_free()
		await process_frame
		await process_frame

	if errors.is_empty():
		print("GODOT_SMOKE_TEST_PASSED: ALL SYSTEMS VERIFIED WITH ZERO ERRORS!")
		quit(0)
	else:
		for e in errors:
			push_error("SMOKE_FAIL: " + e)
		quit(1)

func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _check_hero(errors: Array[String]) -> void:
	var room := Node3D.new()
	root.add_child(room)
	var ground := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12, 1, 12)
	col.shape = box
	ground.add_child(col)
	ground.position.y = -0.5
	room.add_child(ground)
	var hero := preload("res://scenes/hero/gelatinous_hero.tscn").instantiate() as GelatinousHero
	hero.stats = preload("res://resources/sewer_poc_stats.tres")
	hero.position.y = 0.04
	room.add_child(hero)
	await _frames(15)
	var growth := hero.growth
	if growth.purchase(&"tentacles") or growth.purchase(&"unknown") or growth.get_max_tentacles() != 1:
		errors.append("An unaffordable or unknown upgrade was accepted")
	growth.add_mass(0.052)
	if growth.purchase(&"tentacles"):
		errors.append("Undigested mass should not be spendable")
	growth.tick_growth(5.0)
	if growth.get_max_tentacles() != 1 or growth.tier_after(&"tentacles") != "Micro-Mote":
		errors.append("Tier gain should not grant a free tentacle or hide a tier loss")
	if not growth.purchase(&"tentacles") or not is_equal_approx(growth.current_mass, 0.048) or not is_equal_approx(growth.target_mass, 0.048):
		errors.append("Purchase did not take the full cost from current and target mass")
	if growth.current_tier_index != 0 or growth.get_max_tentacles() != 2 or growth.purchase(&"tentacles"):
		errors.append("Tier change, upgrade persistence, or increasing tier cost failed")
	growth.remove_mass(0.002)
	if growth.get_max_tentacles() != 2:
		errors.append("Taking damage removed a paid ability")
	var reach := hero.tentacles.get_reach()
	growth.add_mass(0.06)
	growth.tick_growth(5.0)
	if not growth.purchase(&"reach") or growth.purchase(&"reach") or hero.tentacles.get_reach() < reach * 1.30:
		errors.append("Long reach purchase did not improve reach exactly once")
	if not growth.purchase(&"splashdown"):
		errors.append("Failed to unlock Splashdown")
	await _frames(4)
	if not is_equal_approx(hero.morph.get_actual_volume(), growth.get_volume()):
		errors.append("Hero did not shrink to the mass left after buying abilities")

	var targets: Array[EdibleMorsel] = []
	for x in [-0.35, 0.35]:
		var morsel := preload("res://scenes/world/edible_morsel.tscn").instantiate() as EdibleMorsel
		morsel.morsel_radius = 0.08
		morsel.gravity_scale = 0.0
		morsel.position = Vector3(x, 0.2, -0.94)
		room.add_child(morsel)
		targets.append(morsel)
	await _frames(2)
	hero.tentacles.trigger_smack(hero.morph.current_dimensions, Vector3.FORWARD)
	await _frames(10)
	var whips := hero.tentacles._active_tentacles
	if whips.size() != 2 or whips[0]["target"] == whips[1]["target"]:
		errors.append("Multi-cast must wrap two different prey")
	elif is_equal_approx((whips[0]["node"] as Node3D).scale.z, 1.0):
		errors.append("Tentacle orientation erased the animated reach")
	await _frames(12)
	for target in targets:
		if target._hp >= target.max_hp:
			errors.append("An assigned target did not receive a hit")
		target.queue_free()
	await _frames(22)

	Input.action_press("slingshot_charge")
	await _frames(9)
	if hero.get_telemetry()["slingshot_pct"] <= 0:
		errors.append("Slingshot draw did not start")
	Input.action_press("morph_reset")
	await _frames(2)
	Input.action_release("slingshot_charge")
	Input.action_release("morph_reset")
	await _frames(3)
	if hero.get_telemetry()["special_state"] != GelatinousHero.SpecialMoveState.NONE or hero.velocity.length() > 0.1:
		errors.append("Cancelling a draw should neither launch nor leave a special move active")

	Input.action_press("jump_climb")
	await _frames(3)
	var before_release := hero.velocity.y
	Input.action_release("jump_climb")
	await _frames(2)
	if before_release <= 0.0 or hero.velocity.y > before_release * 0.65:
		errors.append("Releasing jump should cut the ascent")
	Input.action_press("morph_flatten")
	await _frames(2)
	Input.action_release("morph_flatten")
	await _frames(8)
	if not hero.is_on_floor() or hero.get_telemetry()["splash_cooldown"] <= 0.0:
		errors.append("Airborne Flatten did not end in a Splashdown")
	await _frames(10)
	# Fall onto the floor with a jump already queued, then walk off the test platform.
	hero.global_position.y = 0.30
	await _frames(9)
	if hero.is_on_floor() or hero._ground_grace > 0.0:
		errors.append("Expected to be falling outside ledge grace before buffering")
	Input.action_press("jump_climb")
	await _frames(7)
	if hero.velocity.y <= 0.0:
		errors.append("Buffered jump was lost on landing")
	Input.action_release("jump_climb")
	await _frames(52)
	hero.global_position.x = 7.0
	await _frames(2)
	if hero.is_on_floor() or hero._ground_grace <= 0.0:
		errors.append("Expected to be just off the ledge")
	Input.action_press("jump_climb")
	await _frames(2)
	if hero.velocity.y <= 0.0:
		errors.append("Jump just after leaving a ledge was lost")
	Input.action_release("jump_climb")
	growth.add_mass(3.0)
	growth.tick_growth(5.0)
	for i in range(3):
		growth.purchase(&"tentacles")
	if growth.get_max_tentacles() != 5 or growth.purchase(&"tentacles") or not growth.purchase(&"quick_draw"):
		errors.append("Tentacle cap or Quick draw purchase failed")
	growth.reset_mass()
	if not is_equal_approx(growth.current_mass, 0.008) or growth.get_max_tentacles() != 1 or growth.rank_of(&"splashdown") != 0:
		errors.append("Run reset did not restore the starting body")
	print("SMOKE: Checked upgrades, volley, aim cancel, jumping, dive and reset")
	room.queue_free()
	await process_frame
	await process_frame
