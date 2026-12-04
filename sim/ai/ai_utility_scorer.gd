class_name AIUtilityScorer
extends RefCounted
## 5-Evaluator Utility AI + AIArchetypeDef + Behavior Inertia + Calibrated Difficulty Profiles (GDD v4.0 §6.2-6.3).

const DIFFICULTY_PROFILES: Dictionary = {
	&"easy": {
		"w_atk": 0.50, "w_pos": 0.15, "w_obj": 0.25, "w_skill": 0.10, "noise_amp": 2.2,
		"pincer_scale": 0.15, "focus_fire_scale": 0.10, "kite_scale": 0.15,
		"caution_scale": 0.45, "terrain_scale": 0.35, "threat_scale": 0.0,
		"use_smart_order": false, "use_move_skill": false,
	},
	&"normal": {
		"w_atk": 0.38, "w_pos": 0.24, "w_obj": 0.25, "w_skill": 0.13, "noise_amp": 1.2,
		"pincer_scale": 0.65, "focus_fire_scale": 0.65, "kite_scale": 0.70,
		"caution_scale": 0.85, "terrain_scale": 0.80, "threat_scale": 0.35,
		"use_smart_order": true, "use_move_skill": true,
	},
	&"hard": {
		"w_atk": 0.34, "w_pos": 0.26, "w_obj": 0.24, "w_skill": 0.16, "noise_amp": 0.4,
		"pincer_scale": 1.0, "focus_fire_scale": 1.0, "kite_scale": 1.0,
		"caution_scale": 1.0, "terrain_scale": 1.0, "threat_scale": 0.75,
		"use_smart_order": true, "use_move_skill": true,
	},
	&"challenge": {
		"w_atk": 0.32, "w_pos": 0.28, "w_obj": 0.24, "w_skill": 0.16, "noise_amp": 0.1,
		"pincer_scale": 1.15, "focus_fire_scale": 1.20, "kite_scale": 1.15,
		"caution_scale": 1.15, "terrain_scale": 1.10, "threat_scale": 1.0,
		"use_smart_order": true, "use_move_skill": true,
	},
}


static func get_difficulty_profile(difficulty: StringName) -> Dictionary:
	return DIFFICULTY_PROFILES.get(difficulty, DIFFICULTY_PROFILES[&"normal"]) as Dictionary


static func resolve_archetype(ctx: BattleContext, faction_id: int, override: AIArchetypeDef = null) -> AIArchetypeDef:
	if override != null:
		return override
	if ctx != null and ctx.registry != null:
		var f_data: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
		var arch_id := StringName(str(f_data.get("ai_archetype_id", "")))
		if not arch_id.is_empty():
			var found: AIArchetypeDef = ctx.registry.get_ai_archetype(arch_id)
			if found != null:
				return found
	return AIArchetypeDef.new()


