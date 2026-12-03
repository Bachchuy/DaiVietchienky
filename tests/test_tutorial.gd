extends GdTestCase
## Verification tests for Chapter 0 Tutorial (3 stages, CampaignScreen integration, Soft Guide, and Save isolation).


func after_each() -> void:
	cleanup_tracked_nodes()


func test_tutorial_stages_data_integrity() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg, "Registry must load")
	if reg == null:
		return

	var tut_stages: Array[StageDef] = reg.get_stages_by_campaign(&"tutorial")
	assert_eq(tut_stages.size(), 3, "Chapter 0 must contain 3 tutorial stages")
	var expected_ids: Array[int] = [90101, 90102, 90103]
	for i: int in range(expected_ids.size()):
		var st: StageDef = tut_stages[i]
		assert_eq(st.stage_id, expected_ids[i], "Tutorial order must match %d" % expected_ids[i])
		assert_true(st.is_tutorial(), "Stage %d must report is_tutorial() == true" % st.stage_id)
		assert_gt(st.tutorial_steps.size(), 0, "Stage %d must define tutorial_steps" % st.stage_id)
		var coord_re := RegEx.new()
		coord_re.compile("\\(\\d+\\s*,\\s*\\d+\\)")
		for step: TutorialStepDef in st.tutorial_steps:
			assert_null(coord_re.search(step.instruction), "Step %s must not expose raw grid coords to player" % str(step.step_id))

		var ctrl := BattleGameController.new()
		ctrl.start_battle(st, reg, 90100 + i + 1)
		var ctx: BattleContext = ctrl.ctx
		var used_hexes: Dictionary = {}
		for u: BattleUnit in ctx.get_all_units():
			assert_true(ctx.map_state.is_valid_hex(u.hex), "Unit %d hex valid in %d" % [u.unit_id, st.stage_id])
			assert_false(used_hexes.has(u.hex), "No duplicate unit hexes in %d" % st.stage_id)
			used_hexes[u.hex] = true
			var move_cost: int = ctx.map_state.get_terrain_move_cost(u.hex, u.to_map_presence())
			assert_ne(move_cost, BattleMapState.IMPASSABLE, "Unit %d must not spawn on impassable hex" % u.unit_id)

		if st.stage_id == 90103:
			var city_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(1, 4))
			assert_null(ctx.get_unit_at(city_hex), "Stage 90103 starting city (1,4) must be empty for Turn 1 recruit")
			var spear: TroopDef = reg.get_troop(40101)
			var rec_chk: Dictionary = BattleEconomy.can_recruit(ctx, 1, city_hex, spear)
			assert_true(bool(rec_chk.get("ok", false)), "Stage 90103 must allow recruiting at (1,4) on Turn 1")
			var tac_chk: Dictionary = BattleTechAndTactics.can_apply_tactic(ctx, 1, 10001)
			assert_true(bool(tac_chk.get("ok", false)), "Stage 90103 must have enough mana for Tactic 10001 on Turn 1")


func _dismiss_dialogues(battle: BattleScreen, max_clicks: int = 4) -> void:
	var n: int = 0
	while n < max_clicks and battle.modals != null and battle.modals.active_modal == BattleModalsLayer.ActiveModal.DIALOGUE:
		push_click_control(battle.modals.dialogue_modal.confirm_button)
		await pump_frames(2)
		n += 1


