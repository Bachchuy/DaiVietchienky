extends GdTestCase
## Opt-in AI-vs-AI balance probe across all tran_* campaign stages (--suite=stress_campaign or --stress).

const SEEDS: Array[int] = [1258, 2258, 3258]


func test_tran_campaign_ai_vs_ai_balance_report() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg, "DataRegistry must load")
	if reg == null:
		return

	var stages: Array[StageDef] = []
	for st: StageDef in reg.stages:
		if st != null and str(st.campaign_id).begins_with("tran_"):
			stages.append(st)
	stages.sort_custom(func(a: StageDef, b: StageDef) -> bool: return a.stage_id < b.stage_id)
	assert_gt(stages.size(), 0, "Must discover at least one tran_* stage")

	var planner := AIFactionTurnPlanner.new()
	planner.fast_ai = true
	planner.difficulty = &"normal"

	for st: StageDef in stages:
		for seed_val: int in SEEDS:
			var ctrl := BattleGameController.new()
			ctrl.start_battle(st, reg, seed_val)
			var safety: int = 0
			while not ctrl.ctx.is_battle_over and safety < 50:
				planner.run_full_faction_turn(ctrl)
				safety += 1
			assert_true(ctrl.ctx.is_battle_over, "Stage %d (seed %d) must terminate within 50 AI turns" % [st.stage_id, seed_val])
			assert_false(ctrl.ctx.result_reason.is_empty(), "Stage %d (seed %d) must set result_reason" % [st.stage_id, seed_val])
			print("BALANCE | stage=%d | seed=%d | winner=F%d | rounds=%d/%d | reason=%s" % [
				st.stage_id, seed_val, ctrl.ctx.winner_faction_id, ctrl.ctx.current_round, st.max_rounds, ctrl.ctx.result_reason
			])
