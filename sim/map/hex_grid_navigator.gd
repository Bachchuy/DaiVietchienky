class_name HexGridNavigator
extends RefCounted
## Tactical and strategic hex pathfinding built atop Godot's native AStar2D (GDD v4.0 §5.3 & §5.5).

var _astar: AStar2D = AStar2D.new()
var _width: int = 0
var _height: int = 0


func hex_to_point_id(axial: Vector2i) -> int:
	var odd: Vector2i = HexMath.axial_to_odd_r(axial)
	return odd.y * _width + odd.x


func point_id_to_hex(point_id: int) -> Vector2i:
	var col: int = point_id % _width
	var row: int = point_id / _width
	return HexMath.odd_r_to_axial(Vector2i(col, row))


func sync_graph(map: BattleMapState) -> void:
	_astar.clear()
	if map == null:
		return
	_width = map.width
	_height = map.height
	for hex: Vector2i in map.get_all_hexes():
		var pid: int = hex_to_point_id(hex)
		_astar.add_point(pid, HexMath.axial_to_pixel(hex, 48.0), 1.0)
	for hex: Vector2i in map.get_all_hexes():
		var pid: int = hex_to_point_id(hex)
		for nb: Vector2i in HexMath.get_neighbors(hex):
			if map.is_valid_hex(nb):
				var npid: int = hex_to_point_id(nb)
				if not _astar.are_points_connected(pid, npid):
					_astar.connect_points(pid, npid, true)


func is_enemy_zoc_neutralized(
		map: BattleMapState,
		enemy: BattleMapState.MapUnitPresence,
		moving_faction_id: int,
		allied_factions: Array[int] = []
) -> bool:
	for nb: Vector2i in HexMath.get_neighbors(enemy.hex):
		var ally: BattleMapState.MapUnitPresence = map.get_unit_at(nb)
		if ally == null or not ally.is_alive or ally.troop_def == null:
			continue
		if ally.faction_id == moving_faction_id or allied_factions.has(ally.faction_id):
			if ally.troop_def.devoid_zoc:
				return true
	return false


func is_in_enemy_zoc(
		map: BattleMapState,
		hex: Vector2i,
		unit: BattleMapState.MapUnitPresence,
		allied_factions: Array[int] = [],
		only_visible_enemies: bool = true
) -> bool:
	if map == null or unit == null:
		return false
	for nb: Vector2i in HexMath.get_neighbors(hex):
		var occ: BattleMapState.MapUnitPresence = map.get_unit_at(nb)
		if occ == null or not occ.is_alive or occ.is_chaos:
			continue
		if occ.faction_id == unit.faction_id or allied_factions.has(occ.faction_id):
			continue
		if only_visible_enemies and not map.is_unit_visible_to(occ, unit.faction_id, allied_factions):
			continue
		if not is_enemy_zoc_neutralized(map, occ, unit.faction_id, allied_factions):
			return true
	return false


func is_in_enemy_coc(
		map: BattleMapState,
		hex: Vector2i,
		unit: BattleMapState.MapUnitPresence,
		allied_factions: Array[int] = []
) -> bool:
	if map == null or unit == null:
		return false
	for nb: Vector2i in HexMath.get_neighbors(hex):
		var fac: BattleMapState.FacilityInstance = map.get_facility_at(nb)
		if fac != null and fac.owner_faction_id != 0 and fac.owner_faction_id != unit.faction_id and not allied_factions.has(fac.owner_faction_id):
			if fac.facility_type == &"City" or fac.facility_type == &"Capital" or fac.facility_type == &"Fort":
				var garrison: BattleMapState.MapUnitPresence = map.get_unit_at(nb)
				var has_enemy_garrison: bool = garrison != null and garrison.is_alive and not garrison.is_chaos and garrison.faction_id == fac.owner_faction_id and map.is_unit_visible_to(garrison, unit.faction_id, allied_factions)
				if fac.has_active_wall() or has_enemy_garrison:
					return true
		if map.get_terrain(nb) == BattleMapState.TerrainType.FORT:
			var occ: BattleMapState.MapUnitPresence = map.get_unit_at(nb)
			if occ != null and occ.is_alive and not occ.is_chaos and occ.faction_id != unit.faction_id and not allied_factions.has(occ.faction_id) and map.is_unit_visible_to(occ, unit.faction_id, allied_factions):
				return true
	return false


