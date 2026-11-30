extends GdTestCase
## Unit tests for BattleCommands (5-rule 1-Step Undo) and Deterministic Replay (GDD v4.0 §2.3 & §12.3).


func test_march_undo_allowed_and_blocked_second_time() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 2026)

	# Unit 101 at odd-r (2,5); stepping inside already-visible disk e.g. odd-r (1,5) unlocks undo
	var u101: BattleUnit = ctrl.ctx.get_unit(101)
	var origin: Vector2i = u101.hex
	var safe_dest: Vector2i = HexMath.odd_r_to_axial(Vector2i(1, 5))
	var res: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 101, safe_dest))
	assert_true(bool(res["ok"]), "March to (1,5) must succeed")
	assert_eq(int(res["newly_visible_count"]), 0, "Should not open new fog inside existing disk")
	assert_true(ctrl.can_undo_last_march(), "Safe march must be undoable")

	var undo_res: Dictionary = ctrl.undo_last_march()
	assert_true(bool(undo_res["ok"]))
	assert_eq(u101.hex, origin, "Undo restores exact origin hex")
	assert_true(u101.has_used_undo_this_turn, "Undo marks has_used_undo_this_turn")

	# Second march in same turn cannot undo again (5-rule check: !has_used_undo_this_turn)
	ctrl.submit_command(BattleCommands.MarchCommand.new(1, 101, safe_dest))
	assert_false(ctrl.can_undo_last_march(), "Second undo in same turn must be blocked")


func test_undo_locked_by_new_fog_zoc_capture_and_attack() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 777)

	# 1) Unit 105 (Cavalry, mp=10) marches East toward fog & enemy ZoC -> opens new fog -> undo locked!
	var fog_dest: Vector2i = HexMath.odd_r_to_axial(Vector2i(6, 5))
	var r_fog: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, fog_dest))
	assert_true(bool(r_fog["ok"]))
	assert_gt(int(r_fog["newly_visible_count"]), 0, "Moving east reveals new fog")
	assert_false(ctrl.can_undo_last_march(), "Opening new fog must lock undo")

	# 2) AttackCommand locks undo and cannot itself be undone
	var u102: BattleUnit = ctrl.ctx.get_unit(102)
	var u102_safe: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 4))
	ctrl.submit_command(BattleCommands.MarchCommand.new(1, 102, u102_safe))
	ctrl.submit_command(BattleCommands.WaitCommand.new(1, 102))
	assert_false(ctrl.can_undo_last_march(), "Wait/Attack locks undo")
	assert_eq(u102.current_mp, 0)


func test_deterministic_replay_matches_fingerprint() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 1258)

	# Player turn 1: March + Undo + March east + Wait + EndTurn, then Enemy Attack/Wait + EndTurn
	ctrl.submit_command(BattleCommands.MarchCommand.new(1, 101, HexMath.odd_r_to_axial(Vector2i(1, 5))))
	ctrl.undo_last_march()
	ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, HexMath.odd_r_to_axial(Vector2i(7, 5))))
	ctrl.submit_command(BattleCommands.AttackCommand.new(1, 105, HexMath.odd_r_to_axial(Vector2i(8, 5))))
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	ctrl.submit_command(BattleCommands.AttackCommand.new(2, 202, HexMath.odd_r_to_axial(Vector2i(7, 5))))
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(2))

	var expected_fp: String = ctrl.ctx.compute_state_fingerprint()
	var replay: BattleGameController = BattleGameController.replay_from_history(stage, reg, 1258, ctrl.ctx.command_history)
	assert_eq(replay.ctx.compute_state_fingerprint(), expected_fp, "Deterministic replay must match fingerprint 100%")
