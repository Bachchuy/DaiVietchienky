extends GdTestCase
## Unit tests for 7-state BattleInputFSM: 1-tap immediate attack (no AimingTarget), Undo, Skill, and InputMap.


func _setup_session_and_fsm() -> Array:
	var sess := BattleSession.new()
	sess.save_dir = "user://saves_test_p4t1_fsm"
	sess.auto_save_on_turn_boundary = false
	sess.fast_ai = true
	track_node(sess)

	var fsm := BattleInputFSM.new()
	fsm.session = sess
	track_node(fsm)
	return [sess, fsm]


func after_each() -> void:
	cleanup_tracked_nodes()


func test_fsm_seven_states_one_tap_attack_and_undo() -> void:
	var pair: Array = _setup_session_and_fsm()
	var sess: BattleSession = pair[0] as BattleSession
	var fsm: BattleInputFSM = pair[1] as BattleInputFSM
	await pump_frames(1)
	assert_true(sess.start_battle(10101, 777))

	var transitions: Array[int] = []
	fsm.state_changed.connect(func(_old_s: BattleInputFSM.State, new_s: BattleInputFSM.State) -> void:
		transitions.append(int(new_s))
	)

	var u102: BattleUnit = sess.get_context().get_unit(102)
	var start_hex: Vector2i = u102.hex
	var undo_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 5))
	var step_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 4))
	sess.get_context().map_state.set_terrain(undo_hex, BattleMapState.TerrainType.PLAINS)
	sess.get_context().map_state.set_terrain(step_hex, BattleMapState.TerrainType.PLAINS)

	# 1. IDLE -> UNIT_SELECTED
	fsm.handle_hex_tap(start_hex)
	assert_eq(fsm.current_state, BattleInputFSM.State.UNIT_SELECTED)
	assert_eq(fsm.selected_unit_id, 102)

	# 2. UNIT_SELECTED -> MOVING -> POST_MOVE_ACTION (inside existing FogDisk so no new fog revealed)
	fsm.handle_hex_tap(undo_hex)
	assert_eq(fsm.current_state, BattleInputFSM.State.POST_MOVE_ACTION)
	assert_eq(u102.hex, undo_hex)

	# 3. 1-Step Undo: POST_MOVE_ACTION -> UNIT_SELECTED
	assert_true(fsm.undo_move(), "Clean march inside explored fog should allow 1-step Undo back to UNIT_SELECTED")
	assert_eq(fsm.current_state, BattleInputFSM.State.UNIT_SELECTED)
	assert_eq(u102.hex, start_hex)

	# 4. Re-march to step_hex, bring visible enemy into melee range, and verify 1-TAP IMMEDIATE ATTACK (no AimingTarget)
	var enemy_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 4))
	var e202: BattleUnit = sess.get_context().get_unit(202)
	e202.hex = enemy_hex
	var e_hp_before: int = e202.cur_hp
	sess.get_context().sync_unit_presence(e202)
	sess.get_context().map_state.recompute_fog(1)

	fsm.handle_hex_tap(step_hex)
	assert_eq(fsm.current_state, BattleInputFSM.State.POST_MOVE_ACTION)
	assert_true(fsm.attack_hexes.has(enemy_hex), "Enemy in red zone must highlight immediately in POST_MOVE_ACTION")

	fsm.handle_hex_tap(enemy_hex)
	assert_eq(fsm.current_state, BattleInputFSM.State.IDLE, "1-tap on enemy must attack immediately and return to IDLE")
	assert_true(e202.cur_hp < e_hp_before, "1-tap attack must deal immediate damage without AimingTarget")
	assert_true(u102.has_acted)

	# 5. Skill targeting path on general u101 (SKILL_TARGETING -> EXECUTE_SKILL -> IDLE)
	var u101: BattleUnit = sess.get_context().get_unit(101)
	fsm.handle_hex_tap(u101.hex)
	assert_eq(fsm.current_state, BattleInputFSM.State.UNIT_SELECTED)
	assert_true(fsm.trigger_skill_targeting())
	assert_eq(fsm.current_state, BattleInputFSM.State.SKILL_TARGETING)
	fsm.handle_hex_tap(u101.hex)
	assert_eq(fsm.current_state, BattleInputFSM.State.IDLE)
	assert_true(u101.has_acted)

	# Verify all 7 states visited in state_changed signal history
	for st: int in [
		BattleInputFSM.State.UNIT_SELECTED,
		BattleInputFSM.State.MOVING,
		BattleInputFSM.State.POST_MOVE_ACTION,
		BattleInputFSM.State.ATTACKING,
		BattleInputFSM.State.SKILL_TARGETING,
		BattleInputFSM.State.EXECUTE_SKILL,
		BattleInputFSM.State.IDLE,
	]:
		assert_true(transitions.has(st), "Must visit FSM state %d" % st)


func test_fsm_input_map_actions_wait_cancel_and_hidden_enemy_inspect() -> void:
	var pair: Array = _setup_session_and_fsm()
	var sess: BattleSession = pair[0] as BattleSession
	var fsm: BattleInputFSM = pair[1] as BattleInputFSM
	await pump_frames(1)
	assert_true(sess.start_battle(10101, 888))

	# Hidden enemy in forest must inspect as unit == null (no Fog leak)
	var u207: BattleUnit = sess.get_context().get_unit(207)
	var inspected: Array[Dictionary] = []
	fsm.hex_inspected.connect(func(info: Dictionary) -> void: inspected.append(info))
	fsm.handle_hex_tap(u207.hex)
	assert_eq(inspected[0].get("unit", null), null, "Fogged enemy must not be exposed on hex_inspected")

	# battle_next_unit InputMap action selects first ready unit
	_push_action(fsm, &"battle_next_unit")
	await pump_frames(1)
	assert_eq(fsm.current_state, BattleInputFSM.State.UNIT_SELECTED)
	var first_sel: int = fsm.selected_unit_id
	assert_gt(first_sel, 0)

	# battle_cancel in IDLE emits modal_cancel_requested after deselecting
	var cancel_modals: Array[int] = [0]
	fsm.modal_cancel_requested.connect(func() -> void: cancel_modals[0] += 1)
	_push_action(fsm, &"battle_cancel")
	await pump_frames(1)
	assert_eq(fsm.current_state, BattleInputFSM.State.IDLE)
	_push_action(fsm, &"battle_cancel")
	await pump_frames(1)
	assert_eq(cancel_modals[0], 1, "battle_cancel from IDLE must request pause/cancel modal")

	# Select next unit and trigger battle_wait InputMap action
	_push_action(fsm, &"battle_next_unit")
	await pump_frames(1)
	var wait_uid: int = fsm.selected_unit_id
	_push_action(fsm, &"battle_wait")
	await pump_frames(1)
	assert_eq(fsm.current_state, BattleInputFSM.State.IDLE)
	assert_true(sess.get_context().get_unit(wait_uid).has_acted)

	# battle_fast_ai toggles fast_ai cleanly via InputMap
	var before_fast: bool = sess.fast_ai
	_push_action(fsm, &"battle_fast_ai")
	await pump_frames(1)
	assert_eq(sess.fast_ai, not before_fast)


func _push_action(fsm: BattleInputFSM, action_name: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	fsm.get_viewport().push_input(ev)
	var rel := InputEventAction.new()
	rel.action = action_name
	rel.pressed = false
	fsm.get_viewport().push_input(rel)