func _compute_step_cost(
		map: BattleMapState,
		cur_hex: Vector2i,
		next_hex: Vector2i,
		unit: BattleMapState.MapUnitPresence,
		remaining_mp: int,
		started_in_zoc: bool,
		from_start: bool,
		allied_factions: Array[int],
		friendly_stakes: Array[int]
) -> Dictionary:
	var base: int = map.get_terrain_move_cost(next_hex, unit, friendly_stakes)
	if base == BattleMapState.IMPASSABLE:
		return {"valid": false}
	var river_stop: bool = false
	if unit.troop_def.domain != TroopDef.Domain.NAVAL:
		var cur_water: bool = BattleMapState.is_water_terrain(map.get_terrain(cur_hex))
		var next_water: bool = BattleMapState.is_water_terrain(map.get_terrain(next_hex))
		if cur_water != next_water:
			if not from_start:
				return {"valid": false}
			river_stop = true
			if cur_water and not next_water:
				base += 2
	var coc_mult: int = 2 if (is_in_enemy_coc(map, next_hex, unit, allied_factions) and not unit.troop_def.ignore_coc) else 1
	var cost: int = base * coc_mult
	if cost > remaining_mp:
		return {"valid": false}

	var enters_zoc: bool = (not unit.troop_def.ignore_zoc) and is_in_enemy_zoc(map, next_hex, unit, allied_factions, true)
	var stop_here: bool = false
	if enters_zoc or river_stop:
		# Stepping into enemy ZoC or wading into a river stops movement immediately at that hex for this turn.
		cost = maxi(cost, remaining_mp)
		stop_here = true
	elif from_start and started_in_zoc:
		stop_here = false
	return {"valid": true, "cost": cost, "stopped": stop_here}


func compute_reachable_hexes(
		map: BattleMapState,
		unit: BattleMapState.MapUnitPresence,
		available_mp: int,
		allied_factions: Array[int] = [],
		friendly_stakes: Array[int] = []
) -> Dictionary:
	var costs: Dictionary = {}
	var parents: Dictionary = {}
	var stopped_map: Dictionary = {}
	var reachable: Array[Vector2i] = []
	if map == null or unit == null or unit.troop_def == null or available_mp <= 0:
		return {"costs": costs, "parents": parents, "stopped_by_zoc": stopped_map, "reachable": reachable}

	if _width != map.width or _height != map.height or _astar.get_point_count() == 0:
		sync_graph(map)

	var start_hex: Vector2i = unit.hex
	var started_in_zoc: bool = (not unit.troop_def.ignore_zoc) and is_in_enemy_zoc(map, start_hex, unit, allied_factions, true)
	costs[start_hex] = 0
	stopped_map[start_hex] = false

	var buckets: Array[Array] = []
	for _bi: int in range(available_mp + 1):
		buckets.append([])
	buckets[0].append(start_hex)
	var closed: Dictionary = {}

	for cur_cost: int in range(available_mp + 1):
		var bucket: Array = buckets[cur_cost]
		var idx: int = 0
		while idx < bucket.size():
			var cur: Vector2i = bucket[idx] as Vector2i
			idx += 1
			if closed.has(cur) or int(costs.get(cur, 999999)) != cur_cost:
				continue
			closed[cur] = true
			if bool(stopped_map.get(cur, false)):
				continue

			var remaining: int = available_mp - cur_cost
			if remaining <= 0:
				continue

			var cur_pid: int = hex_to_point_id(cur)
			for npid: int in _astar.get_point_connections(cur_pid):
				var nb: Vector2i = point_id_to_hex(npid)
				var occ: BattleMapState.MapUnitPresence = map.get_unit_at(nb)
				if occ != null and occ.is_alive:
					var is_ally: bool = (occ.faction_id == unit.faction_id) or allied_factions.has(occ.faction_id)
					if not is_ally and map.is_unit_visible_to(occ, unit.faction_id, allied_factions):
						continue

				var step: Dictionary = _compute_step_cost(
					map, cur, nb, unit, remaining, started_in_zoc, cur == start_hex, allied_factions, friendly_stakes
				)
				if not bool(step.get("valid", false)):
					continue

				var new_cost: int = cur_cost + int(step["cost"])
				if new_cost > available_mp:
					continue
				var new_stopped: bool = bool(step["stopped"])
				var old_cost: int = int(costs.get(nb, 999999))
				var better: bool = new_cost < old_cost or (new_cost == old_cost and bool(stopped_map.get(nb, true)) and not new_stopped)
				if better:
					costs[nb] = new_cost
					parents[nb] = cur
					stopped_map[nb] = new_stopped
					buckets[maxi(cur_cost, new_cost)].append(nb)

	for h_var: Variant in costs.keys():
		var h: Vector2i = h_var as Vector2i
		if h == start_hex:
			continue
		var occ: BattleMapState.MapUnitPresence = map.get_unit_at(h)
		if occ != null and occ.is_alive and map.is_unit_visible_to(occ, unit.faction_id, allied_factions):
			continue
		reachable.append(h)

	return {"costs": costs, "parents": parents, "stopped_by_zoc": stopped_map, "reachable": reachable}


