class_name BattleScreen
extends Node2D
## Root Battle Scene orchestrating BattleSession, BattleInputFSM, BattleMapView, UnitLayer, Camera, HUD, and FX.

const DRAG_THRESHOLD_PX: float = 6.0

@export var auto_start_on_ready: bool = true
@export var show_briefing_on_start: bool = true

@onready var session: BattleSession = $BattleSession
@onready var fsm: BattleInputFSM = $BattleInputFSM
@onready var map_view: BattleMapView = $BattleMap
@onready var unit_layer: BattleUnitLayer = $BattleMap/UnitLayer
@onready var camera: BattleCameraController = $BattleCamera
@onready var juice: CombatJuiceHelper = $CombatJuiceHelper
@onready var audio_mgr: BattleAudioManager = $BattleAudioManager
@onready var fx_bridge: BattleFxBridge = $BattleFxBridge
@onready var top_bar: BattleTopBar = $ScreenHudCanvasLayer/TopBar
@onready var unit_inspector: UnitInspectorPanel = $ScreenHudCanvasLayer/UnitInspector
@onready var command_dock: CommandDock = $ScreenHudCanvasLayer/CommandDock
@onready var recruit_modal: RecruitModal = $ScreenHudCanvasLayer/RecruitModal
@onready var tactic_modal: TacticModal = $ScreenHudCanvasLayer/TacticModal
@onready var assign_general_modal: AssignGeneralModal = $ScreenHudCanvasLayer/AssignGeneralModal
@onready var tutorial_beacon: TutorialHexBeacon = $BattleMap/TutorialHexBeacon
@onready var tutorial_guide: TutorialGuidePanel = $ScreenHudCanvasLayer/TutorialGuidePanel
@onready var terrain_info_card: TerrainInfoCard = $ScreenHudCanvasLayer/TerrainInfoCard
@onready var modals: BattleModalsLayer = $ScreenHudCanvasLayer/BattleModals

var _press_pos: Vector2 = Vector2.ZERO
var _is_left_tracking: bool = false


func _ready() -> void:
	if unit_layer != null:
		if unit_inspector != null: unit_inspector.visuals = unit_layer.visuals
		if recruit_modal != null: recruit_modal.visuals = unit_layer.visuals
	if fsm != null:
		fsm.bind_session(session)
	if fx_bridge != null:
		fx_bridge.bind_all(session, map_view, unit_layer, camera, juice, audio_mgr)
	_wire_signals()
	if auto_start_on_ready:
		call_deferred(&"start_from_router")


func start_from_router() -> void:
	var target_stage: int = SceneRouter.pending_stage_id if SceneRouter != null else 10101
	var load_save: bool = SceneRouter.pending_load_save if SceneRouter != null else false
	var seed_val: int = SceneRouter.pending_seed if SceneRouter != null else 1258
	if SceneRouter != null and SceneRouter.skip_battle_briefing_modal:
		show_briefing_on_start = false
	if load_save and session.load_saved_battle():
		return
	session.start_battle(target_stage, seed_val)


func start_battle_stage(stage_id: int = 10101, seed_val: int = 1258, custom_reg: DataRegistry = null) -> bool:
	return session.start_battle(stage_id, seed_val, custom_reg)