static func eval_position(
		unit: BattleUnit,
		dest_hex: Vector2i,
		view: AIVisibleMapView,
		director: ScenarioDirector,
		arch: AIArchetypeDef,
		action_kind: StringName = &"march",
		prof: Dictionary = {}
) -> float:
	if unit == null or unit.troop_def == null or view == null:
		return 0.0
	var terrain_scale: float = float(prof.get("terrain_scale", 1.0))
	var pincer_scale: float = float(prof.get("pincer_scale", 1.0))
	var kite_scale: float = float(prof.get("kite_scale", 1.0))
	var caution_scale: float = float(prof.get("caution_scale", 1.0))
	var threat_scale: float = float(prof.get("threat_scale", 0.0))

	var score: float = 0.0
	var terrain: int = view.get_terrain(dest_hex)
	var is_land: bool = unit.troop_def.domain != TroopDef.Domain.NAVAL
	var is_fond: bool = (unit.troop_def.fond_terrain == terrain) or (unit.general_def != null and unit.general_def.fond_terrain == terrain)
	if is_fond:
		score += 18.0 * terrain_scale
	if terrain == BattleMapState.TerrainType.HILLS or terrain == BattleMapState.TerrainType.FOREST:
		var cover_pts: float = 8.0 if unit.troop_def.command_branch == TroopDef.CommandBranch.CAVALRY else 16.0
		score += cover_pts * terrain_scale
	elif terrain == BattleMapState.TerrainType.FORT and is_land:
		score += 18.0 * terrain_scale

	if terrain == BattleMapState.TerrainType.STAKED_WATER and not is_fond:
		score -= 55.0
	elif terrain == BattleMapState.TerrainType.SWAMP and not is_fond and is_land:
		score -= 35.0
	elif is_land and BattleMapState.is_water_terrain(terrain):
		score -= 10.0
	if unit.is_embarked and is_land and not BattleMapState.is_water_terrain(terrain):
		score += 18.0

	var hp_ratio: float = float(unit.cur_hp) / float(maxi(1, unit.total_max_hp))
	var fac: BattleMapState.FacilityInstance = view.get_facility_at(dest_hex)
	if fac != null and view.is_enemy_faction(fac.owner_faction_id):
		if fac.is_center_hex(dest_hex) and (view.get_visible_unit_at(dest_hex) == null or not fac.has_active_wall()) and view.can_unit_capture_facility(unit, fac, dest_hex):
			score += 55.0 * arch.capture_mult
		elif not fac.is_center_hex(dest_hex) and view.get_visible_unit_at(dest_hex) == null:
			score += 10.0 * arch.capture_mult
	elif hp_ratio < 0.45:
		if fac != null and not view.is_enemy_faction(fac.owner_faction_id) and fac.owner_faction_id != 0 and fac.army_recovery > 0:
			score += 45.0 * arch.caution_mult * caution_scale
		elif director != null:
			var rec_before: int = director.get_recovery_distance(unit.hex, unit.troop_def.domain)
			var rec_after: int = director.get_recovery_distance(dest_hex, unit.troop_def.domain)
			if rec_before >= 0 and rec_after >= 0:
				score += 12.0 * float(rec_before - rec_after) * arch.caution_mult * caution_scale

	var adj_enemies: int = view.count_adjacent_visible_enemies(dest_hex)
	var in_zoc: bool = view.is_in_visible_enemy_zoc(dest_hex, unit)
	var is_ranged: bool = unit.troop_def.max_range >= 2
	var is_attacking: bool = (action_kind == &"attack" or action_kind == &"move_attack")

	if is_land and BattleMapState.is_water_terrain(terrain) and (adj_enemies > 0 or in_zoc):
		score -= 12.0 * caution_scale
	if is_ranged:
		if adj_enemies > 0 or in_zoc:
			score -= 28.0 * kite_scale
	elif not is_attacking and in_zoc:
		score -= 10.0 * caution_scale

	if adj_enemies >= 2:
		score -= 20.0 * arch.caution_mult * caution_scale
		if hp_ratio < 0.50:
			score -= 15.0 * caution_scale

	if threat_scale > 0.0 and (is_ranged or hp_ratio < 0.65):
		var threat_count: int = 0
		for e: BattleUnit in view.visible_enemies:
			if e.troop_def != null and HexMath.hex_distance(e.hex, dest_hex) <= e.troop_def.max_range + 1:
				threat_count += 1
		if threat_count >= 3:
			score -= 12.0 * threat_scale * arch.caution_mult

	if not is_ranged and (is_attacking or hp_ratio >= 0.45):
		for nb: Vector2i in HexMath.get_neighbors(dest_hex):
			var occ: BattleUnit = view.get_visible_unit_at(nb)
			if occ != null and view.is_enemy_faction(occ.faction_id):
				if view.count_adjacent_allies(occ.hex, unit.unit_id) >= 1:
					score += (35.0 if is_attacking else 20.0) * pincer_scale
					break

	return score


