class_name CampaignScreen
extends Control
## EasyTech-styled Campaign World Map: Chapter 0 Tutorial + Vietnam Master Map + Stage Medallions + Right Chapter Sidebar.

signal back_to_menu_requested()
signal stage_selected(stage_id: int)
signal generals_requested()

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
	if generals_button != null:
		generals_button.pressed.connect(_on_generals_pressed)
	if archive_button != null:
		archive_button.pressed.connect(_on_archive_pressed)
	if info_modal != null:
		info_modal.confirmed.connect(func() -> void: info_modal.close_modal())
		info_modal.cancelled.connect(func() -> void: info_modal.close_modal())

	_load_master_map_and_bind()
	_rebuild_tutorial_chapter_cards()
	_rebuild_campaign_stage_pins()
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


func _rebuild_campaign_stage_pins() -> void:
	campaign_stage_buttons.clear()
	if stage_pin_anchor == null or _registry == null:
		return
	var prof: Dictionary = BattleSaveManager.new().load_player_profile()
	var stars_map: Dictionary = prof.get("stage_stars", {}) as Dictionary
	var ch1_stages: Array[StageDef] = _registry.get_stages_by_campaign(&"tran_1258")
	var completed: int = 0

	for idx: int in range(ch1_stages.size()):
		var st: StageDef = ch1_stages[idx]
		if st == null:
			continue
		var earned: int = clampi(int(stars_map.get(str(st.stage_id), 0)), 0, 3)
		if earned > 0:
			completed += 1
		var btn: Button = _get_or_create_stage_pin_button(idx)
		btn.disabled = false
		btn.visible = true
		btn.theme_type_variation = &"ButtonStageOpen"
		btn.text = "%02d · %s · %d/3 sao" % [st.stage_order, st.stage_name, earned]
		btn.custom_minimum_size = Vector2(244, 54)
		btn.size = Vector2(maxf(btn.size.x, 256.0), 54.0)
		UiIcons.set_button_icon(btn, &"sword", 18)
		_bind_stage_pin_press(btn, st.stage_id)
		campaign_stage_buttons[st.stage_id] = btn

	if chapter_01_button != null:
		chapter_01_button.text = "CHƯƠNG I (1258)\nKháng Nguyên Lần I (%d/%d trận)" % [completed, ch1_stages.size()]
	_sync_stage_pin_positions()


func _get_or_create_stage_pin_button(idx: int) -> Button:
	if idx == 0 and stage_01_button != null:
		return stage_01_button
	if idx == 1 and stage_02_button != null:
		return stage_02_button
	var node_name: String = "Stage%02dButton" % (idx + 1)
	var existing: Button = stage_pin_anchor.get_node_or_null(node_name) as Button
	if existing != null:
		return existing
	var btn := Button.new()
	btn.name = node_name
	stage_pin_anchor.add_child(btn)
	UiMotion.bind_button_feedback(btn)
	return btn


func _bind_stage_pin_press(btn: Button, sid: int) -> void:
	if btn.has_meta(&"stage_callable"):
		var prev_cb: Variant = btn.get_meta(&"stage_callable")
		if prev_cb is Callable and btn.pressed.is_connected(prev_cb as Callable):
			btn.pressed.disconnect(prev_cb as Callable)
	var cb := func() -> void: _open_stage(sid)
	btn.set_meta(&"stage_callable", cb)
	btn.pressed.connect(cb)


func _sync_stage_pin_positions() -> void:
	if _registry == null or campaign_stage_buttons.is_empty():
		return
	var vp_rect: Rect2 = get_viewport_rect()
	var vp_w: float = vp_rect.size.x if vp_rect.size.x > 0.0 else 1280.0
	var vp_h: float = vp_rect.size.y if vp_rect.size.y > 0.0 else 720.0
	var placed_rects: Array[Rect2] = []
	var ch1_stages: Array[StageDef] = _registry.get_stages_by_campaign(&"tran_1258")

	for idx: int in range(ch1_stages.size()):
		var st: StageDef = ch1_stages[idx]
		if st == null:
			continue
		var btn: Button = campaign_stage_buttons.get(st.stage_id, null) as Button
		if btn == null:
			continue
		var bw: float = maxf(btn.size.x, 256.0)
		var bh: float = maxf(btn.size.y, 54.0)
		var target_pos: Vector2
		if auto_load_world_map and map_view != null and camera != null:
			var center_cell: Vector2i = st.crop_origin_odd_r + Vector2i(st.map_width / 2, st.map_height / 2)
			var screen_pt: Vector2 = _world_to_screen(map_view.odd_r_to_pixel(center_cell))
			target_pos = Vector2(screen_pt.x - bw * 0.5, screen_pt.y - bh * 0.5)
		else:
			target_pos = Vector2(180.0 + float(idx % 2) * 290.0, 96.0 + float(idx) * 76.0)
		target_pos.x = clampf(target_pos.x, 48.0, vp_w - 360.0 - bw)
		target_pos.y = clampf(target_pos.y, 24.0, vp_h - 140.0 - bh)
		for _step: int in range(6):
			var candidate := Rect2(target_pos, Vector2(bw + 12.0, bh + 10.0))
			var overlapped: bool = false
			for other: Rect2 in placed_rects:
				if candidate.intersects(other):
					overlapped = true
					break
			if not overlapped:
				break
			target_pos.y = clampf(target_pos.y + bh + 12.0, 24.0, vp_h - 140.0 - bh)
		btn.position = target_pos
		placed_rects.append(Rect2(target_pos, Vector2(bw + 12.0, bh + 10.0)))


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
