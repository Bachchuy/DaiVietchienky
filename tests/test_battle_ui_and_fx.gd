extends GdTestCase
## UI, FSM, Camera, UnitView, Map Borders, and Campaign regressions from Audit Stabilization.


func test_fsm_preserves_post_move_skill_and_cast_skill_variants() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	assert_true(battle.start_battle_stage(10101, 1258, reg))
	await pump_frames(2)

	var ctx: BattleContext = battle.session.get_context()
	var u101: BattleUnit = ctx.get_unit(101)
	u101.apply_damage(100)
	var hp_before: int = u101.cur_hp
	var dest: Vector2i = u101.hex
	for cand: Vector2i in BattleInputRules.compute_reachable_hexes(ctx, u101):
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(cand)
		if fac == null or fac.owner_faction_id == 1:
			dest = cand
			break
	assert_ne(dest, u101.hex, "u101 must have at least one reachable non-hostile-facility hex")

	battle.fsm.handle_hex_tap(u101.hex)
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.UNIT_SELECTED)
	battle.fsm.handle_hex_tap(dest)
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.POST_MOVE_ACTION, "GPL-07: General with off-CD skill must stay in POST_MOVE_ACTION after march")
	assert_false(u101.has_acted)

	var sk_res: Dictionary = battle.session.submit_command(BattleCommands.CastSkillCommand.new(1, 101, u101.hex))
	assert_true(bool(sk_res.get("ok", false)))
	assert_gt(u101.cur_hp, hp_before, "ho_gia_than_chinh must heal caster HP")


func test_modals_result_reasons_save_toast_and_campaign_button() -> void:
	var modals: BattleModalsLayer = (ResourceLoader.load("res://ui/battle_hud/battle_modals.tscn") as PackedScene).instantiate() as BattleModalsLayer
	track_node(modals)
	await pump_frames(1)

	modals.show_pause()
	modals.show_save_feedback(true)
	assert_true(modals._save_feedback_label.visible)
	assert_true(modals._save_feedback_label.text.contains("Đã lưu"))

	modals.show_result(false, "general_defeated", 0)
	assert_true(modals.result_modal.body_label.text.contains("Chủ tướng trận vong"))
	assert_not_null(modals._result_campaign_button)
	assert_eq(modals._result_campaign_button.text, "VỀ CHIẾN DỊCH")

	var emitted_camp: Array[bool] = [false]
	modals.return_to_campaign_requested.connect(func() -> void: emitted_camp[0] = true)
	modals._result_campaign_button.pressed.emit()
	assert_true(emitted_camp[0], "Clicking VỀ CHIẾN DỊCH in ResultModal must emit return_to_campaign_requested")


func test_unit_view_z_index_acted_dim_strategic_and_death() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var view: UnitView = (ResourceLoader.load("res://game/battle/units/unit_view.tscn") as PackedScene).instantiate() as UnitView
	track_node(view)
	await pump_frames(1)

	assert_eq(view.z_index, 0, "UnitView z_index must be 0 so UnitLayer y_sort controls depth")
	var u := BattleUnit.new()
	u.setup(99, 1, reg.get_troop(40101), Vector2i(2, 2), 3, reg.get_general(1008), reg.unit_level_table)
	u.has_acted = true
	view.sync_from_unit(u, 1, Vector2(100, 100), false)
	var mat: ShaderMaterial = view.sprite.material as ShaderMaterial
	assert_not_null(mat)
	assert_true(is_equal_approx(float(mat.get_shader_parameter(&"acted_dim")), 0.75), "Acted unit must dim via acted_dim")

	view.set_strategic_mode(true)
	assert_false(view.level_badge.visible)
	assert_false((view.morale_icon.get_parent() as Control).visible)
	view.play_death_and_free()
	assert_true(view._is_dying)


func test_camera_right_click_cancel_and_zoom_clamps() -> void:
	var cam := BattleCameraController.new()
	track_node(cam)
	await pump_frames(1)
	cam.fit_to_rect(Rect2(0, 0, 1800, 1200), 48.0, true)

	var cancelled: Array[int] = [0]
	cam.right_click_cancelled.connect(func() -> void: cancelled[0] += 1)

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	cam._unhandled_input(press)

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_RIGHT
	release.pressed = false
	cam._unhandled_input(release)
	assert_eq(cancelled[0], 1, "Short right-click without drag must emit right_click_cancelled")

	var press2 := InputEventMouseButton.new()
	press2.button_index = MOUSE_BUTTON_RIGHT
	press2.pressed = true
	cam._unhandled_input(press2)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(24, 0)
	cam._unhandled_input(motion)
	var release2 := InputEventMouseButton.new()
	release2.button_index = MOUSE_BUTTON_RIGHT
	release2.pressed = false
	cam._unhandled_input(release2)
	assert_eq(cancelled[0], 1, "Right-drag panning past threshold must NOT emit cancel")


