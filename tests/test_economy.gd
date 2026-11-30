extends GdTestCase
## Economy, 5-District City Construction, Combat Bonuses, Recruitment & Save/Load tests.


func test_turn_economy_income_upkeep_and_starvation_penalty() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctx := BattleContext.new()
	ctx.init_from_stage(stage, reg, 1258)

	var inc: Dictionary = BattleEconomy.calc_faction_income(ctx, 1)
	assert_eq(int(inc["coin"]), 45)
	assert_eq(int(inc["food"]), 10)

	var meal: int = BattleEconomy.calc_total_meal_food(ctx, 1)
	assert_true(meal > 0)

	var eco_res: Dictionary = BattleEconomy.apply_turn_economy(ctx, 1)
	assert_eq(int(eco_res["coin"]), 495)
	assert_eq(int(eco_res["food"]), 2400 + 10 - meal)
	assert_false(bool(eco_res["starving"]))

	(ctx.factions[1] as Dictionary)["food"] = -50
	var u101: BattleUnit = ctx.get_unit(101)
	u101.combat_state.morale = UnitCombatState.MoraleLevel.HIGH
	var u102: BattleUnit = ctx.get_unit(102)
	u102.combat_state.morale = UnitCombatState.MoraleLevel.LOW
	var starv_res: Dictionary = BattleEconomy.apply_turn_economy(ctx, 1)
	assert_true(bool(starv_res["starving"]))
	assert_eq(u101.combat_state.morale, UnitCombatState.MoraleLevel.NORMAL)
	assert_eq(u102.combat_state.morale, UnitCombatState.MoraleLevel.LOW)


func test_five_districts_sub_buildings_combat_bonuses_and_save_round_trip() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 1258)

	var ctx: BattleContext = ctrl.ctx
	(ctx.factions[1] as Dictionary)["coin"] = 1000
	(ctx.factions[1] as Dictionary)["tech"] = 200
	var camp_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 10))
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(camp_hex)

	# 1. Upgrade city level 1 -> 2 (+15 base Coin/turn, +40 max_hp)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.UpgradeCityCommand.new(1, camp_hex))["ok"]))
	assert_eq(fac.city_level, 2)

	# 2. Build Commercial District (idx 0 -> +12 Coin) + Mint (+25% Coin) + Industrial (idx 1 -> +8 Tech) + Library (+50% Tech)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildDistrictCommand.new(1, camp_hex, 0))["ok"]))
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildSubBuildingCommand.new(1, camp_hex, 0, 1))["ok"])) # Mint +25%
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildDistrictCommand.new(1, camp_hex, 1))["ok"]))
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildSubBuildingCommand.new(1, camp_hex, 0, 0))["ok"])) # Library +50%
	var fi: Dictionary = BattleEconomy.calc_facility_income(ctx, fac)
	# Coin base = 30 (City Lv2) + 12 (Commercial Lv1) = 42; * 1.25 (Mint) = 53
	assert_eq(int(fi["coin"]), 53)
	# Tech base = 8 (Industrial Lv1) * 1.50 (Library) = 12
	assert_eq(int(fi["tech"]), 12)

	# 3. Build Defense District (idx 4) + Citadel (s0 -> -10% damage) + Temple (s1 -> +5% recovery) -> verify Combat bonus
	var fort_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(7, 10))
	var fort_fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(fort_hex)
	var u101: BattleUnit = ctx.get_unit(101)
	assert_eq(u101.max_stacks, 5, "General-led unit u101 must cap at 5 stacks")
	assert_eq(u101.num_stacks, 4)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.ReplenishCommand.new(1, 101))["ok"]), "General unit inside Fort must replenish 4 -> 5 stacks")
	assert_eq(u101.num_stacks, 5)
	assert_false(bool(BattleEconomy.can_replenish(ctx, 1, u101)["ok"]), "Cannot exceed 5 stacks cap")
	var atk_before: Vector2i = CombatResolver.calc_effective_attack_range(u101, ctx.map_state, reg)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildDistrictCommand.new(1, fort_hex, 4))["ok"]))
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildSubBuildingCommand.new(1, fort_hex, 4, 0))["ok"]))
	var atk_after: Vector2i = CombatResolver.calc_effective_attack_range(u101, ctx.map_state, reg)
	assert_gt(atk_after.y, atk_before.y, "Defense district level 1 must raise garrison attack (+5%)")
	assert_eq(int(BattleEconomy.get_city_bonuses(fort_fac)["wonder_red_pct"]), 10)

	# 4. Recruit with Stables (+15% HP, -15% cost)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildDistrictCommand.new(1, camp_hex, 2))["ok"]))
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.BuildSubBuildingCommand.new(1, camp_hex, 2, 0))["ok"])) # Stables
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.RecruitCommand.new(1, camp_hex, 40103, 1))["ok"]))
	var cav: BattleUnit = ctx.get_unit_at(camp_hex)
	assert_not_null(cav)
	assert_gt(cav.single_max_hp, reg.get_troop(40103).base_hp, "Stables must buff newly recruited Cavalry HP (+15%)")
	assert_eq(cav.num_stacks, 1)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.ReplenishCommand.new(1, cav.unit_id))["ok"]), "Garrisoned 1-stack unit must allow +1 stack reinforcement")
	assert_eq(cav.num_stacks, 2)
	assert_eq(cav.cur_hp, BattleUnit.calc_total_max_hp(cav.single_max_hp, 2))
	assert_lt(cav.total_max_hp, cav.single_max_hp * 2, "Stack HP must scale non-linearly")

	# 5. Save / Load preserves districts, sub-buildings & city_level
	var saver := BattleSaveManager.new("user://saves_test_economy")
	var payload: Dictionary = saver.serialize_battle_context(ctx)
	var loaded_ctx := BattleContext.new()
	assert_true(saver.deserialize_into_context(payload, loaded_ctx, reg))
	assert_eq(loaded_ctx.compute_state_fingerprint(), ctx.compute_state_fingerprint())
