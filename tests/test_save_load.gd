extends GdTestCase
## Unit tests for BattleSaveManager: 2-tier JSON persistence, 100% fingerprint match, and Dual-Backup .bak recovery.

const TEST_SAVE_DIR := "user://saves_test_p2t2"


func _clean_test_dir() -> void:
	var dir: DirAccess = DirAccess.open(TEST_SAVE_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir():
			dir.remove(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(TEST_SAVE_DIR)


func before_each() -> void:
	_clean_test_dir()


func after_each() -> void:
	_clean_test_dir()
	cleanup_tracked_nodes()


func test_battle_session_round_trip_matches_fingerprint_and_rng() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 8888)

	# Advance state: march, attack (damage + exp + building damage), end turn
	ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, HexMath.odd_r_to_axial(Vector2i(7, 5))))
	ctrl.submit_command(BattleCommands.AttackCommand.new(1, 105, HexMath.odd_r_to_axial(Vector2i(8, 5))))
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	# Force stack shrink, modifier parity fields, & building damage for thorough serialization check
	var u101: BattleUnit = ctrl.ctx.get_unit(101)
	u101.apply_damage(180)
	u101.tech_attack = 4
	u101.flat_attack = 3
	u101.exp_mult = 1.25
	ctrl.ctx.map_state.get_facility_by_id(&"fort_binh_le").apply_building_damage(45)

	var expected_fp: String = ctrl.ctx.compute_state_fingerprint()
	var mgr := BattleSaveManager.new(TEST_SAVE_DIR)
	assert_false(BattleSaveManager.has_battle_save(TEST_SAVE_DIR))
	assert_true(mgr.save_battle_session(ctrl.ctx), "Must save battle_session.json")
	assert_true(BattleSaveManager.has_battle_save(TEST_SAVE_DIR))

	var loaded_ctx := BattleContext.new()
	assert_true(mgr.load_battle_session(loaded_ctx, reg), "Must load battle_session.json")
	assert_eq(loaded_ctx.compute_state_fingerprint(), expected_fp, "Loaded BattleContext must match fingerprint 100%")
	var loaded_u101: BattleUnit = loaded_ctx.get_unit(101)
	assert_eq(loaded_u101.max_stacks, u101.max_stacks, "ARC-06: max_stacks must persist across save/load")
	assert_eq(loaded_u101.tech_attack, 4, "ARC-06: tech_attack must persist across save/load")
	assert_eq(loaded_u101.flat_attack, 3, "ARC-06: flat_attack must persist across save/load")
	assert_true(is_equal_approx(loaded_u101.exp_mult, 1.25), "ARC-06: exp_mult must persist across save/load")

	# Subsequent RNG draws must match bit-for-bit
	for _i: int in range(5):
		assert_eq(loaded_ctx.combat_rng.randi_range(1, 1000), ctrl.ctx.combat_rng.randi_range(1, 1000))


func test_dual_backup_recovers_corrupted_profile_and_session() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var mgr := BattleSaveManager.new(TEST_SAVE_DIR)

	# Profile: write v1 -> overwrite v2 (creates v1 .bak), then corrupt main file
	assert_true(mgr.save_player_profile({"version": 400, "stars": 2, "cleared": [10101]}))
	assert_true(mgr.save_player_profile({"version": 400, "stars": 3, "cleared": [10101]}))
	var prof_path: String = TEST_SAVE_DIR.path_join("player_profile.json")
	var f_prof: FileAccess = FileAccess.open(prof_path, FileAccess.WRITE)
	f_prof.store_string("{CORRUPTED_JSON")
	f_prof.close()

	var recovered_prof: Dictionary = mgr.load_player_profile()
	assert_eq(int(recovered_prof.get("stars", 0)), 2, "Corrupted profile must fall back to .bak")

	# Battle session: save twice to create .bak, then corrupt main file
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 4321)
	assert_true(mgr.save_battle_session(ctrl.ctx))
	var fp_bak: String = ctrl.ctx.compute_state_fingerprint()
	ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))
	assert_true(mgr.save_battle_session(ctrl.ctx))

	var sess_path: String = TEST_SAVE_DIR.path_join("battle_session.json")
	var f_sess: FileAccess = FileAccess.open(sess_path, FileAccess.WRITE)
	f_sess.store_string("NOT_JSON_AT_ALL")
	f_sess.close()

	var recovered_ctx := BattleContext.new()
	assert_true(mgr.load_battle_session(recovered_ctx, reg), "Corrupted battle_session.json must recover from .bak")
	assert_eq(recovered_ctx.compute_state_fingerprint(), fp_bak)
