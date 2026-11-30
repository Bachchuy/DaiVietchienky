extends GdTestCase
## Unit tests for 7-phase BattleGameController: MobilityCalc, CityRecovery, Capture, ArmyRecovery, CastSkill, Round limit.


func test_seven_phase_turn_cycle_recovery_and_capture() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 900)

	# Phase 2 MobilityCalc at Round 1 start
	var u101: BattleUnit = ctrl.ctx.get_unit(101)
	assert_eq(ctrl.ctx.current_round, 1)
	assert_eq(ctrl.ctx.get_active_faction_id(), 1)
	assert_eq(u101.current_mp, 6)

	# Damage fort_binh_le (owner 1, city_recovery=20) & unit 101 (general 1008 -> single 176, 4 stacks=546 -> 306 = 2 stacks, max 317)
	var fort: BattleMapState.FacilityInstance = ctrl.ctx.map_state.get_facility_by_id(&"fort_binh_le")
	fort.apply_building_damage(60)
	assert_eq(fort.building_hp, 160)
	assert_eq(u101.max_stacks, 5, "General-led unit must allow up to 5 stacks")
	u101.apply_damage(240)
	assert_eq(u101.num_stacks, 2)
	assert_eq(u101.total_max_hp, 317)

	# CastSkillCommand boosts morale without spending faction mana and sets cooldown
	var skill_res: Dictionary = ctrl.submit_command(BattleCommands.CastSkillCommand.new(1, 101, u101.hex))
	assert_true(bool(skill_res["ok"]))
	assert_gt(u101.skill_cooldown_remaining, 0)
	assert_eq(u101.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.HIGH)

	# End player turn -> Phase 6 ArmyRecovery on Fort heals 306 -> 317 (capped at narrowed total_max_hp)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	assert_eq(ctrl.ctx.get_active_faction_id(), 2)
	assert_eq(u101.cur_hp, 317, "ArmyRecovery heals up to narrowed total_max_hp")

	# End enemy turn -> Phase 7 -> Round 2 -> Phase 2 CityRecovery (+20 HP on Fort) & cooldown -1
	var cd_before: int = u101.skill_cooldown_remaining
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(2))
	assert_eq(ctrl.ctx.current_round, 2)
	assert_eq(fort.building_hp, 180, "CityRecovery heals Fort 160 -> 180 at Round 2 start")
	assert_eq(u101.skill_cooldown_remaining, cd_before - 1)


func test_instant_facility_capture_trapped_and_chaos_recovery() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 100)

	# Vacate enemy garrison 201 (boss 9004) off camp_mong_co (7,0) area without killing boss, and place u105 adjacent at (6,0)
	var e201: BattleUnit = ctrl.ctx.get_unit(201)
	e201.hex = HexMath.odd_r_to_axial(Vector2i(9, 1))
	ctrl.ctx.sync_unit_presence(e201)
	var u105: BattleUnit = ctrl.ctx.get_unit(105)
	var prep_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(6, 0))
	ctrl.ctx.map_state.set_terrain(prep_hex, BattleMapState.TerrainType.PLAINS)
	u105.hex = prep_hex
	ctrl.ctx.sync_unit_presence(u105)
	ctrl.ctx.map_state.recompute_fog(1)

	var camp: BattleMapState.FacilityInstance = ctrl.ctx.map_state.get_facility_by_id(&"camp_mong_co")
	assert_eq(camp.owner_faction_id, 2)
	var march_res: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, camp.hex))
	assert_true(bool(march_res["captured_facility"]), "Stepping onto empty enemy Camp captures immediately")
	assert_eq(camp.owner_faction_id, 1)

	# CHAOS unit recovers to LOW at FactionTurnEnd when chaos_turns ticks to 0
	var u103: BattleUnit = ctrl.ctx.get_unit(103)
	u103.combat_state.apply_chaos(1)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	assert_eq(u103.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.LOW, "CHAOS recovers to LOW")


func test_max_rounds_terminates_battle() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 55)
	ctrl.ctx.max_rounds = 2

	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(2)) # -> Round 2
	assert_false(ctrl.ctx.is_battle_over)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(2)) # -> Round 3 > max_rounds 2
	assert_true(ctrl.ctx.is_battle_over)
	assert_eq(ctrl.ctx.result_reason, "max_rounds_reached")
