extends GdTestCase
## Unit & UI reachability tests for MainMenu (4-button layout), Triều Đình (CourtScreen), and Danh Tướng (GeneralsScreen).

const TEST_SAVE_DIR := "user://saves_test_court"


func _clean_test_dir() -> void:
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
	_clean_test_dir()


func after_each() -> void:
	cleanup_tracked_nodes()
	_clean_test_dir()


func test_court_profile_defaults_slots_and_recruitment_rules() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	var prof: Dictionary = CourtProfile.ensure_defaults({})
	assert_eq(int(prof["court_level"]), 2)
	assert_eq(int(prof["gold"]), 2100)
	assert_eq(int(prof["medals"]), 245)
	assert_eq(CourtProfile.get_owned_general_ids(prof), [1008])
	assert_eq(CourtProfile.get_unlocked_slot_count(2), 3)

	var slots: Array[Dictionary] = CourtProfile.get_slot_descriptors(prof, reg)
	assert_eq(slots.size(), 10)
	assert_eq(slots[0]["state"], "owned")
	assert_eq(int(slots[0]["general_id"]), 1008)
	assert_eq(slots[1]["state"], "empty")
	assert_eq(slots[2]["state"], "empty")
	assert_eq(slots[3]["state"], "locked")
	assert_eq(int(slots[3]["unlock_level"]), 3)

	# Reject enemy general
	var enemy_gen: GeneralDef = reg.get_general(9001)
	var enemy_res: Dictionary = CourtProfile.recruit_general(prof, enemy_gen)
	assert_false(bool(enemy_res["ok"]), "Cannot recruit enemy faction general")

	# Recruit Tran Quoc Tuan (red: 1500 gold, 120 medals)
	var tqt: GeneralDef = reg.get_general(1001)
	var ok_res: Dictionary = CourtProfile.recruit_general(prof, tqt)
	assert_true(bool(ok_res["ok"]), "Must recruit Tran Quoc Tuan with starting funds")
	var updated: Dictionary = ok_res["profile"] as Dictionary
	assert_eq(int(updated["gold"]), 600)
	assert_eq(int(updated["medals"]), 125)
	assert_eq(CourtProfile.get_owned_general_ids(updated), [1008, 1001])

	# Duplicate rejected
	var dup_res: Dictionary = CourtProfile.recruit_general(updated, tqt)
	assert_false(bool(dup_res["ok"]), "Cannot recruit already owned general")

	# Insufficient currency for Tran Quang Khai (red: 1500 gold > 600)
	var tqk: GeneralDef = reg.get_general(1002)
	var poor_res: Dictionary = CourtProfile.recruit_general(updated, tqk)
	assert_false(bool(poor_res["ok"]), "Must reject recruitment when gold is insufficient")

	# Slot cap check with infinite funds
	updated["gold"] = 99999
	updated["medals"] = 9999
	var r3: Dictionary = CourtProfile.recruit_general(updated, tqk)
	assert_true(bool(r3["ok"]), "Slot 3/3 must succeed")
	var lpt: GeneralDef = reg.get_general(1009)
	var r4: Dictionary = CourtProfile.recruit_general(r3["profile"] as Dictionary, lpt)
	assert_false(bool(r4["ok"]), "Slot 4 must reject at Court Lv.2 (cap 3)")


