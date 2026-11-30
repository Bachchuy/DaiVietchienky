class_name CommandDock
extends Control
## Map-first Bottom Floating Buttons: bottom-left Briefing, bottom-center Medallions ([!], Skill, Undo, Wait, Next), bottom-right End Turn.

signal inspect_pressed()
signal city_pressed()
signal reinforce_pressed()
signal briefing_pressed()
signal skill_pressed()
signal undo_pressed()
signal wait_pressed()
signal next_unit_pressed()
signal end_turn_pressed()

@onready var briefing_button: Button = $BriefingButton
@onready var city_button: Button = $CenterRow/CityButton
@onready var reinforce_button: Button = $CenterRow/ReinforceButton
@onready var inspect_button: Button = $CenterRow/InspectButton
@onready var skill_button: Button = $CenterRow/SkillButton
@onready var undo_button: Button = $CenterRow/UndoButton
@onready var wait_button: Button = $CenterRow/WaitButton
@onready var next_button: Button = $CenterRow/NextUnitButton
@onready var end_turn_button: Button = $EndTurnButton


func _ready() -> void:
	if briefing_button != null:
		briefing_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			briefing_pressed.emit()
		)
	if inspect_button != null:
		inspect_button.disabled = true
		inspect_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			inspect_pressed.emit()
		)
	if city_button != null:
		city_button.visible = false
		city_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			city_pressed.emit()
		)
	if reinforce_button != null:
		reinforce_button.visible = false
		reinforce_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			reinforce_pressed.emit()
		)
	if skill_button != null:
		skill_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			skill_pressed.emit()
		)
	if undo_button != null:
		undo_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			undo_pressed.emit()
		)
	if wait_button != null:
		wait_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			wait_pressed.emit()
		)
	if next_button != null:
		next_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			next_unit_pressed.emit()
		)
	if end_turn_button != null:
		end_turn_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			end_turn_pressed.emit()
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
			reinforce_button.text = "+1 ĐỘI\n(%d🪙)" % int(rc["coin"])
			reinforce_button.disabled = not can_rep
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
