extends GdTestCase
## Unit tests for Zero Map-Hack AIVisibleMapView, 5 Evaluators, AIArchetypeDef, inertia, separate RNG, and pacing.


func _load_10101() -> Array:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	return [reg, stage]


func test_ai_visible_map_view_zero_map_hack() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 303)

	# Hide enemy player unit 104 inside eastern forest with stealth far from faction 2 vision
	var u104: BattleUnit = ctrl.ctx.get_unit(104)
	var forest_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(10, 6))
	ctrl.ctx.map_state.set_terrain(forest_hex, BattleMapState.TerrainType.FOREST)
	u104.hex = forest_hex
	u104.combat_state.is_invisible = true
	ctrl.ctx.sync_unit_presence(u104)
	ctrl.ctx.map_state.recompute_fog(2, ctrl.ctx.get_allied_factions(2))

	var view2: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	assert_eq(view2.get_visible_unit_at(forest_hex), null, "Stealthed/fogged enemy must not leak into AIVisibleMapView")
	for e: BattleUnit in view2.visible_enemies:
		assert_true(e.unit_id != 104, "Hidden unit 104 must not appear in visible_enemies")

	# STAKED_WATER penalty appears only after AlterTerrain reveals stakes on a hex
	var u201: BattleUnit = ctrl.ctx.get_unit(201)
	var dir2: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view2)
	var arch2: AIArchetypeDef = AIUtilityScorer.resolve_archetype(ctrl.ctx, 2)
	var test_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(7, 4))
	ctrl.ctx.map_state.set_terrain(test_hex, BattleMapState.TerrainType.PLAINS)
	var s_before: float = AIUtilityScorer.eval_position(u201, test_hex, view2, dir2, arch2)
	ctrl.ctx.map_state.set_terrain(test_hex, BattleMapState.TerrainType.STAKED_WATER)
	var s_after: float = AIUtilityScorer.eval_position(u201, test_hex, view2, dir2, arch2)
	assert_true(s_after < s_before, "Revealed STAKED_WATER must penalize ReachableAreaEvaluator")


func test_ai_evaluators_kill_securing_capture_and_archetype() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 505)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))

	# Move u103 near enemy u203 (3,1) at (4,1) with 5 HP so KillSecuring evaluator favors attack on u103
	var u203: BattleUnit = ctrl.ctx.get_unit(203)
	var u103: BattleUnit = ctrl.ctx.get_unit(103)
	var adj: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 1))
	ctrl.ctx.map_state.set_terrain(adj, BattleMapState.TerrainType.PLAINS)
	u103.hex = adj
	u103.apply_damage(u103.cur_hp - 5)
	ctrl.ctx.sync_unit_presence(u103)
	ctrl.ctx.map_state.recompute_fog(2)

	var view: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var dir: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view)
	var plan_atk: Dictionary = AIUtilityScorer.choose_best_plan_for_unit(u203, ctrl.ctx, view, dir, &"hard")
	assert_eq(str(plan_atk["behavior"]), "attack", "KillSecuring should choose attack on 5-HP enemy")

	# Verify Archetype difference: Aggressive vs Capturer on empty objective fort
	var fort: BattleMapState.FacilityInstance = ctrl.ctx.map_state.get_facility_by_id(&"fort_binh_le")
	var u101: BattleUnit = ctrl.ctx.get_unit(101)
	u101.hex = HexMath.odd_r_to_axial(Vector2i(1, 5))
	ctrl.ctx.sync_unit_presence(u101)
	var agg_arch := AIArchetypeDef.new()
	agg_arch.aggression_mult = 2.0
	agg_arch.capture_mult = 0.2
	var cap_arch := AIArchetypeDef.new()
	cap_arch.aggression_mult = 0.4
	cap_arch.capture_mult = 2.5
	var pos_agg: float = AIUtilityScorer.eval_position(u203, fort.hex, view, dir, agg_arch)
	var pos_cap: float = AIUtilityScorer.eval_position(u203, fort.hex, view, dir, cap_arch)
	assert_gt(pos_cap, pos_agg, "High capture_mult archetype must score capturing empty objective higher")


