class_name AIUtilityScorer
extends RefCounted
## 5-Evaluator Utility AI + AIArchetypeDef + Behavior Inertia + Additive RNG (GDD v4.0 §6.2-6.3).

const DIFFICULTY_PROFILES: Dictionary = {
	&"easy": {"w_atk": 0.50, "w_pos": 0.15, "w_obj": 0.20, "w_skill": 0.15, "noise_amp": 18.0},
	&"normal": {"w_atk": 0.35, "w_pos": 0.25, "w_obj": 0.25, "w_skill": 0.15, "noise_amp": 6.0},
	&"hard": {"w_atk": 0.30, "w_pos": 0.25, "w_obj": 0.25, "w_skill": 0.20, "noise_amp": 1.5},
	&"challenge": {"w_atk": 0.28, "w_pos": 0.27, "w_obj": 0.25, "w_skill": 0.20, "noise_amp": 0.5},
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
		arch: AIArchetypeDef
) -> float:
	if unit == null or unit.troop_def == null or view == null:
		return 0.0
	var score: float = 0.0
	var terrain: int = view.get_terrain(dest_hex)
	var is_fond: bool = (unit.troop_def.fond_terrain == terrain) or (unit.general_def != null and unit.general_def.fond_terrain == terrain)
	if is_fond:
		score += 25.0
	if terrain == BattleMapState.TerrainType.HILLS or terrain == BattleMapState.TerrainType.FOREST:
		score += 20.0
	if (terrain == BattleMapState.TerrainType.SWAMP or terrain == BattleMapState.TerrainType.STAKED_WATER) and not is_fond:
		if unit.troop_def.domain == TroopDef.Domain.LAND:
			score -= 50.0

	var fac: BattleMapState.FacilityInstance = view.get_facility_at(dest_hex)
	if fac != null and view.is_enemy_faction(fac.owner_faction_id):
		if fac.is_center_hex(dest_hex) and (view.get_visible_unit_at(dest_hex) == null or not fac.has_active_wall()):
			score += 45.0 * arch.capture_mult
		elif not fac.is_center_hex(dest_hex) and view.get_visible_unit_at(dest_hex) == null:
			score += 10.0 * arch.capture_mult
	elif fac != null and not view.is_enemy_faction(fac.owner_faction_id) and fac.owner_faction_id != 0:
		if fac.army_recovery > 0 and unit.cur_hp * 100 < maxi(1, unit.total_max_hp) * 45:
			score += 40.0 * arch.caution_mult

	if dest_hex != unit.hex and view.is_in_visible_enemy_zoc(dest_hex, unit):
		score -= 30.0

	var adj_enemies: int = view.count_adjacent_visible_enemies(dest_hex)
	if adj_enemies >= 2:
		score -= 25.0 * arch.caution_mult

	for nb: Vector2i in HexMath.get_neighbors(dest_hex):
		var occ: BattleUnit = view.get_visible_unit_at(nb)
		if occ != null and view.is_enemy_faction(occ.faction_id):
			if view.count_adjacent_allies(occ.hex, unit.unit_id) >= 1:
				score += 45.0
				break

	if director != null and director.friendly_leader_unit != null and director.friendly_leader_unit.unit_id != unit.unit_id:
		if HexMath.hex_distance(dest_hex, director.friendly_leader_unit.hex) <= 1 and not view.visible_enemies.is_empty():
			score += 35.0 * arch.protect_leader_mult
	return score


