class_name AIVisibleMapView
extends RefCounted
## Zero Map-Hack read-only tactical view filtered strictly by FogDisk & stealth (GDD v4.0 §6.1).

var faction_id: int = 2
var allies: Array[int] = []
var visible_enemies: Array[BattleUnit] = []
var friendly_units: Array[BattleUnit] = []
var facilities: Array[BattleMapState.FacilityInstance] = []

var _ctx: BattleContext = null
var _visible_enemies_by_hex: Dictionary = {}
var _friendly_by_hex: Dictionary = {}
var _facilities_by_hex: Dictionary = {}


static func build(ctx: BattleContext, p_faction_id: int) -> AIVisibleMapView:
	var view := AIVisibleMapView.new()
	view._ctx = ctx
	view.faction_id = p_faction_id
	if ctx == null:
		return view

	view.allies = ctx.get_allied_factions(p_faction_id)
	view.facilities = ctx.map_state.get_all_facilities()
	for fac: BattleMapState.FacilityInstance in view.facilities:
		for fh: Vector2i in fac.get_footprint_hexes():
			if ctx.map_state.is_valid_hex(fh):
				view._facilities_by_hex[fh] = fac

	for u: BattleUnit in ctx.get_all_units():
		if u == null or not u.is_alive():
			continue
		if u.faction_id == p_faction_id or view.allies.has(u.faction_id):
			view.friendly_units.append(u)
			view._friendly_by_hex[u.hex] = u
		else:
			var p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(u.unit_id)
			if ctx.map_state.is_unit_visible_to(p, p_faction_id, view.allies):
				view.visible_enemies.append(u)
				view._visible_enemies_by_hex[u.hex] = u
	return view


func is_hex_valid(hex: Vector2i) -> bool:
	return _ctx != null and _ctx.map_state.is_valid_hex(hex)


func get_all_valid_hexes() -> Array[Vector2i]:
	if _ctx == null or _ctx.map_state == null:
		return []
	return _ctx.map_state.get_all_hexes()


func can_unit_capture_facility(unit: BattleUnit, fac: BattleMapState.FacilityInstance, hex: Vector2i) -> bool:
	if _ctx == null or unit == null or fac == null:
		return false
	var p: BattleMapState.MapUnitPresence = _ctx.map_state.get_unit(unit.unit_id)
	return _ctx.map_state.can_capture_facility(fac, p, hex)


func is_hex_visible(hex: Vector2i) -> bool:
	if _ctx == null:
		return false
	return _ctx.map_state.get_fog_state(faction_id, hex) == BattleMapState.FogState.VISIBLE


func get_terrain(hex: Vector2i) -> int:
	if _ctx == null:
		return BattleMapState.TerrainType.PLAINS
	return _ctx.map_state.get_terrain(hex)


func get_facility_at(hex: Vector2i) -> BattleMapState.FacilityInstance:
	var fac: BattleMapState.FacilityInstance = _facilities_by_hex.get(hex, null) as BattleMapState.FacilityInstance
	if fac != null and _ctx != null and _ctx.map_state.enable_fog and not fac.is_objective:
		if _ctx.map_state.get_fog_state(faction_id, hex) == BattleMapState.FogState.UNEXPLORED:
			return null
	return fac


func get_visible_unit_at(hex: Vector2i) -> BattleUnit:
	if _friendly_by_hex.has(hex):
		return _friendly_by_hex[hex] as BattleUnit
	return _visible_enemies_by_hex.get(hex, null) as BattleUnit


func is_friendly_unit(u: BattleUnit) -> bool:
	return u != null and (u.faction_id == faction_id or allies.has(u.faction_id))


func is_enemy_faction(fid: int) -> bool:
	return fid != 0 and fid != faction_id and not allies.has(fid)


func count_adjacent_visible_enemies(hex: Vector2i) -> int:
	var count: int = 0
	for nb: Vector2i in HexMath.get_neighbors(hex):
		if _visible_enemies_by_hex.has(nb):
			count += 1
	return count


func count_adjacent_allies(hex: Vector2i, exclude_unit_id: int = -1) -> int:
	var count: int = 0
	for nb: Vector2i in HexMath.get_neighbors(hex):
		var f: BattleUnit = _friendly_by_hex.get(nb, null) as BattleUnit
		if f != null and f.unit_id != exclude_unit_id:
			count += 1
	return count


func is_in_visible_enemy_zoc(hex: Vector2i, unit: BattleUnit) -> bool:
	if _ctx == null or unit == null:
		return false
	var p: BattleMapState.MapUnitPresence = _ctx.map_state.get_unit(unit.unit_id)
	return _ctx.navigator.is_in_enemy_zoc(_ctx.map_state, hex, p, allies, true)


func get_reachable_hexes(unit: BattleUnit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if _ctx == null or unit == null or not unit.is_alive():
		return out
	if unit.has_acted or unit.has_moved or not unit.combat_state.can_march() or unit.current_mp <= 0:
		return out
	var p: BattleMapState.MapUnitPresence = _ctx.map_state.get_unit(unit.unit_id)
	if p == null:
		return out
	var friendly_stakes: Array[int] = [unit.faction_id]
	friendly_stakes.append_array(allies)
	var reach: Dictionary = _ctx.navigator.compute_reachable_hexes(_ctx.map_state, p, unit.current_mp, allies, friendly_stakes)
	var raw_reach: Array[Vector2i] = reach.get("reachable", []) as Array[Vector2i]
	for h: Vector2i in raw_reach:
		# Do not intentionally plan a stop on an occupied visible unit hex.
		if get_visible_unit_at(h) == null:
			out.append(h)
	return out


func get_attackable_targets_from(unit: BattleUnit, origin_hex: Vector2i) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if unit == null or not unit.is_alive() or unit.troop_def == null:
		return targets
	if unit.has_acted or not unit.combat_state.can_attack():
		return targets

	var min_r: int = unit.troop_def.min_range
	var max_r: int = unit.troop_def.max_range
	for enemy: BattleUnit in visible_enemies:
		var dist: int = HexMath.hex_distance(origin_hex, enemy.hex)
		if dist >= min_r and dist <= max_r:
			targets.append({
				"hex": enemy.hex,
				"unit": enemy,
				"facility": get_facility_at(enemy.hex),
			})

	for fac: BattleMapState.FacilityInstance in facilities:
		if not fac.is_military or not fac.has_active_wall():
			continue
		if not is_enemy_faction(fac.owner_faction_id):
			continue
		for fh: Vector2i in fac.get_footprint_hexes():
			if not is_hex_valid(fh):
				continue
			if get_visible_unit_at(fh) != null:
				continue
			if not is_hex_visible(fh):
				continue
			var dist: int = HexMath.hex_distance(origin_hex, fh)
			if dist >= min_r and dist <= max_r:
				targets.append({
					"hex": fh,
					"unit": null,
					"facility": fac,
				})
	return targets
