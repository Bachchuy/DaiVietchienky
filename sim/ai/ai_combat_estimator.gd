class_name AICombatEstimator
extends RefCounted
## Combat exchange prediction, attack target scoring, and general skill evaluation for AI.


static func estimate_exchange(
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

		if fac != null and fac.is_military and has_wall:
			dmg_to_wall = CombatResolver.calc_damage_to_building({
				"building_def": fac.defense, "attack_mode": attacker.troop_def.attack_mode,
				"atk_dmg_mult": float(sit["dmg_mult"]), "atk_roll": atk_mid, "has_garrison": true,
				"vs_city_wall": 0 if attacker.is_embarked else attacker.troop_def.vs_city_wall,
			})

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
			"vs_city_wall": 0 if attacker.is_embarked else attacker.troop_def.vs_city_wall,
		})

	attacker.hex = orig_hex
	attacker.is_embarked = orig_emb
	return {"dmg_to_def": dmg_to_def, "dmg_to_wall": dmg_to_wall, "retal_dmg": retal_dmg}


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
	if unit == null or unit.troop_def == null or target_info.is_empty():
		return 0.0
	var defender: BattleUnit = target_info.get("unit", null) as BattleUnit
	var fac: BattleMapState.FacilityInstance = target_info.get("facility", null) as BattleMapState.FacilityInstance
	var dmg_stats: Dictionary = estimate_exchange(unit, origin_hex, defender, fac, view, ctx)
	var dmg_to_def: int = int(dmg_stats["dmg_to_def"])
	var dmg_to_wall: int = int(dmg_stats["dmg_to_wall"])
	var retal_dmg: int = int(dmg_stats["retal_dmg"])

	var caution_scale: float = float(prof.get("caution_scale", 1.0))
	var focus_fire_scale: float = float(prof.get("focus_fire_scale", 1.0))
	var kite_scale: float = float(prof.get("kite_scale", 1.0))

	var score: float = 0.0
	if defender != null and defender.is_alive() and defender.troop_def != null:
		var enemy_loss_pct: float = clampf(float(dmg_to_def) * 100.0 / float(maxi(1, defender.total_max_hp)), 0.0, 100.0)
		if dmg_to_def > 0:
			score += 14.0 + 0.75 * enemy_loss_pct
		if dmg_to_def >= defender.cur_hp:
			score += 85.0
		else:
			var def_hp_ratio: float = float(defender.cur_hp) / float(maxi(1, defender.total_max_hp))
			if def_hp_ratio < 0.75:
				score += 30.0 * (1.0 - def_hp_ratio) * focus_fire_scale
			if defender.combat_state.get_effective_morale() == UnitCombatState.MoraleLevel.LOW:
				score += 30.0

		if retal_dmg == 0 and dmg_to_def > 0:
			score += 10.0 * maxf(0.3, kite_scale)
		if defender.troop_def.max_range >= 2:
			score += 8.0 * focus_fire_scale
		if director != null and director.is_objective_hex(defender.hex):
			score += 18.0

		if dmg_to_wall > 0 and fac != null and fac.max_hp > 0:
			var wall_pct: float = clampf(float(dmg_to_wall) * 100.0 / float(fac.max_hp), 0.0, 100.0)
			score += 0.35 * wall_pct + (25.0 if dmg_to_wall >= fac.building_hp else 0.0)
	elif fac != null and fac.is_military and fac.has_active_wall():
		var wall_loss_pct: float = clampf(float(dmg_to_wall) * 100.0 / float(maxi(1, fac.max_hp)), 0.0, 100.0)
		score += (12.0 if dmg_to_wall > 0 else 0.0) + 0.55 * wall_loss_pct + (30.0 if dmg_to_wall >= fac.building_hp else 0.0)

	var self_loss_pct: float = clampf(float(retal_dmg) * 100.0 / float(maxi(1, unit.total_max_hp)), 0.0, 100.0)
	score -= 0.45 * arch.caution_mult * caution_scale * self_loss_pct
	if retal_dmg >= unit.cur_hp and (defender == null or dmg_to_def < defender.cur_hp):
		score -= 45.0 * caution_scale
	return score


static func eval_cast_skill_from(unit: BattleUnit, origin_hex: Vector2i, view: AIVisibleMapView) -> float:
	if unit == null or unit.general_def == null or view == null:
		return 0.0
	if unit.general_def.unique_skill_id.is_empty() or unit.skill_cooldown_remaining > 0:
		return 0.0

	var skill_id: StringName = unit.general_def.unique_skill_id
	var rad: int = maxi(1, unit.general_def.aura_radius_hex)
	var near_combat: bool = false
	for enemy: BattleUnit in view.visible_enemies:
		if HexMath.hex_distance(origin_hex, enemy.hex) <= 5:
			near_combat = true
			break

	var score: float = 0.0
	for ally: BattleUnit in view.friendly_units:
		if HexMath.hex_distance(origin_hex, ally.hex) > rad:
			continue
		var m: int = ally.combat_state.get_effective_morale()
		if m == UnitCombatState.MoraleLevel.CHAOS:
			score += 45.0
			if skill_id == &"ho_tong_dot_vay":
				score += 25.0
		elif m == UnitCombatState.MoraleLevel.LOW:
			score += 28.0
		elif m < UnitCombatState.MoraleLevel.HIGH and near_combat:
			score += 8.0

		if skill_id == &"ho_gia_than_chinh" and ally.cur_hp < ally.total_max_hp:
			var missing_pct: float = float(ally.total_max_hp - ally.cur_hp) * 100.0 / float(maxi(1, ally.total_max_hp))
			score += clampf(missing_pct, 0.0, 15.0) * 1.6
		elif skill_id == &"ho_tong_dot_vay" and ally.unit_id != unit.unit_id and not ally.has_acted and near_combat:
			score += 12.0

	if skill_id == &"thiet_ky_vu_hoi":
		for enemy: BattleUnit in view.visible_enemies:
			if HexMath.hex_distance(origin_hex, enemy.hex) <= 2:
				var em: int = enemy.combat_state.get_effective_morale()
				if em == UnitCombatState.MoraleLevel.LOW:
					score += 45.0
				elif em != UnitCombatState.MoraleLevel.CHAOS:
					score += 30.0
	return score
