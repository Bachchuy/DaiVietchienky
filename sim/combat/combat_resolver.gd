class_name CombatResolver
extends RefCounted
## Pure deterministic combat resolver implementing GDD v4.0 §3.3-3.8 & §4.2.

const EXP_VS_ARMY: int = 16
const EXP_VS_EMPTY_BUILDING: int = 10
const EXP_RETALIATE: int = 8

## 6 AttackMode rows (1..6) x 5 DefenseMode columns (1..5): LIGHT, MEDIUM, HEAVY, BEAST, FORT.
const DAMAGE_MATRIX: Dictionary = {
	1: [105, 120, 100, 80, 45],
	2: [135, 110, 100, 90, 85],
	3: [125, 100, 75, 85, 35],
	4: [80, 85, 120, 110, 150],
	5: [110, 100, 90, 120, 130],
	6: [125, 115, 105, 100, 125],
}


static func get_damage_rate(attack_mode: int, defense_mode: int) -> int:
	var row: Array = DAMAGE_MATRIX.get(attack_mode, [100, 100, 100, 100, 100]) as Array
	var col: int = clampi(defense_mode - 1, 0, 4)
	return int(row[col])


static func calc_armor_factor(eff_def: float) -> float:
	var d_e: float = maxf(0.0, eff_def)
	return 1.0 - (40.0 * d_e) / (60.0 * d_e + 3600.0)


static func _morale_row(unit: BattleUnit, registry: DataRegistry) -> MoraleLevelDef:
	if registry == null or registry.morale_table == null:
		return null
	return registry.morale_table.get_level(unit.combat_state.get_effective_morale())


static func calc_effective_attack_range(
		unit: BattleUnit,
		map: BattleMapState,
		registry: DataRegistry,
		aura_atk_pct: int = 0
) -> Vector2i:
	if unit == null or unit.troop_def == null:
		return Vector2i.ZERO
	var tr: TroopDef = unit.troop_def
	var eff_pct: int = unit.get_eff_pct()
	var str_rate: int = registry.strength_table.lookup_rate(eff_pct) if (registry != null and registry.strength_table != null) else 100
	var gen_str_bonus: int = unit.general_def.general_strength_bonus if unit.general_def != null else 0
	var m_def: MoraleLevelDef = _morale_row(unit, registry)
	var morale_atk_rate: int = m_def.attack_rate if m_def != null else 100

	var fac_here: BattleMapState.FacilityInstance = map.get_facility_at(unit.hex) if map != null else null
	var gar_atk_pct: int = 0
	if fac_here != null and fac_here.owner_faction_id == unit.faction_id and fac_here.building_slots.size() > 4:
		gar_atk_pct = int(fac_here.building_slots[4].get("lvl", 0)) * 5
	var f: float = (float(str_rate + gen_str_bonus) / 100.0) * (float(morale_atk_rate) / 100.0) * (1.0 + float(aura_atk_pct + gar_atk_pct + unit.tactic_atk_pct) / 100.0)
	var terrain: int = map.get_terrain(unit.hex) if map != null else BattleMapState.TerrainType.PLAINS
	var transport_mult: float = 0.50 if (unit.is_embarked and tr.domain != TroopDef.Domain.NAVAL and BattleMapState.is_water_terrain(terrain)) else 1.0
	var cmd_mult: float = unit.general_def.get_branch_mult(tr.command_branch) if unit.general_def != null else 1.0

	var terrain_atk: float = 1.0
	if terrain == BattleMapState.TerrainType.HILLS and tr.max_range >= 2:
		terrain_atk += 0.10
	if terrain == BattleMapState.TerrainType.SWAMP and (tr.command_branch == TroopDef.CommandBranch.CAVALRY or tr.command_branch == TroopDef.CommandBranch.SIEGE):
		terrain_atk -= 0.15
	var has_fond: bool = (tr.fond_terrain == terrain) or (unit.general_def != null and unit.general_def.fond_terrain == terrain)
	if has_fond:
		terrain_atk += 0.15

	var atk_mult: float = unit.passive_atk_mult * transport_mult * cmd_mult * terrain_atk
	var add_atk: int = 0
	if registry != null and registry.unit_level_table != null:
		var step: UnitLevelStepDef = registry.unit_level_table.get_step(unit.level)
		if step != null:
			add_atk = step.add_attack
	var gen_cmd: int = unit.general_def.command_stat if unit.general_def != null else 0
	var flat_total: int = add_atk + unit.flat_attack + unit.tech_attack + gen_cmd

	var eff_min: int = maxi(1, int(f * atk_mult * float(tr.min_attack) + 0.5) + flat_total)
	var eff_max: int = maxi(eff_min, int(f * atk_mult * float(tr.max_attack) + 0.5) + flat_total)
	return Vector2i(eff_min, eff_max)