static func eval_attack(
		unit: BattleUnit,
		origin_hex: Vector2i,
		target_info: Dictionary,
		view: AIVisibleMapView,
		ctx: BattleContext,
		arch: AIArchetypeDef
) -> float:
	if unit == null or unit.troop_def == null or target_info.is_empty():
		return 0.0
	var defender: BattleUnit = target_info.get("unit", null) as BattleUnit
	var fac: BattleMapState.FacilityInstance = target_info.get("facility", null) as BattleMapState.FacilityInstance
	var dmg_stats: Dictionary = _estimate_exchange(unit, origin_hex, defender, fac, view, ctx)

	var score: float = 0.0
	if defender != null and defender.is_alive():
		var enemy_loss_pct: float = clampf(float(dmg_stats["dmg_to_def"]) * 100.0 / float(maxi(1, defender.total_max_hp)), 0.0, 100.0)
		score += 0.6 * enemy_loss_pct
		if int(dmg_stats["dmg_to_def"]) >= defender.cur_hp:
			score += 80.0
		elif defender.combat_state.get_effective_morale() == UnitCombatState.MoraleLevel.LOW:
			score += 40.0
	elif fac != null and fac.is_military and fac.has_active_wall():
		var wall_loss_pct: float = clampf(float(dmg_stats["dmg_to_wall"]) * 100.0 / float(maxi(1, fac.max_hp)), 0.0, 100.0)
		score += 0.4 * wall_loss_pct
		if int(dmg_stats["dmg_to_wall"]) >= fac.building_hp:
			score += 25.0

	var self_loss_pct: float = clampf(float(dmg_stats["retal_dmg"]) * 100.0 / float(maxi(1, unit.total_max_hp)), 0.0, 100.0)
	score -= 0.4 * arch.caution_mult * self_loss_pct
	return score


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
	if fac != null and view.is_enemy_faction(fac.owner_faction_id) and director.is_objective_hex(dest_hex):
		score += 90.0 * arch.capture_mult
	elif director.is_objective_hex(dest_hex) and fac != null and view.is_friendly_unit(unit):
		if fac.owner_faction_id == unit.faction_id:
			score += 65.0

	if not director.objective_hexes.is_empty():
		var nearest_obj: Vector2i = director.get_nearest_objective_hex(unit.hex)
		var dist_before: int = HexMath.hex_distance(unit.hex, nearest_obj)
		var dist_after: int = HexMath.hex_distance(dest_hex, nearest_obj)
		if dist_after <= 1 and dest_hex != nearest_obj:
			score += 30.0
		score += 8.0 * float(dist_before - dist_after)

	var tgt_unit: BattleUnit = target_info.get("unit", null) as BattleUnit
	if tgt_unit != null and director.is_priority_enemy_general(tgt_unit):
		score += 50.0
	elif not director.priority_enemy_general_ids.is_empty() and view != null:
		for enemy: BattleUnit in view.visible_enemies:
			if director.is_priority_enemy_general(enemy):
				var db: int = HexMath.hex_distance(unit.hex, enemy.hex)
				var da: int = HexMath.hex_distance(dest_hex, enemy.hex)
				score += 6.0 * float(db - da)

	if director.friendly_leader_unit != null and director.friendly_leader_unit.unit_id != unit.unit_id:
		if HexMath.hex_distance(dest_hex, director.friendly_leader_unit.hex) <= 1 and view != null and not view.visible_enemies.is_empty():
			score += 55.0 * arch.protect_leader_mult
	return score