static func eval_attack(
		unit: BattleUnit,
		origin_hex: Vector2i,
		target_info: Dictionary,
		view: AIVisibleMapView,
		ctx: BattleContext,
		arch: AIArchetypeDef,
		prof: Dictionary = {},
		director: ScenarioDirector = null
) -> float:
	return AICombatEstimator.eval_attack(unit, origin_hex, target_info, view, ctx, arch, prof, director)


static func eval_objective(
		unit: BattleUnit,
		dest_hex: Vector2i,
		target_info: Dictionary,
		view: AIVisibleMapView,
		director: ScenarioDirector,
		arch: AIArchetypeDef
) -> float:
	if unit == null or director == null:
		return 0.0
	var score: float = 0.0
	var fac: BattleMapState.FacilityInstance = view.get_facility_at(dest_hex) if view != null else null
	if fac != null and view.is_enemy_faction(fac.owner_faction_id) and director.is_objective_hex(dest_hex) and view.can_unit_capture_facility(unit, fac, dest_hex):
		score += 95.0 * arch.capture_mult
	elif director.is_defend_objective_hex(dest_hex) and fac != null and view.is_friendly_unit(unit) and fac.owner_faction_id == unit.faction_id:
		score += 55.0 * arch.caution_mult

	var domain: int = unit.troop_def.domain if unit.troop_def != null else TroopDef.Domain.LAND
	if not director.attack_objective_hexes.is_empty():
		var d_before: int = director.get_objective_distance(unit.hex, domain)
		var d_after: int = director.get_objective_distance(dest_hex, domain)
		if d_before >= 0 and d_after >= 0:
			score += 14.0 * float(d_before - d_after)
			if d_after == 1:
				score += 22.0

	if view != null and not view.visible_enemies.is_empty():
		var e_before: int = director.get_enemy_distance(unit.hex, domain)
		var e_after: int = director.get_enemy_distance(dest_hex, domain)
		if e_before >= 0 and e_after >= 0:
			var enemy_pull: float = 16.0 if director.attack_objective_hexes.is_empty() else 8.0
			if unit.troop_def != null and unit.troop_def.max_range >= 2:
				var ideal: int = unit.troop_def.max_range
				score += enemy_pull * float(abs(e_before - ideal) - abs(e_after - ideal))
			else:
				score += enemy_pull * float(e_before - e_after)

	var tgt_unit: BattleUnit = target_info.get("unit", null) as BattleUnit
	if tgt_unit != null and director.is_priority_enemy_general(tgt_unit):
		score += 45.0
	elif not director.priority_enemy_general_ids.is_empty() and view != null:
		for enemy: BattleUnit in view.visible_enemies:
			if director.is_priority_enemy_general(enemy):
				var db: int = HexMath.hex_distance(unit.hex, enemy.hex)
				var da: int = HexMath.hex_distance(dest_hex, enemy.hex)
				score += 6.0 * float(db - da)

	if director.friendly_leader_unit != null and director.friendly_leader_unit.unit_id != unit.unit_id and director.is_leader_threatened(4):
		if HexMath.hex_distance(dest_hex, director.friendly_leader_unit.hex) <= 1:
			score += 40.0 * arch.protect_leader_mult
	return score


static func eval_status_effect(
		unit: BattleUnit,
		action_kind: StringName,
		_target_info: Dictionary,
		view: AIVisibleMapView,
		origin_hex: Vector2i = Vector2i(-99999, -99999)
) -> float:
	if unit == null or view == null:
		return 0.0
	if action_kind == &"cast_skill":
		var pos: Vector2i = unit.hex if origin_hex.x < -90000 else origin_hex
		return AICombatEstimator.eval_cast_skill_from(unit, pos, view)
	return 0.0


static func eval_mana_efficiency(tactical_gain: float, mana_cost: int) -> float:
	if tactical_gain <= 0.0:
		return 0.0
	return (tactical_gain / float(maxi(mana_cost, 1))) * 20.0