func test_ai_inertia_separate_rng_and_pacing() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 707)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))

	var u201: BattleUnit = ctrl.ctx.get_unit(201)
	var combat_state_before: String = ctrl.ctx.combat_rng.get_state_str()
	var ai_state_before: String = ctrl.ctx.ai_rng.get_state_str()

	var view: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var dir: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view)
	u201.last_ai_behavior = &"march"
	var plan: Dictionary = AIUtilityScorer.choose_best_plan_for_unit(u201, ctrl.ctx, view, dir, &"normal")
	assert_true(not (plan["commands"] as Array).is_empty())
	assert_eq(ctrl.ctx.combat_rng.get_state_str(), combat_state_before, "AI planning MUST NEVER advance combat_rng")
	assert_true(ctrl.ctx.ai_rng.get_state_str() != ai_state_before, "AI additive noise must advance dedicated ai_rng")

	var planner := AIFactionTurnPlanner.new()
	planner.fast_ai = false
	assert_eq(planner.get_delay_for_command(BattleCommands.AttackCommand.new(), &"attack"), 0.22)
	assert_eq(planner.get_delay_for_command(BattleCommands.MarchCommand.new(), &"march"), 0.12)
	assert_eq(planner.get_delay_for_command(BattleCommands.EndTurnCommand.new(), &"end_turn"), 0.14)
	planner.fast_ai = true
	assert_eq(planner.get_delay_for_command(BattleCommands.AttackCommand.new(), &"attack"), 0.0)


func test_ai_ambush_interception_stops_move_attack() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 909)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))

	# Move u203 to isolated SE lane (15,10) so no faction-2 unit starts near forest ambush hex (13,10)
	var u203: BattleUnit = ctrl.ctx.get_unit(203)
	var start_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(15, 10))
	var step1_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(14, 10))
	var ambush_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(13, 10))
	var dest_beyond: Vector2i = HexMath.odd_r_to_axial(Vector2i(12, 10))
	u203.hex = start_hex
	ctrl.ctx.sync_unit_presence(u203)
	ctrl.ctx.map_state.set_terrain(start_hex, BattleMapState.TerrainType.PLAINS)
	ctrl.ctx.map_state.set_terrain(step1_hex, BattleMapState.TerrainType.PLAINS)
	ctrl.ctx.map_state.set_terrain(ambush_hex, BattleMapState.TerrainType.FOREST)
	ctrl.ctx.map_state.set_terrain(dest_beyond, BattleMapState.TerrainType.PLAINS)
	for ny: int in [9, 11]:
		for nx: int in [12, 13, 14, 15]:
			ctrl.ctx.map_state.set_terrain(HexMath.odd_r_to_axial(Vector2i(nx, ny)), BattleMapState.TerrainType.HIGH_MOUNTAIN)
	ctrl.ctx.navigator.sync_graph(ctrl.ctx.map_state)

	var u104: BattleUnit = ctrl.ctx.get_unit(104)
	u104.hex = ambush_hex
	u104.combat_state.is_invisible = true
	ctrl.ctx.sync_unit_presence(u104)
	ctrl.ctx.map_state.recompute_fog(2)

	# Execute queued Move+Attack through AIFactionTurnPlanner and verify ambush drops follow-up attack
	var m_cmd := BattleCommands.MarchCommand.new(2, u203.unit_id, dest_beyond)
	var atk_follow := BattleCommands.AttackCommand.new(2, u203.unit_id, u104.hex)
	var planner := AIFactionTurnPlanner.new()
	planner.begin_faction_turn(ctrl.ctx, 2)
	planner._ready_unit_ids.clear()
	planner._pending_commands.append({"cmd": m_cmd, "action_kind": &"march", "focus_hex": dest_beyond})
	planner._pending_commands.append({"cmd": atk_follow, "action_kind": &"attack", "focus_hex": u104.hex})
	var step: Dictionary = planner.execute_next_step(ctrl)
	var res: Dictionary = step["result"] as Dictionary
	assert_true(bool(res.get("ok", false)), "March through hidden ambush hex must validate & run")
	assert_true(bool(res.get("ambushed", false)), "AI moving through hidden forest unit must trigger ambush stop")
	assert_eq(u203.current_mp, 0)
	assert_true(u203.hex != dest_beyond, "Ambushed unit must stop before destination")
	assert_eq(planner._pending_commands.size(), 0, "Planner must drop queued follow-up attack after ambush stop")
