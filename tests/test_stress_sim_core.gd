extends GdTestCase
## Stress verification for P3-REL (opt-in --stress): 100 AI-vs-AI matches + 50-turn Replay parity.

const DIFFICULTIES: Array[StringName] = [&"easy", &"normal", &"hard", &"challenge"]


func _strip_arng(fp: String) -> String:
	var kept: PackedStringArray = []
	for token: String in fp.split("|", false):
		if not token.begins_with("arng="):
			kept.append(token)
	return "|".join(kept)


func test_100_ai_vs_ai_matches_complete_without_error() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	assert_true(reg != null and stage != null)

	var planner := AIFactionTurnPlanner.new()
	planner.fast_ai = true
	var completed: int = 0
	var total_commands: int = 0

	for i: int in range(100):
		var ctrl := BattleGameController.new()
		ctrl.start_battle(stage, reg, 3000 + i)
		planner.difficulty = DIFFICULTIES[i % DIFFICULTIES.size()]

		var safety: int = 0
		while not ctrl.ctx.is_battle_over and safety < 40:
			var steps: Array[Dictionary] = planner.run_full_faction_turn(ctrl)
			total_commands += steps.size()
			safety += 1

		assert_true(ctrl.ctx.is_battle_over, "Match %d must terminate cleanly" % i)
		assert_true(not ctrl.ctx.result_reason.is_empty(), "Match %d must record a result_reason" % i)
		completed += 1

	assert_eq(completed, 100, "All 100 AI-vs-AI matches must complete")
	assert_gt(total_commands, 400, "100 AI-vs-AI matches must execute meaningful commands")


func test_50_turn_replay_zero_drift() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var base_stage: StageDef = reg.get_stage(10101)
	var stage: StageDef = base_stage.duplicate() as StageDef
	stage.max_rounds = 55
	stage.victory_conditions = []
	stage.defeat_conditions = []

	# Reinforce both sides each round (rounds 2..27) so both factions stay alive across >= 50 turns.
	var extra_events: Array[ScenarioEventDef] = stage.scripted_events.duplicate()
	for r: int in range(2, 28):
		var ev_p := ScenarioEventDef.new()
		ev_p.event_id = StringName("stress_p_%d" % r)
		ev_p.trigger_round = r
		ev_p.trigger_phase = &"RoundStart"
		ev_p.once = true
		ev_p.actions = [{"type": "SpawnReinforcements", "faction": 1, "troop_id": 40103, "hex": Vector2i(2, 5), "policy": "find_nearest_free_hex"}]
		extra_events.append(ev_p)

		var ev_e := ScenarioEventDef.new()
		ev_e.event_id = StringName("stress_e_%d" % r)
		ev_e.trigger_round = r
		ev_e.trigger_phase = &"RoundStart"
		ev_e.once = true
		ev_e.actions = [{"type": "SpawnReinforcements", "faction": 2, "troop_id": 40903, "hex": Vector2i(9, 4), "policy": "find_nearest_free_hex"}]
		extra_events.append(ev_e)
	stage.scripted_events = extra_events

	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 12580)
	var planner := AIFactionTurnPlanner.new()
	planner.difficulty = &"normal"
	planner.fast_ai = true

	var turns_run: int = 0
	while not ctrl.ctx.is_battle_over and turns_run < 50:
		planner.run_full_faction_turn(ctrl)
		turns_run += 1

	assert_eq(turns_run, 50, "Stress replay battle must run all 50 faction turns")
	assert_gt(ctrl.ctx.command_history.size(), 50, "50 turns must record > 50 commands")

	var live_fp: String = _strip_arng(ctrl.ctx.compute_state_fingerprint())
	var replay_ctrl: BattleGameController = BattleGameController.replay_from_history(stage, reg, 12580, ctrl.ctx.command_history)
	assert_eq(_strip_arng(replay_ctrl.ctx.compute_state_fingerprint()), live_fp, "50-turn replay must match 100% with zero drift")
