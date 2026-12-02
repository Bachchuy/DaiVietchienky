class_name TutorialGuidePanel
extends PanelContainer
## Soft non-blocking step-by-step guide banner for Chapter 0 tutorial stages.

signal step_advanced(new_index: int)
signal guide_completed()
signal guide_skipped()

@onready var step_badge_label: Label = $Margin/VBox/HeaderRow/StepBadgeLabel
@onready var collapse_button: Button = $Margin/VBox/HeaderRow/CollapseButton
@onready var skip_button: Button = $Margin/VBox/HeaderRow/SkipButton
@onready var body_vbox: VBoxContainer = $Margin/VBox/BodyVBox
@onready var title_label: Label = $Margin/VBox/BodyVBox/TitleLabel
@onready var instruction_label: Label = $Margin/VBox/BodyVBox/InstructionLabel
@onready var focus_button: Button = $Margin/VBox/BodyVBox/FooterRow/FocusButton
@onready var progress_label: Label = $Margin/VBox/BodyVBox/FooterRow/ProgressLabel

var steps: Array[TutorialStepDef] = []
var current_step_index: int = 0
var is_skipped: bool = false
var is_collapsed: bool = false

var _session: BattleSession = null
var _fsm: BattleInputFSM = null
var _map_view: BattleMapView = null
var _camera: BattleCameraController = null
var _command_dock: CommandDock = null
var _inspector: UnitInspectorPanel = null
var _tactic_modal: TacticModal = null
var _beacon: TutorialHexBeacon = null
var _highlighted_btn: Button = null
var _btn_pointer: Label = null
var _pointer_t: float = 0.0
var _focus_odd_r: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	if collapse_button != null:
		collapse_button.pressed.connect(_on_collapse_pressed)
	if skip_button != null:
		skip_button.pressed.connect(_on_skip_pressed)
	if focus_button != null:
		focus_button.pressed.connect(_on_focus_pressed)


func bind_battle(
		p_session: BattleSession,
		p_fsm: BattleInputFSM,
		p_map_view: BattleMapView,
		p_camera: BattleCameraController,
		p_command_dock: CommandDock,
		p_inspector: UnitInspectorPanel,
		p_tactic_modal: TacticModal,
		p_beacon: TutorialHexBeacon
) -> void:
	_toggle_signals(false)
	_clear_button_highlight()

	_session = p_session
	_fsm = p_fsm
	_map_view = p_map_view
	_camera = p_camera
	_command_dock = p_command_dock
	_inspector = p_inspector
	_tactic_modal = p_tactic_modal
	_beacon = p_beacon

	steps.clear()
	current_step_index = 0
	is_skipped = false
	is_collapsed = false
	if body_vbox != null:
		body_vbox.visible = true
	if collapse_button != null:
		collapse_button.text = "−"

	var ctx: BattleContext = _session.get_context() if _session != null else null
	if ctx == null or ctx.stage_def == null or ctx.stage_def.tutorial_steps.is_empty():
		visible = false
		if _beacon != null:
			_beacon.hide_beacon()
		return

	for s: TutorialStepDef in ctx.stage_def.tutorial_steps:
		if s != null:
			steps.append(s)

	if steps.is_empty():
		visible = false
		if _beacon != null:
			_beacon.hide_beacon()
		return

	while current_step_index < steps.size() and TutorialGuideLogic.is_step_already_satisfied(steps[current_step_index], _session):
		current_step_index += 1

	_toggle_signals(true)
	visible = true
	_refresh_step_ui()


func _toggle_signals(bind_on: bool) -> void:
	var pairs: Array[Array] = []
	if _fsm != null:
		pairs.append([_fsm.selection_changed, _on_selection_changed])
	if _inspector != null:
		pairs.append([_inspector.opened, _on_inspector_opened])
	if _session != null:
		pairs.append([_session.command_executed, _on_command_executed])
		pairs.append([_session.faction_turn_started, _on_faction_turn_started])
		pairs.append([_session.faction_turn_ended, _on_faction_turn_ended])
		pairs.append([_session.march_undone, _on_march_undone])
		pairs.append([_session.battle_ended, _on_battle_ended])
	for pair: Array in pairs:
		var sig: Signal = pair[0] as Signal
		var cb: Callable = pair[1] as Callable
		if bind_on and not sig.is_connected(cb):
			sig.connect(cb)
		elif not bind_on and sig.is_connected(cb):
			sig.disconnect(cb)