static func calc_effective_defense(unit: BattleUnit, map: BattleMapState, registry: DataRegistry) -> int:
	if unit == null or unit.troop_def == null:
		return 0
	var add_def: int = 0
	if registry != null and registry.unit_level_table != null:
		var step: UnitLevelStepDef = registry.unit_level_table.get_step(unit.level)
		if step != null:
			add_def = step.add_defense
	var d_0: int = unit.troop_def.base_def + add_def + unit.tech_defense + unit.general_gear_defense + unit.flat_defense
	var m_def: MoraleLevelDef = _morale_row(unit, registry)
	var morale_def_pct: int = m_def.morale_def_pct if m_def != null else 0
	var terrain: int = map.get_terrain(unit.hex) if map != null else BattleMapState.TerrainType.PLAINS
	var has_fond: bool = (unit.troop_def.fond_terrain == terrain) or (unit.general_def != null and unit.general_def.fond_terrain == terrain)
	var stack_def_pct: int = maxi(0, unit.num_stacks - 1) * 5
	var def_pct_bonus: int = morale_def_pct + (15 if has_fond else 0) + stack_def_pct + unit.passive_def_pct + unit.tactic_def_pct
	return maxi(0, d_0 + BattleUnit.pct_round(d_0, def_pct_bonus))


static func calc_situational_damage_mult(
		attacker: BattleUnit,
		defender: BattleUnit,
		target_hex: Vector2i,
		map: BattleMapState
) -> Dictionary:
	var res: Dictionary = {"dmg_mult": 1.0, "override_terrain_red": false, "terrain_red": 0, "allow_flank": true}
	if attacker == null or attacker.troop_def == null:
		return res
	var atk_tr: TroopDef = attacker.troop_def
	var dist: int = HexMath.hex_distance(attacker.hex, target_hex)
	if atk_tr.command_branch == TroopDef.CommandBranch.ARCHERY and dist == 1:
		res["dmg_mult"] = float(res["dmg_mult"]) * 1.10

	var atk_naval: bool = atk_tr.domain == TroopDef.Domain.NAVAL
	var atk_embarked: bool = attacker.is_embarked and not atk_naval
	var atk_on_land: bool = not atk_embarked and not atk_naval
	var def_naval: bool = defender != null and defender.troop_def != null and defender.troop_def.domain == TroopDef.Domain.NAVAL
	var def_embarked: bool = defender != null and defender.troop_def != null and defender.is_embarked and not def_naval
	var def_on_land: bool = defender != null and defender.troop_def != null and not def_embarked and not def_naval

	if atk_embarked:
		res["allow_flank"] = false
		if def_embarked:
			res["dmg_mult"] = float(res["dmg_mult"]) * 1.20
			res["override_terrain_red"] = true
			res["terrain_red"] = 0
		elif def_naval:
			res["dmg_mult"] = float(res["dmg_mult"]) * 0.90
	elif atk_naval:
		if def_on_land:
			res["dmg_mult"] = float(res["dmg_mult"]) * 0.85
		elif def_embarked:
			res["dmg_mult"] = float(res["dmg_mult"]) * 1.35
			res["override_terrain_red"] = true
			res["terrain_red"] = 0
	elif atk_on_land:
		if def_embarked:
			res["dmg_mult"] = float(res["dmg_mult"]) * 1.30
			res["override_terrain_red"] = true
			res["terrain_red"] = 0
		elif def_naval and (atk_tr.attack_mode == 1 or atk_tr.attack_mode == 2):
			res["dmg_mult"] = float(res["dmg_mult"]) * 0.75
	return res


static func calc_crit_rate(attacker: BattleUnit, registry: DataRegistry, crit_rate_bonus: int = 0) -> int:
	if attacker == null or attacker.troop_def == null or attacker.combat_state.is_chaos():
		return 0
	var base_crit: int = attacker.troop_def.critical_percent
	var gen_luck: int = attacker.general_def.luck if attacker.general_def != null else 0
	var m_def: MoraleLevelDef = _morale_row(attacker, registry)
	var morale_crit: int = m_def.morale_crit_mod if m_def != null else 0
	return clampi(base_crit + int(float(gen_luck) * 0.15) + morale_crit + crit_rate_bonus, 0, 100)


