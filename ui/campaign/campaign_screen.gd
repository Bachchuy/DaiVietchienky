class_name CampaignScreen
extends Control
## EasyTech-styled Campaign World Map: Chapter 0 Tutorial + Vietnam Master Map + Stage Medallions + Right Chapter Sidebar.

signal back_to_menu_requested()
signal stage_selected(stage_id: int)

const MASTER_MAP_PATH := "res://data/maps/vietnam_master_map.res"
const REGISTRY_PATH := "res://data/registry.tres"

@export var auto_load_world_map: bool = true

@onready var map_view: BattleMapView = $MapLayer/BattleMap
@onready var camera: BattleCameraController = $MapLayer/CampaignCamera
@onready var back_button: Button = $HudLayer/TopBanner/HBox/BackButton
@onready var title_label: Label = $HudLayer/TopBanner/HBox/TitleLabel
@onready var gold_info_label: Label = $HudLayer/TopBanner/HBox/GoldInfo
@onready var stage_pin_anchor: Control = $HudLayer/StagePinAnchor
@onready var stage_01_button: Button = $HudLayer/StagePinAnchor/Stage01Button
@onready var stage_02_button: Button = $HudLayer/StagePinAnchor/Stage02Button
@onready var tutorial_panel: PanelContainer = $HudLayer/TutorialChapterPanel
@onready var tutorial_cards_row: HBoxContainer = $HudLayer/TutorialChapterPanel/Margin/VBox/Scroll/CardsRow
@onready var chapter_list: VBoxContainer = $HudLayer/ChapterSidebar/Scroll/ChapterVBox
@onready var chapter_00_button: Button = $HudLayer/ChapterSidebar/Scroll/ChapterVBox/Chapter00Button
@onready var chapter_01_button: Button = $HudLayer/ChapterSidebar/Scroll/ChapterVBox/Chapter01Button
@onready var chapter_02_button: Button = $HudLayer/ChapterSidebar/Scroll/ChapterVBox/Chapter02Button
@onready var chapter_03_button: Button = $HudLayer/ChapterSidebar/Scroll/ChapterVBox/Chapter03Button
@onready var generals_button: Button = $HudLayer/BottomActions/GeneralsButton
@onready var archive_button: Button = $HudLayer/BottomActions/ArchiveButton
@onready var info_modal: ModalFrame = $HudLayer/InfoModal

var active_campaign_id: StringName = &"tran_1258"
var tutorial_stage_buttons: Dictionary = {}
var _registry: DataRegistry = null
var _world_map: WorldMapDef = null


func _ready() -> void:
	UiIcons.set_button_icon(back_button, &"back", 16)
	UiIcons.set_button_icon(stage_01_button, &"sword", 18)
	UiIcons.set_button_icon(stage_02_button, &"lock", 16)
	UiIcons.set_button_icon(chapter_00_button, &"scroll", 20)
	UiIcons.set_button_icon(chapter_01_button, &"sword", 20)
	UiIcons.set_button_icon(chapter_02_button, &"lock", 16)
	UiIcons.set_button_icon(chapter_03_button, &"lock", 16)
	UiIcons.set_button_icon(generals_button, &"shield", 18)
	UiIcons.set_button_icon(archive_button, &"codex", 18)
	for b: Button in [back_button, stage_01_button, chapter_00_button, chapter_01_button, generals_button]:
		UiMotion.bind_button_feedback(b)

	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)
	if stage_01_button != null:
		stage_01_button.pressed.connect(func() -> void: _open_stage(10101))
	if chapter_00_button != null:
		chapter_00_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			select_chapter(&"tutorial")
		)
	if chapter_01_button != null:
		chapter_01_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			select_chapter(&"tran_1258")
		)
	if generals_button != null:
		generals_button.pressed.connect(_on_generals_pressed)
	if info_modal != null:
		info_modal.confirmed.connect(func() -> void: info_modal.close_modal())
		info_modal.cancelled.connect(func() -> void: info_modal.close_modal())

	_load_master_map_and_bind()
	_rebuild_tutorial_chapter_cards()
	var initial_cid: StringName = &"tran_1258"
	if SceneRouter != null and SceneRouter.pending_campaign_id == &"tutorial":
		initial_cid = &"tutorial"
	select_chapter(initial_cid)


