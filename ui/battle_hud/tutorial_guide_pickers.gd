class_name TutorialGuidePickers
extends RefCounted
## Dynamic unit/hex/facility selection helpers for resilient tutorial guidance.


static func is_defensive_terrain(t: int) -> bool:
	return (
		t == BattleMapState.TerrainType.FOREST
		or t == BattleMapState.TerrainType.HILLS
		or t == BattleMapState.TerrainType.FORT
	)


static func get_reachable(ctx: BattleContext, u: BattleUnit, fsm: BattleInputFSM) -> Array[Vector2i]:
	if fsm != null and fsm.selected_unit_id == u.unit_id and not fsm.move_hexes.is_empty():
		return fsm.move_hexes
	return BattleInputRules.compute_reachable_hexes(ctx, u)


static func get_attackable(ctx: BattleContext, u: BattleUnit, fsm: BattleInputFSM) -> Array[Vector2i]:
	if fsm != null and fsm.selected_unit_id == u.unit_id and not fsm.attack_hexes.is_empty():
		return fsm.attack_hexes
	return BattleInputRules.compute_attackable_hexes(ctx, u)


static func pick_ready_unit(
		ctx: BattleContext,
		player_fid: int,
		preferred_hex: Vector2i,
		require_unmoved: bool
) -> BattleUnit:
	if ctx == null:
		return null
	if preferred_hex.x > -900:
		var pu: BattleUnit = ctx.get_unit_at(preferred_hex)
		if pu != null and pu.is_alive() and pu.faction_id == player_fid and not pu.has_acted:
			if not require_unmoved or (not pu.has_moved and pu.current_mp > 0):
				return pu
	for u: BattleUnit in ctx.get_faction_units(player_fid, true):
		if not u.has_acted and (not require_unmoved or (not u.has_moved and u.combat_state.can_march() and u.current_mp > 0)):
			return u
	return null


static func pick_ready_attacker(
		ctx: BattleContext,
		player_fid: int,
		need_ranged: bool,
		preferred_hex: Vector2i
) -> BattleUnit:
	if ctx == null:
		return null
	var cands: Array[BattleUnit] = []
	for u: BattleUnit in ctx.get_faction_units(player_fid, true):
		if not u.has_acted and u.combat_state.can_attack() and (not need_ranged or (u.troop_def != null and u.troop_def.max_range > 1)):
			cands.append(u)
	for u: BattleUnit in cands:
		if not BattleInputRules.compute_attackable_hexes(ctx, u).is_empty():
			return u
	if preferred_hex.x > -900:
		for u: BattleUnit in cands:
			if u.hex == preferred_hex:
				return u
	return cands[0] if not cands.is_empty() else null


static func pick_best_move_hex(
		ctx: BattleContext,
		u: BattleUnit,
		mv: Array[Vector2i],
		prefer_def_terrain: bool
) -> Vector2i:
	if prefer_def_terrain:
		for h: Vector2i in mv:
			if is_defensive_terrain(ctx.map_state.get_terrain(h)):
				return h
	var target_hex: Vector2i = _nearest_visible_enemy_hex(ctx, u.faction_id, u.hex)
	var best: Vector2i = mv[0]
	var best_d: int = HexMath.hex_distance(best, target_hex) if target_hex.x > -900 else 0
	for h: Vector2i in mv:
		if target_hex.x > -900:
			var d: int = HexMath.hex_distance(h, target_hex)
			if d < best_d:
				best_d = d
				best = h
	return best


static func pick_attack_approach_hex(ctx: BattleContext, u: BattleUnit, mv: Array[Vector2i]) -> Vector2i:
	if mv.is_empty() or u.troop_def == null:
		return Vector2i(-999, -999)
	var enemies: Array[BattleUnit] = _visible_enemies(ctx, u.faction_id)
	if enemies.is_empty():
		return mv[0]
	for h: Vector2i in mv:
		for eu: BattleUnit in enemies:
			var d: int = HexMath.hex_distance(h, eu.hex)
			if d >= u.troop_def.min_range and d <= u.troop_def.max_range:
				return h
	return pick_best_move_hex(ctx, u, mv, false)