func test_campaign_chapter_0_ui_and_guide_progression() -> void:
	var camp: CampaignScreen = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate() as CampaignScreen
	camp.auto_load_world_map = false
	track_node(camp)
	await pump_frames(2)

	# Default view must remain tran_1258 so existing Campaign flow stays intact
	assert_button_reachable(camp.stage_01_button, Vector2.ZERO, "Campaign.Stage01.Default")
	assert_false(camp.tutorial_panel.visible, "Tutorial panel hidden until Chapter 0 is selected")

	assert_button_reachable(camp.chapter_00_button, Vector2.ZERO, "Campaign.Chapter00")
	push_click_control(camp.chapter_00_button)
	await pump_frames(2)
	assert_true(camp.tutorial_panel.visible, "Clicking Chapter 0 must reveal TutorialChapterPanel")
	for sid: int in [90101, 90102, 90103]:
		var btn: Button = camp.tutorial_stage_buttons.get(sid, null) as Button
		assert_not_null(btn, "Tutorial card button for %d must exist" % sid)
		if btn != null:
			assert_button_reachable(btn, Vector2.ZERO, "Campaign.Chapter0.%d" % sid)

	# Launch Stage 90101 and verify soft guide steps advance automatically
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = "user://saves_test_tutorial"
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(90101, 90101))
	await pump_frames(2)

	assert_false(battle.tutorial_guide.visible, "Top-left floating guide box must be hidden")
	# Opening intro + Step 1 guidance delivered via DialogueBox by Hung Dao Vuong
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE)
	assert_eq(battle.modals.dialogue_modal.title_label.text, "Hưng Đạo Vương Trần Quốc Tuấn")
	await _dismiss_dialogues(battle, 1)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE, "Step 1 must open in DialogueBox after intro")
	assert_true(battle.modals.dialogue_modal.body_label.text.contains("Hướng dẫn 1/6"))
	await _dismiss_dialogues(battle, 1)

	assert_eq(battle.tutorial_guide.current_step_index, 0, "Starts at step 0 (tut01_select)")
	assert_true(battle.tutorial_beacon.visible, "Beacon must highlight target hex on step 0")

	var ctx: BattleContext = battle.session.get_context()
	var u101: BattleUnit = ctx.get_unit(101)
	var u102: BattleUnit = ctx.get_unit(102)
	var enemy_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 3))

	# Step 0 -> 1: Select unit 101 -> Step 2 dialogue opens; dismissing reveals button pointer
	battle.fsm.handle_hex_tap(u101.hex)
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 1, "Advances to step 1 (tut01_inspect)")
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE)
	assert_true(battle.modals.dialogue_modal.body_label.text.contains("Hướng dẫn 2/6"))
	await _dismiss_dialogues(battle, 1)
	assert_true(battle.tutorial_guide._btn_pointer != null and battle.tutorial_guide._btn_pointer.visible, "Button pointer arrow must show on button step")

	# Step 1 -> 2: Open [!] UnitInspector -> waits until UnitInspector closes before popping Step 3 dialogue
	push_click_control(battle.command_dock.inspect_button)
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 2, "Advances to step 2 (tut01_march)")
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.NONE, "Step 3 dialogue must wait while UnitInspector is open")
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(1)
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.DIALOGUE, "Step 3 dialogue opens once UnitInspector closes")
	await _dismiss_dialogues(battle, 1)

	# Step 2 -> 3: March to (3,3)
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(3, 3)))
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 3, "Advances to step 3 (tut01_attack)")
	await _dismiss_dialogues(battle, 1)

	# Step 3 -> 4: Attack enemy at (4,3)
	battle.fsm.handle_hex_tap(enemy_hex)
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 4, "Advances to step 4 (tut01_ranged)")
	await _dismiss_dialogues(battle, 1)

	# Step 4 -> 5: Crossbowman march (3,2) + ranged attack on (4,3)
	battle.fsm.handle_hex_tap(u102.hex)
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(3, 2)))
	battle.fsm.handle_hex_tap(enemy_hex)
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 5, "Advances to step 5 (tut01_end_turn)")
	await _dismiss_dialogues(battle, 1)

	# Step 5 -> 6 (completed): End turn
	battle.session.set_fast_ai(true)
	push_click_control(battle.command_dock.end_turn_button)
	await pump_frames(2)
	assert_eq(battle.tutorial_guide.current_step_index, 6, "All 6 soft steps completed cleanly")
	await _dismiss_dialogues(battle, 1)


func test_tutorial_victory_saves_stars_without_polluting_veteran_corps() -> void:
	var save_dir := "user://saves_test_tut_prof"
	var sm := BattleSaveManager.new(save_dir)
	sm.save_player_profile({"version": BattleSaveManager.SAVE_VERSION})

	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = save_dir
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(90101, 90101))
	await pump_frames(2)
	await _dismiss_dialogues(battle)

	var ctx: BattleContext = battle.session.get_context()
	var e201: BattleUnit = ctx.get_unit(201)
	var e202: BattleUnit = ctx.get_unit(202)
	e202.apply_damage(e202.cur_hp)
	ctx.sync_unit_presence(e202)
	e201.cur_hp = 1
	ctx.sync_unit_presence(e201)

	# Move u101 to (3,3) and finish off e201 -> triggers victory
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(2, 3)))
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(3, 3)))
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(4, 3)))
	await pump_frames(2)

	assert_true(ctx.is_battle_over and ctx.winner_faction_id == 1, "Tutorial 90101 must end in victory")
	assert_eq(battle.modals.active_modal, BattleModalsLayer.ActiveModal.RESULT)
	assert_not_null(battle.modals._result_next_button)
	assert_true(battle.modals._result_next_button.visible, "Victory in 90101 must show Next Stage button")

	var prof: Dictionary = sm.load_player_profile()
	var stars_map: Dictionary = prof.get("stage_stars", {}) as Dictionary
	assert_ge(int(stars_map.get("90101", 0)), 1, "Tutorial victory must save star rating")
	assert_true(VeteranCorps.get_campaign_veterans(prof, &"tran_1258").is_empty(), "Tutorial must not pollute tran_1258 VeteranCorps")
	assert_true(VeteranCorps.get_campaign_veterans(prof, &"tutorial").is_empty(), "Tutorial must not record VeteranCorps entries")


