extends GdTestCase
## Unit tests for ScenarioEventManager (Round 4 ambush, AND/OR, BFS spawn, AlterTerrain, ApplyAreaEffect) & ScenarioVictoryEvaluator.


func _load_10101() -> Array:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	return [reg, stage]


func test_stage_10101_round4_forest_ambush_and_save_no_retrigger() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef
	var ctrl := BattleGameController.new()
	var captured_actions: Array[Dictionary] = []
	ctrl.on_event_callback = func(evt_name: StringName, payload: Dictionary) -> void:
		if evt_name == &"scenario_action":
			captured_actions.append(payload)
	ctrl.start_battle(stage, reg, 1258)

	# Verify Le Phu Tran (1009) is NOT present at Round 1
	assert_null(ctrl.ctx.get_unit(102).general_def, "u102 must NOT carry Le Phu Tran (1009) at start of battle")

	# Occupy primary ambush target odd-r (9,6) and put an enemy at odd-r (10,6) inside area_rung_binh_le
	var target_ax: Vector2i = HexMath.odd_r_to_axial(Vector2i(9, 6))
	var area_enemy_ax: Vector2i = HexMath.odd_r_to_axial(Vector2i(10, 6))
	var blocker: BattleUnit = ctrl.ctx.get_unit(102)
	blocker.hex = target_ax
	ctrl.ctx.sync_unit_presence(blocker)
	var enemy: BattleUnit = ctrl.ctx.get_unit(201)
	enemy.hex = area_enemy_ax
	var enemy_morale_before: int = enemy.combat_state.get_effective_morale()
	ctrl.ctx.sync_unit_presence(enemy)

	# Advance 3 full rounds -> Round 4 starts
	for _r: int in range(3):
		assert_true(bool(ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))["ok"]))
		assert_true(bool(ctrl.submit_command(BattleCommands.EndTurnCommand.new(2))["ok"]))

	assert_eq(ctrl.ctx.current_round, 4)
	assert_true(ctrl.ctx.triggered_event_ids.has(&"evt_10101_forest_ambush"))

	# Verify spawned unit 106 IS Le Phu Tran (1009), NOT on occupied target_ax, and within hex distance 1..6
	var u106: BattleUnit = ctrl.ctx.get_unit(106)
	assert_true(u106 != null and u106.is_alive())
	assert_eq(u106.faction_id, 1)
	assert_true(u106.general_def != null and u106.general_def.general_id == 1009, "Round 4 reinforcement u106 must be Le Phu Tran (1009)")
	assert_true(u106.hex != target_ax)
	assert_true(HexMath.hex_distance(target_ax, u106.hex) <= 6, "Spawn hex must be within ring 6")
	assert_eq(u106.combat_state.morale, UnitCombatState.MoraleLevel.HIGH, "Le Phu Tran ambush unit 106 must surge to HIGH morale")
	assert_gt(u106.current_mp, 0, "GPL-02: Spawned Round 4 unit u106 must receive turn MP > 0")
	assert_eq(ctrl.ctx.get_unit(108).combat_state.morale, UnitCombatState.MoraleLevel.HIGH, "Nearby east wing unit 108 must surge to HIGH morale")

	# Verify AreaEffect hit enemy morale and BOTH PlayDialogue (1009 & 9004) + CameraFocus outputs were emitted
	assert_eq(enemy.combat_state.get_effective_morale(), enemy_morale_before - 1)
	var found_dlg_lpt: bool = false
	var found_dlg_enemy: bool = false
	var found_cam: bool = false
	for act: Dictionary in captured_actions:
		if str(act.get("type", "")) == "PlayDialogue":
			if str(act.get("dialogue_id", "")) == "talk_phuc_binh":
				found_dlg_lpt = int(act.get("speaker_general_id", 0)) == 1009
			elif str(act.get("dialogue_id", "")) == "talk_dich_hoang":
				found_dlg_enemy = int(act.get("speaker_general_id", 0)) == 9004
		elif str(act.get("type", "")) == "CameraFocus":
			found_cam = true
	assert_true(found_dlg_lpt and found_dlg_enemy and found_cam, "Round 4 must emit CameraFocus + Le Phu Tran & Uriyangkhadai dialogues")

	# Save/Load preserves triggered_event_ids and prevents duplicate trigger
	var saver := BattleSaveManager.new()
	var saved: Dictionary = saver.serialize_battle_context(ctrl.ctx)
	var loaded_ctrl := BattleGameController.new()
	assert_true(saver.deserialize_into_context(saved, loaded_ctrl.ctx, reg))
	assert_true(loaded_ctrl.ctx.triggered_event_ids.has(&"evt_10101_forest_ambush"))
	var outs_again: Array[Dictionary] = ScenarioEventManager.evaluate_phase(loaded_ctrl.ctx, &"RoundStart")
	assert_eq(outs_again.size(), 0)