static func pick_pincer_move_hex(ctx: BattleContext, u: BattleUnit, mv: Array[Vector2i]) -> Vector2i:
	if mv.is_empty():
		return Vector2i(-999, -999)
	var allies: Array[int] = ctx.get_allied_factions(u.faction_id)
	var orig_hex: Vector2i = u.hex
	var best_hex: Vector2i = Vector2i(-999, -999)
	var best_tl: int = 0
	for h: Vector2i in mv:
		u.hex = h
		for nb: Vector2i in HexMath.get_neighbors(h):
			var eu: BattleUnit = ctx.get_unit_at(nb)
			if eu != null and eu.is_alive() and eu.faction_id != u.faction_id and not allies.has(eu.faction_id):
				var tl: int = MoraleEngine.evaluate_trapped_level(
					eu, ctx.map_state, ctx.get_all_units(), ctx.get_allied_factions(eu.faction_id)
				)
				if tl > best_tl:
					best_tl = tl
					best_hex = h
	u.hex = orig_hex
	return best_hex if best_tl > 0 else pick_attack_approach_hex(ctx, u, mv)


static func _visible_enemies(ctx: BattleContext, player_fid: int) -> Array[BattleUnit]:
	var allies: Array[int] = ctx.get_allied_factions(player_fid)
	var enemies: Array[BattleUnit] = []
	for other: BattleUnit in ctx.get_all_units():
		if other != null and other.is_alive() and other.faction_id != player_fid and not allies.has(other.faction_id):
			var p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(other.unit_id)
			if ctx.map_state.is_unit_visible_to(p, player_fid, allies):
				enemies.append(other)
	return enemies


static func _nearest_visible_enemy_hex(ctx: BattleContext, player_fid: int, from_hex: Vector2i) -> Vector2i:
	var best_hex: Vector2i = Vector2i(-999, -999)
	var best_d: int = 999999
	for other: BattleUnit in _visible_enemies(ctx, player_fid):
		var d: int = HexMath.hex_distance(from_hex, other.hex)
		if d < best_d:
			best_d = d
			best_hex = other.hex
	return best_hex


static func find_ready_skill_unit(ctx: BattleContext, player_fid: int, preferred: BattleUnit) -> BattleUnit:
	if ctx == null:
		return null
	if preferred != null and preferred.is_alive() and preferred.faction_id == player_fid:
		if not BattleInputRules.compute_skill_target_hexes(ctx, preferred).is_empty():
			return preferred
	for u: BattleUnit in ctx.get_faction_units(player_fid, true):
		if not u.has_acted and not BattleInputRules.compute_skill_target_hexes(ctx, u).is_empty():
			return u
	for u: BattleUnit in ctx.get_faction_units(player_fid, true):
		if u.general_def != null and not u.general_def.unique_skill_id.is_empty():
			return u
	return null


static func find_player_manageable_facility_hex(ctx: BattleContext, player_fid: int, preferred_hex: Vector2i) -> Vector2i:
	if ctx == null:
		return Vector2i(-999, -999)
	if preferred_hex.x > -900:
		var pf: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(preferred_hex)
		if pf != null and pf.owner_faction_id == player_fid and (pf.is_military or pf.facility_type == &"Market"):
			return pf.hex
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.owner_faction_id == player_fid and (fac.is_military or fac.facility_type == &"Market"):
			return fac.hex
	return Vector2i(-999, -999)


static func find_target_objective_hex(ctx: BattleContext, player_fid: int, preferred_hex: Vector2i) -> Vector2i:
	if ctx == null:
		return Vector2i(-999, -999)
	if preferred_hex.x > -900:
		var pf: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(preferred_hex)
		if pf != null and pf.owner_faction_id != player_fid:
			return pf.hex
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.is_objective and fac.owner_faction_id != player_fid:
			return fac.hex
	return Vector2i(-999, -999)
