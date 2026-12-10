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


func test_ai_exchange_respects_origin_terrain_and_hides_unexplored_minor_facility() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 314)

	var scout_troop: TroopDef = reg.get_troop(40502) # has ambush_forest
	var inf_troop: TroopDef = reg.get_troop(40101)
	var atk := BattleUnit.new()
	atk.setup(901, 2, scout_troop, HexMath.odd_r_to_axial(Vector2i(4, 4)), 3, null, reg.unit_level_table)
	var def := BattleUnit.new()
	def.setup(902, 1, inf_troop, HexMath.odd_r_to_axial(Vector2i(6, 4)), 3, null, reg.unit_level_table)
	ctrl.ctx.register_unit(atk)
	ctrl.ctx.register_unit(def)

	var plains_origin: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 4))
	var forest_origin: Vector2i = HexMath.odd_r_to_axial(Vector2i(6, 5))
	var river_origin: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 5))
	ctrl.ctx.map_state.set_terrain(plains_origin, BattleMapState.TerrainType.PLAINS)
	ctrl.ctx.map_state.set_terrain(forest_origin, BattleMapState.TerrainType.FOREST)
	ctrl.ctx.map_state.set_terrain(river_origin, BattleMapState.TerrainType.SHALLOW_RIVER)

	var view: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var est_plains: Dictionary = AIUtilityScorer._estimate_exchange(atk, plains_origin, def, null, view, ctrl.ctx)
	var est_forest: Dictionary = AIUtilityScorer._estimate_exchange(atk, forest_origin, def, null, view, ctrl.ctx)
	var est_river: Dictionary = AIUtilityScorer._estimate_exchange(atk, river_origin, def, null, view, ctrl.ctx)
	assert_eq(int(est_forest["retal_dmg"]), 0, "GPL-03: ambush_forest on FOREST origin must predict 0 retaliation")
	assert_lt(int(est_river["dmg_to_def"]), int(est_plains["dmg_to_def"]), "GPL-03: SHALLOW_RIVER origin must apply -50% embarked penalty")
	assert_false(atk.is_embarked, "_estimate_exchange must restore attacker.is_embarked")

	var minor_fac := BattleMapState.FacilityInstance.new()
	minor_fac.facility_instance_id = &"hidden_village"
	minor_fac.hex = HexMath.odd_r_to_axial(Vector2i(16, 10))
	minor_fac.owner_faction_id = 1
	minor_fac.is_objective = false
	ctrl.ctx.map_state._facilities_by_hex[minor_fac.hex] = minor_fac
	ctrl.ctx.map_state.recompute_fog(2)
	var view_fog: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	assert_null(view_fog.get_facility_at(minor_fac.hex), "Non-objective facility in UNEXPLORED fog must be masked")


func test_ai_easy_does_not_wander_and_engages_purposefully() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var tut_stage: StageDef = reg.get_stage(90101)
	assert_true(tut_stage != null)

	for s: int in [101, 202, 303, 404, 505]:
		var ctrl := BattleGameController.new()
		ctrl.start_battle(tut_stage, reg, s)
		ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
		var u101: BattleUnit = ctrl.ctx.get_unit(101)
		var u102: BattleUnit = ctrl.ctx.get_unit(102)
		var u202: BattleUnit = ctrl.ctx.get_unit(202)
		var d202_before: int = mini(HexMath.hex_distance(u202.hex, u101.hex), HexMath.hex_distance(u202.hex, u102.hex))

		var planner := AIFactionTurnPlanner.new()
		planner.difficulty = &"easy"
		planner.fast_ai = true
		planner.run_full_faction_turn(ctrl)

		var d202_after: int = mini(HexMath.hex_distance(u202.hex, u101.hex), HexMath.hex_distance(u202.hex, u102.hex))
		assert_lt(d202_after, d202_before, "Easy AI ranged unit without objectives must advance toward enemies (seed %d)" % s)

	var pair: Array = _load_10101()
	var stage_10101: StageDef = pair[1] as StageDef
	var ctrl_b := BattleGameController.new()
	ctrl_b.start_battle(stage_10101, reg, 1258)
	ctrl_b.submit_command(BattleCommands.EndTurnCommand.new(1))
	var fort_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(7, 10))
	var sum_before: int = 0
	for u: BattleUnit in ctrl_b.ctx.get_faction_units(2, true):
		sum_before += HexMath.hex_distance(u.hex, fort_hex)
	var u201: BattleUnit = ctrl_b.ctx.get_unit(201)
	var d201_before: int = HexMath.hex_distance(u201.hex, fort_hex)

	var planner_b := AIFactionTurnPlanner.new()
	planner_b.difficulty = &"easy"
	planner_b.fast_ai = true
	planner_b.run_full_faction_turn(ctrl_b)

	var sum_after: int = 0
	for u: BattleUnit in ctrl_b.ctx.get_faction_units(2, true):
		sum_after += HexMath.hex_distance(u.hex, fort_hex)
	var d201_after: int = HexMath.hex_distance(u201.hex, fort_hex)
	assert_true(sum_after <= sum_before - 8, "Easy AI on 10101 must advance decisively toward Fort Binh Le")
	assert_lt(d201_after, d201_before, "Easy AI commander u201 must advance rather than idling turn 1")
	if u201.skill_cooldown_remaining > 0:
		var has_enemy_in_r2: bool = ctrl_b.ctx.get_faction_units(1, true).any(func(e: BattleUnit) -> bool: return HexMath.hex_distance(u201.hex, e.hex) <= 2)
		assert_true(has_enemy_in_r2, "u201 may only cast skill turn 1 after advancing within radius 2 of an enemy, never at spawn")


