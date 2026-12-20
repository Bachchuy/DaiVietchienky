extends GdTestCase
## End-to-End Smoke Test: MainMenu -> BattleScreen (Briefing -> Select -> March/Undo -> 1-Tap Attack -> fast_ai EndTurn -> Result).


func after_each() -> void:
	cleanup_tracked_nodes()


func test_e2e_main_menu_to_battle_loop_and_result_modal() -> void:
	var menu: MainMenuScreen = (ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenuScreen
	track_node(menu)
	await pump_frames(2)
	assert_button_reachable(menu.start_button, Vector2.ZERO, "Smoke.MainMenu.Start")

	var camp: CampaignScreen = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate() as CampaignScreen
	camp.auto_load_world_map = false
	track_node(camp)
	await pump_frames(2)
	assert_button_reachable(camp.stage_01_button, Vector2.ZERO, "Smoke.Campaign.Stage01")

	var brief: StageBriefingScreen = (ResourceLoader.load("res://ui/campaign/stage_briefing_screen.tscn") as PackedScene).instantiate() as StageBriefingScreen
	brief.auto_load_stage = false
	track_node(brief)
	await pump_frames(1)
	assert_true(brief.load_stage(10101))
	await pump_frames(1)
	assert_button_reachable(brief.deploy_button, Vector2.ZERO, "Smoke.Briefing.Deploy")

	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = true
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = "user://saves_test_p4t3_smoke"
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(10101, 1258))
	await pump_frames(2)

	# 1. Dismiss Briefing modal via real Viewport click
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.BRIEFING)
	assert_button_reachable(battle.modals.briefing_modal.confirm_button, Vector2.ZERO, "Briefing.Confirm")
	push_click_control(battle.modals.briefing_modal.confirm_button)
	await pump_frames(2)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.NONE)

	# 2. Select ranged u104, test Inspect [!] + clean Undo inside Fog -> then u102 march & 1-tap attack -> Recruit
	var ctx: BattleContext = battle.session.get_context()
	var u102: BattleUnit = ctx.get_unit(102)
	var u104: BattleUnit = ctx.get_unit(104)
	var undo_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 7))
	var step_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 7))
	var enemy_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 6))
	ctx.map_state.set_terrain(undo_hex, BattleMapState.TerrainType.PLAINS)
	ctx.map_state.set_terrain(step_hex, BattleMapState.TerrainType.PLAINS)

	var e202: BattleUnit = ctx.get_unit(202)
	var range2_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(7, 7))
	ctx.map_state.set_terrain(range2_hex, BattleMapState.TerrainType.PLAINS)
	e202.hex = range2_hex
	ctx.sync_unit_presence(e202)
	ctx.map_state.recompute_fog(1)

	battle.fsm.handle_hex_tap(u104.hex)
	assert_false(battle.unit_inspector.visible, "Map stays unobstructed until [!] Inspect button is pressed")
	assert_false(battle.command_dock.inspect_button.disabled, "Selecting unit must enable [!] Inspect button")
	assert_button_reachable(battle.command_dock.inspect_button, Vector2.ZERO, "CommandDock.Inspect")
	push_click_control(battle.command_dock.inspect_button)
	await pump_frames(2)
	assert_true(battle.unit_inspector.visible, "Clicking [!] must open Unit Information popup")
	var inspector_icon := battle.unit_inspector.portrait_rect
	if expects_dev_pack():
		assert_not_null(inspector_icon.texture, "Missing inspector thumbnail")
		if inspector_icon.texture != null:
			assert_lt(inspector_icon.texture.get_size().x, 300.0, "UnitInspector troop sprite must be tightly cropped")
	else:
		assert_null(inspector_icon.texture)
		assert_false(inspector_icon.visible)
	assert_button_reachable(battle.unit_inspector.close_button, Vector2.ZERO, "UnitInspector.Close")
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(2)
	assert_false(battle.unit_inspector.visible)

	battle.fsm.handle_hex_tap(undo_hex)
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.POST_MOVE_ACTION)
	assert_false(battle.command_dock.undo_button.disabled)

	push_click_control(battle.command_dock.undo_button)
	await pump_frames(2)
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.UNIT_SELECTED)

	e202.hex = enemy_hex
	var e_hp_before: int = e202.cur_hp
	ctx.sync_unit_presence(e202)
	ctx.map_state.recompute_fog(1)

	battle.fsm.handle_hex_tap(u102.hex)
	battle.fsm.handle_hex_tap(step_hex)
	battle.fsm.handle_hex_tap(enemy_hex) # 1-tap immediate attack (DEC-026)
	await pump_frames(2)
	assert_true(e202.cur_hp < e_hp_before, "E2E 1-tap attack must damage enemy")
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.IDLE)

	# Tap empty friendly Camp at (3,10) -> build inside Camp (Build tab) + recruit troop (Recruit tab)
	var camp_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 10))
	battle.fsm.handle_hex_tap(camp_hex)
	await pump_frames(2)
	assert_true(battle.recruit_modal.visible, "Tapping empty friendly military facility must open Facility Panel")
	var tight_tex: Texture2D = battle.recruit_modal._get_tight_unit_texture(ctx.registry.get_troop(40101))
	if expects_dev_pack():
		assert_not_null(tight_tex, "Missing recruit thumbnail")
		if tight_tex != null:
			assert_lt(tight_tex.get_size().x, 300.0, "Recruit card unit sprite must be tightly cropped (not padded 400x360)")
	else:
		assert_null(tight_tex)
	assert_button_reachable(battle.recruit_modal.build_tab_button, Vector2.ZERO, "FacilityModal.BuildTab")
	push_click_control(battle.recruit_modal.build_tab_button)
	await pump_frames(2)
	assert_true(battle.recruit_modal.next_district_button.visible, "City Construction must show </> arrows")
	assert_button_reachable(battle.recruit_modal.next_district_button, Vector2.ZERO, "FacilityModal.NextDistrict")
	push_click_control(battle.recruit_modal.next_district_button)
	await pump_frames(1)
	var bld_btn: Button = battle.recruit_modal.get_first_build_button()
	assert_not_null(bld_btn)
	assert_button_reachable(bld_btn, Vector2.ZERO, "FacilityModal.BuildBtn")
	push_click_control(bld_btn)
	await pump_frames(2)
	assert_button_reachable(battle.recruit_modal.recruit_tab_button, Vector2.ZERO, "FacilityModal.RecruitTab")
	push_click_control(battle.recruit_modal.market_tech_tab_button)
	await pump_frames(1)
	assert_true(battle.recruit_modal.market_tech_view.visible, "Market/Tech tab must open CityMarketTechView")
	var tech_btn: Button = battle.recruit_modal.market_tech_view.get_first_tech_button()
	assert_not_null(tech_btn)
	assert_button_reachable(tech_btn, Vector2.ZERO, "FacilityModal.TechBtn")
	push_click_control(battle.recruit_modal.recruit_tab_button)
	await pump_frames(2)
	var rec_btn: Button = battle.recruit_modal.get_first_recruit_button()
	assert_not_null(rec_btn)
	assert_button_reachable(rec_btn, Vector2.ZERO, "FacilityModal.FirstTroop")
	push_click_control(rec_btn)
	await pump_frames(2)
	assert_false(battle.recruit_modal.visible)
	var spawned_u: BattleUnit = ctx.get_unit_at(camp_hex)
	assert_not_null(spawned_u, "Recruiting must spawn unit onto tapped friendly Camp")
	assert_eq(spawned_u.num_stacks, 1)

	# Tap Camp again while 1-stack unit is garrisoned -> Recruit tab allows adding +1 stack ("Thêm +1 đội")
	battle.fsm.handle_hex_tap(camp_hex)
	await pump_frames(2)
	assert_true(battle.recruit_modal.visible)
	assert_true(battle.recruit_modal.recruit_confirm_button.text.contains("+1"))
	push_click_control(battle.recruit_modal.recruit_confirm_button)
	await pump_frames(2)
	assert_eq(spawned_u.num_stacks, 2, "Reinforcing garrisoned unit inside City must add +1 stack")
	push_click_control(battle.recruit_modal.close_button)
	await pump_frames(1)

	# Smoke-check TacticModal via CommandDock.TacticButton
	assert_true(battle.command_dock.tactic_button.visible, "Economy mode must show CommandDock.TacticButton")
	assert_button_reachable(battle.command_dock.tactic_button, Vector2.ZERO, "CommandDock.Tactic")
	push_click_control(battle.command_dock.tactic_button)
	await pump_frames(2)
	assert_true(battle.tactic_modal.visible, "Clicking TacticButton must open TacticModal")
	push_click_control(battle.tactic_modal._close_btn)
	await pump_frames(1)
	assert_false(battle.tactic_modal.visible)

	# 3. Enable fast_ai and click End Turn via TopBar & CommandDock
	assert_button_reachable(battle.top_bar.fast_ai_button, Vector2.ZERO, "TopBar.FastAi")
	push_click_control(battle.top_bar.fast_ai_button)
	await pump_frames(1)
	assert_true(battle.session.fast_ai)

	assert_button_reachable(battle.command_dock.end_turn_button, Vector2.ZERO, "CommandDock.EndTurn")
	push_click_control(battle.command_dock.end_turn_button)
	await pump_frames(2)
	assert_eq(ctx.current_round, 2, "AI turn must finish cleanly under fast_ai and advance to Round 2")

	# Advance to Round 4 -> DialogueModal MUST open sequentially for Le Phu Tran then Ngot Luong Hop Thai
	push_click_control(battle.command_dock.end_turn_button)
	await pump_frames(2)
	push_click_control(battle.command_dock.end_turn_button)
	await pump_frames(2)
	assert_eq(ctx.current_round, 4, "Must reach Round 4 cleanly")
	assert_true(battle.modals.visible and battle.modals.dialogue_modal.visible, "Round 4 ambush MUST pop DialogueModal")
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE)
	assert_eq(battle.modals.dialogue_modal.title_label.text, "Lê Phụ Trần", "First Round 4 dialogue must be Le Phu Tran")
	assert_true(battle.modals._dialogue_portrait != null and battle.modals._dialogue_portrait.visible, "DialogueModal must show speaker portrait")
	assert_button_reachable(battle.modals.dialogue_modal.confirm_button, Vector2.ZERO, "Dialogue.Next1")
	push_click_control(battle.modals.dialogue_modal.confirm_button)
	await pump_frames(2)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE, "Queued second dialogue must open next")
	assert_eq(battle.modals.dialogue_modal.title_label.text, "Ngột Lương Hợp Thai", "Second Round 4 dialogue must be Ngot Luong Hop Thai")
	assert_button_reachable(battle.modals.dialogue_modal.confirm_button, Vector2.ZERO, "Dialogue.Next2")
	push_click_control(battle.modals.dialogue_modal.confirm_button)
	await pump_frames(2)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.NONE, "All queued dialogues must close cleanly")

	# Pause modal exposes CHƠI LẠI outside ScrollContainer and restarts battle to Round 1
	push_click_control(battle.top_bar.pause_button)
	await pump_frames(2)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.PAUSE)
	assert_not_null(battle.modals.pause_replay_button)
	assert_not_inside_scroll_container(battle.modals.pause_replay_button, "PauseModal.ReplayButton")
	assert_button_reachable(battle.modals.pause_replay_button, Vector2.ZERO, "PauseModal.ReplayButton")
	battle.show_briefing_on_start = false
	push_click_control(battle.modals.pause_replay_button)
	await pump_frames(2)
	ctx = battle.session.get_context()
	assert_eq(ctx.current_round, 1, "Clicking Replay in Pause modal must restart battle at Round 1")
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.NONE)

	# Verify UnitView stack HP bars match num_stacks (no empty bars) and embarked sprite switches to light transport boat
	var uv101: UnitView = battle.unit_layer.get_unit_view(101)
	assert_not_null(uv101)
	assert_eq(uv101._stack_bars.size(), ctx.get_unit(101).num_stacks, "UnitView must draw exact active stacks without empty slots")
	var u103: BattleUnit = ctx.get_unit(103)
	u103.is_embarked = true
	var uv103: UnitView = battle.unit_layer.get_unit_view(103)
	uv103.sync_from_unit(u103, 1)
	var boat := uv103.sprite.sprite_frames
	if expects_dev_pack():
		assert_not_null(boat, "Missing transport boat")
		if boat != null:
			assert_eq(boat.resource_path, "res://assets_placeholder/gc_rome/units/navy_light_boat_frames.tres", "Embarked unit must render transport boat")
	else:
		assert_null(boat)
		assert_true(uv103.strategic_token.visible)
	u103.is_embarked = false
	uv103.sync_from_unit(u103, 1)

	# 4. Trigger defeat_general_and_hold victory -> verify ResultModal opens with reachable buttons
	for u: BattleUnit in ctx.get_faction_units(2, true):
		if u.general_def != null and u.general_def.general_id == 9004:
			u.apply_damage(99999)
			ctx.sync_unit_presence(u)
	battle.session.submit_command(BattleCommands.WaitCommand.new(1, 105))
	await pump_frames(2)
	assert_true(ctx.is_battle_over)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.RESULT)
	assert_button_reachable(battle.modals.result_modal.confirm_button, Vector2.ZERO, "Result.Replay")
	assert_button_reachable(battle.modals.result_modal.cancel_button, Vector2.ZERO, "Result.Menu")