func test_tutorial_02_pincer_chaos_beacon_and_skill_cast_progression() -> void:
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = "user://saves_test_tut02"
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(90102, 90102))
	await pump_frames(2)
	assert_false(battle.tutorial_guide.visible, "Top-left floating guide box must stay hidden on Stage 90102")
	assert_eq(battle.modals.dialogue_modal.title_label.text, "Hưng Đạo Vương Trần Quốc Tuấn")
	await _dismiss_dialogues(battle)

	var ctx: BattleContext = battle.session.get_context()
	var u201: BattleUnit = ctx.get_unit(201)
	assert_eq(battle.tutorial_guide.current_step_index, 0, "Stage 90102 starts at step 0 (tut02_terrain)")

	# Step 0 -> 1: u101 (2,3) -> (3,3) forest
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(2, 3)))
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(3, 3)))
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 1, "Advances to step 1 (tut02_flank)")
	await _dismiss_dialogues(battle)

	# Step 1 -> 2: u103 (6,2) -> (5,3) completes 180-deg pincer -> immediate CHAOS + step advance
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(6, 2)))
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(5, 3)))
	await pump_frames(1)
	assert_eq(u201.combat_state.trapped_level, 2, "180-deg pincer on march must set TrappedLevel 2")
	assert_true(u201.combat_state.is_chaos(), "180-deg pincer on march must inflict CHAOS immediately")
	assert_eq(battle.tutorial_guide.current_step_index, 2, "Advances to step 2 (tut02_skill) immediately on pincer CHAOS")
	await _dismiss_dialogues(battle)

	# Attacking CHAOS enemy afterwards must suffer 0 retaliation
	var u103: BattleUnit = ctx.get_unit(103)
	var hp_u103_before: int = u103.cur_hp
	battle.fsm.handle_hex_tap(u201.hex)
	await pump_frames(1)
	assert_eq(u103.cur_hp, hp_u103_before, "CHAOS enemy must not retaliate")

	# Step 2 (tut02_skill): pointer hidden while no general selected; shows when u101 selected;
	# pressing SkillButton enters SKILL_TARGETING with CHẠM XÁC NHẬN beacon; 2nd press confirms cast
	assert_false(battle.tutorial_guide._btn_pointer != null and battle.tutorial_guide._btn_pointer.visible, "Pointer hidden while SkillButton is disabled")
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(3, 3)))
	await pump_frames(1)
	assert_true(battle.tutorial_guide._btn_pointer != null and battle.tutorial_guide._btn_pointer.visible, "Pointer shows on SkillButton once general is selected")
	push_click_control(battle.command_dock.skill_button)
	await pump_frames(1)
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.SKILL_TARGETING)
	assert_eq(battle.tutorial_beacon._label_text, "CHẠM XÁC NHẬN", "SKILL_TARGETING must prompt confirm tap on general hex")
	push_click_control(battle.command_dock.skill_button)
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 3, "2nd press on SkillButton casts skill and advances to step 3 (tut02_win)")
	await _dismiss_dialogues(battle)


