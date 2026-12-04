extends GdTestCase
## Design System verification: Theme Type Variations, OFL fonts, 36-icon UiIcons atlas,
## zero gc_rome/emoji leaks in ui/scenes, zero asset leaks in sim/, UnitQuickCard flow, and reachability.

const FORBIDDEN_EMOJIS: Array[String] = [
	"⚔", "🗺", "🏛", "⌛", "🪙", "🌾", "⚙", "✨", "🔥", "📜", "⏸", "⚡",
	"🥾", "👁", "🎁", "🏆", "🔒", "◀", "▶", "✕", "🔔", "🛡", "⭐", "👑",
	"💰", "🎖", "🏅", "❤", "⛵", "🔧", "★", "☆", "✓", "▼", "☁", "❓",
	"⚖", "⛔", "⚠", "👤", "🪨", "🐎",
]


func test_theme_fonts_variations_and_icon_atlas() -> void:
	var theme: Theme = ResourceLoader.load("res://ui/common/theme.tres") as Theme
	assert_not_null(theme, "theme.tres must load")
	assert_not_null(theme.default_font, "theme.tres must configure Vietnamese default_font")

	var expected_variations: Array[StringName] = [
		&"PanelHudDark", &"PanelModal", &"PanelParchment", &"PanelPill", &"PanelCardDark", &"HeaderRibbon",
		&"ButtonPrimary", &"ButtonSecondary", &"ButtonDanger", &"ButtonIconSquare", &"ButtonEndTurn",
		&"ButtonTab", &"ButtonStageOpen", &"ButtonStageLocked",
		&"LabelTitleGold", &"LabelHeading", &"LabelInk", &"LabelMuted", &"LabelStat",
	]
	for v: StringName in expected_variations:
		assert_false(theme.get_type_variation_base(v).is_empty(), "Missing Theme variation: %s" % v)

	for key: StringName in UiIcons.ALL_KEYS:
		var tex: AtlasTexture = UiIcons.get_icon(key) as AtlasTexture
		assert_not_null(tex, "Missing UiIcons AtlasTexture for key: %s" % key)
		assert_not_null(tex.atlas, "UiIcons atlas image missing for key: %s" % key)
		assert_eq(tex.region.size, Vector2(64.0, 64.0), "UiIcons cell must be 64x64: %s" % key)


func test_ui_scenes_clean_of_placeholders_and_emojis_and_sim_clean() -> void:
	var ui_files: Array[String] = []
	_collect_files("res://ui", [".gd", ".tscn", ".tres"], ui_files)
	_collect_files("res://scenes", [".gd", ".tscn", ".tres"], ui_files)
	assert_gt(ui_files.size(), 10, "Must scan ui/ and scenes/ files")

	for path: String in ui_files:
		var txt: String = FileAccess.get_file_as_string(path)
		assert_false(txt.contains("assets_placeholder/gc_rome"), "Placeholder gc_rome leaked into UI: %s" % path)
		for em: String in FORBIDDEN_EMOJIS:
			assert_false(txt.contains(em), "Unicode emoji '%s' leaked into UI: %s" % [em, path])

	var sim_files: Array[String] = []
	_collect_files("res://sim", [".gd"], sim_files)
	for spath: String in sim_files:
		var stxt: String = FileAccess.get_file_as_string(spath)
		assert_false(stxt.contains("res://assets_"), "Asset path leaked into sim/: %s" % spath)


