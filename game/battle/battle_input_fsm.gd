class_name BattleInputFSM
extends Node
## 7-state closed tactical input FSM with 1-tap immediate attack (no AimingTarget, DEC-026) and InputMap support.

enum State {
	IDLE,
	UNIT_SELECTED,
	MOVING,
	POST_MOVE_ACTION,
	ATTACKING,
	SKILL_TARGETING,
	EXECUTE_SKILL,
}

signal state_changed(old_state: State, new_state: State)
signal selection_changed(unit_id: int, state: State)
signal highlights_changed(move_hexes: Array[Vector2i], attack_hexes: Array[Vector2i], skill_hexes: Array[Vector2i], selected_hex: Vector2i)
signal hex_inspected(info: Dictionary)
signal facility_recruit_requested(hex: Vector2i)
signal modal_cancel_requested()

@export var session: BattleSession = null

var current_state: State = State.IDLE
var selected_unit_id: int = -1
var inspected_hex: Vector2i = Vector2i(-999, -999)
var move_hexes: Array[Vector2i] = []
var attack_hexes: Array[Vector2i] = []
var skill_hexes: Array[Vector2i] = []


func _ready() -> void:
	if session != null:
		bind_session(session)


func bind_session(p_session: BattleSession) -> void:
	if session != null:
		if session.battle_started.is_connected(_on_battle_started):
			session.battle_started.disconnect(_on_battle_started)
		if session.faction_turn_started.is_connected(_on_faction_turn_started):
			session.faction_turn_started.disconnect(_on_faction_turn_started)
		if session.battle_ended.is_connected(_on_battle_ended):
			session.battle_ended.disconnect(_on_battle_ended)
	session = p_session
	if session != null:
		if not session.battle_started.is_connected(_on_battle_started):
			session.battle_started.connect(_on_battle_started)
		if not session.faction_turn_started.is_connected(_on_faction_turn_started):
			session.faction_turn_started.connect(_on_faction_turn_started)
		if not session.battle_ended.is_connected(_on_battle_ended):
			session.battle_ended.connect(_on_battle_ended)


func _unhandled_input(event: InputEvent) -> void:
	if event == null or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed("battle_fast_ai") and session != null:
		session.toggle_fast_ai()
		_mark_input_handled()
		return
	if event.is_action_pressed("battle_cancel"):
		handle_cancel()
		_mark_input_handled()
		return
	if not _can_accept_player_commands():
		return
	if event.is_action_pressed("battle_undo"):
		undo_move()
		_mark_input_handled()
	elif event.is_action_pressed("battle_wait"):
		wait_selected()
		_mark_input_handled()
	elif event.is_action_pressed("battle_end_turn"):
		end_player_turn()
		_mark_input_handled()
	elif event.is_action_pressed("battle_next_unit"):
		select_next_ready_unit()
		_mark_input_handled()
	elif event.is_action_pressed("battle_confirm"):
		if current_state == State.SKILL_TARGETING and not skill_hexes.is_empty():
			handle_hex_tap(skill_hexes[0], false)
			_mark_input_handled()


func _mark_input_handled() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func handle_hex_tap(hex: Vector2i, right_click: bool = false) -> void:
	if right_click:
		handle_cancel()
		return
	if session == null or session.get_context() == null:
		return

	var ctx: BattleContext = session.get_context()
	var player_fid: int = session.get_player_faction_id()
	var inspect_info: Dictionary = BattleInputRules.inspect_hex(ctx, hex, player_fid)
	inspected_hex = hex

	if not _can_accept_player_commands():
		hex_inspected.emit(inspect_info)
		return

	match current_state:
		State.IDLE:
			var u: BattleUnit = inspect_info.get("unit", null) as BattleUnit
			if BattleInputRules.is_unit_selectable(ctx, u, player_fid):
				_enter_unit_state(u)
				hex_inspected.emit(inspect_info)
			elif _is_manageable_friendly_facility(ctx, inspect_info, player_fid):
				hex_inspected.emit(inspect_info)
				facility_recruit_requested.emit(hex)
			else:
				_focus_inspected_hex(inspect_info, hex)

		State.UNIT_SELECTED:
			if attack_hexes.has(hex):
				_execute_attack(hex)
				return
			if move_hexes.has(hex):
				_execute_march(hex)
				return
			var u: BattleUnit = inspect_info.get("unit", null) as BattleUnit
			if u != null and u.unit_id == selected_unit_id and _is_manageable_friendly_facility(ctx, inspect_info, player_fid):
				reset_to_idle()
				hex_inspected.emit(inspect_info)
				facility_recruit_requested.emit(hex)
				return
			if BattleInputRules.is_unit_selectable(ctx, u, player_fid) and u.unit_id != selected_unit_id:
				_enter_unit_state(u)
				hex_inspected.emit(inspect_info)
			else:
				reset_to_idle()
				if _is_manageable_friendly_facility(ctx, inspect_info, player_fid):
					hex_inspected.emit(inspect_info)
					facility_recruit_requested.emit(hex)
				else:
					_focus_inspected_hex(inspect_info, hex)

		State.POST_MOVE_ACTION:
			if attack_hexes.has(hex):
				_execute_attack(hex)
				return
			var u: BattleUnit = inspect_info.get("unit", null) as BattleUnit
			if u != null and u.unit_id == selected_unit_id:
				hex_inspected.emit(inspect_info)
				return
			if BattleInputRules.is_unit_selectable(ctx, u, player_fid):
				_enter_unit_state(u)
				hex_inspected.emit(inspect_info)
			else:
				reset_to_idle()
				_focus_inspected_hex(inspect_info, hex)

		State.SKILL_TARGETING:
			if skill_hexes.has(hex):
				_execute_skill(hex)
				return
			var sel: BattleUnit = _get_selected_unit()
			if sel != null and sel.has_moved:
				_set_state(State.POST_MOVE_ACTION)
				_refresh_highlights(sel)
			elif sel != null:
				_set_state(State.UNIT_SELECTED)
				_refresh_highlights(sel)
			else:
				reset_to_idle()