func get_current_step() -> TutorialStepDef:
	if current_step_index >= 0 and current_step_index < steps.size():
		return steps[current_step_index]
	return null


func _refresh_step_ui() -> void:
	_clear_button_highlight()
	if is_skipped or steps.is_empty():
		visible = false
		if _beacon != null:
			_beacon.hide_beacon()
		return

	if current_step_index >= steps.size():
		if step_badge_label != null:
			step_badge_label.text = "✓ HOÀN THÀNH HƯỚNG DẪN"
		if title_label != null:
			title_label.text = "Đã nắm đủ thao tác!"
		if instruction_label != null:
			instruction_label.text = "Hãy tiếp tục chỉ huy quân Đại Việt giành chiến thắng."
		if focus_button != null:
			focus_button.visible = false
		if progress_label != null:
			progress_label.text = "%d / %d ✓" % [steps.size(), steps.size()]
		if _beacon != null:
			_beacon.hide_beacon()
		return

	var step: TutorialStepDef = steps[current_step_index]
	if step_badge_label != null:
		step_badge_label.text = "📖 HƯỚNG DẪN · BƯỚC %d/%d" % [current_step_index + 1, steps.size()]
	if title_label != null:
		title_label.text = step.title
	if instruction_label != null:
		instruction_label.text = step.instruction
	if progress_label != null:
		progress_label.text = "%d / %d" % [current_step_index, steps.size()]

	_apply_guidance(step)


func _apply_guidance(step: TutorialStepDef) -> void:
	_clear_button_highlight()
	if step == null or is_skipped:
		if _beacon != null:
			_beacon.hide_beacon()
		return

	var has_insp: bool = _inspector != null and _inspector.has_inspectable_target()
	var g: Dictionary = TutorialGuideLogic.compute_guidance(step, _session, _fsm, has_insp)
	_focus_odd_r = g.get("focus_odd_r", Vector2i(-1, -1)) as Vector2i
	if focus_button != null:
		focus_button.visible = _focus_odd_r.x >= 0 and _focus_odd_r.y >= 0

	if _beacon != null and _map_view != null:
		if bool(g.get("show_beacon", false)):
			var w_odd: Vector2i = g.get("world_odd_r", Vector2i(-1, -1)) as Vector2i
			var d_odd: Vector2i = g.get("dest_odd_r", Vector2i(-1, -1)) as Vector2i
			var dst_px: Vector2 = _map_view.odd_r_to_pixel(d_odd) if (d_odd.x >= 0 and d_odd.y >= 0) else Vector2.INF
			_beacon.show_at_world_pos(_map_view.odd_r_to_pixel(w_odd), str(g.get("label", "")), dst_px)
		else:
			_beacon.hide_beacon()

	var btn_id: StringName = g.get("button_id", &"") as StringName
	_apply_button_highlight(btn_id)


func _advance_step() -> void:
	if is_skipped or current_step_index >= steps.size():
		return
	current_step_index += 1
	while current_step_index < steps.size() and TutorialGuideLogic.is_step_already_satisfied(steps[current_step_index], _session):
		current_step_index += 1
	_refresh_step_ui()
	step_advanced.emit(current_step_index)
	if current_step_index >= steps.size():
		guide_completed.emit()


func _on_selection_changed(unit_id: int, _st: BattleInputFSM.State) -> void:
	var step: TutorialStepDef = get_current_step()
	if step == null or is_skipped:
		return
	if step.completion_trigger == "unit_selected" and unit_id > 0:
		_advance_step()
	else:
		_apply_guidance(step)


func _advance_if_trigger(trigger_name: String) -> void:
	var step: TutorialStepDef = get_current_step()
	if step != null and not is_skipped and step.completion_trigger == trigger_name:
		_advance_step()


func _on_inspector_opened() -> void:
	_advance_if_trigger("unit_inspected")


func _on_march_undone(_res: Dictionary) -> void:
	_advance_if_trigger("march_undone")
	var step: TutorialStepDef = get_current_step()
	if step != null and not is_skipped:
		_apply_guidance(step)


func _on_battle_ended(winner_fid: int, _reason: String, _stars: int) -> void:
	if _beacon != null:
		_beacon.hide_beacon()
	_clear_button_highlight()
	var step: TutorialStepDef = get_current_step()
	if step != null and not is_skipped and _session != null and winner_fid == _session.get_player_faction_id():
		if step.completion_trigger == "battle_won":
			_advance_step()