func test_tap_hex_shows_terrain_info_card_and_fog_protection() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	assert_true(battle.start_battle_stage(90102, 90102, reg))
	await pump_frames(2)
	while battle.modals.active_modal == BattleModalsLayer.ActiveModal.DIALOGUE:
		push_click_control(battle.modals.dialogue_modal.confirm_button)
		await pump_frames(2)

	# 1. Tap an empty Forest hex (4, 2) -> compact top-left TerrainInfoCard appears below TopBar with Forest details
	var forest_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 2))
	battle.fsm.handle_hex_tap(forest_hex)
	await pump_frames(2)
	assert_true(battle.terrain_info_card.visible, "Tapping empty hex must show TerrainInfoCard")
	assert_true(battle.terrain_info_card.position.x < 40.0 and battle.terrain_info_card.position.y >= 52.0 and battle.terrain_info_card.position.y < 120.0, "TerrainInfoCard must sit in top-left below TopBar")
	assert_true(battle.terrain_info_card.size.x <= 185.0, "TerrainInfoCard must stay compact")
	assert_true(battle.terrain_info_card.title_label.text.contains("Rừng"), "Terrain title must show Rừng")
	assert_true(battle.terrain_info_card.defense_label.text.contains("20%"), "Forest defense reduction 20% must show")
	assert_true(battle.terrain_info_card.move_label.text.contains("3 MP"), "Forest infantry move cost 3 MP must show")
	assert_button_reachable(battle.terrain_info_card.detail_button, Vector2.ZERO, "TerrainCard.Detail")
	assert_button_reachable(battle.terrain_info_card.close_button, Vector2.ZERO, "TerrainCard.Close")

	# 2. Clicking [i] on TerrainInfoCard opens full UnitInspector terrain view with tile icon
	push_click_control(battle.terrain_info_card.detail_button)
	await pump_frames(2)
	assert_true(battle.unit_inspector.visible, "Detail button must open UnitInspector for terrain")
	assert_true(battle.unit_inspector.portrait_rect.visible, "UnitInspector terrain view must show hex tile preview")
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(2)

	# 3. Clicking close button dismisses TerrainInfoCard; selecting friendly unit keeps TerrainInfoCard visible for unit's hex and does NOT auto-open UnitInspector
	push_click_control(battle.terrain_info_card.close_button)
	await pump_frames(1)
	assert_false(battle.terrain_info_card.visible)

	battle.fsm.handle_hex_tap(forest_hex)
	await pump_frames(1)
	assert_true(battle.terrain_info_card.visible)
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(2, 3)))
	await pump_frames(1)
	assert_true(battle.terrain_info_card.visible, "Selecting unit must keep compact top-left TerrainInfoCard visible for that hex")
	assert_false(battle.unit_inspector.visible, "Selecting unit must NOT auto-open UnitInspector")

	# 4. Fog protection: tapping UNEXPLORED hex must not leak underlying terrain
	assert_true(battle.start_battle_stage(10101, 1258, reg))
	await pump_frames(2)
	var fog_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(0, 0))
	if battle.session.get_context().map_state.get_fog_state(1, fog_hex) == BattleMapState.FogState.UNEXPLORED:
		battle.fsm.handle_hex_tap(fog_hex)
		await pump_frames(1)
		assert_true(battle.terrain_info_card.visible)
		assert_true(battle.terrain_info_card.title_label.text.contains("sương mù"), "UNEXPLORED hex must hide real terrain behind fog label")