func test_terrain_card_unit_info_assign_general_and_unified_generals() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var test_save_dir := "user://saves_test_ui_design"
	var sm := BattleSaveManager.new(test_save_dir)
	var prof: Dictionary = CourtProfile.ensure_defaults({})
	prof["owned_general_ids"] = [1008, 1002]
	sm.save_player_profile(prof)

	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = test_save_dir
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(10101, 1258, reg))
	await pump_frames(2)
	while battle.modals.active_modal == BattleModalsLayer.ActiveModal.DIALOGUE:
		push_click_control(battle.modals.dialogue_modal.confirm_button)
		await pump_frames(2)

	var ctx: BattleContext = battle.session.get_context()
	var leaderless: Array[BattleUnit] = []
	for u: BattleUnit in ctx.get_faction_units(1, true):
		if u.general_def == null:
			leaderless.append(u)
	assert_gt(leaderless.size(), 1, "Stage 10101 must have at least 2 leaderless player units for assign general test")
	var target_u: BattleUnit = leaderless[0]
	var other_u: BattleUnit = leaderless[1]

	# 1. Tapping a unit shows top-left TerrainInfoCard, keeps UnitInspector closed, enables [i] & [general] buttons
	battle.fsm.handle_hex_tap(target_u.hex)
	await pump_frames(2)
	assert_true(battle.terrain_info_card.visible, "Tapping unit hex must still show top-left TerrainInfoCard")
	assert_false(battle.unit_inspector.visible, "Unit info must NOT auto-open on unit tap")
	assert_button_reachable(battle.command_dock.inspect_button, Vector2.ZERO, "CommandDock.Inspect")
	assert_true(battle.command_dock.assign_general_button.visible and not battle.command_dock.assign_general_button.disabled)
	assert_button_reachable(battle.command_dock.assign_general_button, Vector2.ZERO, "CommandDock.AssignGeneral")

	# 2. Clicking [i] button opens UnitInspector on demand
	push_click_control(battle.command_dock.inspect_button)
	await pump_frames(2)
	assert_true(battle.unit_inspector.visible, "Clicking [i] must open UnitInspector")
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(1)

	# 3. Clicking General helmet opens AssignGeneralModal; assigning 1002 attaches general & locks button
	push_click_control(battle.command_dock.assign_general_button)
	await pump_frames(2)
	assert_true(battle.assign_general_modal.visible, "AssignGeneralButton must open AssignGeneralModal")
	var pick_btn: Button = battle.assign_general_modal.assign_buttons.get(1002, null) as Button
	assert_not_null(pick_btn, "Owned general 1002 must appear in AssignGeneralModal")
	assert_false(pick_btn.disabled)
	push_click_control(pick_btn)
	await pump_frames(2)
	assert_false(battle.assign_general_modal.visible)
	assert_not_null(target_u.general_def)
	assert_eq(target_u.general_def.general_id, 1002)
	var uv: UnitView = battle.unit_layer.get_unit_view(target_u.unit_id)
	assert_not_null(uv)
	assert_true(uv.general_portrait_pin.visible, "UnitView must display general portrait pin right after assignment")
	assert_true(battle.command_dock.assign_general_button.disabled, "Already-led unit cannot assign another general")

	# 4. Cannot deploy same general twice onto another unit
	var dup_cmd := AssignGeneralCommand.new(1, other_u.unit_id, 1002, [1008, 1002])
	assert_false(bool(dup_cmd.validate(ctx).get("ok", true)), "Already-deployed general cannot be assigned twice")

	# 5. CampaignScreen and CourtScreen share unified GeneralsScreen & return routing
	var camp: CampaignScreen = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate() as CampaignScreen
	camp.auto_load_world_map = false
	track_node(camp)
	await pump_frames(1)
	var camp_gen_emitted: Array[bool] = [false]
	camp.generals_requested.connect(func() -> void: camp_gen_emitted[0] = true)
	push_click_control(camp.generals_button)
	await pump_frames(1)
	assert_true(camp_gen_emitted[0], "Campaign GeneralsButton must emit generals_requested")
	assert_eq(SceneRouter.generals_return_target, &"campaign", "Generals opened from Campaign must remember campaign return target")
	SceneRouter.generals_return_target = &"court"

	var d: DirAccess = DirAccess.open(test_save_dir)
	if d != null:
		d.list_dir_begin()
		var f: String = d.get_next()
		while not f.is_empty():
			if not d.current_is_dir():
				d.remove(f)
			f = d.get_next()
		d.list_dir_end()
		DirAccess.remove_absolute(test_save_dir)