func reconstruct_path(reach_result: Dictionary, start_hex: Vector2i, dest_hex: Vector2i) -> Array[Vector2i]:
	var costs: Dictionary = reach_result.get("costs", {}) as Dictionary
	var parents: Dictionary = reach_result.get("parents", {}) as Dictionary
	var path: Array[Vector2i] = []
	if not costs.has(dest_hex) or start_hex == dest_hex:
		return path
	var cursor: Vector2i = dest_hex
	while cursor != start_hex:
		path.append(cursor)
		if not parents.has(cursor):
			return []
		cursor = parents[cursor] as Vector2i
	path.append(start_hex)
	path.reverse()
	return path


func find_tactical_path(
		map: BattleMapState,
		unit: BattleMapState.MapUnitPresence,
		dest_hex: Vector2i,
		available_mp: int,
		allied_factions: Array[int] = [],
		friendly_stakes: Array[int] = []
) -> Array[Vector2i]:
	var reach: Dictionary = compute_reachable_hexes(map, unit, available_mp, allied_factions, friendly_stakes)
	return reconstruct_path(reach, unit.hex, dest_hex)


func resolve_march_path(
		map: BattleMapState,
		unit: BattleMapState.MapUnitPresence,
		planned_path: Array[Vector2i],
		available_mp: int,
		allied_factions: Array[int] = [],
		friendly_stakes: Array[int] = []
) -> Dictionary:
	if planned_path.size() < 2:
		return {
			"final_hex": unit.hex,
			"actual_path": [unit.hex] as Array[Vector2i],
			"ambushed": false,
			"ambusher_unit_id": 0,
			"remaining_mp": available_mp,
			"entered_zoc": false,
			"undo_locked": false,
		}

	var rem_mp: int = available_mp
	var entered_zoc: bool = false
	for i: int in range(1, planned_path.size()):
		var prev_hex: Vector2i = planned_path[i - 1]
		var step_hex: Vector2i = planned_path[i]
		var occ: BattleMapState.MapUnitPresence = map.get_unit_at(step_hex)
		if occ != null and occ.is_alive:
			var is_ally: bool = (occ.faction_id == unit.faction_id) or allied_factions.has(occ.faction_id)
			if not is_ally and not map.is_unit_visible_to(occ, unit.faction_id, allied_factions):
				map.reveal_unit_to_faction(occ.unit_id, unit.faction_id)
				var stop_idx: int = _last_unoccupied_idx(map, planned_path, i - 1)
				var safe_hex: Vector2i = planned_path[stop_idx]
				return {
					"final_hex": safe_hex,
					"actual_path": planned_path.slice(0, stop_idx + 1),
					"ambushed": true,
					"ambusher_unit_id": occ.unit_id,
					"remaining_mp": 0,
					"entered_zoc": true,
					"undo_locked": true,
				}
		var base: int = map.get_terrain_move_cost(step_hex, unit, friendly_stakes)
		var river_stop: bool = false
		if unit.troop_def.domain != TroopDef.Domain.NAVAL:
			var from_water: bool = BattleMapState.is_water_terrain(map.get_terrain(prev_hex))
			var to_water: bool = BattleMapState.is_water_terrain(map.get_terrain(step_hex))
			if from_water != to_water:
				if i > 1:
					var edge_idx: int = _last_unoccupied_idx(map, planned_path, i - 1)
					return {
						"final_hex": planned_path[edge_idx],
						"actual_path": planned_path.slice(0, edge_idx + 1),
						"ambushed": false,
						"ambusher_unit_id": 0,
						"remaining_mp": 0,
						"entered_zoc": entered_zoc,
						"undo_locked": entered_zoc,
					}
				river_stop = true
				if from_water and not to_water:
					base += 2
		var coc_mult: int = 2 if (is_in_enemy_coc(map, step_hex, unit, allied_factions) and not unit.troop_def.ignore_coc) else 1
		var step_cost: int = base * coc_mult
		var in_zoc: bool = (not unit.troop_def.ignore_zoc) and is_in_enemy_zoc(map, step_hex, unit, allied_factions, true)
		if in_zoc or river_stop:
			rem_mp = 0
			if in_zoc:
				entered_zoc = true
			var stop_idx2: int = _last_unoccupied_idx(map, planned_path, i)
			var stop_hex2: Vector2i = planned_path[stop_idx2]
			return {
				"final_hex": stop_hex2,
				"actual_path": planned_path.slice(0, stop_idx2 + 1),
				"ambushed": false,
				"ambusher_unit_id": 0,
				"remaining_mp": 0,
				"entered_zoc": entered_zoc,
				"undo_locked": entered_zoc,
			}
		rem_mp = maxi(0, rem_mp - step_cost)

	return {
		"final_hex": planned_path[planned_path.size() - 1],
		"actual_path": planned_path.duplicate(),
		"ambushed": false,
		"ambusher_unit_id": 0,
		"remaining_mp": rem_mp,
		"entered_zoc": entered_zoc,
		"undo_locked": entered_zoc,
	}


