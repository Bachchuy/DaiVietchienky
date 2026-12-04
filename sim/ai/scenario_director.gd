class_name ScenarioDirector
extends RefCounted
## Translates StageDef victory/defeat objectives, terrain-aware distance fields, and leader protection targets (GDD v4.0 §6.2).

var faction_id: int = 2
var objective_hexes: Array[Vector2i] = []
var attack_objective_hexes: Array[Vector2i] = []
var defend_objective_hexes: Array[Vector2i] = []
var priority_enemy_general_ids: Array[int] = []
var friendly_leader_unit: BattleUnit = null
var _view: AIVisibleMapView = null

var _obj_dist_land: Dictionary = {}
var _obj_dist_naval: Dictionary = {}
var _enemy_dist_land: Dictionary = {}
var _enemy_dist_naval: Dictionary = {}
var _recovery_dist_land: Dictionary = {}
var _recovery_dist_naval: Dictionary = {}


static func build(ctx: BattleContext, view: AIVisibleMapView) -> ScenarioDirector:
	var dir := ScenarioDirector.new()
	dir._view = view
	if ctx == null or view == null:
		return dir
	dir.faction_id = view.faction_id

	var player_fid: int = ctx.stage_def.player_faction_id if ctx.stage_def != null else 1
	var is_player_side: bool = (view.faction_id == player_fid) or ctx.get_allied_factions(player_fid).has(view.faction_id)
	var protect_general_ids: Array[int] = []

	if ctx.stage_def != null:
		for v_cond: StageConditionDef in ctx.stage_def.victory_conditions:
			if v_cond == null:
				continue
			if v_cond.condition_type == &"defeat_general_and_hold":
				var gid: int = int(v_cond.target_id)
				if gid > 0:
					if is_player_side:
						dir.priority_enemy_general_ids.append(gid)
					else:
						protect_general_ids.append(gid)

		for d_cond: StageConditionDef in ctx.stage_def.defeat_conditions:
			if d_cond == null:
				continue
			if d_cond.condition_type == &"general_defeated":
				var gid: int = int(d_cond.target_id)
				if gid > 0:
					if is_player_side:
						protect_general_ids.append(gid)
					else:
						dir.priority_enemy_general_ids.append(gid)

	# Separate offensive objective facilities from threatened friendly objectives.
	for fac: BattleMapState.FacilityInstance in view.facilities:
		if not fac.is_objective:
			continue
		if view.is_enemy_faction(fac.owner_faction_id):
			dir.attack_objective_hexes.append(fac.hex)
		elif fac.owner_faction_id == view.faction_id or view.allies.has(fac.owner_faction_id):
			if _has_visible_enemy_near(view, fac.hex, 5):
				dir.defend_objective_hexes.append(fac.hex)
	if dir.attack_objective_hexes.is_empty():
		for fac: BattleMapState.FacilityInstance in view.facilities:
			if view.is_enemy_faction(fac.owner_faction_id):
				dir.attack_objective_hexes.append(fac.hex)

	for h: Vector2i in dir.attack_objective_hexes:
		if not dir.objective_hexes.has(h):
			dir.objective_hexes.append(h)
	for h: Vector2i in dir.defend_objective_hexes:
		if not dir.objective_hexes.has(h):
			dir.objective_hexes.append(h)

	# Locate friendly leader unit to defend / protect flanks around.
	for u: BattleUnit in view.friendly_units:
		if u.general_def == null:
			continue
		if protect_general_ids.has(u.general_def.general_id):
			dir.friendly_leader_unit = u
			break
		if dir.friendly_leader_unit == null:
			dir.friendly_leader_unit = u

	var has_land: bool = false
	var has_naval: bool = false
	for u: BattleUnit in view.friendly_units:
		if u.troop_def == null:
			continue
		if u.troop_def.domain == TroopDef.Domain.NAVAL:
			has_naval = true
		else:
			has_land = true

	var enemy_hexes: Array[Vector2i] = []
	for e: BattleUnit in view.visible_enemies:
		enemy_hexes.append(e.hex)

	var recovery_hexes: Array[Vector2i] = []
	for fac: BattleMapState.FacilityInstance in view.facilities:
		if not view.is_enemy_faction(fac.owner_faction_id) and fac.owner_faction_id != 0 and fac.army_recovery > 0:
			recovery_hexes.append(fac.hex)

	if has_land:
		dir._obj_dist_land = _build_distance_field(view, dir.attack_objective_hexes, false)
		dir._enemy_dist_land = _build_distance_field(view, enemy_hexes, false)
		dir._recovery_dist_land = _build_distance_field(view, recovery_hexes, false)
	if has_naval:
		dir._obj_dist_naval = _build_distance_field(view, dir.attack_objective_hexes, true)
		dir._enemy_dist_naval = _build_distance_field(view, enemy_hexes, true)
		dir._recovery_dist_naval = _build_distance_field(view, recovery_hexes, true)

	return dir


