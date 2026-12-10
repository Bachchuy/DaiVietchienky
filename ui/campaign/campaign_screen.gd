class_name CampaignScreen
extends Control
## EasyTech-styled Campaign World Map: Chapter 0 Tutorial + Vietnam Master Map + Stage Medallions + Right Chapter Sidebar.

signal back_to_menu_requested()
signal stage_selected(stage_id: int)
signal generals_requested()

const MASTER_MAP_PATH := "res://data/maps/vietnam_master_map.res"
const REGISTRY_PATH := "res://data/registry.tres"

@export var auto_load_world_map: bool = true
@export var debug_unlock_all: bool = false
@export var profile_save_dir: String = ""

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
var campaign_stage_buttons: Dictionary = {}
var _registry: DataRegistry = null
var _world_map: WorldMapDef = null


func _ready() -> void:
	UiIcons.set_button_icon(back_button, &"back", 16)
	UiIcons.set_button_icon(stage_01_button, &"sword", 18)
	UiIcons.set_button_icon(stage_02_button, &"sword", 18)
	UiIcons.set_button_icon(chapter_00_button, &"scroll", 20)
	UiIcons.set_button_icon(chapter_01_button, &"sword", 20)
	UiIcons.set_button_icon(chapter_02_button, &"lock", 16)
	UiIcons.set_button_icon(chapter_03_button, &"lock", 16)
	UiIcons.set_button_icon(generals_button, &"general", 18)
	UiIcons.set_button_icon(archive_button, &"codex", 18)
	for b: Button in [back_button, stage_01_button, stage_02_button, chapter_00_button, chapter_01_button, generals_button, archive_button]:
		UiMotion.bind_button_feedback(b)

	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)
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
	if chapter_02_button != null:
		chapter_02_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			select_chapter(&"tran_1285")
		)
	if chapter_03_button != null:
		chapter_03_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			select_chapter(&"tran_1288")
		)
	if generals_button != null:
		generals_button.pressed.connect(_on_generals_pressed)
	if archive_button != null:
		archive_button.pressed.connect(_on_archive_pressed)
	if info_modal != null:
		info_modal.confirmed.connect(func() -> void: info_modal.close_modal())
		info_modal.cancelled.connect(func() -> void: info_modal.close_modal())
		info_modal.visibility_changed.connect(_sync_camera_lock)

	_load_master_map_and_bind()
	var initial_cid: StringName = &"tran_1258"
	if SceneRouter != null and SceneRouter.pending_campaign_id == &"tutorial":
		initial_cid = &"tutorial"
	elif SceneRouter != null and not SceneRouter.pending_campaign_id.is_empty():
		if _is_unlock_all_enabled() or CampaignProgression.is_chapter_unlocked(_registry, _load_stars_map(), SceneRouter.pending_campaign_id):
			initial_cid = SceneRouter.pending_campaign_id
	active_campaign_id = initial_cid
	refresh_progression()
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
				map_view.banner_layer.set_interactive(true, true)
				map_view.banner_layer.banner_clicked.connect(_on_banner_clicked)
			if camera != null:
				camera.lod_changed.connect(func(_tier: StringName, z: float) -> void:
					if map_view != null:
						map_view.update_lod(z)
				)
				var rect: Rect2 = map_view.get_map_world_rect()
				camera.set_world_bounds(rect)
				var stage: StageDef = _registry.get_stage(10101) if _registry != null else null
				var focus_cell: Vector2i = (stage.crop_origin_odd_r + Vector2i(6, 5)) if stage != null else Vector2i(80, 50)
				camera.focus_world_position(map_view.odd_r_to_pixel(focus_cell), 0.72)
				map_view.update_lod(camera.zoom.x)
	_sync_stage_pin_positions()