func _last_unoccupied_idx(map: BattleMapState, planned_path: Array[Vector2i], max_idx: int) -> int:
	var idx: int = mini(max_idx, planned_path.size() - 1)
	while idx > 0:
		var occ: BattleMapState.MapUnitPresence = map.get_unit_at(planned_path[idx])
		if occ == null or not occ.is_alive:
			return idx
		idx -= 1
	return 0


func find_strategic_path(
		map: BattleMapState,
		unit: BattleMapState.MapUnitPresence,
		goal_hex: Vector2i,
		allied_factions: Array[int] = [],
		friendly_stakes: Array[int] = []
) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if map == null or unit == null or not map.is_valid_hex(unit.hex) or not map.is_valid_hex(goal_hex):
		return out
	if _width != map.width or _height != map.height or _astar.get_point_count() == 0:
		sync_graph(map)

	for hex: Vector2i in map.get_all_hexes():
		var pid: int = hex_to_point_id(hex)
		var cost: int = map.get_terrain_move_cost(hex, unit, friendly_stakes)
		var blocked: bool = (cost == BattleMapState.IMPASSABLE)
		if not blocked and hex != unit.hex and hex != goal_hex:
			var occ: BattleMapState.MapUnitPresence = map.get_unit_at(hex)
			if occ != null and occ.is_alive:
				var is_ally: bool = (occ.faction_id == unit.faction_id) or allied_factions.has(occ.faction_id)
				if not is_ally and map.is_unit_visible_to(occ, unit.faction_id, allied_factions):
					blocked = true
		if hex == unit.hex or (hex == goal_hex and not blocked):
			blocked = false
			cost = maxi(1, cost)
		_astar.set_point_disabled(pid, blocked)
		if not blocked:
			var coc_mult: float = 2.0 if (is_in_enemy_coc(map, hex, unit, allied_factions) and not unit.troop_def.ignore_coc) else 1.0
			_astar.set_point_weight_scale(pid, float(cost) * coc_mult)

	var ids: PackedInt64Array = _astar.get_id_path(hex_to_point_id(unit.hex), hex_to_point_id(goal_hex))
	for pid: int in ids:
		out.append(point_id_to_hex(pid))
	return out