static func can_retaliate(attacker: BattleUnit, defender: BattleUnit, map: BattleMapState) -> bool:
	if attacker == null or defender == null or attacker.troop_def == null or defender.troop_def == null:
		return false
	if not attacker.is_alive() or not defender.is_alive() or not defender.combat_state.can_attack():
		return false
	if defender.troop_def.counter_percent <= 0:
		return false
	if attacker.troop_def.has_feature("no_retaliation"):
		return false
	if map != null and attacker.troop_def.has_feature("ambush_forest") and map.get_terrain(attacker.hex) == BattleMapState.TerrainType.FOREST:
		return false
	var dist: int = HexMath.hex_distance(attacker.hex, defender.hex)
	return dist >= defender.troop_def.min_range and dist <= defender.troop_def.max_range


static func calc_damage_to_army(params: Dictionary) -> int:
	var is_counter: bool = bool(params.get("is_counter", false))
	var d_e: float = maxf(0.0, float(params.get("ignore_def_mult", 1.0)) * float(params.get("def_buff_mult", 1.0)) * float(params.get("eff_def", 0)))
	var f_d: float = calc_armor_factor(d_e)
	var dmg_rate: float = float(params.get("dmg_rate", 100)) / 100.0
	var crit_mult: float = (150.0 + float(params.get("crit_dmg_bonus", 0))) * 0.01 if (bool(params.get("is_crit", false)) and not is_counter) else 1.0
	var tac_mult: float = float(params.get("tac_mult", 1.0))
	var atk_dmg_mult: float = float(params.get("atk_dmg_mult", 1.0))
	var block_mult: float = 1.0 - float(params.get("block_pct", 0)) / 100.0
	var atk_roll: float = float(params.get("atk_roll", 1))

	var core: float = crit_mult * f_d * dmg_rate * tac_mult * atk_dmg_mult * block_mult * atk_roll + float(params.get("flat_damage", 0)) - float(params.get("flat_block", 0))
	var fac_red: int = int(params.get("facility_red_pct", 0)) if (not is_counter and bool(params.get("has_active_wall", false))) else 0
	var env_red: int = clampi(int(params.get("terrain_red_pct", 0)) + fac_red + int(params.get("wonder_red_pct", 0)), -50, 80)
	var dmg: float = (1.0 - float(env_red) / 100.0) * core

	if bool(params.get("in_military_facility", false)) and not is_counter:
		var shield_base: float = 55.0 if bool(params.get("has_active_wall", false)) else 100.0
		var vs_army: float = float(params.get("vs_city_army", 0))
		dmg = dmg * float(params.get("city_dmg_mult", 1.0)) * ((shield_base + vs_army) / 100.0) + float(params.get("flat_city_damage", 0))

	if is_counter:
		dmg *= float(params.get("counter_percent", 75)) / 100.0
	return maxi(1, int(dmg + 0.5))


static func calc_damage_to_building(params: Dictionary) -> int:
	var d_e: float = maxf(0.0, float(params.get("ignore_def_mult", 1.0)) * float(params.get("building_def", 0)))
	var f_d: float = calc_armor_factor(d_e)
	var fort_rate: float = float(get_damage_rate(int(params.get("attack_mode", 1)), TroopDef.DefenseMode.FORT)) / 100.0
	var crit_mult: float = (150.0 + float(params.get("crit_dmg_bonus", 0))) * 0.01 if bool(params.get("is_crit", false)) else 1.0
	var tac_mult: float = float(params.get("tac_mult", 1.0))
	var core: float = crit_mult * f_d * fort_rate * tac_mult * float(params.get("atk_dmg_mult", 1.0)) * float(params.get("atk_roll", 1)) + float(params.get("flat_damage", 0))
	var wall_base: float = 75.0 if bool(params.get("has_garrison", false)) else 100.0
	var b_dmg: float = (1.0 - float(params.get("wonder_red_pct", 0)) / 100.0) * core * float(params.get("city_dmg_mult", 1.0)) * ((wall_base + float(params.get("vs_city_wall", 0))) / 100.0) + float(params.get("flat_city_damage", 0))
	return maxi(1, int(b_dmg + 0.5))


static func _build_tac_mult(
		is_flank: bool,
		target_is_chaos: bool,
		is_starving: bool,
		deepen_total: int,
		resist_total: int
) -> float:
	var m_flank: float = 1.15 if is_flank else 1.0
	var m_chaos: float = 1.20 if target_is_chaos else 1.0
	var m_starv: float = 0.75 if is_starving else 1.0
	var m_deepen: float = 1.0 + float(maxi(0, deepen_total)) / 100.0
	var m_resist: float = 1.0 - float(clampi(resist_total, -50, 75)) / 100.0
	return m_flank * m_chaos * m_starv * m_deepen * m_resist


