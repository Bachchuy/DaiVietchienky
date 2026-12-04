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


func test_unit_quick_card_flow_and_screen_reachability() -> void:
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

	# 1. Selecting unit shows UnitQuickCard while UnitInspector stays hidden (DEC-026)
	var unit_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 3))
	battle.fsm.handle_hex_tap(unit_hex)
	await pump_frames(2)
	assert_true(battle.unit_quick_card.visible, "UnitQuickCard must appear when selecting a unit")
	assert_false(battle.unit_inspector.visible, "UnitInspector modal must remain closed until [!] is clicked")
	assert_button_reachable(battle.unit_quick_card.detail_button, Vector2.ZERO, "UnitQuickCard.Detail")
	assert_button_reachable(battle.unit_quick_card.close_button, Vector2.ZERO, "UnitQuickCard.Close")

	# 2. Clicking detail button on UnitQuickCard opens UnitInspector
	push_click_control(battle.unit_quick_card.detail_button)
	await pump_frames(2)
	assert_true(battle.unit_inspector.visible, "UnitQuickCard [!] must open full UnitInspector")
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(1)

	# 3. Cancel + tapping empty hex hides UnitQuickCard and shows TerrainInfoCard
	battle.fsm.handle_cancel()
	await pump_frames(1)
	assert_false(battle.unit_quick_card.visible)
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(4, 2)))
	await pump_frames(2)
	assert_false(battle.unit_quick_card.visible)
	assert_true(battle.terrain_info_card.visible)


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
