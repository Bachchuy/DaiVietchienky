class_name ScenarioVictoryEvaluator
extends RefCounted
## Evaluates 2 victory branches, 4 defeat causes, round-limit hold, and 3-star ratings (GDD v4.0 §8.2 & §12.4).


static func evaluate(ctx: BattleContext, is_round_limit_reached: bool = false) -> Dictionary:
	if ctx == null or ctx.stage_def == null:
		return {"is_over": false, "winner_faction_id": 0, "reason": "", "stars": 0}
	if ctx.is_battle_over:
		return {
			"is_over": true,
			"winner_faction_id": ctx.winner_faction_id,
			"reason": ctx.result_reason,
			"stars": ctx.achieved_stars,
		}

	var player_fid: int = ctx.stage_def.player_faction_id
	var first_enemy_fid: int = _get_first_enemy_faction(ctx, player_fid)

	# 1. Defeat conditions take precedence if triggered mid-turn (e.g., player wiped or objective lost).
	if ctx.get_faction_units(player_fid, true).is_empty():
		return {"is_over": true, "winner_faction_id": first_enemy_fid, "reason": "player_wiped_out", "stars": 0}

	for d_cond: StageConditionDef in ctx.stage_def.defeat_conditions:
		if d_cond == null:
			continue
		match d_cond.condition_type:
			&"lose_facility":
				var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_by_id(d_cond.target_id)
				if fac == null or fac.owner_faction_id != player_fid:
					return {"is_over": true, "winner_faction_id": first_enemy_fid, "reason": "lose_facility", "stars": 0}
			&"general_defeated":
				if not _is_general_alive(ctx, int(d_cond.target_id)):
					return {"is_over": true, "winner_faction_id": first_enemy_fid, "reason": "general_defeated", "stars": 0}

	# 2. Immediate victory branches (all enemies wiped, or defeat enemy general + hold objective).
	if _count_enemy_alive(ctx, player_fid) == 0:
		return _make_victory_result(ctx, player_fid, "all_enemies_defeated")

	for v_cond: StageConditionDef in ctx.stage_def.victory_conditions:
		if v_cond == null:
			continue
		if v_cond.condition_type == &"defeat_general_and_hold":
			var target_gid: int = int(v_cond.target_id)
			if not _is_general_alive(ctx, target_gid) and _are_all_objectives_held(ctx, player_fid):
				return _make_victory_result(ctx, player_fid, "defeat_general_and_hold")
		elif v_cond.condition_type == &"capture_facility":
			var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_by_id(v_cond.target_id)
			if fac != null and fac.owner_faction_id == player_fid and _are_all_objectives_held(ctx, player_fid):
				return _make_victory_result(ctx, player_fid, "capture_facility")

	# 3. Round-limit resolution: check hold_and_kill_ratio vs max_rounds_reached defeat.
	if is_round_limit_reached:
		var kill_pct: int = compute_kill_ratio_pct(ctx)
		for v_cond: StageConditionDef in ctx.stage_def.victory_conditions:
			if v_cond == null or v_cond.condition_type != &"hold_and_kill_ratio":
				continue
			var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_by_id(v_cond.target_id)
			var holds: bool = fac != null and fac.owner_faction_id == player_fid
			if holds and kill_pct >= v_cond.threshold:
				return _make_victory_result(ctx, player_fid, "hold_and_kill_ratio")
		return {"is_over": true, "winner_faction_id": first_enemy_fid, "reason": "max_rounds_reached", "stars": 0}

	return {"is_over": false, "winner_faction_id": 0, "reason": "", "stars": 0}


static func compute_kill_ratio_pct(ctx: BattleContext) -> int:
	if ctx == null or ctx.stage_def == null or ctx.initial_enemy_unit_count <= 0:
		return 0
	var player_fid: int = ctx.stage_def.player_faction_id
	var allies: Array[int] = ctx.get_allied_factions(player_fid)
	var alive_enemies: int = 0
	for uid: int in ctx.units_order:
		var u: BattleUnit = ctx.units_by_id.get(uid, null) as BattleUnit
		if u != null and u.is_alive() and u.faction_id != player_fid and not allies.has(u.faction_id):
			alive_enemies += 1
	var dead_enemies: int = maxi(0, ctx.initial_enemy_unit_count - alive_enemies)
	return clampi(int((dead_enemies * 100) / ctx.initial_enemy_unit_count), 0, 100)


static func compute_player_hp_loss_pct(ctx: BattleContext) -> int:
	if ctx == null or ctx.stage_def == null or ctx.initial_player_total_hp <= 0:
		return 0
	var player_fid: int = ctx.stage_def.player_faction_id
	var current_hp: int = 0
	for u: BattleUnit in ctx.get_faction_units(player_fid, true):
		current_hp += u.cur_hp
	var lost_hp: int = maxi(0, ctx.initial_player_total_hp - current_hp)
	return clampi(int((lost_hp * 100) / ctx.initial_player_total_hp), 0, 100)


static func compute_stars(ctx: BattleContext) -> int:
	if ctx == null or ctx.stage_def == null:
		return 1
	var stars: int = 0
	var effective_round: int = mini(ctx.current_round, ctx.max_rounds)
	var hp_loss_pct: int = compute_player_hp_loss_pct(ctx)
	for s_cond: StageConditionDef in ctx.stage_def.star_conditions:
		if s_cond == null:
			continue
		match s_cond.condition_type:
			&"star_1":
				stars += 1
			&"star_2":
				if effective_round <= s_cond.threshold:
					stars += 1
			&"star_3":
				if hp_loss_pct <= s_cond.threshold:
					stars += 1
	return clampi(maxi(1, stars), 1, 3)


static func _make_victory_result(ctx: BattleContext, winner_fid: int, reason: String) -> Dictionary:
	return {
		"is_over": true,
		"winner_faction_id": winner_fid,
		"reason": reason,
		"stars": compute_stars(ctx),
	}


static func _get_first_enemy_faction(ctx: BattleContext, player_fid: int) -> int:
	var allies: Array[int] = ctx.get_allied_factions(player_fid)
	for fid: int in ctx.turn_order:
		if fid != player_fid and not allies.has(fid):
			return fid
	return 2 if ctx.turn_order.has(2) else 0


static func _count_enemy_alive(ctx: BattleContext, player_fid: int) -> int:
	var allies: Array[int] = ctx.get_allied_factions(player_fid)
	var count: int = 0
	for fid: int in ctx.turn_order:
		if fid != player_fid and not allies.has(fid):
			count += ctx.get_faction_units(fid, true).size()
	return count


static func _is_general_alive(ctx: BattleContext, general_id: int) -> bool:
	for uid: int in ctx.units_order:
		var u: BattleUnit = ctx.units_by_id.get(uid, null) as BattleUnit
		if u != null and u.is_alive() and u.general_def != null and u.general_def.general_id == general_id:
			return true
	return false


static func _are_all_objectives_held(ctx: BattleContext, player_fid: int) -> bool:
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.is_objective and fac.owner_faction_id != player_fid:
			return false
	return true