func _on_faction_turn_started(_round_num: int, _faction_id: int, is_player: bool) -> void:
	var step: TutorialStepDef = get_current_step()
	if step == null or is_skipped:
		return
	if is_player:
		_refresh_step_ui()


func _on_faction_turn_ended(_round_num: int, faction_id: int) -> void:
	var step: TutorialStepDef = get_current_step()
	if step == null or is_skipped or _session == null:
		return
	if faction_id == _session.get_player_faction_id() and step.completion_trigger == "end_turn":
		_advance_step()


func _on_command_executed(command_type: StringName, result: Dictionary) -> void:
	var step: TutorialStepDef = get_current_step()
	if step == null or is_skipped or _session == null or _session.is_ai_busy():
		return
	if TutorialGuideLogic.matches_command_trigger(step, command_type, result, _session):
		_advance_step()
	else:
		_apply_guidance(step)


func _apply_button_highlight(btn_id: StringName) -> void:
	if _command_dock == null or btn_id.is_empty():
		return
	var btn_map: Dictionary = {
		&"inspect": _command_dock.inspect_button,
		&"undo": _command_dock.undo_button,
		&"skill": _command_dock.skill_button,
		&"end_turn": _command_dock.end_turn_button,
		&"city": _command_dock.city_button,
		&"reinforce": _command_dock.reinforce_button,
		&"tactic": _command_dock.tactic_button,
	}
	var target: Button = btn_map.get(btn_id, null) as Button
	if target == null:
		return
	_highlighted_btn = target
	_highlighted_btn.modulate = Color(1.25, 1.15, 0.58, 1.0)
	var host: Node = get_parent()
	if host != null and _btn_pointer == null:
		_btn_pointer = Label.new()
		_btn_pointer.text = "▼ BẤM ĐÂY"
		_btn_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_btn_pointer.z_index = 50
		_btn_pointer.add_theme_color_override("font_color", Color(1.0, 0.92, 0.30))
		_btn_pointer.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.02))
		_btn_pointer.add_theme_constant_override("outline_size", 5)
		_btn_pointer.add_theme_font_size_override("font_size", 15)
		host.add_child(_btn_pointer)
	_sync_button_pointer(0.0)


func _process(delta: float) -> void:
	_sync_button_pointer(delta)


func _sync_button_pointer(delta: float) -> void:
	if _btn_pointer == null or not is_instance_valid(_btn_pointer):
		return
	if _highlighted_btn == null or not is_instance_valid(_highlighted_btn) or not _highlighted_btn.is_visible_in_tree() or _highlighted_btn.disabled or is_skipped or not visible:
		_btn_pointer.visible = false
		return
	_pointer_t += delta * 4.0
	var bob: float = 0.0 if (AudioService != null and AudioService.reduce_flashing) else sin(_pointer_t) * 4.0
	var rect: Rect2 = _highlighted_btn.get_global_rect()
	_btn_pointer.visible = true
	_btn_pointer.position = Vector2(rect.position.x + rect.size.x * 0.5 - _btn_pointer.size.x * 0.5, rect.position.y - 26.0 + bob)


func _clear_button_highlight() -> void:
	if _highlighted_btn != null and is_instance_valid(_highlighted_btn):
		_highlighted_btn.modulate = Color.WHITE
	_highlighted_btn = null
	if _btn_pointer != null and is_instance_valid(_btn_pointer):
		_btn_pointer.visible = false


func _on_focus_pressed() -> void:
	var step: TutorialStepDef = get_current_step()
	if step == null or _camera == null or _map_view == null:
		return
	var target_odd: Vector2i = _focus_odd_r if (_focus_odd_r.x >= 0 and _focus_odd_r.y >= 0) else step.target_hex_odd_r
	if target_odd.x >= 0 and target_odd.y >= 0:
		AudioService.play_ui_click()
		_camera.focus_world_position(_map_view.odd_r_to_pixel(target_odd))


func _on_collapse_pressed() -> void:
	AudioService.play_ui_click()
	is_collapsed = not is_collapsed
	if body_vbox != null:
		body_vbox.visible = not is_collapsed
	if collapse_button != null:
		collapse_button.text = "+" if is_collapsed else "−"


func _on_skip_pressed() -> void:
	AudioService.play_ui_cancel()
	is_skipped = true
	_clear_button_highlight()
	if _beacon != null:
		_beacon.hide_beacon()
	visible = false
	guide_skipped.emit()