static func eval_status_effect(unit: BattleUnit, action_kind: StringName, target_info: Dictionary, view: AIVisibleMapView) -> float:
	if unit == null or view == null:
		return 0.0
	if action_kind == &"cast_skill" and unit.general_def != null:
		var gain: float = 0.0
		var rad: int = maxi(1, unit.general_def.aura_radius_hex)
		for ally: BattleUnit in view.friendly_units:
			if HexMath.hex_distance(unit.hex, ally.hex) <= rad:
				var m: int = ally.combat_state.get_effective_morale()
				if m == UnitCombatState.MoraleLevel.CHAOS:
					gain += 60.0
				elif m < UnitCombatState.MoraleLevel.HIGH:
					gain += 30.0
		return gain

	var tgt: BattleUnit = target_info.get("unit", null) as BattleUnit
	if tgt != null and tgt.is_alive():
		if tgt.combat_state.get_effective_morale() == UnitCombatState.MoraleLevel.LOW:
			return 40.0
		if tgt.combat_state.is_chaos():
			return 30.0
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

	# 1. Wait in place
	var wait_cmd := BattleCommands.WaitCommand.new(unit.faction_id, unit.unit_id)
	candidates.append(_score_candidate(unit, unit.hex, {}, &"wait", &"wait", [wait_cmd], ctx, view, director, arch, prof))

	# 2. Attack directly from current hex
	for tgt: Dictionary in view.get_attackable_targets_from(unit, unit.hex):
		var atk_cmd := BattleCommands.AttackCommand.new(unit.faction_id, unit.unit_id, tgt["hex"] as Vector2i)
		candidates.append(_score_candidate(unit, unit.hex, tgt, &"attack", &"attack", [atk_cmd], ctx, view, director, arch, prof))

	# 3. CastSkill if off cooldown and valid
	var skill_cmd := BattleCommands.CastSkillCommand.new(unit.faction_id, unit.unit_id, unit.hex)
	if bool(skill_cmd.validate(ctx).get("ok", false)):
		candidates.append(_score_candidate(unit, unit.hex, {}, &"march", &"cast_skill", [skill_cmd], ctx, view, director, arch, prof))

	# 4. March & Move+Attack from each reachable hex
	for dest: Vector2i in view.get_reachable_hexes(unit):
		var fac: BattleMapState.FacilityInstance = view.get_facility_at(dest)
		var behavior: StringName = &"march"
		var kind: StringName = &"march"
		if fac != null and fac.is_center_hex(dest) and view.is_enemy_faction(fac.owner_faction_id) and (view.get_visible_unit_at(dest) == null or not fac.has_active_wall()):
			behavior = &"capture"
			kind = &"capture"
		elif unit.cur_hp * 100 < maxi(1, unit.total_max_hp) * 45 and fac != null and not view.is_enemy_faction(fac.owner_faction_id):
			behavior = &"retreat"
		var m_cmd := BattleCommands.MarchCommand.new(unit.faction_id, unit.unit_id, dest)
		candidates.append(_score_candidate(unit, dest, {}, behavior, kind, [m_cmd], ctx, view, director, arch, prof))

		for tgt: Dictionary in view.get_attackable_targets_from(unit, dest):
			var ma_march := BattleCommands.MarchCommand.new(unit.faction_id, unit.unit_id, dest)
			var ma_atk := BattleCommands.AttackCommand.new(unit.faction_id, unit.unit_id, tgt["hex"] as Vector2i)
			candidates.append(_score_candidate(unit, dest, tgt, &"attack", &"move_attack", [ma_march, ma_atk], ctx, view, director, arch, prof))

	var best: Dictionary = candidates[0]
	for cand: Dictionary in candidates:
		if float(cand["score"]) > float(best["score"]):
			best = cand
	return best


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
	var s_pos: float = eval_position(unit, dest_hex, view, director, arch)
	var s_atk: float = eval_attack(unit, dest_hex, tgt, view, ctx, arch)
	var s_obj: float = eval_objective(unit, dest_hex, tgt, view, director, arch)
	var s_status: float = eval_status_effect(unit, action_kind, tgt, view)
	var s_mana: float = eval_mana_efficiency(s_status, 1) if action_kind == &"cast_skill" else 0.0

	var obj_mult: float = arch.capture_mult if behavior == &"capture" else arch.march_mult
	var det_base: float = (
		float(prof["w_atk"]) * arch.aggression_mult * s_atk
		+ float(prof["w_pos"]) * s_pos
		+ float(prof["w_obj"]) * obj_mult * s_obj
		+ float(prof["w_skill"]) * (s_status + s_mana)
	)
	if action_kind == &"wait":
		det_base -= 2.0
	var inertia: float = arch.inertia_bonus if (not unit.last_ai_behavior.is_empty() and unit.last_ai_behavior == behavior) else 0.0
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
	if attacker == null or attacker.troop_def == null:
		return {"dmg_to_def": 0, "dmg_to_wall": 0, "retal_dmg": 0}
	var orig_hex: Vector2i = attacker.hex
	var orig_emb: bool = attacker.is_embarked
	attacker.hex = origin_hex
	attacker.is_embarked = BattleMapState.is_water_terrain(view.get_terrain(origin_hex)) and attacker.troop_def.domain != TroopDef.Domain.NAVAL

	var atk_range: Vector2i = CombatResolver.calc_effective_attack_range(attacker, ctx.map_state, ctx.registry)
	var atk_mid: float = 0.5 * float(atk_range.x + atk_range.y)
	var dmg_to_def: int = 0
	var dmg_to_wall: int = 0
	var retal_dmg: int = 0
	var target_hex: Vector2i = defender.hex if defender != null else (fac.hex if fac != null else origin_hex)
	var sit: Dictionary = CombatResolver.calc_situational_damage_mult(attacker, defender, target_hex, ctx.map_state)

	if defender != null and defender.is_alive() and defender.troop_def != null:
		var def_eff: int = CombatResolver.calc_effective_defense(defender, ctx.map_state, ctx.registry)
		var dmg_rate: int = CombatResolver.get_damage_rate(attacker.troop_def.attack_mode, defender.troop_def.defense_mode)
		var has_wall: bool = fac != null and fac.has_active_wall()
		var t_red: int = int(sit["terrain_red"]) if bool(sit["override_terrain_red"]) else BattleMapState.get_terrain_reduction_pct(view.get_terrain(defender.hex), defender.troop_def.domain)
		var params: Dictionary = {
			"is_counter": false, "eff_def": def_eff, "dmg_rate": dmg_rate,
			"tac_mult": 1.20 if defender.combat_state.is_chaos() else 1.0,
			"atk_dmg_mult": float(sit["dmg_mult"]), "atk_roll": atk_mid, "terrain_red_pct": t_red,
			"facility_red_pct": fac.facility_red_pct if fac != null else 0,
			"has_active_wall": has_wall, "in_military_facility": fac != null and fac.is_military,
			"vs_city_army": 0 if attacker.is_embarked else attacker.troop_def.vs_city_army,
		}
		dmg_to_def = CombatResolver.calc_damage_to_army(params)

		var dist: int = HexMath.hex_distance(origin_hex, defender.hex)
		var ambush_blocked: bool = attacker.troop_def.has_feature("ambush_forest") and view.get_terrain(origin_hex) == BattleMapState.TerrainType.FOREST
		var can_counter: bool = (
			not ambush_blocked
			and dmg_to_def < defender.cur_hp
			and defender.combat_state.can_attack()
			and defender.troop_def.counter_percent > 0
			and not attacker.troop_def.has_feature("no_retaliation")
			and dist >= defender.troop_def.min_range and dist <= defender.troop_def.max_range
		)
		if can_counter:
			var ret_range: Vector2i = CombatResolver.calc_effective_attack_range(defender, ctx.map_state, ctx.registry)
			var ret_mid: float = 0.5 * float(ret_range.x + ret_range.y)
			var atk_def: int = CombatResolver.calc_effective_defense(attacker, ctx.map_state, ctx.registry)
			var ret_rate: int = CombatResolver.get_damage_rate(defender.troop_def.attack_mode, attacker.troop_def.defense_mode)
			var c_sit: Dictionary = CombatResolver.calc_situational_damage_mult(defender, attacker, origin_hex, ctx.map_state)
			var c_t_red: int = int(c_sit["terrain_red"]) if bool(c_sit["override_terrain_red"]) else BattleMapState.get_terrain_reduction_pct(view.get_terrain(origin_hex), attacker.troop_def.domain)
			retal_dmg = CombatResolver.calc_damage_to_army({
				"is_counter": true, "eff_def": atk_def, "dmg_rate": ret_rate,
				"atk_dmg_mult": float(c_sit["dmg_mult"]),
				"atk_roll": ret_mid, "counter_percent": defender.troop_def.counter_percent,
				"terrain_red_pct": c_t_red,
			})
	elif fac != null and fac.is_military and fac.has_active_wall():
		dmg_to_wall = CombatResolver.calc_damage_to_building({
			"building_def": fac.defense, "attack_mode": attacker.troop_def.attack_mode,
			"atk_dmg_mult": float(sit["dmg_mult"]), "atk_roll": atk_mid, "has_garrison": false,
			"vs_city_wall": attacker.troop_def.vs_city_wall,
		})
	attacker.hex = orig_hex
	attacker.is_embarked = orig_emb
	return {"dmg_to_def": dmg_to_def, "dmg_to_wall": dmg_to_wall, "retal_dmg": retal_dmg}