func handle_cancel() -> void:
	match current_state:
		State.SKILL_TARGETING:
			var sel: BattleUnit = _get_selected_unit()
			if sel != null and sel.has_moved:
				_set_state(State.POST_MOVE_ACTION)
				_refresh_highlights(sel)
			elif sel != null:
				_set_state(State.UNIT_SELECTED)
				_refresh_highlights(sel)
			else:
				reset_to_idle()
		State.UNIT_SELECTED, State.POST_MOVE_ACTION:
			reset_to_idle()
		State.IDLE:
			modal_cancel_requested.emit()


func trigger_skill_targeting() -> bool:
	if not _can_accept_player_commands():
		return false
	if current_state == State.SKILL_TARGETING and skill_hexes.size() == 1:
		_execute_skill(skill_hexes[0])
		return true
	var sel: BattleUnit = _get_selected_unit()
	if sel == null:
		return false
	var ctx: BattleContext = session.get_context()
	var targets: Array[Vector2i] = BattleInputRules.compute_skill_target_hexes(ctx, sel)
	if targets.is_empty():
		return false
	move_hexes.clear()
	attack_hexes.clear()
	skill_hexes = targets
	_set_state(State.SKILL_TARGETING)
	selection_changed.emit(selected_unit_id, current_state)
	highlights_changed.emit(move_hexes, attack_hexes, skill_hexes, sel.hex)
	return true


func undo_move() -> bool:
	if not _can_accept_player_commands():
		return false
	if current_state != State.POST_MOVE_ACTION and current_state != State.IDLE:
		return false
	if not session.can_undo_last_march():
		return false
	var res: Dictionary = session.undo_last_march()
	if not bool(res.get("ok", false)):
		return false
	var restored_uid: int = int(res.get("unit_id", selected_unit_id))
	var sel: BattleUnit = session.get_context().get_unit(restored_uid) if session.get_context() != null else null
	if sel == null or not sel.is_alive():
		reset_to_idle()
		return true
	_enter_unit_state(sel)
	hex_inspected.emit(BattleInputRules.inspect_hex(session.get_context(), sel.hex, session.get_player_faction_id()))
	return true


func wait_selected() -> bool:
	if not _can_accept_player_commands():
		return false
	if current_state != State.UNIT_SELECTED and current_state != State.POST_MOVE_ACTION:
		return false
	var sel: BattleUnit = _get_selected_unit()
	if sel == null:
		reset_to_idle()
		return false
	var res: Dictionary = session.submit_command(BattleCommands.WaitCommand.new(session.get_player_faction_id(), sel.unit_id))
	reset_to_idle()
	return bool(res.get("ok", false))


func end_player_turn() -> bool:
	if not _can_accept_player_commands():
		return false
	reset_to_idle()
	var res: Dictionary = session.submit_command(BattleCommands.EndTurnCommand.new(session.get_player_faction_id()))
	return bool(res.get("ok", false))


func select_next_ready_unit() -> bool:
	if not _can_accept_player_commands():
		return false
	var next_u: BattleUnit = session.get_next_ready_player_unit(selected_unit_id)
	if next_u == null:
		return false
	_enter_unit_state(next_u)
	hex_inspected.emit(BattleInputRules.inspect_hex(session.get_context(), next_u.hex, session.get_player_faction_id()))
	return true


func reset_to_idle() -> void:
	selected_unit_id = -1
	move_hexes.clear()
	attack_hexes.clear()
	skill_hexes.clear()
	_set_state(State.IDLE)
	selection_changed.emit(-1, current_state)
	highlights_changed.emit(move_hexes, attack_hexes, skill_hexes, Vector2i(-999, -999))