func test_tutorial_post_move_beacon_and_end_turn_fallback_logic() -> void:
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = "user://saves_test_tut02_logic"
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(90102, 90102))
	await pump_frames(2)
	await _dismiss_dialogues(battle)

	# Simulate step 1 (tut02_flank) when u103 already moved to (5,3) without an opposite ally
	var step_flank: TutorialStepDef = battle.tutorial_guide.steps[1]
	var ctx: BattleContext = battle.session.get_context()
	var u103: BattleUnit = ctx.get_unit(103)
	u103.hex = HexMath.odd_r_to_axial(Vector2i(5, 3))
	u103.has_moved = true
	ctx.sync_unit_presence(u103)
	battle.fsm.handle_hex_tap(u103.hex)
	var g_sel: Dictionary = TutorialGuideLogic.compute_guidance(step_flank, battle.session, battle.fsm)
	assert_eq(g_sel["world_odd_r"], Vector2i(4, 3), "Post-move selected unit must aim beacon at attackable enemy, not empty origin")
	assert_eq(g_sel["label"], "ĐÁNH ĐỊCH")

	battle.fsm.reset_to_idle()
	var g_idle: Dictionary = TutorialGuideLogic.compute_guidance(step_flank, battle.session, battle.fsm)
	assert_eq(g_idle["world_odd_r"], Vector2i(5, 3), "Deselected post-move unit must point at destination unit hex, not empty origin")

	# Simulate step 2 (tut02_skill) when u101 already acted this turn -> prompts End Turn
	var step_skill: TutorialStepDef = battle.tutorial_guide.steps[2]
	var u101: BattleUnit = ctx.get_unit(101)
	u101.has_acted = true
	var g_wait: Dictionary = TutorialGuideLogic.compute_guidance(step_skill, battle.session, battle.fsm)
	assert_eq(g_wait["button_id"], &"end_turn", "When required general already acted, guide must point to End Turn")


func test_tutorial_off_script_out_of_order_and_round2_dynamic_guidance() -> void:
	# Scenario A: Player marches u101 to (3,3) BEFORE inspecting [!], ends turn to Round 2, then inspects [!]
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = "user://saves_test_tut_offscript"
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(90101, 90101))
	await pump_frames(2)
	await _dismiss_dialogues(battle)

	var ctx: BattleContext = battle.session.get_context()
	var u101: BattleUnit = ctx.get_unit(101)
	# Step 0 -> 1: Select u101, then march out-of-order to (3,3) while still on Step 1 (tut01_inspect)
	battle.fsm.handle_hex_tap(u101.hex)
	await _dismiss_dialogues(battle)
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(3, 3)))
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 1, "Still on tut01_inspect before pressing [!]")

	# End turn to Round 2 without pressing [!] yet
	battle.session.set_fast_ai(true)
	battle.fsm.end_player_turn()
	await pump_frames(2)
	assert_eq(ctx.current_round, 2)

	# Now press [!] -> must skip tut01_march (already marched!) and advance straight to tut01_attack (index 3)
	battle.fsm.handle_hex_tap(u101.hex)
	push_click_control(battle.command_dock.inspect_button)
	await pump_frames(1)
	assert_eq(battle.tutorial_guide.current_step_index, 3, "Must skip already-performed march and jump to tut01_attack")
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(1)
	await _dismiss_dialogues(battle)

	# Scenario B: Start fresh 90101, do select + inspect, end turn to Round 2 with NO march; move enemy onto (3,3)
	assert_true(battle.start_battle_stage(90101, 90101))
	await pump_frames(2)
	await _dismiss_dialogues(battle)
	ctx = battle.session.get_context()
	u101 = ctx.get_unit(101)
	battle.fsm.handle_hex_tap(u101.hex)
	await _dismiss_dialogues(battle)
	push_click_control(battle.command_dock.inspect_button)
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(1)
	await _dismiss_dialogues(battle)
	assert_eq(battle.tutorial_guide.current_step_index, 2, "Now on tut01_march")

	battle.session.set_fast_ai(true)
	battle.fsm.end_player_turn()
	await pump_frames(2)
	# Force enemy u201 onto (3,3) so scripted destination (3,3) is blocked in Round 2
	var e201: BattleUnit = ctx.get_unit(201)
	e201.hex = HexMath.odd_r_to_axial(Vector2i(3, 3))
	ctx.sync_unit_presence(e201)

	# In IDLE on Round 2, beacon must guide player to select a ready unit first (not blocked (3,3))
	var g_idle2: Dictionary = TutorialGuideLogic.compute_guidance(battle.tutorial_guide.get_current_step(), battle.session, battle.fsm)
	assert_eq(g_idle2["label"], "CHỌN QUÂN", "Idle Round 2 march step must prompt selecting a ready unit")
	assert_ne(g_idle2["world_odd_r"], Vector2i(3, 3), "Must not point at enemy-occupied (3,3) in IDLE")

	# Select u101 -> march beacon must pick a real reachable hex (not enemy-occupied (3,3))
	battle.fsm.handle_hex_tap(u101.hex)
	await pump_frames(1)
	var mv_odd: Vector2i = battle.map_view.pixel_to_odd_r(battle.tutorial_beacon.position)
	assert_ne(mv_odd, Vector2i(3, 3), "Must pick reachable unblocked hex instead of enemy-occupied (3,3)")
	assert_true(battle.fsm.move_hexes.has(HexMath.odd_r_to_axial(mv_odd)), "Suggested march hex must be reachable")
