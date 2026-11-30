extends GdTestCase
## End-to-end headless AI-vs-AI & deterministic replay parity test for Stage 10101 (Binh Le Nguyen 1258).


func _simulate_10101_battle(seed_val: int, max_rounds_cap: int = 8) -> Dictionary:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, seed_val)

	var planner := AIFactionTurnPlanner.new()
	planner.difficulty = &"normal"
	planner.fast_ai = true

	var turn_steps: int = 0
	var total_commands: int = 0
	while not ctrl.ctx.is_battle_over and ctrl.ctx.current_round <= max_rounds_cap and turn_steps < 30:
		var steps: Array[Dictionary] = planner.run_full_faction_turn(ctrl)
		assert_gt(steps.size(), 0, "AI faction turn must emit at least EndTurnCommand")
		total_commands += steps.size()
		turn_steps += 1

	return {
		"stage": stage,
		"registry": reg,
		"ctrl": ctrl,
		"fingerprint": ctrl.ctx.compute_state_fingerprint(),
		"total_commands": total_commands,
		"round": ctrl.ctx.current_round,
	}


func test_stage_10101_ai_vs_ai_deterministic_and_replay_parity() -> void:
	var run_a: Dictionary = _simulate_10101_battle(1258, 6)
	var run_b: Dictionary = _simulate_10101_battle(1258, 6)

	var ctrl_a: BattleGameController = run_a["ctrl"] as BattleGameController
	var stage: StageDef = run_a["stage"] as StageDef
	var reg: DataRegistry = run_a["registry"] as DataRegistry

	assert_gt(int(run_a["total_commands"]), 12, "Full AI-vs-AI battle must execute multi-unit tactics")
	assert_gt(ctrl_a.ctx.combat_log.size(), 0, "AI factions on 10101 must engage in combat")
	assert_eq(str(run_a["fingerprint"]), str(run_b["fingerprint"]), "Same seed AI-vs-AI runs must match 100%")

	if int(run_a["round"]) >= 4:
		assert_true(ctrl_a.ctx.triggered_event_ids.has(&"evt_10101_forest_ambush"), "Round 4 forest ambush event must trigger during live 10101 sim")

	var replay_ctrl: BattleGameController = BattleGameController.replay_from_history(stage, reg, 1258, ctrl_a.ctx.command_history)
	assert_eq(_strip_arng(replay_ctrl.ctx.compute_state_fingerprint()), _strip_arng(str(run_a["fingerprint"])), "Replay from AI command_history must match live gameplay & combat_rng 100%")


func _strip_arng(fp: String) -> String:
	var kept: PackedStringArray = []
	for token: String in fp.split("|", false):
		if not token.begins_with("arng="):
			kept.append(token)
	return "|".join(kept)