func _load_master_map_and_bind() -> void:
	if ResourceLoader.exists(REGISTRY_PATH):
		_registry = ResourceLoader.load(REGISTRY_PATH) as DataRegistry
	if not auto_load_world_map:
		return
	if ResourceLoader.exists(MASTER_MAP_PATH) and map_view != null:
		_world_map = ResourceLoader.load(MASTER_MAP_PATH) as WorldMapDef
		if _world_map != null:
			map_view.load_world_map(_world_map)
			if map_view.banner_layer != null:
				map_view.banner_layer.banner_clicked.connect(_on_banner_clicked)
			if camera != null:
				var rect: Rect2 = map_view.get_map_world_rect()
				camera.set_world_bounds(rect)
				var stage: StageDef = _registry.get_stage(10101) if _registry != null else null
				var focus_cell: Vector2i = (stage.crop_origin_odd_r + Vector2i(6, 5)) if stage != null else Vector2i(80, 50)
				camera.focus_world_position(map_view.odd_r_to_pixel(focus_cell), 0.72)
				map_view.update_lod(camera.zoom.x)
	_sync_stage_pin_positions()


func select_chapter(campaign_id: StringName) -> void:
	active_campaign_id = campaign_id
	var is_tut: bool = (campaign_id == &"tutorial")
	if tutorial_panel != null:
		tutorial_panel.visible = is_tut
	if stage_pin_anchor != null:
		stage_pin_anchor.visible = not is_tut
	if gold_info_label != null:
		gold_info_label.text = "CHƯƠNG 0 · LUYỆN QUÂN" if is_tut else "CHƯƠNG I · NĂM 1258"
	_apply_chapter_button_style(chapter_00_button, is_tut)
	_apply_chapter_button_style(chapter_01_button, not is_tut)


func _apply_chapter_button_style(btn: Button, is_active: bool) -> void:
	if btn == null:
		return
	btn.theme_type_variation = &"ButtonPrimary" if is_active else &"ButtonSecondary"


func _rebuild_tutorial_chapter_cards() -> void:
	tutorial_stage_buttons.clear()
	if tutorial_cards_row == null:
		return
	for ch: Node in tutorial_cards_row.get_children():
		ch.queue_free()
	if _registry == null:
		return
	var prof: Dictionary = BattleSaveManager.new().load_player_profile()
	var stars_map: Dictionary = prof.get("stage_stars", {}) as Dictionary
	var tut_stages: Array[StageDef] = _registry.get_stages_by_campaign(&"tutorial")
	var completed_count: int = 0

	for st: StageDef in tut_stages:
		if st == null:
			continue
		var earned: int = clampi(int(stars_map.get(str(st.stage_id), 0)), 0, 3)
		if earned > 0:
			completed_count += 1
		tutorial_cards_row.add_child(_build_tutorial_card(st, earned))

	if chapter_00_button != null:
		var suffix: String = " [Xong]" if tut_stages.size() > 0 and completed_count >= tut_stages.size() else ""
		chapter_00_button.text = "CHƯƠNG 0 (LUYỆN QUÂN)\n%d/%d Bài Hướng Dẫn%s" % [completed_count, tut_stages.size(), suffix]