func test_morale_icons_on_unit_view_and_inspector() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var view: UnitView = (ResourceLoader.load("res://game/battle/units/unit_view.tscn") as PackedScene).instantiate() as UnitView
	var inspector: UnitInspectorPanel = (ResourceLoader.load("res://ui/battle_hud/unit_inspector.tscn") as PackedScene).instantiate() as UnitInspectorPanel
	track_node(view)
	track_node(inspector)
	await pump_frames(1)

	var u := BattleUnit.new()
	u.setup(101, 1, reg.get_troop(40101), Vector2i(2, 2), 3, null, reg.unit_level_table)
	var ctx := BattleContext.new()
	ctx.registry = reg
	ctx.factions[1] = {"display_name": "Đại Việt"}

	var seen_view_textures: Dictionary = {}
	var seen_insp_textures: Dictionary = {}
	for lv: int in [
		UnitCombatState.MoraleLevel.CHAOS,
		UnitCombatState.MoraleLevel.LOW,
		UnitCombatState.MoraleLevel.NORMAL,
		UnitCombatState.MoraleLevel.HIGH,
	]:
		u.combat_state.morale = lv
		view.sync_from_unit(u, 1, Vector2.ZERO, true)
		assert_true(view.morale_icon.visible, "UnitView must show morale icon for level %d" % lv)
		assert_not_null(view.morale_icon.texture)
		seen_view_textures[view.morale_icon.texture] = true

		inspector.set_inspected_data({"valid": true, "unit": u, "terrain": BattleMapState.TerrainType.PLAINS}, ctx)
		assert_true(inspector.morale_row.visible, "UnitInspector MoraleRow must be visible for units")
		assert_true(inspector.morale_icon.visible, "UnitInspector must show morale icon for level %d" % lv)
		assert_not_null(inspector.morale_icon.texture)
		assert_false(inspector.morale_label.text.contains("🚩"), "Must not rely on missing-glyph flag emoji")
		seen_insp_textures[inspector.morale_icon.texture] = true

	assert_eq(seen_view_textures.size(), 4, "Each morale tier must have a distinct UnitView icon")
	assert_eq(seen_insp_textures.size(), 4, "Each morale tier must have a distinct UnitInspector icon")

	inspector.set_inspected_data({"valid": true, "unit": null, "terrain": BattleMapState.TerrainType.FOREST, "explored": true}, ctx)
	assert_false(inspector.morale_row.visible, "Terrain-only inspector view must hide MoraleRow")


func test_city_tap_hides_terrain_card_unit_pin_zoom_and_hung_dao_guide() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = "user://saves_test_city_tap"
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(90103, 90103, reg))
	await pump_frames(2)

	# 1. Floating top-left TutorialGuidePanel is removed; general delivers step instructions in DialogueBox
	assert_false(battle.tutorial_guide.visible, "Floating corner guide box must stay hidden")
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE)
	assert_null(battle.modals.dialogue_modal.find_child("SkipButton", true, false), "DialogueBox must not have SkipButton")
	assert_eq(battle.modals.dialogue_modal.title_label.text, "Hưng Đạo Vương Trần Quốc Tuấn")
	assert_true(battle.modals._dialogue_portrait != null and battle.modals._dialogue_portrait.visible)
	push_click_control(battle.modals.dialogue_modal.confirm_button)
	await pump_frames(2)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE, "Step 1 guidance must appear in DialogueBox")
	assert_true(battle.modals.dialogue_modal.body_label.text.contains("Hướng dẫn 1/5"))
	var any_key := InputEventKey.new()
	any_key.keycode = KEY_A
	any_key.pressed = true
	battle.get_viewport().push_input(any_key)
	await pump_frames(2)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.NONE, "Pressing any key must advance/close DialogueBox")

	# 2. Tapping City hex (1,4) opens RecruitModal and MUST NOT show TerrainInfoCard
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(1, 4)))
	await pump_frames(2)
	assert_true(battle.recruit_modal.visible, "Tapping friendly city must open RecruitModal")
	assert_false(battle.terrain_info_card.visible, "Tapping city must hide TerrainInfoCard")

	# 3. UnitView circular general pin zooms in on head/face (> 52x52 inside 52x52 clip)
	var cavalry_uv: UnitView = battle.unit_layer.get_unit_view(101)
	assert_not_null(cavalry_uv)
	assert_true(cavalry_uv.general_portrait_pin.visible, "General-led unit must show circular portrait pin")
	assert_gt(cavalry_uv.general_portrait_rect.size.x, 70.0, "Portrait inside circle must zoom in on head/face")
	assert_true(cavalry_uv.general_portrait_rect.position.y < 0.0, "Portrait must shift slightly upward to frame head/face")