static func _to_int_array(raw: Variant) -> Array[int]:
	var out: Array[int] = []
	if raw is Array:
		for item: Variant in (raw as Array):
			out.append(int(item))
	return out


static func resolve_attack(
		attacker: BattleUnit,
		defender: BattleUnit,
		target_hex: Vector2i,
		map: BattleMapState,
		all_units: Array[BattleUnit],
		registry: DataRegistry,
		rng: SeededRng,
		options: Dictionary = {}
) -> Dictionary:
	var res: Dictionary = {
		"damage_to_defender": 0, "building_damage": 0, "counter_damage": 0,
		"is_crit": false, "is_flank": false, "defender_killed": false,
		"attacker_killed": false, "retaliated": false, "attacker_exp": 0,
		"defender_exp": 0, "morale_changes": [],
	}
	if attacker == null or attacker.troop_def == null or not attacker.is_alive():
		return res

	var allies: Array[int] = _to_int_array(options.get("attacker_allies", []))
	var def_allies: Array[int] = _to_int_array(options.get("defender_allies", []))
	var fac: BattleMapState.FacilityInstance = map.get_facility_at(target_hex) if map != null else null
	var fac_hostile_to_atk: bool = fac != null and fac.owner_faction_id != attacker.faction_id and not allies.has(fac.owner_faction_id)
	var fac_protects_def: bool = fac != null and (defender == null or fac.owner_faction_id == defender.faction_id or def_allies.has(fac.owner_faction_id))
	var has_mil_fac: bool = fac != null and fac.is_military and fac.max_hp > 0 and fac_protects_def
	var active_wall: bool = has_mil_fac and fac.has_active_wall()
	var active_wall_for_dmg: bool = fac != null and fac.is_military and fac.max_hp > 0 and fac.has_active_wall() and fac_hostile_to_atk

	var atk_aura: Dictionary = MoraleEngine.get_best_aura_bonuses(attacker, all_units, allies)
	var atk_range: Vector2i = calc_effective_attack_range(attacker, map, registry, int(options.get("aura_atk_pct", 0)))
	var atk_roll: int = int(options["forced_atk_roll"]) if options.has("forced_atk_roll") else (rng.randi_range(atk_range.x, atk_range.y) if rng != null else atk_range.x)

	var crit_rate: int = calc_crit_rate(attacker, registry, int(options.get("crit_rate_bonus", 0)))
	var is_crit: bool = bool(options["forced_crit"]) if options.has("forced_crit") else (rng != null and rng.roll_percent(crit_rate))
	var sit: Dictionary = calc_situational_damage_mult(attacker, defender, target_hex, map)
	var is_flank: bool = bool(sit["allow_flank"]) and defender != null and MoraleEngine.is_flanking_attack(attacker, defender, all_units, allies)
	res["is_crit"] = is_crit
	res["is_flank"] = is_flank

	var def_aura: Dictionary = MoraleEngine.get_best_aura_bonuses(defender, all_units, def_allies) if defender != null else {}
	var tac_mult: float = _build_tac_mult(
		is_flank,
		defender != null and defender.combat_state.is_chaos(),
		bool(options.get("attacker_starving", false)),
		int(options.get("damage_deepen", 0)) + int(atk_aura.get("deepen_pct", 0)),
		int(options.get("damage_resist", 0)) + int(def_aura.get("resist_pct", 0))
	)
	var atk_dmg_mult: float = float(sit["dmg_mult"])

	var pre_blocked: bool = attacker.troop_def.has_feature("no_retaliation") or (map != null and attacker.troop_def.has_feature("ambush_forest") and map.get_terrain(attacker.hex) == BattleMapState.TerrainType.FOREST)
	var morale_events: Array[Dictionary] = []
	if attacker.combat_state.is_invisible:
		attacker.combat_state.is_invisible = false

	var wonder_red: int = 0
	if has_mil_fac and fac.building_slots.size() > 4 and bool(fac.building_slots[4].get("s0", false)):
		wonder_red = 10
	if defender != null and defender.is_alive() and defender.troop_def != null:
		var def_val: int = calc_effective_defense(defender, map, registry)
		var terrain: int = map.get_terrain(defender.hex) if map != null else BattleMapState.TerrainType.PLAINS
		var t_red: int = int(sit["terrain_red"]) if bool(sit["override_terrain_red"]) else BattleMapState.get_terrain_reduction_pct(terrain, defender.troop_def.domain)
		var dmg_rate: int = get_damage_rate(attacker.troop_def.attack_mode, defender.troop_def.defense_mode)
		var vs_army: int = attacker.troop_def.vs_city_army + (0 if attacker.is_embarked else int(options.get("skill_vs_city_army", 0)))
		var army_dmg: int = calc_damage_to_army({
			"eff_def": def_val, "dmg_rate": dmg_rate, "is_crit": is_crit, "tac_mult": tac_mult,
			"atk_dmg_mult": atk_dmg_mult, "atk_roll": atk_roll, "terrain_red_pct": t_red,
			"facility_red_pct": fac.facility_red_pct if (fac != null and fac_protects_def) else 0,
			"wonder_red_pct": wonder_red,
			"in_military_facility": has_mil_fac, "has_active_wall": active_wall,
			"vs_city_army": vs_army, "is_counter": false,
		})
		res["damage_to_defender"] = army_dmg

	if active_wall_for_dmg:
		var b_dmg: int = calc_damage_to_building({
			"building_def": fac.defense, "attack_mode": attacker.troop_def.attack_mode,
			"is_crit": is_crit, "tac_mult": tac_mult, "atk_dmg_mult": atk_dmg_mult, "atk_roll": atk_roll,
			"has_garrison": defender != null and defender.is_alive(), "wonder_red_pct": wonder_red,
			"vs_city_wall": attacker.troop_def.vs_city_wall + int(options.get("skill_vs_city_wall", 0)),
		})
		res["building_damage"] = fac.apply_building_damage(b_dmg)

	if defender != null and int(res["damage_to_defender"]) > 0:
		var def_hit: Dictionary = defender.apply_damage(int(res["damage_to_defender"]))
		res["defender_killed"] = bool(def_hit.get("killed", false))
		if bool(res["defender_killed"]):
			morale_events.append_array(MoraleEngine.on_unit_killed(attacker, defender, all_units, allies, def_allies))
		else:
			if is_flank:
				morale_events.append({"unit_id": defender.unit_id, "reason": "flank", "morale": defender.combat_state.shift_morale(-1)})
			if is_crit:
				morale_events.append({"unit_id": defender.unit_id, "reason": "crit", "morale": defender.combat_state.shift_morale(-1)})

	var can_counter_hit: bool = (not pre_blocked) and defender != null and can_retaliate(attacker, defender, map)
	if can_counter_hit:
		res["retaliated"] = true
		var c_sit: Dictionary = calc_situational_damage_mult(defender, attacker, attacker.hex, map)
		var c_range: Vector2i = calc_effective_attack_range(defender, map, registry)
		var c_roll: int = int(options["forced_counter_roll"]) if options.has("forced_counter_roll") else (rng.randi_range(c_range.x, c_range.y) if rng != null else c_range.x)
		var a_def: int = calc_effective_defense(attacker, map, registry)
		var a_terr: int = map.get_terrain(attacker.hex) if map != null else BattleMapState.TerrainType.PLAINS
		var c_t_red: int = int(c_sit["terrain_red"]) if bool(c_sit["override_terrain_red"]) else BattleMapState.get_terrain_reduction_pct(a_terr, attacker.troop_def.domain)
		var c_tac: float = _build_tac_mult(false, attacker.combat_state.is_chaos(), bool(options.get("defender_starving", false)), int(def_aura.get("deepen_pct", 0)), int(atk_aura.get("resist_pct", 0)))
		var c_dmg: int = calc_damage_to_army({
			"eff_def": a_def, "dmg_rate": get_damage_rate(defender.troop_def.attack_mode, attacker.troop_def.defense_mode),
			"tac_mult": c_tac, "atk_dmg_mult": float(c_sit["dmg_mult"]), "atk_roll": c_roll,
			"terrain_red_pct": c_t_red,
			"is_counter": true, "counter_percent": defender.troop_def.counter_percent,
		})
		res["counter_damage"] = c_dmg
		var atk_hit: Dictionary = attacker.apply_damage(c_dmg)
		res["attacker_killed"] = bool(atk_hit.get("killed", false))
		if bool(res["attacker_killed"]):
			morale_events.append_array(MoraleEngine.on_unit_killed(defender, attacker, all_units, def_allies, allies))

	var lv_tbl: UnitLevelTableDef = registry.unit_level_table if registry != null else null
	if attacker.is_alive():
		var raw_exp: int = EXP_VS_ARMY if defender != null else EXP_VS_EMPTY_BUILDING
		attacker.gain_exp(raw_exp, lv_tbl)
		res["attacker_exp"] = raw_exp
	if bool(res["retaliated"]) and defender != null and defender.is_alive():
		defender.gain_exp(EXP_RETALIATE, lv_tbl)
		res["defender_exp"] = EXP_RETALIATE

	res["morale_changes"] = morale_events
	return res
