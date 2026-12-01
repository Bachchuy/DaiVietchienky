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


func test_rob_area_income_trade_and_repair_facility() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 1258)
	var ctx: BattleContext = ctrl.ctx

	# Place an enemy Farm at (2, 7) and friendly Granary test later
	var farm_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 7))
	var farm_def: FacilityDef = reg.get_facility(&"Farm")
	var enemy_farm := BattleMapState.FacilityInstance.new()
	enemy_farm.facility_instance_id = &"test_enemy_farm"
	enemy_farm.facility_type = &"Farm"
	enemy_farm.display_name = "Ruộng Địch"
	enemy_farm.owner_faction_id = 2
	enemy_farm.hex = farm_hex
	enemy_farm.vision_range = 1
	enemy_farm.turns_unrobbed = 3
	ctx.map_state.add_facility(enemy_farm)

	# Move u101 (Infantry) adjacent to enemy farm -> default plunder_rate = 0.80 -> round(35 * 3 * 0.80 * 1.0) = 84 food
	var u101: BattleUnit = ctx.get_unit(101)
	var adj_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 8))
	u101.hex = adj_hex
	ctx.sync_unit_presence(u101)
	var food_before: int = int((ctx.factions[1] as Dictionary)["food"])
	var rob_res: Dictionary = ctrl.submit_command(BattleEconomyCommands.RobAreaIncomeCommand.new(1, 101, farm_hex))
	assert_true(bool(rob_res["ok"]))
	assert_eq(int((rob_res["loot"] as Dictionary)["food"]), 84, "35 * min(3,3) * 0.80 * 1.0 = 84")
	assert_eq(int((ctx.factions[1] as Dictionary)["food"]), food_before + 84)
	assert_eq(enemy_farm.turns_unrobbed, 0)
	assert_true(u101.has_acted)

	# Second Farm protected by enemy Granary within 2 hexes -> M_granary = 0.50; Khinh ky (40103) raider = 1.00
	var farm2_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 7))
	var farm2 := BattleMapState.FacilityInstance.new()
	farm2.facility_instance_id = &"test_enemy_farm2"
	farm2.facility_type = &"Farm"
	farm2.owner_faction_id = 2
	farm2.hex = farm2_hex
	farm2.turns_unrobbed = 2
	ctx.map_state.add_facility(farm2)

	var gran_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 7))
	var gran := BattleMapState.FacilityInstance.new()
	gran.facility_instance_id = &"test_enemy_granary"
	gran.facility_type = &"Granary"
	gran.owner_faction_id = 2
	gran.hex = gran_hex
	ctx.map_state.add_facility(gran)

	var cav := BattleUnit.new()
	cav.setup(910, 1, reg.get_troop(40103), HexMath.odd_r_to_axial(Vector2i(4, 8)), 1, null, reg.unit_level_table, 1)
	ctx.register_unit(cav)
	var rob2: Dictionary = ctrl.submit_command(BattleEconomyCommands.RobAreaIncomeCommand.new(1, 910, farm2_hex))
	assert_true(bool(rob2["ok"]))
	# 35 * 2 * 1.00 (Khinh ky) * 0.50 (Granary) = 35
	assert_eq(int((rob2["loot"] as Dictionary)["food"]), 35)

	# TradeCommand at friendly Market does NOT consume unit action
	var mkt_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 9))
	var mkt := BattleMapState.FacilityInstance.new()
	mkt.facility_instance_id = &"test_player_market"
	mkt.facility_type = &"Market"
	mkt.owner_faction_id = 1
	mkt.hex = mkt_hex
	ctx.map_state.add_facility(mkt)
	var coin_pre: int = int((ctx.factions[1] as Dictionary)["coin"])
	var food_pre: int = int((ctx.factions[1] as Dictionary)["food"])
	var tr_res: Dictionary = ctrl.submit_command(BattleEconomyCommands.TradeCommand.new(1, mkt_hex, &"buy_food", 1))
	assert_true(bool(tr_res["ok"]))
	assert_eq(int((ctx.factions[1] as Dictionary)["coin"]), coin_pre - BattleEconomy.TRADE_BUY_COIN_COST)
	assert_eq(int((ctx.factions[1] as Dictionary)["food"]), food_pre + BattleEconomy.TRADE_BUY_FOOD_GAIN)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.TradeCommand.new(1, mkt_hex, &"sell_food", 1))["ok"]))

	# RepairFacilityCommand restores damaged military wall
	var camp_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 10))
	var camp_fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(camp_hex)
	camp_fac.building_hp = 50
	(ctx.factions[1] as Dictionary)["tech"] = 50
	var rep_res: Dictionary = ctrl.submit_command(BattleEconomyCommands.RepairFacilityCommand.new(1, camp_hex))
	assert_true(bool(rep_res["ok"]))
	assert_eq(camp_fac.building_hp, 50 + BattleEconomy.REPAIR_HP_GAIN)