func test_ai_naval_avoids_revealed_staked_water_and_land_disembarks() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 424)

	var warship: TroopDef = reg.get_troop(40901)
	var ship := BattleUnit.new()
	ship.setup(911, 2, warship, HexMath.odd_r_to_axial(Vector2i(8, 5)), 2, null, reg.unit_level_table)
	ctrl.ctx.register_unit(ship)

	var deep_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(9, 5))
	var staked_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(10, 5))
	ctrl.ctx.map_state.set_terrain(deep_hex, BattleMapState.TerrainType.DEEP_WATER)
	ctrl.ctx.map_state.set_terrain(staked_hex, BattleMapState.TerrainType.STAKED_WATER)
	ctrl.ctx.map_state.recompute_fog(2)

	var view: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var dir: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view)
	var arch: AIArchetypeDef = AIUtilityScorer.resolve_archetype(ctrl.ctx, 2)
	var s_deep: float = AIUtilityScorer.eval_position(ship, deep_hex, view, dir, arch)
	var s_staked: float = AIUtilityScorer.eval_position(ship, staked_hex, view, dir, arch)
	assert_true(s_staked <= s_deep - 40.0, "NAVAL unit must strongly avoid revealed STAKED_WATER")

	var cav_troop: TroopDef = reg.get_troop(40903)
	var cav := BattleUnit.new()
	var river_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 5))
	var land_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 6))
	ctrl.ctx.map_state.set_terrain(river_hex, BattleMapState.TerrainType.SHALLOW_RIVER)
	ctrl.ctx.map_state.set_terrain(land_hex, BattleMapState.TerrainType.PLAINS)
	cav.setup(912, 2, cav_troop, river_hex, 2, null, reg.unit_level_table)
	cav.is_embarked = true
	ctrl.ctx.register_unit(cav)
	var view2: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var dir2: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view2)
	assert_gt(
		AIUtilityScorer.eval_position(cav, land_hex, view2, dir2, arch),
		AIUtilityScorer.eval_position(cav, river_hex, view2, dir2, arch),
		"Embarked LAND unit must prefer disembarking onto PLAINS over staying in river"
	)


func test_ai_skill_gating_and_focus_fire_difficulty_scaling() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 616)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))

	var u201: BattleUnit = ctrl.ctx.get_unit(201)
	var view: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var dir: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view)
	assert_lt(AICombatEstimator.eval_cast_skill_from(u201, u201.hex, view), 25.0, "No-threat turn 1 skill must stay below cast threshold")
	var plan_t1: Dictionary = AIUtilityScorer.choose_best_plan_for_unit(u201, ctrl.ctx, view, dir, &"hard")
	assert_true(plan_t1["action_kind"] != &"cast_skill", "u201 must not cast skill with no nearby enemies or shaken allies")

	var u103: BattleUnit = ctrl.ctx.get_unit(103)
	u103.hex = HexMath.odd_r_to_axial(Vector2i(7, 3))
	ctrl.ctx.sync_unit_presence(u103)
	ctrl.ctx.map_state.recompute_fog(2)
	var view_near: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	assert_true(AICombatEstimator.eval_cast_skill_from(u201, u201.hex, view_near) >= 25.0, "thiet_ky_vu_hoi must score >= 25 when enemy enters radius 2")

	var inf_troop: TroopDef = reg.get_troop(40101)
	var u203: BattleUnit = ctrl.ctx.get_unit(203)
	var h_full: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 1))
	var h_low: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 1))
	ctrl.ctx.map_state.set_terrain(h_full, BattleMapState.TerrainType.PLAINS)
	ctrl.ctx.map_state.set_terrain(h_low, BattleMapState.TerrainType.PLAINS)
	var d_full := BattleUnit.new()
	d_full.setup(921, 1, inf_troop, h_full, 3, null, reg.unit_level_table)
	var d_low := BattleUnit.new()
	d_low.setup(922, 1, inf_troop, h_low, 3, null, reg.unit_level_table)
	d_low.apply_damage(int(float(d_low.total_max_hp) * 0.65))
	ctrl.ctx.register_unit(d_full)
	ctrl.ctx.register_unit(d_low)
	ctrl.ctx.map_state.recompute_fog(2)
	var vf: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var arch: AIArchetypeDef = AIUtilityScorer.resolve_archetype(ctrl.ctx, 2)
	var prof_hard: Dictionary = AIUtilityScorer.get_difficulty_profile(&"hard")
	var prof_easy: Dictionary = AIUtilityScorer.get_difficulty_profile(&"easy")
	var s_full_h: float = AICombatEstimator.eval_attack(u203, u203.hex, {"hex": h_full, "unit": d_full, "facility": null}, vf, ctrl.ctx, arch, prof_hard)
	var s_low_h: float = AICombatEstimator.eval_attack(u203, u203.hex, {"hex": h_low, "unit": d_low, "facility": null}, vf, ctrl.ctx, arch, prof_hard)
	var s_full_e: float = AICombatEstimator.eval_attack(u203, u203.hex, {"hex": h_full, "unit": d_full, "facility": null}, vf, ctrl.ctx, arch, prof_easy)
	var s_low_e: float = AICombatEstimator.eval_attack(u203, u203.hex, {"hex": h_low, "unit": d_low, "facility": null}, vf, ctrl.ctx, arch, prof_easy)
	assert_gt(s_low_h, s_full_h, "Hard AI must focus-fire wounded target over full-HP target")
	assert_gt(s_low_h - s_full_h, s_low_e - s_full_e, "Hard AI must focus-fire more strongly than Easy AI")