func select_chapter(campaign_id: StringName) -> void:
	var stars_map: Dictionary = _load_stars_map()
	if campaign_id != &"tutorial" and not _is_unlock_all_enabled():
		if _registry != null and not CampaignProgression.is_chapter_unlocked(_registry, stars_map, campaign_id):
			return
	active_campaign_id = campaign_id
	var is_tut: bool = (campaign_id == &"tutorial")
	if tutorial_panel != null:
		tutorial_panel.visible = is_tut
	if stage_pin_anchor != null:
		stage_pin_anchor.visible = not is_tut
	if gold_info_label != null:
		match campaign_id:
			&"tutorial":
				gold_info_label.text = "CHƯƠNG 0 · LUYỆN QUÂN"
			&"tran_1285":
				gold_info_label.text = "CHƯƠNG II · NĂM 1285"
			&"tran_1288":
				gold_info_label.text = "CHƯƠNG III · NĂM 1288"
			_:
				gold_info_label.text = "CHƯƠNG I · NĂM 1258"
	_apply_chapter_button_style(chapter_00_button, campaign_id == &"tutorial")
	_apply_chapter_button_style(chapter_01_button, campaign_id == &"tran_1258")
	_apply_chapter_button_style(chapter_02_button, campaign_id == &"tran_1285")
	_apply_chapter_button_style(chapter_03_button, campaign_id == &"tran_1288")
	if not is_tut:
		_rebuild_campaign_stage_pins(stars_map)
	_sync_camera_lock()


func _sync_camera_lock() -> void:
	if camera == null:
		return
	var modal_open: bool = info_modal != null and info_modal.visible
	var tut_open: bool = tutorial_panel != null and tutorial_panel.visible
	camera.set_camera_locked(modal_open or tut_open)


func refresh_progression() -> void:
	var stars_map: Dictionary = _load_stars_map()
	_rebuild_tutorial_chapter_cards(stars_map)
	_refresh_chapter_sidebar(stars_map)
	if active_campaign_id != &"tutorial":
		_rebuild_campaign_stage_pins(stars_map)


func _refresh_chapter_sidebar(stars_map: Dictionary) -> void:
	if _registry == null:
		return
	var unlock_all: bool = _is_unlock_all_enabled()
	var p1: Dictionary = CampaignProgression.get_chapter_progress(_registry, stars_map, &"tran_1258")
	if chapter_01_button != null:
		chapter_01_button.disabled = false
		chapter_01_button.text = "CHƯƠNG I (1258)\nKháng Nguyên Lần I (%d/%d trận)" % [int(p1["completed"]), int(p1["total"])]
		UiIcons.set_button_icon(chapter_01_button, &"sword", 20)

	var ch2_open: bool = unlock_all or CampaignProgression.is_chapter_unlocked(_registry, stars_map, &"tran_1285")
	if chapter_02_button != null:
		var p2: Dictionary = CampaignProgression.get_chapter_progress(_registry, stars_map, &"tran_1285")
		chapter_02_button.disabled = not ch2_open
		if int(p2["total"]) > 0 and ch2_open:
			chapter_02_button.text = "CHƯƠNG II (1285)\nKháng Nguyên Lần II (%d/%d trận)" % [int(p2["completed"]), int(p2["total"])]
			UiIcons.set_button_icon(chapter_02_button, &"sword", 20)
		else:
			chapter_02_button.text = "Chương II · 1285 (Khóa)"
			UiIcons.set_button_icon(chapter_02_button, &"lock", 16)

	var ch3_open: bool = unlock_all or CampaignProgression.is_chapter_unlocked(_registry, stars_map, &"tran_1288")
	if chapter_03_button != null:
		var p3: Dictionary = CampaignProgression.get_chapter_progress(_registry, stars_map, &"tran_1288")
		chapter_03_button.disabled = not ch3_open
		if int(p3["total"]) > 0 and ch3_open:
			chapter_03_button.text = "CHƯƠNG III (1288)\nBạch Đằng (%d/%d trận)" % [int(p3["completed"]), int(p3["total"])]
			UiIcons.set_button_icon(chapter_03_button, &"sword", 20)
		else:
			chapter_03_button.text = "Chương III · Bạch Đằng 1288 (Khóa)"
			UiIcons.set_button_icon(chapter_03_button, &"lock", 16)


