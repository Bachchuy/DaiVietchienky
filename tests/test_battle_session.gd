extends GdTestCase
## Unit tests for Tier-3 BattleSession: typed signals, paced/fast_ai AI queue, camera lock, and Save/Load.

const TEST_SAVE_DIR := "user://saves_test_p4t1"


func _clean_save_dir() -> void:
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
	_clean_save_dir()


func after_each() -> void:
	_clean_save_dir()
	cleanup_tracked_nodes()


func _make_session() -> BattleSession:
	var sess := BattleSession.new()
	sess.save_dir = TEST_SAVE_DIR
	sess.auto_save_on_turn_boundary = false
	track_node(sess)
	return sess


func test_battle_session_signals_paced_ai_and_camera_lock() -> void:
	var sess: BattleSession = _make_session()
	sess.fast_ai = false
	await pump_frames(1)

	var started_count: Array[int] = [0]
	var ai_steps: Array[StringName] = []
	var lock_history: Array[bool] = []
	var turn_events: Array[Dictionary] = []

	sess.battle_started.connect(func(_s: StageDef, _c: BattleContext) -> void: started_count[0] += 1)
	sess.ai_step_executed.connect(func(cmd_type: StringName, _hex: Vector2i, _res: Dictionary) -> void: ai_steps.append(cmd_type))
	sess.camera_lock_changed.connect(func(locked: bool) -> void: lock_history.append(locked))
	sess.faction_turn_started.connect(func(r: int, fid: int, is_p: bool) -> void: turn_events.append({"r": r, "fid": fid, "is_p": is_p}))

	assert_true(sess.start_battle(10101, 1258))
	assert_eq(started_count[0], 1)
	assert_true(sess.is_player_turn())
	assert_false(sess.is_ai_busy())

	# End player turn -> triggers AI faction turn with paced timer & camera_lock = true
	var end_res: Dictionary = sess.submit_command(BattleCommands.EndTurnCommand.new(1))
	assert_true(bool(end_res["ok"]))
	assert_true(sess.is_ai_busy(), "AI turn must start automatically after player EndTurn")
	assert_true(lock_history.has(true), "Slow/paced AI must emit camera_lock_changed(true)")

	# Advance AI queue in 0.25s increments until AI finishes and returns control to Round 2 player
	var guard: int = 0
	while sess.is_ai_busy() and guard < 120:
		sess.advance_ai_queue(0.25)
		guard += 1

	assert_false(sess.is_ai_busy())
	assert_true(sess.is_player_turn())
	assert_eq(sess.get_context().current_round, 2)
	assert_gt(ai_steps.size(), 1)
	assert_eq(ai_steps[ai_steps.size() - 1], &"end_turn")
	assert_eq(lock_history[lock_history.size() - 1], false, "Camera lock must release when AI turn ends")
	assert_gt(turn_events.size(), 2)


func test_battle_session_fast_ai_and_save_reload() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var sess: BattleSession = _make_session()
	sess.fast_ai = true
	sess.auto_save_on_turn_boundary = true
	await pump_frames(1)

	assert_true(sess.start_battle(10101, 404, reg))
	sess.submit_command(BattleCommands.WaitCommand.new(1, 105))
	sess.submit_command(BattleCommands.EndTurnCommand.new(1))

	# With fast_ai = true, entire AI turn drains immediately in the same submit_command call
	assert_false(sess.is_ai_busy(), "fast_ai must complete AI queue synchronously")
	assert_true(sess.is_player_turn())
	assert_eq(sess.get_context().current_round, 2)

	var expected_fp: String = sess.get_context().compute_state_fingerprint()
	var reloaded := BattleSession.new()
	reloaded.save_dir = TEST_SAVE_DIR
	track_node(reloaded)
	await pump_frames(1)

	assert_true(reloaded.load_saved_battle(reg), "Turn-boundary autosave must reload cleanly via BattleSession")
	assert_eq(reloaded.get_context().compute_state_fingerprint(), expected_fp)