func test_scenario_and_or_conditions_and_alter_terrain() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var base_stage: StageDef = pair[1] as StageDef
	var stage: StageDef = base_stage.duplicate() as StageDef

	var evt_and := ScenarioEventDef.new()
	evt_and.event_id = &"evt_and_test"
	evt_and.trigger_round = 1
	evt_and.trigger_phase = &"AfterAction"
	evt_and.once = true
	evt_and.condition_logic = "AND"
	evt_and.conditions = [
		"round>=1",
		"facility_owner:fort_binh_le==1",
		"unit_in_area:area_rung_binh_le:1",
		"general_alive:1008",
	]
	evt_and.actions = [
		{"type": "AlterTerrain", "hex": Vector2i(12, 7), "terrain": BattleMapState.TerrainType.SWAMP},
	]

	var evt_or := ScenarioEventDef.new()
	evt_or.event_id = &"evt_or_test"
	evt_or.trigger_round = 1
	evt_or.trigger_phase = &"AfterAction"
	evt_or.once = true
	evt_or.condition_logic = "OR"
	evt_or.conditions = ["general_dead:9004", "event_triggered:evt_and_test"]
	evt_or.actions = [
		{"type": "ApplyAreaEffect", "area_id": "area_rung_binh_le", "faction": 2, "chaos_turns": 1},
	]
	stage.scripted_events = [evt_and, evt_or]

	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 100)
	var u102: BattleUnit = ctrl.ctx.get_unit(102)
	u102.hex = HexMath.odd_r_to_axial(Vector2i(13, 7))
	ctrl.ctx.sync_unit_presence(u102)
	var u201: BattleUnit = ctrl.ctx.get_unit(201)
	u201.hex = HexMath.odd_r_to_axial(Vector2i(14, 7))
	ctrl.ctx.sync_unit_presence(u201)

	# Trigger AfterAction via EndTurn won't fire AfterAction; CastSkillCommand fires AfterAction
	var u101: BattleUnit = ctrl.ctx.get_unit(101)
	assert_true(bool(ctrl.submit_command(BattleCommands.CastSkillCommand.new(1, 101, u101.hex))["ok"]))
	assert_true(ctrl.ctx.triggered_event_ids.has(&"evt_and_test"))
	assert_true(ctrl.ctx.triggered_event_ids.has(&"evt_or_test"))
	assert_eq(ctrl.ctx.map_state.get_terrain(HexMath.odd_r_to_axial(Vector2i(12, 7))), BattleMapState.TerrainType.SWAMP)
	assert_eq(u201.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.CHAOS)


func test_two_victory_branches_hold_and_three_stars() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef

	# Branch 1: defeat_general_and_hold with 3 stars (round <= 8, hp loss <= 20%)
	var c1 := BattleGameController.new()
	c1.start_battle(stage, reg, 42)
	for u: BattleUnit in c1.ctx.get_faction_units(2, true):
		if u.general_def != null and u.general_def.general_id == 9004:
			u.apply_damage(99999)
			c1.ctx.sync_unit_presence(u)
	var ev1: Dictionary = ScenarioVictoryEvaluator.evaluate(c1.ctx, false)
	assert_true(bool(ev1["is_over"]))
	assert_eq(int(ev1["winner_faction_id"]), 1)
	assert_eq(str(ev1["reason"]), "defeat_general_and_hold")
	assert_eq(int(ev1["stars"]), 3)

	# Branch 2: all_enemies_defeated at round 9 with >20% HP loss -> 1 star (keep general 1008 on u101 alive)
	var c2 := BattleGameController.new()
	c2.start_battle(stage, reg, 42)
	c2.ctx.current_round = 9
	for uid_kill: int in [102, 103, 110, 111]:
		c2.ctx.get_unit(uid_kill).apply_damage(99999)
	for u: BattleUnit in c2.ctx.get_faction_units(2, true):
		u.apply_damage(99999)
	var ev2: Dictionary = ScenarioVictoryEvaluator.evaluate(c2.ctx, false)
	assert_true(bool(ev2["is_over"]))
	assert_eq(str(ev2["reason"]), "all_enemies_defeated")
	assert_eq(int(ev2["stars"]), 1)

	# Hold + >=75% kill ratio at round limit triggers hold_and_kill_ratio victory
	var s3: StageDef = stage.duplicate() as StageDef
	s3.max_rounds = 1
	var c3 := BattleGameController.new()
	c3.start_battle(s3, reg, 42)
	var killed: int = 0
	for u: BattleUnit in c3.ctx.get_faction_units(2, true):
		if u.general_def == null or u.general_def.general_id != 9004:
			if killed < 6:
				u.apply_damage(99999)
				c3.ctx.sync_unit_presence(u)
				killed += 1
	c3.submit_command(BattleCommands.EndTurnCommand.new(1))
	c3.submit_command(BattleCommands.EndTurnCommand.new(2))
	assert_true(c3.ctx.is_battle_over)
	assert_eq(c3.ctx.winner_faction_id, 1)
	assert_eq(c3.ctx.result_reason, "hold_and_kill_ratio")