func _is_unlock_all_enabled() -> bool:
	return debug_unlock_all or OS.get_cmdline_user_args().has("--unlock-all")


func _load_stars_map() -> Dictionary:
	var mgr := BattleSaveManager.new(profile_save_dir) if not profile_save_dir.is_empty() else BattleSaveManager.new()
	var prof: Dictionary = mgr.load_player_profile()
	return prof.get("stage_stars", {}) as Dictionary


func _apply_chapter_button_style(btn: Button, is_active: bool) -> void:
	if btn == null:
		return
	btn.theme_type_variation = &"ButtonPrimary" if is_active else &"ButtonSecondary"


func _rebuild_tutorial_chapter_cards(stars_override: Dictionary = {}) -> void:
	tutorial_stage_buttons.clear()
	if tutorial_cards_row == null:
		return
	for ch: Node in tutorial_cards_row.get_children():
		ch.queue_free()
	if _registry == null:
		return
	var stars_map: Dictionary = stars_override if not stars_override.is_empty() else _load_stars_map()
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


func _rebuild_campaign_stage_pins(stars_override: Dictionary = {}) -> void:
	var stars_map: Dictionary = stars_override if not stars_override.is_empty() else _load_stars_map()
	var cid: StringName = active_campaign_id if active_campaign_id != &"tutorial" else &"tran_1258"
	campaign_stage_buttons = CampaignStagePins.rebuild_pins(
		self,
		_registry,
		cid,
		stars_map,
		_is_unlock_all_enabled(),
		func(sid: int) -> void: _open_stage(sid)
	)
	_sync_stage_pin_positions()


func _sync_stage_pin_positions() -> void:
	var cid: StringName = active_campaign_id if active_campaign_id != &"tutorial" else &"tran_1258"
	CampaignStagePins.sync_positions(self, _registry, cid, campaign_stage_buttons)


func world_to_screen(world_pos: Vector2) -> Vector2:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size == Vector2.ZERO:
		vp_size = Vector2(1280.0, 720.0)
	return (world_pos - camera.position) * camera.zoom + vp_size * 0.5


func _on_banner_clicked(_banner_id: StringName, stage_id: int, _world_pos: Vector2 = Vector2.ZERO) -> void:
	if stage_id > 0:
		_open_stage(stage_id)


func _open_stage(stage_id: int) -> void:
	if _registry != null and not _is_unlock_all_enabled():
		var st: StageDef = _registry.get_stage(stage_id)
		if st != null and not CampaignProgression.is_stage_unlocked(_registry, _load_stars_map(), st):
			AudioService.play_ui_cancel()
			return
	AudioService.play_ui_click()
	stage_selected.emit(stage_id)
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_stage_briefing(stage_id)


func _on_generals_pressed() -> void:
	AudioService.play_ui_click()
	generals_requested.emit()
	if SceneRouter != null:
		SceneRouter.pending_campaign_id = active_campaign_id
		if is_inside_tree() and get_tree().current_scene == self:
			SceneRouter.go_to_generals(&"campaign")
		else:
			SceneRouter.generals_return_target = &"campaign"


func _on_archive_pressed() -> void:
	AudioService.play_ui_click()
	if info_modal == null:
		return
	var lines: PackedStringArray = []
	if _registry != null:
		for entry: CodexEntryDef in _registry.codex_entries:
			if entry == null:
				continue
			var refs: String = ", ".join(entry.source_refs)
			lines.append("[%s] %s (%s)\n%s" % [entry.year_label, entry.title, refs, entry.summary])
	var body: String = "\n\n".join(lines) if not lines.is_empty() else "Chưa có dữ liệu Sử Sách."
	info_modal.open_modal("SỬ SÁCH ĐẠI VIỆT · CODEX", body, "ĐÓNG", "")


func _on_back_pressed() -> void:
	AudioService.play_ui_cancel()
	back_to_menu_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_main_menu()
