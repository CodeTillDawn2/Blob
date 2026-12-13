class_name ScaleLODManager
extends Node
## Seamless Same-Map Scale-Aware LOD & Simulation Hibernation Manager!
##
## Solves the multi-order-of-magnitude scale problem (0.20 m micro-droplet -> 15 m+ Titan on ONE map):
##   - Computes BOTH relative scale (`entity_size / hero_cube_side`) AND projected angular screen size
##     (`entity_size / camera_distance`) for every registered creature, prop, and micro-detail cluster.
##   - Transitions entities smoothly across 4 bands:
##       * LOD0_CLOSE_DETAIL     : Full GLB, dissolve shader, vision cones, UI prompts, shadows, 60 Hz AI.
##       * LOD1_MID_SIMPLIFIED   : Mesh visible, UI prompts/vision cones/shadows culled, throttled AI.
##       * LOD2_MICRO_SPECK      : 1-draw-call speck proxy, RigidBody frozen, passive graze only.
##       * LOD3_HIBERNATED_CULLED: Hidden (`visible = false`), physics & `_process` disabled (zero cost!).
##   - Automatically wakes hibernated micro-entities back to LOD0 if Mote shrinks, resets, or zooms in!

enum ScaleLODBand {
	LOD0_CLOSE_DETAIL = 0,
	LOD1_MID_SIMPLIFIED = 1,
	LOD2_MICRO_SPECK = 2,
	LOD3_HIBERNATED_CULLED = 3,
}

## Relative-scale thresholds (entity_size / hero_cube_side)
const REL_LOD0_MIN: float = 0.22
const REL_LOD1_MIN: float = 0.085
const REL_LOD2_MIN: float = 0.032

## Angular screen-size thresholds (entity_size / dist_to_camera)
const ANG_LOD0_MIN: float = 0.024
const ANG_LOD1_MIN: float = 0.009
const ANG_LOD2_MIN: float = 0.003

## Update cadence (seconds) — cheap periodic sweep instead of per-entity O(N) camera queries every frame
@export var sweep_interval_sec: float = 0.15

var _entries: Array[Dictionary] = [] # { "node": Node3D, "size": float, "band": int }
var _timer: float = 0.0
var _counts: Array[int] = [0, 0, 0, 0] # [LOD0, LOD1, LOD2, LOD3]


func _ready() -> void:
	add_to_group("scale_lod_manager")


func register_entity(node: Node3D, characteristic_size: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	for e in _entries:
		if e["node"] == node:
			e["size"] = maxf(0.02, characteristic_size)
			return
	_entries.append({
		"node": node,
		"size": maxf(0.02, characteristic_size),
		"band": -1,
	})


func unregister_entity(node: Node3D) -> void:
	for i in range(_entries.size() - 1, -1, -1):
		if _entries[i]["node"] == node:
			_entries.remove_at(i)
			return


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= sweep_interval_sec:
		_timer = 0.0
		evaluate_all_now()


func evaluate_all_now() -> void:
	## Immediately recalculates Scale-LOD bands for every registered entity based on live hero scale & camera!
	var hero: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	var hero_side: float = 1.0
	var hero_pos: Vector3 = Vector3.ZERO
	if hero != null and is_instance_valid(hero):
		hero_pos = hero.global_position
		if "growth" in hero and hero.growth != null:
			hero_side = maxf(0.15, float(hero.growth.get_natural_cube_side()))

	var cam: Camera3D = get_viewport().get_camera_3d()
	var cam_pos: Vector3 = cam.global_position if cam != null else (hero_pos + Vector3(0.0, hero_side * 2.5, hero_side * 4.5))

	_counts = [0, 0, 0, 0]
	for i in range(_entries.size() - 1, -1, -1):
		var e: Dictionary = _entries[i]
		var node: Node3D = e["node"]
		if not is_instance_valid(node):
			_entries.remove_at(i)
			continue

		var sz: float = float(e["size"])
		var rel_scale: float = sz / hero_side
		var dist_cam: float = maxf(0.15, node.global_position.distance_to(cam_pos))
		var screen_frac: float = sz / dist_cam

		var band: int = compute_band(rel_scale, screen_frac)
		_counts[band] += 1
		if int(e["band"]) != band:
			e["band"] = band
			if node.has_method("apply_scale_lod"):
				node.apply_scale_lod(band, rel_scale)


static func compute_band(rel_scale: float, screen_frac: float) -> int:
	# Both relative scale AND projected screen size must stay above threshold to earn higher LOD!
	# Thus a tiny house fly is LOD0 when you're 0.20m tiny, drops to LOD1/LOD2 as you grow past 1-2m,
	# and vanishes cleanly into LOD3 hibernation when you're a multi-meter Titan on the same map!
	if rel_scale >= REL_LOD0_MIN and screen_frac >= ANG_LOD0_MIN:
		return ScaleLODBand.LOD0_CLOSE_DETAIL
	elif rel_scale >= REL_LOD1_MIN and screen_frac >= ANG_LOD1_MIN:
		return ScaleLODBand.LOD1_MID_SIMPLIFIED
	elif rel_scale >= REL_LOD2_MIN and screen_frac >= ANG_LOD2_MIN:
		return ScaleLODBand.LOD2_MICRO_SPECK
	return ScaleLODBand.LOD3_HIBERNATED_CULLED


func get_band_counts() -> Dictionary:
	return {
		"lod0_full": _counts[0],
		"lod1_mid": _counts[1],
		"lod2_speck": _counts[2],
		"lod3_culled": _counts[3],
		"total": _counts[0] + _counts[1] + _counts[2] + _counts[3],
	}