func test_main_menu_court_button_and_archive_layout() -> void:
	var menu: MainMenuScreen = (ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenuScreen
	menu.save_dir = TEST_SAVE_DIR
	track_node(menu)
	await pump_frames(2)

	assert_true(menu.court_button.text.contains("TRIỀU ĐÌNH"), "3rd menu button must be localized to TRIỀU ĐÌNH")
	assert_true(menu.get_combined_minimum_size().y <= 720.0, "MainMenu minimum height must fit 1280x720")
	assert_button_reachable(menu.start_button, Vector2.ZERO, "MainMenu.Start")
	assert_button_reachable(menu.conquest_button, Vector2.ZERO, "MainMenu.Conquest")
	assert_button_reachable(menu.court_button, Vector2.ZERO, "MainMenu.Court")
	assert_button_reachable(menu.archive_button, Vector2.ZERO, "MainMenu.Archive")
	assert_button_reachable(menu.icon_settings_button, Vector2.ZERO, "MainMenu.SettingsIcon")
	assert_button_reachable(menu.icon_audio_button, Vector2.ZERO, "MainMenu.AudioIcon")
	assert_button_reachable(menu.icon_codex_button, Vector2.ZERO, "MainMenu.CodexIcon")

	var court_emitted: Array[bool] = [false]
	menu.court_requested.connect(func() -> void: court_emitted[0] = true)
	push_click_control(menu.court_button)
	await pump_frames(1)
	assert_true(court_emitted[0], "Clicking TRIỀU ĐÌNH must emit court_requested")

	push_click_control(menu.conquest_button)
	await pump_frames(1)
	assert_true(menu.info_modal.visible, "Clicking CHINH PHẠT must open InfoModal")
	assert_button_reachable(menu.info_modal.confirm_button, Vector2.ZERO, "MainMenu.InfoModal.Confirm")
	push_click_control(menu.info_modal.confirm_button)
	await pump_frames(1)
	assert_false(menu.info_modal.visible)

	push_click_control(menu.icon_settings_button)
	await pump_frames(1)
	assert_true(menu.settings_modal.visible, "Clicking Settings icon must open SettingsModal")
	assert_button_reachable(menu.settings_modal.confirm_button, Vector2.ZERO, "MainMenu.SettingsModal.Confirm")
	push_click_control(menu.settings_modal.confirm_button)
	await pump_frames(1)
	assert_false(menu.settings_modal.visible)


func test_court_screen_hub_drawer_and_navigation() -> void:
	var court: CourtScreen = (ResourceLoader.load("res://ui/court/court_screen.tscn") as PackedScene).instantiate() as CourtScreen
	court.save_dir = TEST_SAVE_DIR
	track_node(court)
	await pump_frames(2)

	assert_button_reachable(court.top_bar.back_button, Vector2.ZERO, "Court.TopBar.Back")
	assert_button_reachable(court.top_bar.add_currency_button, Vector2.ZERO, "Court.TopBar.Add")
	assert_button_reachable(court.expedition_button, Vector2.ZERO, "Court.Expedition")
	assert_button_reachable(court.generals_button, Vector2.ZERO, "Court.Generals")
	assert_button_reachable(court.inventory_button, Vector2.ZERO, "Court.Inventory")
	assert_button_reachable(court.shop_button, Vector2.ZERO, "Court.Shop")
	assert_button_reachable(court.rewards_button, Vector2.ZERO, "Court.Rewards")
	assert_button_reachable(court.chronicle_button, Vector2.ZERO, "Court.Chronicle")
	assert_button_reachable(court.honors_button, Vector2.ZERO, "Court.Honors")
	assert_button_reachable(court.drawer_toggle_button, Vector2.ZERO, "Court.DrawerToggle")
	assert_button_reachable(court.infantry_tactic_button, Vector2.ZERO, "Court.InfantryTactic")
	assert_button_reachable(court.suppression_button, Vector2.ZERO, "Court.Suppression")

	assert_eq(court.building_pins.size(), 10, "Court hub must display all 10 buildings")
	for key_str: String in court.building_pins.keys():
		var pin: CourtBuildingPin = court.building_pins[key_str] as CourtBuildingPin
		assert_button_reachable(pin.action_button, Vector2.ZERO, "Court.Building.%s" % key_str)

	# Toggle right tactics drawer
	assert_true(court.drawer_panel.visible)
	push_click_control(court.drawer_toggle_button)
	await pump_frames(1)
	assert_false(court.drawer_panel.visible)
	push_click_control(court.drawer_toggle_button)
	await pump_frames(1)
	assert_true(court.drawer_panel.visible)

	# Click building pin opens modal
	var chinh_dien: CourtBuildingPin = court.building_pins["chinh_dien"] as CourtBuildingPin
	push_click_control(chinh_dien.action_button)
	await pump_frames(1)
	assert_true(court.info_modal.visible)
	assert_true(court.info_modal.title_label.text.contains("CHÍNH ĐIỆN"))
	assert_button_reachable(court.info_modal.confirm_button, Vector2.ZERO, "Court.InfoModal.Confirm")
	push_click_control(court.info_modal.confirm_button)
	await pump_frames(1)
	assert_false(court.info_modal.visible)

	# Click Danh Tướng emits generals_requested
	var gen_emitted: Array[bool] = [false]
	court.generals_requested.connect(func() -> void: gen_emitted[0] = true)
	push_click_control(court.generals_button)
	await pump_frames(1)
	assert_true(gen_emitted[0], "Clicking DANH TƯỚNG must emit generals_requested")


func test_generals_screen_slots_detail_and_recruit_persistence() -> void:
	var gens: GeneralsScreen = (ResourceLoader.load("res://ui/court/generals_screen.tscn") as PackedScene).instantiate() as GeneralsScreen
	gens.save_dir = TEST_SAVE_DIR
	track_node(gens)
	await pump_frames(2)

	assert_eq(gens.count_value_label.text, "1 / 3")
	assert_eq(gens.slot_cards.size(), 10)
	assert_true(gens.get_combined_minimum_size().y <= 720.0, "GeneralsScreen minimum height must fit 1280x720")
	assert_not_inside_scroll_container(gens.recruit_button, "Generals.RecruitButton")
	assert_not_inside_scroll_container(gens.top_bar.back_button, "Generals.BackButton")
	assert_button_reachable(gens.top_bar.back_button, Vector2.ZERO, "Generals.Back")
	assert_button_reachable(gens.recruit_button, Vector2.ZERO, "Generals.Recruit")
	assert_button_reachable(gens.slot_cards[0].action_button, Vector2.ZERO, "Generals.Slot0")
	assert_button_reachable(gens.slot_cards[1].action_button, Vector2.ZERO, "Generals.Slot1Empty")
	assert_button_reachable(gens.slot_cards[3].action_button, Vector2.ZERO, "Generals.Slot3Locked")

	# Click owned general opens EasyTech-style GeneralInfoModal
	push_click_control(gens.slot_cards[0].action_button)
	await pump_frames(1)
	assert_true(gens.general_info_modal.visible, "Clicking owned general must open GeneralInfoModal")
	assert_true(gens.general_info_modal.title_label.text.contains("TRẦN THÁI TÔNG"))
	var king := Portraits.defaults().general(1008)
	assert_not_null(king)
	assert_eq(gens.slot_cards[0].portrait_rect.texture, king)
	assert_eq(gens.general_info_modal.portrait_rect.texture, king)
	assert_true(gens.general_info_modal.gear_slots_vbox.visible, "Owned general info must display gear slots")
	assert_false(gens.general_info_modal.recruit_button.visible, "Owned general info must hide Recruit button")
	assert_eq(gens.general_info_modal.capability_list.get_child_count(), 4)
	assert_eq(gens.general_info_modal.skills_row.get_child_count(), 4)
	assert_button_reachable(gens.general_info_modal.confirm_button, Vector2.ZERO, "GeneralInfo.Confirm")
	push_click_control(gens.general_info_modal.confirm_button)
	await pump_frames(1)
	assert_false(gens.general_info_modal.visible)

	# Click locked slot explains Court level requirement
	push_click_control(gens.slot_cards[3].action_button)
	await pump_frames(1)
	assert_true(gens.detail_modal.visible)
	assert_true(gens.detail_modal.body_label.text.contains("Cấp 3"))
	push_click_control(gens.detail_modal.confirm_button)
	await pump_frames(1)
	assert_false(gens.detail_modal.visible)

	# Click empty '+' slot opens RecruitModal above slot cards as 5-column parchment grid
	push_click_control(gens.slot_cards[1].action_button)
	await pump_frames(1)
	assert_true(gens.recruit_modal.visible)
	assert_gt(gens.recruit_modal.z_index, gens.slot_cards[0].z_index, "RecruitModal must render in front of general portraits")
	assert_gt(gens.detail_modal.z_index, gens.recruit_modal.z_index, "DetailModal must render above RecruitModal")
	assert_gt(gens.general_info_modal.z_index, gens.recruit_modal.z_index, "GeneralInfoModal must render above RecruitModal")
	var rec_grid: GridContainer = gens.recruit_modal.find_child("RecruitGrid", true, false) as GridContainer
	assert_not_null(rec_grid, "RecruitModal must display candidates in a GridContainer")
	assert_eq(rec_grid.columns, 5, "RecruitModal grid must have 5 columns")
	assert_true((gens.recruit_modal.get_node("Center/Panel") as Control).get_combined_minimum_size().y <= 680.0, "RecruitModal must fit inside 720px viewport")
	assert_has(gens.recruit_rows, 1001, "RecruitModal must list Tran Quoc Tuan")
	var row_tqt: RecruitGeneralRow = gens.recruit_rows[1001] as RecruitGeneralRow
	assert_button_reachable(row_tqt.inspect_button, Vector2.ZERO, "Generals.InspectRow1001")
	push_click_control(row_tqt.inspect_button)
	await pump_frames(1)
	assert_true(gens.general_info_modal.visible, "Clicking candidate portrait must open GeneralInfoModal preview")
	assert_false(gens.general_info_modal.gear_slots_vbox.visible, "Recruit preview must hide owned gear slots")
	assert_true(gens.general_info_modal.recruit_button.visible, "Recruit preview must display recruit button")
	assert_button_reachable(gens.general_info_modal.recruit_button, Vector2.ZERO, "GeneralInfo.Recruit")
	push_click_control(gens.general_info_modal.recruit_button)
	await pump_frames(2)

	assert_false(gens.general_info_modal.visible, "GeneralInfoModal closes after recruiting")
	assert_false(gens.recruit_modal.visible, "RecruitModal closes after recruiting")
	assert_true(gens.detail_modal.visible, "Success confirmation opens DetailModal")
	assert_eq(gens.count_value_label.text, "2 / 3")
	assert_eq(gens.top_bar.gold_label.text, "600")
	assert_eq(gens.top_bar.medals_label.text, "125")

	# Re-instantiate GeneralsScreen to confirm persistence in player_profile.json
	push_click_control(gens.detail_modal.confirm_button)
	await pump_frames(1)
	gens.visible = false
	var gens2: GeneralsScreen = (ResourceLoader.load("res://ui/court/generals_screen.tscn") as PackedScene).instantiate() as GeneralsScreen
	gens2.save_dir = TEST_SAVE_DIR
	track_node(gens2)
	await pump_frames(2)
	assert_eq(gens2.count_value_label.text, "2 / 3", "Recruited general must persist in player_profile.json")
	assert_ge(gens2.slot_cards[0].custom_minimum_size.y, 420.0, "General slot cards must use large bust height")
	assert_gt(gens2.slot_cards[0].portrait_rect.size.y, 370.0, "Owned general portrait must fill large bust slot")
	assert_true(gens2.slot_cards[2].silhouette_rect.visible and gens2.slot_cards[2].center_symbol_label.text == "+", "Empty slot must display '+' over silhouette")
	assert_true(gens2.slot_cards[3].silhouette_rect.visible and gens2.slot_cards[3].lock_icon.visible, "Locked slot must display lock over silhouette")

	# Horizontal swipe drag scrolls slots without triggering DetailModal
	var vp: Viewport = gens2.get_viewport()
	var start_local: Vector2 = gens2.slots_scroll.get_global_rect().get_center()
	var end_local: Vector2 = start_local + Vector2(-180.0, 0.0)
	var start_pt: Vector2 = vp.get_final_transform() * start_local
	var end_pt: Vector2 = vp.get_final_transform() * end_local
	var mb_down := InputEventMouseButton.new()
	mb_down.button_index = MOUSE_BUTTON_LEFT
	mb_down.button_mask = MOUSE_BUTTON_MASK_LEFT
	mb_down.pressed = true
	mb_down.position = start_pt
	mb_down.global_position = start_pt
	vp.push_input(mb_down)
	var mm := InputEventMouseMotion.new()
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	mm.position = end_pt
	mm.global_position = end_pt
	mm.relative = end_pt - start_pt
	vp.push_input(mm)
	var mb_up := InputEventMouseButton.new()
	mb_up.button_index = MOUSE_BUTTON_LEFT
	mb_up.button_mask = 0 as MouseButtonMask
	mb_up.pressed = false
	mb_up.position = end_pt
	mb_up.global_position = end_pt
	vp.push_input(mb_up)
	await pump_frames(2)
	assert_gt(gens2.slots_scroll.scroll_horizontal, 100, "Horizontal swipe drag must scroll Generals carousel")
	assert_false(gens2.detail_modal.visible, "Swiping must not accidentally open DetailModal")


func test_captured_enemy_generals_unlock_pricing_and_assign_guard() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	for gid: int in [1003, 1004, 9002, 9003]:
		assert_not_null(reg.get_general(gid), "New general %d must load from registry" % gid)

	var prof: Dictionary = CourtProfile.ensure_defaults({})
	var g9004: GeneralDef = reg.get_general(9004)
	var g9003: GeneralDef = reg.get_general(9003)
	var g9002: GeneralDef = reg.get_general(9002)
	var g9001: GeneralDef = reg.get_general(9001)

	# 1. Undefeated enemy generals must NOT appear in recruitable candidates
	var cands_before: Array[GeneralDef] = CourtProfile.get_recruitable_generals(prof, reg)
	for cand: GeneralDef in cands_before:
		assert_ne(cand.general_id, 9004, "Undefeated 9004 must not be recruitable")
		assert_ne(cand.general_id, 9002, "Undefeated 9002 must not be recruitable")
	assert_false(bool(CourtProfile.can_recruit_general(prof, g9004)["ok"]))

	# 2. Defeat 9004 in Stage 10101 -> record_battle_defeats unlocks 9004 with +1 tier pricing
	var stage: StageDef = reg.get_stage(10101)
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, reg, 1258)
	var u201: BattleUnit = ctrl.ctx.get_unit(201)
	assert_true(u201 != null and u201.general_def != null and u201.general_def.general_id == 9004)
	u201.cur_hp = 0
	ctrl.ctx.sync_unit_presence(u201)

	prof = CapturedGenerals.record_battle_defeats(prof, ctrl.ctx)
	assert_true(CapturedGenerals.get_defeated_ids(prof).has(9004), "Defeating 9004 must record capture eligibility")
	var found_9004: bool = false
	for cand: GeneralDef in CourtProfile.get_recruitable_generals(prof, reg):
		if cand.general_id == 9004:
			found_9004 = true
			break
	assert_true(found_9004, "Captured 9004 must appear in recruitable candidates")
	assert_eq(CourtProfile.get_recruit_cost(g9004), {"gold": 1800, "medals": 160})
	assert_eq(CourtProfile.get_recruit_cost(g9002), {"gold": 1800, "medals": 160})
	assert_eq(CourtProfile.get_recruit_cost(g9003), {"gold": 1500, "medals": 120})

	var rec_res: Dictionary = CourtProfile.recruit_general(prof, g9004)
	assert_true(bool(rec_res["ok"]), "Must recruit defeated enemy general 9004 with starting funds (2100g/245m >= 1800g/160m)")
	prof = rec_res["profile"] as Dictionary
	assert_true(CourtProfile.is_general_owned(prof, 9004))

	# 3. AssignGeneralCommand guard: blocked when enemy general is active on enemy faction; allowed otherwise
	var assign_blocked := AssignGeneralCommand.new(1, 103, 9004, [1008, 9004, 9001])
	var res_blocked: Dictionary = ctrl.submit_command(assign_blocked)
	assert_false(bool(res_blocked["ok"]), "Cannot assign 9004 to player when 9004 is on enemy side in this battle")
	assert_true(str(res_blocked.get("reason", "")).contains("phe địch"))

	var assign_unowned := AssignGeneralCommand.new(1, 103, 9001, [1008, 9004])
	assert_false(bool(ctrl.submit_command(assign_unowned)["ok"]), "Cannot assign unowned enemy general 9001")

	var assign_ok := AssignGeneralCommand.new(1, 103, 9001, [1008, 9004, 9001])
	var res_ok: Dictionary = ctrl.submit_command(assign_ok)
	assert_true(bool(res_ok["ok"]), "Owned captured general 9001 not present on enemy side can lead player unit")
	assert_eq(ctrl.ctx.get_unit(103).general_def.general_id, g9001.general_id)

	# 4. UI labels for Hang tuong
	var row: RecruitGeneralRow = (ResourceLoader.load("res://ui/court/recruit_general_row.tscn") as PackedScene).instantiate() as RecruitGeneralRow
	track_node(row)
	await pump_frames(1)
	row.bind_candidate(g9004, prof)
	var captured := Portraits.defaults().general(g9004.general_id)
	if expects_dev_pack():
		assert_not_null(captured)
	else:
		assert_null(captured)
	assert_eq(row.portrait_rect.texture, captured)
	assert_true(row.name_label.text.contains("Hàng tướng"), "RecruitGeneralRow must label captured enemy general")

	var modal: GeneralInfoModal = (ResourceLoader.load("res://ui/court/general_info_modal.tscn") as PackedScene).instantiate() as GeneralInfoModal
	track_node(modal)
	await pump_frames(1)
	modal.open_general(g9004, prof, true, {})
	assert_eq(modal.portrait_rect.texture, captured)
	assert_true(modal.rarity_label.text.contains("Hàng tướng"), "GeneralInfoModal must show Hang tuong status")
	assert_true(modal.bio_hint_label.text.contains("Giả định"), "GeneralInfoModal bio hint must note what_if")
