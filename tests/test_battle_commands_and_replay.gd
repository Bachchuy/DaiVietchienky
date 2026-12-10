extends GdTestCase
## Unit tests for BattleCommands (5-rule 1-Step Undo) and Deterministic Replay (GDD v4.0 §2.3 & §12.3).


func test_march_undo_allowed_and_blocked_second_time() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 2026)

	# Unit 101 at odd-r (7,10); stepping inside already-visible disk e.g. odd-r (6,10) unlocks undo
	var u101: BattleUnit = ctrl.ctx.get_unit(101)
	var origin: Vector2i = u101.hex
	var safe_dest: Vector2i = HexMath.odd_r_to_axial(Vector2i(6, 10))
	ctrl.ctx.map_state.set_terrain(safe_dest, BattleMapState.TerrainType.PLAINS)
	var res: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 101, safe_dest))
	assert_true(bool(res["ok"]), "March to (6,10) must succeed")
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

	# 0) Exploring empty fog without spotting new enemies MUST STILL allow 1-Step Undo
	var empty_fog_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(12, 9))
	ctrl.ctx.map_state.set_terrain(empty_fog_hex, BattleMapState.TerrainType.PLAINS)
	var r_empty_fog: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 111, empty_fog_hex))
	assert_true(bool(r_empty_fog["ok"]))
	assert_gt(int(r_empty_fog["newly_visible_count"]), 0, "Moving SE reveals new empty fog")
	assert_false(bool(r_empty_fog["revealed_new_enemy"]), "No new enemy in SE fog")
	assert_true(ctrl.can_undo_last_march(), "Exploring empty fog without spotting new enemies must still allow Undo")
	assert_true(bool(ctrl.undo_last_march()["ok"]))

	# 1) Stepping onto river stops on water (embarked, MP=0) and blocks same-turn crossing to North bank
	var u103: BattleUnit = ctrl.ctx.get_unit(103)
	assert_false(u103.is_embarked)
	var river_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 5))
	var r_river: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 103, river_hex))
	assert_true(bool(r_river["ok"]), "Land unit can wade into SHALLOW_RIVER")
	assert_true(u103.is_embarked, "Stepping into river must embark land unit onto standard transport boat")
	assert_eq(u103.current_mp, 0, "River impedance must consume remaining MP on entry")
	assert_true(bool(ctrl.undo_last_march()["ok"]), "Undoing safe river entry must succeed and disembark back to land")
	assert_false(u103.is_embarked)

	var north_bank: Vector2i = HexMath.odd_r_to_axial(Vector2i(7, 3))
	var r_cross_1turn: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, north_bank))
	assert_false(bool(r_cross_1turn["ok"]), "Cannot leap straight across 2-hex river in a single turn")
	assert_true(bool(ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, HexMath.odd_r_to_axial(Vector2i(7, 5))))["ok"]))
	var u105: BattleUnit = ctrl.ctx.get_unit(105)
	assert_true(u105.is_embarked and u105.current_mp == 0)

	# Turn 2: u105 sails across 2-hex-wide river (7,5) -> (7,4), still embarked, cannot land on (7,3) yet
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(2))
	var r_premature_land: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, north_bank))
	assert_false(bool(r_premature_land["ok"]), "Cannot sail to far water hex and disembark onto North bank in same turn")
	assert_true(bool(ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, HexMath.odd_r_to_axial(Vector2i(7, 4))))["ok"]))
	assert_true(u105.is_embarked)

	# Turn 3: u105 staged at (7,4) disembarks onto North bank (7,3) -> spots Mongol -> locks undo!
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(2))
	var r_fog: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, north_bank))
	assert_true(bool(r_fog["ok"]), "Staged next to opposite shore, embarked unit can land onto North bank")
	assert_false(u105.is_embarked, "Landing onto North bank must disembark back to infantry")
	assert_eq(u105.current_mp, 0, "Disembarking must stop movement at landed shore hex")
	assert_gt(int(r_fog["newly_visible_count"]), 0, "Moving north across river reveals new fog")
	assert_true(bool(r_fog["revealed_new_enemy"]), "Moving north spots previously hidden Mongol units")
	assert_false(ctrl.can_undo_last_march(), "Spotting new enemies in fog must lock undo")

	# 2) AttackCommand/WaitCommand locks undo and cannot itself be undone
	var u102: BattleUnit = ctrl.ctx.get_unit(102)
	var u102_safe: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 8))
	ctrl.ctx.map_state.set_terrain(u102_safe, BattleMapState.TerrainType.PLAINS)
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
