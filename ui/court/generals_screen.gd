class_name GeneralsScreen
extends Control
## EasyTech-styled Danh Tướng (General) screen: Number of Generals banner, horizontal slot gallery, detail & recruit modals.

signal back_to_court_requested()
signal general_recruited(general_id: int)

const SLOT_CARD_SCENE := preload("res://ui/court/general_slot_card.tscn")
const RECRUIT_ROW_SCENE := preload("res://ui/court/recruit_general_row.tscn")
const REGISTRY_PATH := "res://data/registry.tres"

@onready var top_bar: CourtTopBar = $CourtTopBar
@onready var count_value_label: Label = $CountBanner/HBox/CountPill/CountValueLabel
@onready var slots_scroll: ScrollContainer = $GalleryPanel/Margin/SlotsScroll
@onready var slots_row: HBoxContainer = $GalleryPanel/Margin/SlotsScroll/SlotsRow
@onready var selected_summary_label: Label = $BottomBar/HBox/SelectedSummaryLabel
@onready var recruit_button: Button = $BottomBar/HBox/RecruitButton
@onready var detail_modal: ModalFrame = $DetailModal
@onready var recruit_modal: ModalFrame = $RecruitModal

var save_dir: String = "user://saves"
var slot_cards: Array[GeneralSlotCard] = []
var recruit_rows: Dictionary = {}
var _registry: DataRegistry = null
var _profile: Dictionary = {}
var _is_dragging: bool = false
var _did_drag: bool = false
var _drag_start_x: float = 0.0
var _drag_start_scroll: int = 0
var _suppress_click_frame: int = -1


func _ready() -> void:
	if ResourceLoader.exists(REGISTRY_PATH):
		_registry = ResourceLoader.load(REGISTRY_PATH) as DataRegistry
	_wire_controls()
	refresh_view()


func _wire_controls() -> void:
	if top_bar != null:
		top_bar.back_pressed.connect(_on_back_pressed)
		top_bar.add_currency_pressed.connect(_on_currency_info_pressed)
	if recruit_button != null:
		UiIcons.set_button_icon(recruit_button, &"general", 22)
		UiMotion.bind_button_feedback(recruit_button)
		recruit_button.pressed.connect(_on_open_recruit_modal)
	if detail_modal != null:
		detail_modal.confirmed.connect(func() -> void: detail_modal.close_modal())
		detail_modal.cancelled.connect(func() -> void: detail_modal.close_modal())
		if detail_modal.body_scroll != null:
			detail_modal.body_scroll.custom_minimum_size = Vector2(500, 280)
	if recruit_modal != null:
		recruit_modal.confirmed.connect(func() -> void: recruit_modal.close_modal())
		recruit_modal.cancelled.connect(func() -> void: recruit_modal.close_modal())
		var r_panel: Control = recruit_modal.get_node_or_null("Center/Panel") as Control
		if r_panel != null:
			r_panel.custom_minimum_size = Vector2(560, 440)
		if recruit_modal.body_scroll != null:
			recruit_modal.body_scroll.custom_minimum_size = Vector2(510, 320)


func refresh_view() -> void:
	var sm := BattleSaveManager.new(save_dir)
	_profile = CourtProfile.ensure_defaults(sm.load_player_profile())
	if top_bar != null:
		top_bar.sync_from_profile(_profile, "DANH TƯỚNG")

	var owned_ids: Array[int] = CourtProfile.get_owned_general_ids(_profile)
	var unlocked_cap: int = CourtProfile.get_unlocked_slot_count(int(_profile["court_level"]))
	if count_value_label != null:
		count_value_label.text = "%d / %d" % [owned_ids.size(), unlocked_cap]

	_rebuild_slot_cards()
	_update_selected_summary()


func _rebuild_slot_cards() -> void:
	slot_cards.clear()
	if slots_row == null:
		return
	for ch: Node in slots_row.get_children():
		ch.queue_free()

	var sel_id: int = int(_profile.get("selected_general_id", 0))
	for desc: Dictionary in CourtProfile.get_slot_descriptors(_profile, _registry):
		var card: GeneralSlotCard = SLOT_CARD_SCENE.instantiate() as GeneralSlotCard
		slots_row.add_child(card)
		var is_sel: bool = int(desc.get("general_id", 0)) == sel_id and sel_id > 0
		card.bind_slot(desc, is_sel)
		card.slot_activated.connect(_on_slot_activated)
		slot_cards.append(card)


func _update_selected_summary() -> void:
	if selected_summary_label == null:
		return
	var sel_id: int = int(_profile.get("selected_general_id", 0))
	var gen: GeneralDef = _registry.get_general(sel_id) if _registry != null and sel_id > 0 else null
	if gen != null:
		selected_summary_label.text = "Đang chọn: %s · Chỉ huy +%d · Bấm vào tướng xem chi tiết hoặc ô '+' để chiêu mộ." % [gen.display_name, gen.command_stat]
	else:
		selected_summary_label.text = "Chạm vào Danh tướng để xem thông số hoặc bấm 'CHIÊU MỘ' để bổ sung tướng mới."