func _wire_signals() -> void:
	if session != null:
		session.battle_started.connect(_on_battle_started)
		session.round_started.connect(func(_r: int) -> void: _refresh_hud())
		session.faction_turn_started.connect(func(_r: int, _fid: int, _p: bool) -> void: _refresh_hud())
		session.ai_turn_finished.connect(func(_fid: int) -> void: _refresh_hud())
		session.command_executed.connect(func(_t: StringName, _r: Dictionary) -> void: _refresh_hud())
		session.march_undone.connect(func(_r: Dictionary) -> void: _refresh_hud())
		session.fast_ai_changed.connect(func(v: bool) -> void: if top_bar != null: top_bar.set_fast_ai_state(v))
		session.fog_updated.connect(func(fid: int) -> void: if map_view != null and session.get_context() != null: map_view.refresh_fog(session.get_context().map_state, fid))
		session.camera_lock_changed.connect(func(_locked: bool) -> void: _sync_ui_input_lock())
		session.battle_ended.connect(_on_battle_ended)

	if fsm != null:
		fsm.selection_changed.connect(func(_uid: int, _st: BattleInputFSM.State) -> void:
			_refresh_hud()
		)
		fsm.highlights_changed.connect(_on_highlights_changed)
		fsm.hex_inspected.connect(_on_hex_inspected)
		fsm.facility_recruit_requested.connect(_on_facility_recruit_requested)
		fsm.modal_cancel_requested.connect(_on_modal_cancel_requested)

	if terrain_info_card != null:
		terrain_info_card.detail_requested.connect(func() -> void: if unit_inspector != null: unit_inspector.open_inspector())
		terrain_info_card.dismissed.connect(func() -> void:
			if fsm != null and fsm.current_state == BattleInputFSM.State.IDLE and map_view != null:
				map_view.set_highlights([], [], [], Vector2i(-999, -999))
		)
	if camera != null:
		camera.right_click_cancelled.connect(func() -> void: if fsm != null: fsm.handle_cancel())
		camera.strategic_zoom_changed.connect(func(is_strat: bool) -> void: if unit_layer != null: unit_layer.set_strategic_zoom(is_strat))
		camera.lod_changed.connect(func(_tier: StringName, z: float) -> void: if map_view != null: map_view.update_lod(z))
	if top_bar != null:
		top_bar.pause_pressed.connect(_on_pause_requested)
		top_bar.fast_ai_toggled.connect(func(v: bool) -> void: session.set_fast_ai(v))
	if command_dock != null:
		command_dock.inspect_pressed.connect(func() -> void: if unit_inspector != null: unit_inspector.open_inspector())
		command_dock.assign_general_pressed.connect(_on_command_dock_assign_general_pressed)
		command_dock.city_pressed.connect(_on_command_dock_city_pressed)
		command_dock.reinforce_pressed.connect(_on_command_dock_reinforce_pressed)
		command_dock.plunder_pressed.connect(_on_command_dock_plunder_pressed)
		command_dock.tactic_pressed.connect(_on_command_dock_tactic_pressed)
		command_dock.briefing_pressed.connect(func() -> void:
			if modals != null and session != null and session.get_context() != null:
				modals.show_briefing(session.get_context().stage_def, "ĐÓNG")
		)
		command_dock.skill_pressed.connect(func() -> void: fsm.trigger_skill_targeting())
		command_dock.undo_pressed.connect(func() -> void: fsm.undo_move())
		command_dock.wait_pressed.connect(func() -> void: fsm.wait_selected())
		command_dock.next_unit_pressed.connect(func() -> void: fsm.select_next_ready_unit())
		command_dock.end_turn_pressed.connect(func() -> void: fsm.end_player_turn())

	if fx_bridge != null:
		fx_bridge.dialogue_triggered.connect(func(speaker: String, text: String, speaker_gid: int) -> void:
			if modals != null:
				var tex: Texture2D = null
				var reg: DataRegistry = session.get_context().registry if (session != null and session.get_context() != null) else null
				if reg != null and speaker_gid > 0:
					var gen: GeneralDef = reg.get_general(speaker_gid)
					if gen != null:
						tex = Portraits.defaults().general(gen.general_id)
				modals.show_dialogue(speaker, text, tex)
		)

	if modals != null:
		modals.modal_state_changed.connect(func(is_open: bool) -> void:
			if is_open: _hide_floating_cards()
			_sync_ui_input_lock()
		)
		modals.save_requested.connect(func() -> void:
			var saved: bool = session.save_session_snapshot()
			if modals.has_method(&"show_save_feedback"):
				modals.call(&"show_save_feedback", saved)
		)
		modals.replay_battle_requested.connect(func() -> void:
			var sid: int = session.get_context().stage_def.stage_id if session.get_context() != null and session.get_context().stage_def != null else 10101
			session.start_battle(sid, 1258)
		)
		modals.return_to_menu_requested.connect(func() -> void:
			if SceneRouter != null:
				SceneRouter.go_to_main_menu()
		)
		modals.return_to_campaign_requested.connect(func() -> void:
			if SceneRouter != null:
				var ctx: BattleContext = session.get_context() if session != null else null
				var st: StageDef = ctx.stage_def if ctx != null else null
				var target_cid: StringName = &"tran_1258"
				if st != null and st.is_tutorial():
					var won_final: bool = ctx.is_battle_over and ctx.winner_faction_id == session.get_player_faction_id() and _find_next_tutorial_stage_id(ctx) <= 0
					target_cid = &"tran_1258" if won_final else &"tutorial"
				SceneRouter.go_to_campaign(target_cid)
		)
		modals.next_stage_requested.connect(func(next_sid: int) -> void:
			if session != null and next_sid > 0:
				show_briefing_on_start = true
				session.start_battle(next_sid, 90100 + (next_sid % 10))
		)
	if unit_inspector != null:
		unit_inspector.opened.connect(_sync_ui_input_lock)
		unit_inspector.closed.connect(_sync_ui_input_lock)
	if recruit_modal != null:
		recruit_modal.closed.connect(_sync_ui_input_lock)
		recruit_modal.visibility_changed.connect(_sync_ui_input_lock)
	if tactic_modal != null:
		tactic_modal.tactic_applied.connect(func(_tid: int) -> void:
			_refresh_hud()
			if unit_layer != null and session != null and session.get_context() != null:
				unit_layer.sync_all_units(session.get_context(), map_view, session.get_player_faction_id())
		)
		tactic_modal.closed.connect(_sync_ui_input_lock)
		tactic_modal.visibility_changed.connect(_sync_ui_input_lock)
	if assign_general_modal != null:
		assign_general_modal.general_assigned.connect(_on_general_assigned)
		assign_general_modal.closed.connect(_sync_ui_input_lock)
		assign_general_modal.visibility_changed.connect(_sync_ui_input_lock)


