class_name BattleInputRules
extends RefCounted
## Pure tactical input queries (Fog-safe inspection, reachable/red/skill hexes, no physical LOS block) (DEC-026).


static func inspect_hex(ctx: BattleContext, hex: Vector2i, player_fid: int) -> Dictionary:
	if ctx == null or not ctx.map_state.is_valid_hex(hex):
		return {"valid": false, "hex": hex, "unit": null, "facility": null, "terrain": 0, "fog": 0}
	var allies: Array[int] = ctx.get_allied_factions(player_fid)
	var fog: int = ctx.map_state.get_fog_state(player_fid, hex)
	var explored: bool = fog != BattleMapState.FogState.UNEXPLORED
	var fac: BattleMapState.FacilityInstance = null
	if explored:
		fac = ctx.map_state.get_facility_at(hex)
	var raw_unit: BattleUnit = ctx.get_unit_at(hex)
	var visible_unit: BattleUnit = null
	if raw_unit != null and raw_unit.is_alive():
		var p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(raw_unit.unit_id)
		if ctx.map_state.is_unit_visible_to(p, player_fid, allies):
			visible_unit = raw_unit
	return {
		"valid": true,
		"hex": hex,
		"explored": explored,
		"unit": visible_unit,
		"facility": fac,
		"terrain": ctx.map_state.get_terrain(hex) if explored else -1,
		"fog": fog,
	}


static func is_unit_selectable(ctx: BattleContext, unit: BattleUnit, player_fid: int) -> bool:
	return (
		ctx != null
		and unit != null
		and unit.is_alive()
		and unit.faction_id == player_fid
		and ctx.get_active_faction_id() == player_fid
		and not unit.has_acted
	)


static func compute_reachable_hexes(ctx: BattleContext, unit: BattleUnit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if ctx == null or unit == null or not unit.is_alive():
		return out
	if unit.has_acted or not unit.combat_state.can_march() or unit.current_mp <= 0:
		return out
	var p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(unit.unit_id)
	if p == null:
		return out
	var allies: Array[int] = ctx.get_allied_factions(unit.faction_id)
	var friendly_stakes: Array[int] = [unit.faction_id]
	friendly_stakes.append_array(allies)
	var reach: Dictionary = ctx.navigator.compute_reachable_hexes(ctx.map_state, p, unit.current_mp, allies, friendly_stakes)
	for h: Vector2i in (reach.get("reachable", []) as Array[Vector2i]):
		var occ: BattleUnit = ctx.get_unit_at(h)
		if occ != null and occ.is_alive():
			var occ_p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(occ.unit_id)
			if ctx.map_state.is_unit_visible_to(occ_p, unit.faction_id, allies):
				continue
		out.append(h)
	return out


static func compute_attackable_hexes(ctx: BattleContext, unit: BattleUnit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if ctx == null or unit == null or not unit.is_alive() or unit.troop_def == null:
		return out
	if unit.has_acted or not unit.combat_state.can_attack():
		return out
	var allies: Array[int] = ctx.get_allied_factions(unit.faction_id)
	var min_r: int = unit.troop_def.min_range
	var max_r: int = unit.troop_def.max_range

	# Enemy units in range without physical LOS block (GDD v4.0 §5.4)
	for other: BattleUnit in ctx.get_all_units():
		if other == null or not other.is_alive():
			continue
		if other.faction_id == unit.faction_id or allies.has(other.faction_id):
			continue
		var d: int = HexMath.hex_distance(unit.hex, other.hex)
		if d < min_r or d > max_r:
			continue
		var p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(other.unit_id)
		if ctx.map_state.is_unit_visible_to(p, unit.faction_id, allies):
			if not out.has(other.hex):
				out.append(other.hex)

	# Hostile military facilities with intact walls in range
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if not fac.is_military or not fac.has_active_wall():
			continue
		if fac.owner_faction_id == unit.faction_id or allies.has(fac.owner_faction_id):
			continue
		for fh: Vector2i in fac.get_footprint_hexes():
			if not ctx.map_state.is_valid_hex(fh):
				continue
			var d: int = HexMath.hex_distance(unit.hex, fh)
			if d < min_r or d > max_r:
				continue
			var garrison: BattleUnit = ctx.get_unit_at(fh)
			if garrison != null and garrison.is_alive():
				var gp: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(garrison.unit_id)
				if not ctx.map_state.is_unit_visible_to(gp, unit.faction_id, allies):
					continue
			if not out.has(fh):
				out.append(fh)
	return out


static func compute_skill_target_hexes(ctx: BattleContext, unit: BattleUnit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if ctx == null or unit == null or not unit.is_alive():
		return out
	var cmd := BattleCommands.CastSkillCommand.new(unit.faction_id, unit.unit_id, unit.hex)
	if bool(cmd.validate(ctx).get("ok", false)):
		out.append(unit.hex)
	return out
