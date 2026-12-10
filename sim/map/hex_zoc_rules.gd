class_name HexZocRules
extends RefCounted
## Static ZoC/CoC rules extracted from HexGridNavigator so the navigator stays under the 400-line budget.

static func is_enemy_zoc_neutralized(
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


static func is_in_enemy_zoc(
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


static func is_in_enemy_coc(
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