static func choose_best_plan_for_unit(
		unit: BattleUnit,
		ctx: BattleContext,
		view: AIVisibleMapView,
		director: ScenarioDirector,
		difficulty: StringName = &"normal",
		arch_override: AIArchetypeDef = null
) -> Dictionary:
	if unit == null or ctx == null or view == null:
		return {"behavior": &"wait", "commands": [], "score": 0.0, "focus_hex": Vector2i.ZERO, "action_kind": &"wait"}

	var prof: Dictionary = get_difficulty_profile(difficulty)
	var arch: AIArchetypeDef = resolve_archetype(ctx, unit.faction_id, arch_override)
	var candidates: Array[Dictionary] = []

	var wait_cmd := BattleCommands.WaitCommand.new(unit.faction_id, unit.unit_id)
	candidates.append(_score_candidate(unit, unit.hex, {}, &"wait", &"wait", [wait_cmd], ctx, view, director, arch, prof))

	for tgt: Dictionary in view.get_attackable_targets_from(unit, unit.hex):
		var atk_cmd := BattleCommands.AttackCommand.new(unit.faction_id, unit.unit_id, tgt["hex"] as Vector2i)
		candidates.append(_score_candidate(unit, unit.hex, tgt, &"attack", &"attack", [atk_cmd], ctx, view, director, arch, prof))

	var skill_cmd := BattleCommands.CastSkillCommand.new(unit.faction_id, unit.unit_id, unit.hex)
	var can_cast_skill: bool = bool(skill_cmd.validate(ctx).get("ok", false))
	var skill_score_here: float = AICombatEstimator.eval_cast_skill_from(unit, unit.hex, view) if can_cast_skill else 0.0
	if can_cast_skill and skill_score_here >= 25.0:
		candidates.append(_score_candidate(unit, unit.hex, {}, &"march", &"cast_skill", [skill_cmd], ctx, view, director, arch, prof))

	var hp_ratio: float = float(unit.cur_hp) / float(maxi(1, unit.total_max_hp))
	var domain: int = unit.troop_def.domain if unit.troop_def != null else TroopDef.Domain.LAND
	var rec_before: int = director.get_recovery_distance(unit.hex, domain) if director != null else -1
	var use_move_skill: bool = can_cast_skill and bool(prof.get("use_move_skill", false))

	for dest: Vector2i in view.get_reachable_hexes(unit):
		var fac: BattleMapState.FacilityInstance = view.get_facility_at(dest)
		var behavior: StringName = &"march"
		var kind: StringName = &"march"
		if fac != null and fac.is_center_hex(dest) and view.is_enemy_faction(fac.owner_faction_id) and (view.get_visible_unit_at(dest) == null or not fac.has_active_wall()) and view.can_unit_capture_facility(unit, fac, dest):
			behavior = &"capture"
			kind = &"capture"
		elif hp_ratio < 0.45:
			var on_recovery: bool = fac != null and not view.is_enemy_faction(fac.owner_faction_id) and fac.owner_faction_id != 0 and fac.army_recovery > 0
			var rec_after: int = director.get_recovery_distance(dest, domain) if director != null else -1
			if on_recovery or (rec_before >= 0 and rec_after >= 0 and rec_after < rec_before):
				behavior = &"retreat"

		var m_cmd := BattleCommands.MarchCommand.new(unit.faction_id, unit.unit_id, dest)
		candidates.append(_score_candidate(unit, dest, {}, behavior, kind, [m_cmd], ctx, view, director, arch, prof))

		if use_move_skill:
			var skill_score_dest: float = AICombatEstimator.eval_cast_skill_from(unit, dest, view)
			if skill_score_dest >= 25.0 and skill_score_dest > skill_score_here + 8.0:
				var ms_march := BattleCommands.MarchCommand.new(unit.faction_id, unit.unit_id, dest)
				var ms_skill := BattleCommands.CastSkillCommand.new(unit.faction_id, unit.unit_id, dest)
				candidates.append(_score_candidate(unit, dest, {}, &"march", &"cast_skill", [ms_march, ms_skill], ctx, view, director, arch, prof))

		for tgt: Dictionary in view.get_attackable_targets_from(unit, dest):
			var ma_march := BattleCommands.MarchCommand.new(unit.faction_id, unit.unit_id, dest)
			var ma_atk := BattleCommands.AttackCommand.new(unit.faction_id, unit.unit_id, tgt["hex"] as Vector2i)
			candidates.append(_score_candidate(unit, dest, tgt, &"attack", &"move_attack", [ma_march, ma_atk], ctx, view, director, arch, prof))

	var best: Dictionary = candidates[0]
	for cand: Dictionary in candidates:
		if float(cand["score"]) > float(best["score"]):
			best = cand
	return best