func _input(event: InputEvent) -> void:
	if slots_scroll == null or not is_visible_in_tree():
		return
	if (detail_modal != null and detail_modal.visible) or (recruit_modal != null and recruit_modal.visible):
		_is_dragging = false
		return
	var scroll_rect: Rect2 = slots_scroll.get_global_rect()
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if scroll_rect.has_point(mb.position):
				var step: int = -120 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 120
				slots_scroll.scroll_horizontal = maxi(0, slots_scroll.scroll_horizontal + step)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and scroll_rect.has_point(mb.position):
				_is_dragging = true
				_did_drag = false
				_drag_start_x = mb.position.x
				_drag_start_scroll = slots_scroll.scroll_horizontal
			elif not mb.pressed and _is_dragging:
				if _did_drag:
					_suppress_click_frame = Engine.get_process_frames()
				_is_dragging = false
				_did_drag = false
	elif event is InputEventMouseMotion and _is_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var dx: float = mm.position.x - _drag_start_x
		if absf(dx) > 10.0:
			_did_drag = true
			slots_scroll.scroll_horizontal = maxi(0, _drag_start_scroll - int(dx))
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if scroll_rect.has_point(sd.position):
			slots_scroll.scroll_horizontal = maxi(0, slots_scroll.scroll_horizontal - int(sd.relative.x))
			_suppress_click_frame = Engine.get_process_frames()


func _on_slot_activated(slot_data: Dictionary) -> void:
	if Engine.get_process_frames() == _suppress_click_frame:
		return
	var state: String = str(slot_data.get("state", "locked"))
	if state == "owned":
		var gen: GeneralDef = slot_data.get("general", null) as GeneralDef
		if gen != null:
			_profile["selected_general_id"] = gen.general_id
			BattleSaveManager.new(save_dir).save_player_profile(_profile)
			refresh_view()
			var vets: Dictionary = VeteranCorps.get_campaign_veterans(_profile, &"tran_1258")
			var vet_entry: Dictionary = vets.get("gen_%d" % gen.general_id, {}) as Dictionary
			if detail_modal != null:
				detail_modal.open_modal(gen.display_name.to_upper(), CourtProfile.format_general_detail_text(gen, vet_entry), "ĐÓNG", "")
	elif state == "empty":
		_on_open_recruit_modal()
	else:
		var req_lv: int = int(slot_data.get("unlock_level", 3))
		var cur_lv: int = int(_profile.get("court_level", 2))
		if detail_modal != null:
			detail_modal.open_modal(
				"Ô DANH TƯỚNG ĐANG KHÓA",
				"Ô này sẽ tự động mở khóa khi Triều Đình đạt Cấp %d.\n\nCấp Triều Đình hiện tại: Lv.%d." % [req_lv, cur_lv],
				"ĐÓNG",
				""
			)


func _on_open_recruit_modal() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	if recruit_modal == null:
		return
	recruit_rows.clear()
	if recruit_modal.extra_slot != null:
		for ch: Node in recruit_modal.extra_slot.get_children():
			ch.queue_free()

	var candidates: Array[GeneralDef] = CourtProfile.get_recruitable_generals(_profile, _registry)
	candidates.sort_custom(func(a: GeneralDef, b: GeneralDef) -> bool: return a.general_id < b.general_id)
	var owned_count: int = CourtProfile.get_owned_general_ids(_profile).size()
	var slot_cap: int = CourtProfile.get_unlocked_slot_count(int(_profile["court_level"]))
	var header_text: String = "Số dư: %d Tiền Đồng  |  %d Huân Chương  |  Ô trống: %d/%d" % [
		int(_profile["gold"]),
		int(_profile["medals"]),
		maxi(0, slot_cap - owned_count),
		slot_cap,
	]

	if candidates.is_empty():
		recruit_modal.open_modal("CHIÊU MỘ DANH TƯỚNG", header_text + "\n\nBạn đã chiêu mộ toàn bộ Danh tướng Đại Việt hiện có!", "ĐÓNG", "")
		return

	if recruit_modal.extra_slot != null:
		for g: GeneralDef in candidates:
			var row: RecruitGeneralRow = RECRUIT_ROW_SCENE.instantiate() as RecruitGeneralRow
			recruit_modal.extra_slot.add_child(row)
			row.bind_candidate(g, _profile)
			row.recruit_requested.connect(_on_recruit_candidate)
			recruit_rows[g.general_id] = row

	recruit_modal.open_modal("CHIÊU MỘ DANH TƯỚNG", header_text, "ĐÓNG", "")


func _on_recruit_candidate(g: GeneralDef) -> void:
	var res: Dictionary = CourtProfile.recruit_general(_profile, g)
	if not bool(res.get("ok", false)):
		if detail_modal != null:
			detail_modal.open_modal("KHÔNG THỂ CHIÊU MỘ", str(res.get("reason", "Chưa đủ điều kiện.")), "ĐÓNG", "")
		return

	_profile = res["profile"] as Dictionary
	BattleSaveManager.new(save_dir).save_player_profile(_profile)
	general_recruited.emit(g.general_id)
	refresh_view()
	if recruit_modal != null:
		recruit_modal.close_modal()
	if detail_modal != null:
		detail_modal.open_modal(
			"CHIÊU MỘ THÀNH CÔNG",
			"%s đã gia nhập hàng ngũ Danh tướng Đại Việt!\n\n%s" % [g.display_name, CourtProfile.format_general_detail_text(g)],
			"TUYỆT VỜI",
			""
		)


func _on_currency_info_pressed() -> void:
	if detail_modal != null:
		detail_modal.open_modal(
			"NGUỒN TÀI NGUYÊN F2P",
			"Tiền Đồng và Huân Chương nhận miễn phí qua vượt ải 3 sao, Luyện quân Chương 0 và Thành tựu — không khóa Danh tướng sau paywall.",
			"ĐÓNG",
			""
		)


func _on_back_pressed() -> void:
	back_to_court_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.return_from_generals()