static func _has_visible_enemy_near(view: AIVisibleMapView, hex: Vector2i, radius: int) -> bool:
	for e: BattleUnit in view.visible_enemies:
		if HexMath.hex_distance(hex, e.hex) <= radius:
			return true
	return false


static func _step_cost_for_field(terrain: int, is_naval: bool) -> int:
	if is_naval:
		match terrain:
			BattleMapState.TerrainType.SHALLOW_RIVER, BattleMapState.TerrainType.DEEP_WATER, BattleMapState.TerrainType.ROAD_PORT:
				return 1
			BattleMapState.TerrainType.STAKED_WATER:
				return 5
			_:
				return -1
	match terrain:
		BattleMapState.TerrainType.HIGH_MOUNTAIN, BattleMapState.TerrainType.DEEP_WATER:
			return -1
		BattleMapState.TerrainType.PLAINS, BattleMapState.TerrainType.ROAD_PORT, BattleMapState.TerrainType.FORT:
			return 1
		BattleMapState.TerrainType.FOREST, BattleMapState.TerrainType.HILLS, BattleMapState.TerrainType.SHALLOW_RIVER:
			return 2
		BattleMapState.TerrainType.SWAMP, BattleMapState.TerrainType.STAKED_WATER:
			return 4
		_:
			return 1


static func _build_distance_field(view: AIVisibleMapView, seeds: Array[Vector2i], is_naval: bool) -> Dictionary:
	var dist: Dictionary = {}
	if view == null or seeds.is_empty():
		return dist
	var buckets: Array[Array] = [[]]
	for s: Vector2i in seeds:
		if view.is_hex_valid(s) and not dist.has(s):
			dist[s] = 0
			buckets[0].append(s)

	var cost_idx: int = 0
	while cost_idx < buckets.size():
		var bucket: Array = buckets[cost_idx]
		var i: int = 0
		while i < bucket.size():
			var cur: Vector2i = bucket[i] as Vector2i
			i += 1
			if int(dist.get(cur, 999999)) < cost_idx:
				continue
			for nb: Vector2i in HexMath.get_neighbors(cur):
				if not view.is_hex_valid(nb):
					continue
				var step: int = _step_cost_for_field(view.get_terrain(nb), is_naval)
				if step < 0:
					continue
				var nc: int = cost_idx + step
				if not dist.has(nb) or nc < int(dist[nb]):
					dist[nb] = nc
					while buckets.size() <= nc:
						buckets.append([])
					buckets[nc].append(nb)
		cost_idx += 1
	return dist


func is_objective_hex(hex: Vector2i) -> bool:
	return objective_hexes.has(hex)


func is_defend_objective_hex(hex: Vector2i) -> bool:
	return defend_objective_hexes.has(hex)


func get_nearest_objective_hex(from_hex: Vector2i) -> Vector2i:
	if objective_hexes.is_empty():
		return from_hex
	var best_hex: Vector2i = objective_hexes[0]
	var best_dist: int = HexMath.hex_distance(from_hex, best_hex)
	for h: Vector2i in objective_hexes:
		var d: int = HexMath.hex_distance(from_hex, h)
		if d < best_dist:
			best_dist = d
			best_hex = h
	return best_hex


func get_objective_distance(hex: Vector2i, domain: int) -> int:
	var field: Dictionary = _obj_dist_naval if domain == TroopDef.Domain.NAVAL else _obj_dist_land
	return int(field.get(hex, -1))


func get_enemy_distance(hex: Vector2i, domain: int) -> int:
	var field: Dictionary = _enemy_dist_naval if domain == TroopDef.Domain.NAVAL else _enemy_dist_land
	if field.has(hex):
		return int(field[hex])
	if _view == null or _view.visible_enemies.is_empty():
		return -1
	var best: int = 999999
	for e: BattleUnit in _view.visible_enemies:
		best = mini(best, HexMath.hex_distance(hex, e.hex))
	return best if best < 999999 else -1


func get_recovery_distance(hex: Vector2i, domain: int) -> int:
	var field: Dictionary = _recovery_dist_naval if domain == TroopDef.Domain.NAVAL else _recovery_dist_land
	return int(field.get(hex, -1))


func is_leader_threatened(radius: int = 4) -> bool:
	if friendly_leader_unit == null or _view == null:
		return false
	return _has_visible_enemy_near(_view, friendly_leader_unit.hex, radius)


func is_priority_enemy_general(u: BattleUnit) -> bool:
	if u == null or u.general_def == null:
		return false
	return priority_enemy_general_ids.has(u.general_def.general_id)


func get_nearest_friendly_recovery_facility(from_hex: Vector2i) -> BattleMapState.FacilityInstance:
	if _view == null:
		return null
	var best_fac: BattleMapState.FacilityInstance = null
	var best_dist: int = 999999
	for fac: BattleMapState.FacilityInstance in _view.facilities:
		if not _view.is_enemy_faction(fac.owner_faction_id) and fac.owner_faction_id != 0 and fac.army_recovery > 0:
			var d: int = HexMath.hex_distance(from_hex, fac.hex)
			if d < best_dist:
				best_dist = d
				best_fac = fac
	return best_fac