func _is_any_ui_modal_open() -> bool:
	if modals != null and modals.active_modal != BattleModalsLayer.ActiveModal.NONE:
		return true
	if unit_inspector != null and unit_inspector.visible:
		return true
	if recruit_modal != null and recruit_modal.visible:
		return true
	if tactic_modal != null and tactic_modal.visible:
		return true
	if assign_general_modal != null and assign_general_modal.visible:
		return true
	return false


func _sync_ui_input_lock() -> void:
	var blocked: bool = _is_any_ui_modal_open()
	if blocked:
		_is_left_tracking = false
	if fsm != null:
		fsm.set_process_unhandled_input(not blocked)
	if camera != null:
		var ai_locked: bool = session != null and session.is_camera_locked()
		camera.set_camera_locked(blocked or ai_locked)


func _on_modal_cancel_requested() -> void:
	if _try_close_top_overlay():
		return
	if modals != null and modals.active_modal == BattleModalsLayer.ActiveModal.PAUSE:
		modals.close_all()
	elif modals != null and modals.active_modal == BattleModalsLayer.ActiveModal.NONE:
		_on_pause_requested()


func _try_close_top_overlay() -> bool:
	if assign_general_modal != null and assign_general_modal.visible:
		assign_general_modal.close_modal(); return true
	if tactic_modal != null and tactic_modal.visible:
		tactic_modal.close_modal(); return true
	if recruit_modal != null and recruit_modal.visible:
		recruit_modal.close_modal(); return true
	if unit_inspector != null and unit_inspector.visible:
		unit_inspector.close_inspector(); return true
	if terrain_info_card != null and terrain_info_card.visible:
		terrain_info_card.hide_card()
		if map_view != null and fsm != null and fsm.current_state == BattleInputFSM.State.IDLE:
			map_view.set_highlights([], [], [], Vector2i(-999, -999))
		return true
	return false


