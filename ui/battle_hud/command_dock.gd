class_name CommandDock
extends Control
## Map-first Bottom Floating Dock: Briefing bottom-left, Context tray bottom-center, Royal End Turn Seal bottom-right.

signal inspect_pressed()
signal assign_general_pressed()
signal city_pressed()
signal reinforce_pressed()
signal plunder_pressed()
signal tactic_pressed()
signal briefing_pressed()
signal skill_pressed()
signal undo_pressed()
signal wait_pressed()
signal next_unit_pressed()
signal end_turn_pressed()

@onready var briefing_button: Button = $BriefingButton
@onready var city_button: Button = $CenterTray/CenterRow/CityButton
@onready var reinforce_button: Button = $CenterTray/CenterRow/ReinforceButton
@onready var plunder_button: Button = $CenterTray/CenterRow/PlunderButton
@onready var tactic_button: Button = $CenterTray/CenterRow/TacticButton
@onready var assign_general_button: Button = $CenterTray/CenterRow/AssignGeneralButton
@onready var inspect_button: Button = $CenterTray/CenterRow/InspectButton
@onready var skill_button: Button = $CenterTray/CenterRow/SkillButton
@onready var undo_button: Button = $CenterTray/CenterRow/UndoButton
@onready var wait_button: Button = $CenterTray/CenterRow/WaitButton
@onready var next_button: Button = $CenterTray/CenterRow/NextUnitButton
@onready var end_turn_button: Button = $EndTurnButton


func _ready() -> void:
	_bind_btn(briefing_button, &"scroll", 24, func() -> void: briefing_pressed.emit())
	_bind_btn(assign_general_button, &"general", 24, func() -> void: assign_general_pressed.emit(), true, false)
	_bind_btn(inspect_button, &"info", 24, func() -> void: inspect_pressed.emit(), true)
	_bind_btn(city_button, &"city", 18, func() -> void: city_pressed.emit(), false, false)
	_bind_btn(reinforce_button, &"reinforce", 18, func() -> void: reinforce_pressed.emit(), false, false)
	_bind_btn(plunder_button, &"plunder", 18, func() -> void: plunder_pressed.emit(), false, false)
	_bind_btn(tactic_button, &"tactic", 18, func() -> void: tactic_pressed.emit(), false, false)
	_bind_btn(skill_button, &"skill", 18, func() -> void: skill_pressed.emit())
	_bind_btn(undo_button, &"undo", 18, func() -> void: undo_pressed.emit())
	_bind_btn(wait_button, &"wait", 18, func() -> void: wait_pressed.emit())
	_bind_btn(next_button, &"next_unit", 18, func() -> void: next_unit_pressed.emit())
	_bind_btn(end_turn_button, &"end_turn", 22, func() -> void: end_turn_pressed.emit())


func _bind_btn(btn: Button, icon_key: StringName, icon_w: int, cb: Callable, start_disabled: bool = false, start_visible: bool = true) -> void:
	if btn == null:
		return
	btn.focus_mode = Control.FOCUS_NONE
	UiIcons.set_button_icon(btn, icon_key, icon_w)
	UiMotion.bind_button_feedback(btn)
	btn.disabled = start_disabled
	btn.visible = start_visible
	btn.pressed.connect(func() -> void:
		AudioService.play_ui_click()
		cb.call()
	)


func set_can_inspect(can_inspect: bool) -> void:
	if inspect_button != null:
		inspect_button.disabled = not can_inspect


func sync_state(session: BattleSession, fsm: BattleInputFSM, has_inspected_target: bool = false) -> void:
	var can_act: bool = session != null and session.is_player_turn() and not session.is_ai_busy() and not session.is_battle_over()
	var sel_u: BattleUnit = null
	if can_act and fsm != null and fsm.selected_unit_id >= 0 and session.get_context() != null:
		sel_u = session.get_context().get_unit(fsm.selected_unit_id)

	if inspect_button != null:
		inspect_button.disabled = (not has_inspected_target) and (sel_u == null)
	if assign_general_button != null:
		var show_assign: bool = can_act and sel_u != null and sel_u.is_alive() and sel_u.faction_id == session.get_player_faction_id()
		assign_general_button.visible = show_assign
		assign_general_button.disabled = not (show_assign and sel_u.general_def == null)
		if show_assign and sel_u.general_def != null:
			assign_general_button.tooltip_text = "Đang được chỉ huy bởi %s" % sel_u.general_def.display_name
		else:
			assign_general_button.tooltip_text = "Chỉ định Danh tướng lãnh đạo"
	var ctx: BattleContext = session.get_context() if session != null else null
	var sel_fac: BattleMapState.FacilityInstance = (ctx.map_state.get_facility_at(sel_u.hex) if (ctx != null and sel_u != null) else null)
	var on_friendly_city: bool = can_act and ctx != null and ctx.enable_economy and sel_fac != null and sel_fac.owner_faction_id == session.get_player_faction_id() and sel_fac.is_military
	if city_button != null:
		city_button.visible = on_friendly_city
		city_button.disabled = not on_friendly_city
	if reinforce_button != null:
		var show_rep: bool = on_friendly_city and sel_u != null and sel_u.num_stacks < sel_u.max_stacks
		reinforce_button.visible = show_rep
		if show_rep:
			var can_rep: bool = bool(BattleEconomy.can_replenish(ctx, session.get_player_faction_id(), sel_u).get("ok", false))
			var rc: Dictionary = BattleEconomy.calc_replenish_cost(sel_u)
			reinforce_button.text = "+1 ĐỘI (%d)" % int(rc["coin"])
			reinforce_button.disabled = not can_rep
	if plunder_button != null:
		var rob_hex: Vector2i = BattleTechAndTactics.find_first_robbable_hex(ctx, session.get_player_faction_id(), sel_u) if (can_act and sel_u != null) else Vector2i(-999, -999)
		plunder_button.visible = rob_hex != Vector2i(-999, -999)
		plunder_button.disabled = not plunder_button.visible
	if tactic_button != null:
		var p_fd: Dictionary = (ctx.factions.get(session.get_player_faction_id(), {}) as Dictionary) if (ctx != null and session != null) else {}
		var show_tac: bool = ctx != null and (ctx.enable_economy or int(p_fd.get("mana", 0)) > 0) and ctx.registry != null and not ctx.registry.tactics.is_empty()
		tactic_button.visible = show_tac
		tactic_button.disabled = not (show_tac and can_act)
	if skill_button != null:
		var can_skill: bool = can_act and sel_u != null and not BattleInputRules.compute_skill_target_hexes(session.get_context(), sel_u).is_empty()
		skill_button.disabled = not can_skill
	if undo_button != null:
		var can_undo: bool = can_act and fsm != null and (fsm.current_state == BattleInputFSM.State.POST_MOVE_ACTION or fsm.current_state == BattleInputFSM.State.IDLE) and session.can_undo_last_march()
		undo_button.disabled = not can_undo
	if wait_button != null:
		var can_wait: bool = can_act and fsm != null and (fsm.current_state == BattleInputFSM.State.UNIT_SELECTED or fsm.current_state == BattleInputFSM.State.POST_MOVE_ACTION)
		wait_button.disabled = not can_wait
	if next_button != null:
		next_button.disabled = not can_act or (session.get_next_ready_player_unit(-1) == null)
	if end_turn_button != null:
		end_turn_button.disabled = not can_act