static func _compute_inertia(unit: BattleUnit, behavior: StringName, arch: AIArchetypeDef) -> float:
	if unit.last_ai_behavior.is_empty() or behavior == &"wait":
		return 0.0
	if unit.last_ai_behavior == &"retreat" and behavior == &"retreat":
		var hp_ratio: float = float(unit.cur_hp) / float(maxi(1, unit.total_max_hp))
		return arch.inertia_bonus * (0.5 if hp_ratio >= 0.55 else 1.0)
	var is_off_prev: bool = (unit.last_ai_behavior == &"attack" or unit.last_ai_behavior == &"capture" or unit.last_ai_behavior == &"march")
	var is_off_cur: bool = (behavior == &"attack" or behavior == &"capture" or behavior == &"march")
	if is_off_prev and is_off_cur:
		return arch.inertia_bonus * 0.5
	return 0.0


static func _score_candidate(
		unit: BattleUnit,
		dest_hex: Vector2i,
		tgt: Dictionary,
		behavior: StringName,
		action_kind: StringName,
		commands: Array,
		ctx: BattleContext,
		view: AIVisibleMapView,
		director: ScenarioDirector,
		arch: AIArchetypeDef,
		prof: Dictionary
) -> Dictionary:
	var typed_cmds: Array[BattleCommand] = []
	for c: Variant in commands:
		var bc: BattleCommand = c as BattleCommand
		if bc != null:
			typed_cmds.append(bc)
	var s_pos: float = eval_position(unit, dest_hex, view, director, arch, action_kind, prof)
	var s_atk: float = eval_attack(unit, dest_hex, tgt, view, ctx, arch, prof, director)
	var s_obj: float = eval_objective(unit, dest_hex, tgt, view, director, arch)
	var s_status: float = eval_status_effect(unit, action_kind, tgt, view, dest_hex)

	var obj_mult: float = arch.capture_mult if behavior == &"capture" else arch.march_mult
	var det_base: float = (
		float(prof["w_atk"]) * arch.aggression_mult * s_atk
		+ float(prof["w_pos"]) * s_pos
		+ float(prof["w_obj"]) * obj_mult * s_obj
		+ float(prof["w_skill"]) * s_status
	)
	if action_kind == &"wait":
		det_base -= 3.0
	var inertia: float = _compute_inertia(unit, behavior, arch)
	var noise_amp: float = float(prof["noise_amp"])
	var eta: float = ctx.ai_rng.randf_range(-noise_amp, noise_amp) if noise_amp > 0.0 else 0.0
	var focus: Vector2i = tgt.get("hex", dest_hex) as Vector2i
	return {
		"behavior": behavior,
		"action_kind": action_kind,
		"commands": typed_cmds,
		"score": det_base + inertia + eta,
		"focus_hex": focus,
	}


static func _estimate_exchange(
		attacker: BattleUnit,
		origin_hex: Vector2i,
		defender: BattleUnit,
		fac: BattleMapState.FacilityInstance,
		view: AIVisibleMapView,
		ctx: BattleContext
) -> Dictionary:
	return AICombatEstimator.estimate_exchange(attacker, origin_hex, defender, fac, view, ctx)