func test_four_defeat_causes() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = pair[1] as StageDef

	# 1. lose_facility
	var c1 := BattleGameController.new()
	c1.start_battle(stage, reg, 11)
	var fort: BattleMapState.FacilityInstance = c1.ctx.map_state.get_facility_by_id(&"fort_binh_le")
	fort.owner_faction_id = 2
	var ev1: Dictionary = ScenarioVictoryEvaluator.evaluate(c1.ctx, false)
	assert_true(bool(ev1["is_over"]))
	assert_eq(str(ev1["reason"]), "lose_facility")
	assert_eq(int(ev1["stars"]), 0)

	# 2. general_defeated (1008)
	var c2 := BattleGameController.new()
	c2.start_battle(stage, reg, 11)
	for u: BattleUnit in c2.ctx.get_faction_units(1, true):
		if u.general_def != null and u.general_def.general_id == 1008:
			u.apply_damage(99999)
	assert_eq(str(ScenarioVictoryEvaluator.evaluate(c2.ctx, false)["reason"]), "general_defeated")

	# 3. player_wiped_out
	var c3 := BattleGameController.new()
	c3.start_battle(stage, reg, 11)
	for u: BattleUnit in c3.ctx.get_faction_units(1, true):
		u.apply_damage(99999)
	assert_eq(str(ScenarioVictoryEvaluator.evaluate(c3.ctx, false)["reason"]), "player_wiped_out")

	# 4. max_rounds_reached
	var s4: StageDef = stage.duplicate() as StageDef
	s4.max_rounds = 1
	var c4 := BattleGameController.new()
	c4.start_battle(s4, reg, 11)
	c4.submit_command(BattleCommands.EndTurnCommand.new(1))
	c4.submit_command(BattleCommands.EndTurnCommand.new(2))
	assert_true(c4.ctx.is_battle_over)
	assert_eq(c4.ctx.result_reason, "max_rounds_reached")
	assert_eq(c4.ctx.achieved_stars, 0)


func test_after_action_event_locks_march_undo() -> void:
	var pair: Array = _load_10101()
	var reg: DataRegistry = pair[0] as DataRegistry
	var stage: StageDef = (pair[1] as StageDef).duplicate() as StageDef
	var evt := ScenarioEventDef.new()
	evt.event_id = &"evt_lock_undo"
	evt.trigger_round = 1
	evt.trigger_phase = &"AfterAction"
	evt.once = true
	evt.conditions = ["round>=1"]
	evt.actions = [{"type": "AlterTerrain", "hex": Vector2i(1, 1), "terrain": BattleMapState.TerrainType.PLAINS}]
	stage.scripted_events = [evt]
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 17)
	var u105: BattleUnit = ctrl.ctx.get_unit(105)
	var step_hex: Vector2i = u105.hex + Vector2i(1, 0)
	ctrl.ctx.map_state.set_terrain(step_hex, BattleMapState.TerrainType.PLAINS)
	var res: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, step_hex))
	assert_true(bool(res.get("ok", false)))
	assert_false(ctrl.can_undo_last_march(), "GPL-06: AfterAction event firing must lock march undo")