func _hide_floating_cards() -> void:
	if terrain_info_card != null: terrain_info_card.hide_card()


func _unhandled_input(event: InputEvent) -> void:
	if _is_any_ui_modal_open():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_pos = mb.position
				_is_left_tracking = true
			elif _is_left_tracking:
				_is_left_tracking = false
				var dragged: bool = camera != null and camera.was_left_drag_just_finished()
				if not dragged and mb.position.distance_to(_press_pos) <= DRAG_THRESHOLD_PX and map_view != null and fsm != null:
					var world_pos: Vector2 = map_view.get_global_mouse_position()
					fsm.handle_hex_tap(map_view.pixel_to_axial(world_pos), false)


func _on_battle_started(stage_def: StageDef, ctx: BattleContext) -> void:
	if map_view != null and ctx != null:
		map_view.bind_battle_map(ctx.map_state, stage_def)
		if map_view.banner_layer != null:
			map_view.banner_layer.set_interactive(false)
		if unit_layer != null:
			unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())
		if camera != null:
			camera.fit_to_rect(map_view.get_map_world_rect(), 48.0, true)
			camera.set_zoom_immediate(1.0)
			if unit_layer != null:
				unit_layer.set_strategic_zoom(camera.is_strategic_zoom())
	_refresh_hud()
	if unit_inspector != null:
		unit_inspector.clear_inspection()
	_hide_floating_cards()
	if tutorial_guide != null:
		tutorial_guide.bind_battle(session, fsm, map_view, camera, command_dock, unit_inspector, tactic_modal, tutorial_beacon, modals, recruit_modal)
	if show_briefing_on_start and modals != null and stage_def != null:
		modals.show_briefing(stage_def)


func _refresh_hud() -> void:
	if session == null:
		return
	if top_bar != null:
		top_bar.sync_from_context(session.get_context(), session.fast_ai)
	if command_dock != null:
		var has_insp: bool = unit_inspector != null and unit_inspector.has_inspectable_target()
		command_dock.sync_state(session, fsm, has_insp)


func _on_highlights_changed(mv: Array[Vector2i], atk: Array[Vector2i], sk: Array[Vector2i], sel_hex: Vector2i) -> void:
	if map_view != null:
		map_view.set_highlights(mv, atk, sk, sel_hex)


func _on_hex_inspected(info: Dictionary) -> void:
	var enriched: Dictionary = info.duplicate()
	if map_view != null and bool(enriched.get("valid", false)) and bool(enriched.get("explored", true)):
		var odd_r: Vector2i = HexMath.axial_to_odd_r(enriched.get("hex", Vector2i.ZERO) as Vector2i)
		var summary: Dictionary = map_view.get_cell_summary(odd_r)
		if not summary.is_empty():
			enriched["landform_name"] = str(summary.get("terrain_name", ""))
	if unit_inspector != null:
		unit_inspector.set_inspected_data(enriched, session.get_context())
	if terrain_info_card != null:
		if bool(enriched.get("valid", false)) and not _is_any_ui_modal_open():
			terrain_info_card.show_hex_info(enriched, session.get_context())
		else:
			terrain_info_card.hide_card()
	if command_dock != null:
		var has_insp: bool = unit_inspector != null and unit_inspector.has_inspectable_target()
		command_dock.sync_state(session, fsm, has_insp)


func _on_pause_requested() -> void:
	_hide_floating_cards()
	if modals != null:
		modals.show_pause()


func _on_battle_ended(winner_fid: int, reason: String, stars: int) -> void:
	_refresh_hud()
	_hide_floating_cards()
	if recruit_modal != null:
		recruit_modal.close_modal()
	if tactic_modal != null:
		tactic_modal.close_modal()
	if assign_general_modal != null:
		assign_general_modal.close_modal()
	if modals != null:
		var is_win: bool = winner_fid == session.get_player_faction_id()
		var ctx: BattleContext = session.get_context() if session != null else null
		var is_tut: bool = ctx != null and ctx.stage_def != null and ctx.stage_def.is_tutorial()
		var next_sid: int = _find_next_tutorial_stage_id(ctx) if (is_tut and is_win) else 0
		modals.show_result(is_win, reason, stars, is_tut, next_sid)