func test_all_screens_layout_and_button_reachability() -> void:
	var menu: MainMenuScreen = (ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenuScreen
	track_node(menu)
	await pump_frames(1)
	assert_button_reachable(menu.start_button, Vector2.ZERO, "Design.MainMenu.Start")
	assert_button_reachable(menu.conquest_button, Vector2.ZERO, "Design.MainMenu.Conquest")
	assert_button_reachable(menu.court_button, Vector2.ZERO, "Design.MainMenu.Court")
	assert_button_reachable(menu.archive_button, Vector2.ZERO, "Design.MainMenu.Archive")

	var camp: CampaignScreen = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate() as CampaignScreen
	camp.auto_load_world_map = false
	track_node(camp)
	await pump_frames(1)
	assert_button_reachable(camp.back_button, Vector2.ZERO, "Design.Campaign.Back")
	assert_button_reachable(camp.stage_01_button, Vector2.ZERO, "Design.Campaign.Stage01")
	assert_button_reachable(camp.chapter_00_button, Vector2.ZERO, "Design.Campaign.Ch00")
	assert_button_reachable(camp.chapter_01_button, Vector2.ZERO, "Design.Campaign.Ch01")

	var brief: StageBriefingScreen = (ResourceLoader.load("res://ui/campaign/stage_briefing_screen.tscn") as PackedScene).instantiate() as StageBriefingScreen
	brief.auto_load_stage = false
	track_node(brief)
	await pump_frames(1)
	assert_button_reachable(brief.back_button, Vector2.ZERO, "Design.Briefing.Back")
	assert_button_reachable(brief.deploy_button, Vector2.ZERO, "Design.Briefing.Deploy")
	assert_null(brief.find_child("SpeakerRibbon", true, false), "Briefing must not frame speaker name in SpeakerRibbon")
	var brief_box: Control = brief.get_node_or_null("HudLayer/BottomBar/DialogueBox") as Control
	assert_not_null(brief_box)
	assert_gt(brief.portrait_rect.offset_right, brief_box.offset_left, "Briefing portrait must overlap dialogue bar")
	assert_true(is_zero_approx(brief_box.offset_bottom) and is_zero_approx(brief.portrait_rect.offset_bottom), "Briefing portrait and dialogue bar must sit flush at bottom")
	assert_gt(brief.portrait_rect.z_index, brief_box.z_index, "Briefing portrait must render in front of dialogue bar")

	var dlg: DialogueBox = (ResourceLoader.load("res://ui/battle_hud/dialogue_box.tscn") as PackedScene).instantiate() as DialogueBox
	track_node(dlg)
	await pump_frames(1)
	assert_null(dlg.find_child("TitleRibbon", true, false), "DialogueBox must not frame speaker name in TitleRibbon")
	var dummy_tex: Texture2D = UiIcons.get_icon(&"general")
	dlg.open_dialogue("Trần Quốc Tuấn", "Thử nghiệm gắn chân dung vào thanh hội thoại.", dummy_tex)
	await pump_frames(1)
	assert_gt(dlg.portrait_rect.offset_right, dlg.panel.offset_left, "DialogueBox portrait must overlap dialogue bar")
	assert_true(is_zero_approx(dlg.panel.offset_bottom) and is_zero_approx(dlg.portrait_rect.offset_bottom), "DialogueBox portrait and dialogue bar must sit flush at bottom")
	assert_gt(dlg.portrait_rect.z_index, dlg.panel.z_index, "DialogueBox portrait must render in front of dialogue bar")


func _collect_files(dir_path: String, exts: Array[String], out: Array[String]) -> void:
	var d: DirAccess = DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var entry: String = d.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			var full: String = dir_path + "/" + entry
			if d.current_is_dir():
				_collect_files(full, exts, out)
			else:
				for ext: String in exts:
					if entry.ends_with(ext):
						out.append(full)
						break
		entry = d.get_next()
	d.list_dir_end()