func _focus_inspected_hex(inspect_info: Dictionary, hex: Vector2i) -> void:
	hex_inspected.emit(inspect_info)
	if bool(inspect_info.get("valid", false)):
		highlights_changed.emit(move_hexes, attack_hexes, skill_hexes, hex)


func _can_accept_player_commands() -> bool:
	return session != null and session.is_player_turn() and not session.is_ai_busy() and not session.is_battle_over()


func _get_selected_unit() -> BattleUnit:
	if session == null or session.get_context() == null or selected_unit_id < 0:
		return null
	var u: BattleUnit = session.get_context().get_unit(selected_unit_id)
	if u == null or not u.is_alive():
		return null
	return u


func _enter_unit_state(unit: BattleUnit) -> void:
	selected_unit_id = unit.unit_id
	if unit.has_moved:
		_set_state(State.POST_MOVE_ACTION)
	else:
		_set_state(State.UNIT_SELECTED)
	_refresh_highlights(unit)


func _refresh_highlights(unit: BattleUnit) -> void:
	var ctx: BattleContext = session.get_context()
	if unit.has_moved or current_state != State.UNIT_SELECTED:
		move_hexes.clear()
	else:
		move_hexes = BattleInputRules.compute_reachable_hexes(ctx, unit)
	attack_hexes = BattleInputRules.compute_attackable_hexes(ctx, unit)
	skill_hexes.clear()
	selection_changed.emit(selected_unit_id, current_state)
	highlights_changed.emit(move_hexes, attack_hexes, skill_hexes, unit.hex)


func _execute_march(dest_hex: Vector2i) -> void:
	var sel: BattleUnit = _get_selected_unit()
	if sel == null:
		reset_to_idle()
		return
	_set_state(State.MOVING)
	var cmd := BattleCommands.MarchCommand.new(session.get_player_faction_id(), sel.unit_id, dest_hex)
	var res: Dictionary = session.submit_command(cmd)
	if not bool(res.get("ok", false)) or session.is_battle_over() or not sel.is_alive():
		reset_to_idle()
		return
	var post_attacks: Array[Vector2i] = BattleInputRules.compute_attackable_hexes(session.get_context(), sel)
	var post_skills: Array[Vector2i] = BattleInputRules.compute_skill_target_hexes(session.get_context(), sel)
	var captured_fac: bool = bool(res.get("captured_facility", false))
	var can_rob_after_move: bool = BattleTechAndTactics.find_first_robbable_hex(session.get_context(), session.get_player_faction_id(), sel) != Vector2i(-999, -999)
	if (captured_fac and not can_rob_after_move) or (not can_rob_after_move and post_attacks.is_empty() and post_skills.is_empty()):
		session.submit_command(BattleCommands.WaitCommand.new(session.get_player_faction_id(), sel.unit_id, not captured_fac))
		reset_to_idle()
		return
	_set_state(State.POST_MOVE_ACTION)
	_refresh_highlights(sel)
	hex_inspected.emit(BattleInputRules.inspect_hex(session.get_context(), sel.hex, session.get_player_faction_id()))


func _is_manageable_friendly_facility(ctx: BattleContext, inspect_info: Dictionary, player_fid: int) -> bool:
	if ctx == null or not ctx.enable_economy:
		return false
	var fac: BattleMapState.FacilityInstance = inspect_info.get("facility", null) as BattleMapState.FacilityInstance
	return fac != null and fac.owner_faction_id == player_fid and (fac.is_military or fac.facility_type == &"Market")


func _execute_attack(target_hex: Vector2i) -> void:
	var sel: BattleUnit = _get_selected_unit()
	if sel == null:
		reset_to_idle()
		return
	_set_state(State.ATTACKING)
	var cmd := BattleCommands.AttackCommand.new(session.get_player_faction_id(), sel.unit_id, target_hex)
	session.submit_command(cmd)
	reset_to_idle()


func _execute_skill(target_hex: Vector2i) -> void:
	var sel: BattleUnit = _get_selected_unit()
	if sel == null:
		reset_to_idle()
		return
	_set_state(State.EXECUTE_SKILL)
	var cmd := BattleCommands.CastSkillCommand.new(session.get_player_faction_id(), sel.unit_id, target_hex)
	session.submit_command(cmd)
	reset_to_idle()


func _set_state(new_state: State) -> void:
	if current_state == new_state:
		return
	var old_state: State = current_state
	current_state = new_state
	state_changed.emit(old_state, new_state)


func _on_battle_started(_stage: StageDef, _ctx: BattleContext) -> void:
	reset_to_idle()


func _on_faction_turn_started(_round: int, _fid: int, is_player: bool) -> void:
	if not is_player:
		reset_to_idle()


func _on_battle_ended(_winner: int, _reason: String, _stars: int) -> void:
	reset_to_idle()