func _find_next_tutorial_stage_id(ctx: BattleContext) -> int:
	if ctx == null or ctx.stage_def == null or not ctx.stage_def.is_tutorial():
		return 0
	if ctx.registry != null:
		var list: Array[StageDef] = ctx.registry.get_stages_by_campaign(ctx.stage_def.campaign_id)
		for i: int in range(list.size()):
			if list[i] != null and list[i].stage_id == ctx.stage_def.stage_id and i + 1 < list.size():
				return list[i + 1].stage_id
	if SceneRouter != null:
		return SceneRouter.get_next_stage_in_campaign(ctx.stage_def.stage_id, ctx.registry)
	return 0


func _on_facility_recruit_requested(hex: Vector2i) -> void:
	_hide_floating_cards()
	if recruit_modal != null and session != null and session.get_context() != null:
		recruit_modal.open_for_facility(session.get_context(), session, hex)


func _on_command_dock_city_pressed() -> void:
	if session == null or session.get_context() == null or fsm == null or fsm.selected_unit_id < 0:
		return
	var sel_u: BattleUnit = session.get_context().get_unit(fsm.selected_unit_id)
	if sel_u != null:
		_on_facility_recruit_requested(sel_u.hex)


func _on_command_dock_reinforce_pressed() -> void:
	if session == null or session.get_context() == null or fsm == null or fsm.selected_unit_id < 0:
		return
	var ctx: BattleContext = session.get_context()
	var player_fid: int = session.get_player_faction_id()
	var sel_u: BattleUnit = ctx.get_unit(fsm.selected_unit_id)
	if sel_u != null and bool(BattleEconomy.can_replenish(ctx, player_fid, sel_u).get("ok", false)):
		session.submit_command(BattleEconomyCommands.ReplenishCommand.new(player_fid, sel_u.unit_id))
		_refresh_hud()


func _on_command_dock_plunder_pressed() -> void:
	if session == null or session.get_context() == null or fsm == null or fsm.selected_unit_id < 0:
		return
	var ctx: BattleContext = session.get_context()
	var player_fid: int = session.get_player_faction_id()
	var sel_u: BattleUnit = ctx.get_unit(fsm.selected_unit_id)
	var rob_hex: Vector2i = BattleTechAndTactics.find_first_robbable_hex(ctx, player_fid, sel_u)
	if sel_u != null and rob_hex != Vector2i(-999, -999):
		session.submit_command(BattleEconomyCommands.RobAreaIncomeCommand.new(player_fid, sel_u.unit_id, rob_hex))
		fsm.reset_to_idle()
		_refresh_hud()


func _on_command_dock_tactic_pressed() -> void:
	_hide_floating_cards()
	if tactic_modal != null and session != null and session.get_context() != null:
		tactic_modal.open_for_context(session.get_context(), session)


func _on_command_dock_assign_general_pressed() -> void:
	if assign_general_modal == null or session == null or session.get_context() == null or fsm == null or fsm.selected_unit_id < 0:
		return
	assign_general_modal.open_for_unit(session.get_context(), session, fsm.selected_unit_id)


func _on_general_assigned(uid: int, _gid: int) -> void:
	var ctx: BattleContext = session.get_context() if session != null else null
	if unit_layer != null and ctx != null:
		unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())
	if ctx != null and fsm != null and fsm.selected_unit_id == uid:
		var u: BattleUnit = ctx.get_unit(uid)
		if u != null:
			_on_hex_inspected(BattleInputRules.inspect_hex(ctx, u.hex, session.get_player_faction_id()))
	_refresh_hud()
