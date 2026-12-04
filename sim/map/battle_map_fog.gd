class_name BattleMapFog
extends RefCounted
## Pure FogDisk visibility, stealth reveal, and save/load serialization helpers for BattleMapState.


static func compute_unit_vision_range(map_state: BattleMapState, unit: BattleMapState.MapUnitPresence) -> int:
	if unit == null or unit.troop_def == null:
		return 2
	var bonus: int = 1 if map_state.get_terrain(unit.hex) == BattleMapState.TerrainType.HILLS else 0
	return unit.troop_def.vision_range + bonus


static func reveal_disk(
		map_state: BattleMapState,
		center: Vector2i,
		radius: int,
		vis: Dictionary,
		exp_map: Dictionary
) -> void:
	for h: Vector2i in HexMath.collect_hex_disk(center, radius):
		if map_state.is_valid_hex(h):
			vis[h] = true
			exp_map[h] = true


static func recompute_fog(
		map_state: BattleMapState,
		fog_visible: Dictionary,
		fog_explored: Dictionary,
		faction_id: int,
		allied_factions: Array[int] = []
) -> Array[Vector2i]:
	var prev_vis: Dictionary = fog_visible.get(faction_id, {}) as Dictionary
	var new_vis: Dictionary = {}
	var exp_map: Dictionary = fog_explored.get(faction_id, {}) as Dictionary
	var newly_visible: Array[Vector2i] = []

	for u: BattleMapState.MapUnitPresence in map_state.get_all_units():
		if u.is_alive and (u.faction_id == faction_id or allied_factions.has(u.faction_id)):
			reveal_disk(map_state, u.hex, compute_unit_vision_range(map_state, u), new_vis, exp_map)

	for fac: BattleMapState.FacilityInstance in map_state.get_all_facilities():
		if fac.owner_faction_id == faction_id or allied_factions.has(fac.owner_faction_id):
			for fh: Vector2i in fac.get_footprint_hexes():
				if map_state.is_valid_hex(fh):
					reveal_disk(map_state, fh, fac.vision_range, new_vis, exp_map)

	for h_var: Variant in new_vis.keys():
		var h: Vector2i = h_var as Vector2i
		if not prev_vis.has(h):
			newly_visible.append(h)

	fog_visible[faction_id] = new_vis
	fog_explored[faction_id] = exp_map
	return newly_visible


static func get_fog_state(
		map_state: BattleMapState,
		fog_visible: Dictionary,
		fog_explored: Dictionary,
		faction_id: int,
		hex: Vector2i
) -> int:
	if not map_state.enable_fog:
		return BattleMapState.FogState.VISIBLE
	var vis: Dictionary = fog_visible.get(faction_id, {}) as Dictionary
	if vis.has(hex):
		return BattleMapState.FogState.VISIBLE
	var exp_map: Dictionary = fog_explored.get(faction_id, {}) as Dictionary
	if exp_map.has(hex):
		return BattleMapState.FogState.SHROUDED
	return BattleMapState.FogState.UNEXPLORED


static func is_unit_visible_to(
		map_state: BattleMapState,
		fog_visible: Dictionary,
		fog_explored: Dictionary,
		target: BattleMapState.MapUnitPresence,
		viewer_faction_id: int,
		allied_factions: Array[int] = []
) -> bool:
	if target == null or not target.is_alive:
		return false
	if target.faction_id == viewer_faction_id or allied_factions.has(target.faction_id):
		return true
	if map_state.enable_fog and get_fog_state(map_state, fog_visible, fog_explored, viewer_faction_id, target.hex) != BattleMapState.FogState.VISIBLE:
		return false
	var terrain: int = map_state.get_terrain(target.hex)
	if target.is_invisible and (terrain == BattleMapState.TerrainType.FOREST or terrain == BattleMapState.TerrainType.SWAMP):
		if target.revealed_for_factions.has(viewer_faction_id):
			return true
		for u: BattleMapState.MapUnitPresence in map_state.get_all_units():
			if not u.is_alive:
				continue
			if u.faction_id == viewer_faction_id or allied_factions.has(u.faction_id):
				if HexMath.hex_distance(u.hex, target.hex) <= 1:
					return true
		return false
	return true


static func export_fog_dict(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for fid: Variant in src.keys():
		var cells: Array[Vector2i] = []
		for h: Variant in (src[fid] as Dictionary).keys():
			cells.append(h as Vector2i)
		out[fid] = cells
	return out


static func import_fog_dict(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for fid: Variant in src.keys():
		var m: Dictionary = {}
		for h: Variant in (src[fid] as Array):
			m[h as Vector2i] = true
		out[int(fid)] = m
	return out