func test_ai_ranged_kiting_retreat_gradient_and_smart_order() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 808)
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))

	var u202: BattleUnit = ctrl.ctx.get_unit(202)
	var u103: BattleUnit = ctrl.ctx.get_unit(103)
	var r2_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 4))
	var r1_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(6, 4))
	var foe_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(7, 4))
	for h: Vector2i in [r2_hex, r1_hex, foe_hex]:
		ctrl.ctx.map_state.set_terrain(h, BattleMapState.TerrainType.PLAINS)
	u202.hex = r2_hex
	u103.hex = foe_hex
	ctrl.ctx.sync_unit_presence(u202)
	ctrl.ctx.sync_unit_presence(u103)
	ctrl.ctx.map_state.recompute_fog(2)

	var view: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var dir: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view)
	var arch: AIArchetypeDef = AIUtilityScorer.resolve_archetype(ctrl.ctx, 2)
	var prof_hard: Dictionary = AIUtilityScorer.get_difficulty_profile(&"hard")
	assert_gt(
		AIUtilityScorer.eval_position(u202, r2_hex, view, dir, arch, &"move_attack", prof_hard),
		AIUtilityScorer.eval_position(u202, r1_hex, view, dir, arch, &"move_attack", prof_hard),
		"Hard AI horse archer must prefer kiting at range 2 over adjacent range 1"
	)

	var planner := AIFactionTurnPlanner.new()
	planner.difficulty = &"hard"
	planner.begin_faction_turn(ctrl.ctx, 2)
	var first_unit: BattleUnit = ctrl.ctx.get_unit(planner._ready_unit_ids[0])
	assert_true(first_unit != null and first_unit.troop_def.max_range >= 2, "Hard smart ordering must act with ranged/siege units before rear heavy cavalry")

	var u204: BattleUnit = ctrl.ctx.get_unit(204)
	var camp: BattleMapState.FacilityInstance = ctrl.ctx.map_state.get_facility_by_id(&"camp_mong_co")
	camp.army_recovery = maxi(camp.army_recovery, 15)
	var far_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(8, 4))
	var near_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(7, 2))
	ctrl.ctx.map_state.set_terrain(far_hex, BattleMapState.TerrainType.PLAINS)
	ctrl.ctx.map_state.set_terrain(near_hex, BattleMapState.TerrainType.PLAINS)
	u204.hex = far_hex
	u204.apply_damage(int(float(u204.total_max_hp) * 0.7))
	ctrl.ctx.sync_unit_presence(u204)
	var view_ret: AIVisibleMapView = AIVisibleMapView.build(ctrl.ctx, 2)
	var dir_ret: ScenarioDirector = ScenarioDirector.build(ctrl.ctx, view_ret)
	var prof_norm: Dictionary = AIUtilityScorer.get_difficulty_profile(&"normal")
	assert_gt(
		AIUtilityScorer.eval_position(u204, near_hex, view_ret, dir_ret, arch, &"march", prof_norm),
		AIUtilityScorer.eval_position(u204, far_hex, view_ret, dir_ret, arch, &"march", prof_norm),
		"Wounded unit must get positive retreat gradient toward distant recovery facility"
	)