func _build_tutorial_card(st: StageDef, earned_stars: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(268, 320)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.theme_type_variation = &"PanelCardDark"

	var margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var era_lbl := Label.new()
	era_lbl.text = "%s  ·  %d/3 sao" % [st.historical_era, earned_stars]
	era_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.36))
	era_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(era_lbl)

	var title_lbl := Label.new()
	title_lbl.text = st.stage_name
	title_lbl.theme_type_variation = &"LabelHeading"
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(title_lbl)

	var tags: PackedStringArray = ["Bản đồ %dx%d" % [st.map_width, st.map_height]]
	if st.enable_fog: tags.append("Sương mù")
	if st.enable_economy: tags.append("Hậu cần")
	var tag_lbl := Label.new()
	tag_lbl.text = " · ".join(tags)
	tag_lbl.add_theme_color_override("font_color", Color(0.75, 0.86, 0.92))
	tag_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(tag_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = st.briefing_summary
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 14)
	vbox.add_child(desc_lbl)

	var start_btn := Button.new()
	start_btn.name = "TutorialStage%dButton" % st.stage_id
	start_btn.custom_minimum_size = Vector2(0, 44)
	start_btn.theme_type_variation = &"ButtonPrimary"
	start_btn.text = "VÀO TẬP TRẬN" if earned_stars == 0 else "TẬP LẠI"
	UiIcons.set_button_icon(start_btn, &"sword", 18)
	UiMotion.bind_button_feedback(start_btn)
	var sid: int = st.stage_id
	start_btn.pressed.connect(func() -> void: _open_stage(sid))
	vbox.add_child(start_btn)
	tutorial_stage_buttons[sid] = start_btn
	return card


func _process(_delta: float) -> void:
	if auto_load_world_map and map_view != null and camera != null and camera.visible:
		_sync_stage_pin_positions()


func _sync_stage_pin_positions() -> void:
	if map_view == null or camera == null or _registry == null:
		return
	var stage: StageDef = _registry.get_stage(10101)
	if stage == null or stage_01_button == null:
		return
	var world_pt: Vector2 = map_view.odd_r_to_pixel(stage.crop_origin_odd_r + Vector2i(5, 5))
	var screen_pt: Vector2 = _world_to_screen(world_pt)
	var vp_rect: Rect2 = get_viewport_rect()
	if vp_rect.size.x > 0.0 and vp_rect.size.y > 0.0:
		stage_01_button.position = Vector2(
			clampf(screen_pt.x - stage_01_button.size.x * 0.5, 48.0, vp_rect.size.x - 360.0),
			clampf(screen_pt.y - stage_01_button.size.y * 0.5, 76.0, vp_rect.size.y - 160.0)
		)
		if stage_02_button != null:
			stage_02_button.position = stage_01_button.position + Vector2(120.0, 88.0)


func _world_to_screen(world_pos: Vector2) -> Vector2:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size == Vector2.ZERO:
		vp_size = Vector2(1280.0, 720.0)
	return (world_pos - camera.position) * camera.zoom + vp_size * 0.5


func _on_banner_clicked(_banner_id: StringName, stage_id: int, _world_pos: Vector2 = Vector2.ZERO) -> void:
	if stage_id > 0:
		_open_stage(stage_id)


func _open_stage(stage_id: int) -> void:
	AudioService.play_ui_click()
	stage_selected.emit(stage_id)
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_stage_briefing(stage_id)


func _on_generals_pressed() -> void:
	AudioService.play_ui_click()
	if info_modal == null:
		return
	var lines: PackedStringArray = ["Danh sách Tướng lĩnh Đại Việt & Đối phương:", ""]
	if _registry != null:
		for g: GeneralDef in _registry.generals:
			if g != null:
				lines.append("• %s — Chỉ huy %d | Kỹ năng: %s" % [g.display_name, g.command_stat, str(g.unique_skill_id)])
	var prof: Dictionary = BattleSaveManager.new().load_player_profile()
	var vets: Dictionary = VeteranCorps.get_campaign_veterans(prof, &"tran_1258")
	if not vets.is_empty():
		lines.append("")
		lines.append("Quân đoàn Cựu binh (Veteran Corps):")
		for v_key: Variant in vets.keys():
			var vd: Dictionary = vets[v_key] as Dictionary
			lines.append("• %s — Cấp %d (%d EXP)" % [str(vd.get("display_name", v_key)), int(vd.get("level", 1)), int(vd.get("exp", 0))])
	info_modal.open_modal("TƯỚNG LĨNH ĐẠI VIỆT", "\n".join(lines), "ĐÓNG", "")


func _on_back_pressed() -> void:
	AudioService.play_ui_cancel()
	back_to_menu_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_main_menu()