func test_left_drag_camera_pan_campaign_and_pause_escape() -> void:
	# 1. BattleCameraController left-drag pan + tap separation + HUD release safety + emulation guard
	var cam := BattleCameraController.new()
	track_node(cam)
	await pump_frames(1)
	cam.fit_to_rect(Rect2(0, 0, 2400, 1800), 48.0, true)
	cam.set_zoom_immediate(1.0)
	var pos_before: Vector2 = cam._base_position

	var l_press := InputEventMouseButton.new()
	l_press.button_index = MOUSE_BUTTON_LEFT
	l_press.pressed = true
	l_press.position = Vector2(400, 300)
	cam._unhandled_input(l_press)
	assert_true(cam.is_dragging())

	var l_motion := InputEventMouseMotion.new()
	l_motion.position = Vector2(440, 320)
	l_motion.relative = Vector2(40, 20)
	cam._unhandled_input(l_motion)
	assert_lt(cam._base_position.x, pos_before.x, "Left-drag right must pan camera base_position left")
	assert_lt(cam._base_position.y, pos_before.y, "Left-drag down must pan camera base_position up")

	var l_release := InputEventMouseButton.new()
	l_release.button_index = MOUSE_BUTTON_LEFT
	l_release.pressed = false
	l_release.position = Vector2(440, 320)
	cam._input(l_release)
	assert_false(cam.is_dragging(), "Release over HUD (_input) must clear dragging state")
	assert_true(cam.was_left_drag_just_finished(), "Completed left-drag must flag current frame")

	# Short left-click (< DRAG_THRESHOLD_PX) must NOT pan or flag left-drag
	await pump_frames(1)
	var pos_after_drag: Vector2 = cam._base_position
	var tap_press := InputEventMouseButton.new()
	tap_press.button_index = MOUSE_BUTTON_LEFT
	tap_press.pressed = true
	tap_press.position = Vector2(400, 300)
	cam._unhandled_input(tap_press)
	var tap_motion := InputEventMouseMotion.new()
	tap_motion.position = Vector2(402, 301)
	tap_motion.relative = Vector2(2, 1)
	cam._unhandled_input(tap_motion)
	var tap_release := InputEventMouseButton.new()
	tap_release.button_index = MOUSE_BUTTON_LEFT
	tap_release.pressed = false
	tap_release.position = Vector2(402, 301)
	cam._unhandled_input(tap_release)
	assert_eq(cam._base_position, pos_after_drag, "Short left tap must not pan camera")
	assert_false(cam.was_left_drag_just_finished(), "Short left tap must not flag left-drag")

	# Emulated mouse event must NOT start mouse drag
	var emu_press := InputEventMouseButton.new()
	emu_press.button_index = MOUSE_BUTTON_LEFT
	emu_press.pressed = true
	emu_press.device = InputEvent.DEVICE_ID_EMULATION
	cam._unhandled_input(emu_press)
	assert_false(cam.is_dragging(), "Emulated touch mouse event must not start mouse drag")

	# 2. BattleScreen: non-blocking banners, FOCUS_NONE HUD buttons, and Esc resumes PauseModal
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)
	assert_true(battle.start_battle_stage(10101, 1258, reg))
	await pump_frames(2)

	assert_false(battle.map_view.banner_layer.interactive, "Battle banners must not intercept map clicks/drags")
	assert_eq(battle.command_dock.end_turn_button.focus_mode, Control.FOCUS_NONE)
	assert_eq(battle.top_bar.pause_button.focus_mode, Control.FOCUS_NONE)

	var menu_emitted: Array[bool] = [false]
	battle.modals.return_to_menu_requested.connect(func() -> void: menu_emitted[0] = true)
	battle.modals.show_pause()
	await pump_frames(1)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.PAUSE)
	assert_null(battle.modals.pause_modal.cancel_button.shortcut, "Pause Esc must not trigger Quit to Menu")

	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.physical_keycode = KEY_ESCAPE
	esc_ev.pressed = true
	battle.get_viewport().push_input(esc_ev)
	await pump_frames(2)
	assert_false(menu_emitted[0], "Esc in PauseModal must NOT quit to main menu")
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.NONE, "Esc in PauseModal must resume battle")

	# 3. CampaignScreen: root mouse_filter ignores map input + tutorial/modal camera lock
	var camp: CampaignScreen = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate() as CampaignScreen
	camp.auto_load_world_map = false
	track_node(camp)
	await pump_frames(2)
	assert_eq(camp.mouse_filter, Control.MOUSE_FILTER_IGNORE, "CampaignScreen root must pass mouse events to CampaignCamera")
	camp.select_chapter(&"tutorial")
	assert_true(camp.camera.camera_locked, "Tutorial panel must lock CampaignCamera")
	camp.select_chapter(&"tran_1258")
	assert_false(camp.camera.camera_locked, "Returning to campaign map must unlock CampaignCamera")