func test_apply_tactic_unlock_tech_and_replay_determinism() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 1258)
	var ctx: BattleContext = ctrl.ctx
	(ctx.factions[1] as Dictionary)["mana"] = 4
	(ctx.factions[1] as Dictionary)["tech"] = 100
	(ctx.factions[1] as Dictionary)["coin"] = 500

	var u101: BattleUnit = ctx.get_unit(101)
	u101.combat_state.morale = UnitCombatState.MoraleLevel.NORMAL
	var atk_before: Vector2i = CombatResolver.calc_effective_attack_range(u101, ctx.map_state, reg)

	# 1. ApplyTactic (10001 Hich Tuong Si: -2 Mana, +1 morale, +10% atk for 1 turn, 3 round cooldown)
	var tac_res: Dictionary = ctrl.submit_command(BattleEconomyCommands.ApplyTacticCommand.new(1, 10001))
	assert_true(bool(tac_res["ok"]))
	assert_eq(int((ctx.factions[1] as Dictionary)["mana"]), 2)
	assert_eq(u101.combat_state.morale, UnitCombatState.MoraleLevel.HIGH)
	assert_eq(u101.tactic_atk_pct, 10)
	assert_false(u101.has_acted, "Faction-wide ApplyTactic must not consume unit action")
	assert_false(bool(ctrl.submit_command(BattleEconomyCommands.ApplyTacticCommand.new(1, 10001))["ok"]), "Cooldown must block immediate recast")

	# 2. UnlockBattleTech (Weapons Tier 1 + Logistics Tier 1)
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.UnlockBattleTechCommand.new(1, &"weapons"))["ok"]))
	assert_eq(u101.tech_attack, 3)
	var hp_before_log: int = u101.total_max_hp
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.UnlockBattleTechCommand.new(1, &"logistics"))["ok"]))
	assert_eq(u101.tech_hp, 12)
	assert_gt(u101.total_max_hp, hp_before_log)
	var atk_after: Vector2i = CombatResolver.calc_effective_attack_range(u101, ctx.map_state, reg)
	assert_gt(atk_after.x, atk_before.x)

	# Newly recruited unit inherits unlocked faction tech
	var camp_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 10))
	assert_true(bool(ctrl.submit_command(BattleEconomyCommands.RecruitCommand.new(1, camp_hex, 40101, 1))["ok"]))
	var rec_u: BattleUnit = ctx.get_unit_at(camp_hex)
	assert_eq(rec_u.tech_attack, 3)
	assert_eq(rec_u.tech_hp, 12)

	# Save/Load + clean Deterministic Replay match live state fingerprint
	var saver := BattleSaveManager.new("user://saves_test_economy_p5")
	var payload: Dictionary = saver.serialize_battle_context(ctx)
	var loaded := BattleContext.new()
	assert_true(saver.deserialize_into_context(payload, loaded, reg))
	assert_eq(loaded.compute_state_fingerprint(), ctx.compute_state_fingerprint())

	var stage_replay: StageDef = stage.duplicate(true) as StageDef
	for sf: StageFactionDef in stage_replay.factions:
		if sf != null and sf.faction_id == 1:
			sf.start_mana = 4
			sf.start_tech = 100
			sf.start_coin = 500
	var live_r := BattleGameController.new()
	live_r.start_battle(stage_replay, reg, 1258)
	assert_true(bool(live_r.submit_command(BattleEconomyCommands.ApplyTacticCommand.new(1, 10001))["ok"]))
	assert_true(bool(live_r.submit_command(BattleEconomyCommands.UnlockBattleTechCommand.new(1, &"weapons"))["ok"]))
	assert_true(bool(live_r.submit_command(BattleCommands.EndTurnCommand.new(1))["ok"]))
	var replayed: BattleGameController = BattleGameController.replay_from_history(stage_replay, reg, 1258, live_r.ctx.command_history)
	assert_eq(replayed.ctx.compute_state_fingerprint(), live_r.ctx.compute_state_fingerprint())


func test_veteran_corps_carryover_and_legion_level_cap() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 1258)
	var ctx: BattleContext = ctrl.ctx

	var u101: BattleUnit = ctx.get_unit(101)
	u101.gain_exp(260, reg.unit_level_table)
	assert_ge(u101.level, 5)

	var prof: Dictionary = VeteranCorps.record_stage_victory({}, ctx)
	var camp_vets: Dictionary = VeteranCorps.get_campaign_veterans(prof, stage.campaign_id)
	assert_true(camp_vets.has(VeteranCorps.get_roster_key(u101)))

	# Apply to next battle normally -> carries over level >= 5
	var next_ctx := BattleContext.new()
	next_ctx.init_from_stage(stage, reg, 1259)
	var applied: int = VeteranCorps.apply_to_context(prof, next_ctx)
	assert_gt(applied, 0)
	var next_u101: BattleUnit = next_ctx.get_unit(101)
	assert_eq(next_u101.level, u101.level)
	assert_eq(next_u101.exp, u101.exp)

	# Apply with Legion Level Cap = 3 -> clamps imported level AND blocks leveling beyond 3
	var legion_ctx := BattleContext.new()
	legion_ctx.init_from_stage(stage, reg, 1260)
	VeteranCorps.apply_to_context(prof, legion_ctx, 3)
	var leg_u101: BattleUnit = legion_ctx.get_unit(101)
	assert_eq(leg_u101.level, 3, "Legion level cap must clamp imported Veteran Corps level")
	leg_u101.gain_exp(500, reg.unit_level_table)
	assert_eq(leg_u101.level, 3, "Unit must not level past level_cap")
