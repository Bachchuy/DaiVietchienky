class_name CourtScreen
extends Control
## EasyTech-styled Triều Đình (Court) Hub: Capital buildings, Tactics drawer, Expedition, and Danh Tướng / Hành Trang / Thương Khố.

signal back_to_menu_requested()
signal generals_requested()
signal expedition_requested()

const PIN_SCENE := preload("res://ui/court/court_building_pin.tscn")
const REGISTRY_PATH := "res://data/registry.tres"

@onready var top_bar: CourtTopBar = $CourtTopBar
@onready var buildings_layer: Control = $BuildingsLayer
@onready var rewards_button: Button = $LeftRail/RewardsButton
@onready var chronicle_button: Button = $LeftRail/ChronicleButton
@onready var honors_button: Button = $LeftRail/HonorsButton
@onready var expedition_button: Button = $ExpeditionButton
@onready var drawer_toggle_button: Button = $TacticsDrawer/DrawerToggleButton
@onready var drawer_panel: PanelContainer = $TacticsDrawer/DrawerPanel
@onready var infantry_tactic_button: Button = $TacticsDrawer/DrawerPanel/Margin/VBox/InfantryTacticButton
@onready var cavalry_tactic_button: Button = $TacticsDrawer/DrawerPanel/Margin/VBox/CavalryTacticButton
@onready var archer_tactic_button: Button = $TacticsDrawer/DrawerPanel/Margin/VBox/ArcherTacticButton
@onready var naval_tactic_button: Button = $TacticsDrawer/DrawerPanel/Margin/VBox/NavalTacticButton
@onready var suppression_button: Button = $TacticsDrawer/DrawerPanel/Margin/VBox/SuppressionButton
@onready var generals_button: Button = $BottomDock/GeneralsButton
@onready var inventory_button: Button = $BottomDock/InventoryButton
@onready var shop_button: Button = $BottomDock/ShopButton
@onready var info_modal: ModalFrame = $InfoModal

var save_dir: String = "user://saves"
var building_pins: Dictionary = {}
var _profile: Dictionary = {}
var _registry: DataRegistry = null
var _drawer_expanded: bool = true


func _ready() -> void:
	if ResourceLoader.exists(REGISTRY_PATH):
		_registry = ResourceLoader.load(REGISTRY_PATH) as DataRegistry
	_load_profile()
	_wire_controls()
	_rebuild_building_pins()
	_layout_building_pins()


func _load_profile() -> void:
	var raw: Dictionary = BattleSaveManager.new(save_dir).load_player_profile()
	_profile = CourtProfile.ensure_defaults(raw)
	if top_bar != null:
		top_bar.sync_from_profile(_profile, "TRIỀU ĐÌNH")


func _wire_controls() -> void:
	UiIcons.set_button_icon(rewards_button, &"gift", 22)
	UiIcons.set_button_icon(chronicle_button, &"scroll", 22)
	UiIcons.set_button_icon(honors_button, &"trophy", 22)
	UiIcons.set_button_icon(expedition_button, &"sword", 20)
	UiIcons.set_button_icon(suppression_button, &"sword", 18)
	UiIcons.set_button_icon(generals_button, &"general", 26)
	UiIcons.set_button_icon(inventory_button, &"bag", 26)
	UiIcons.set_button_icon(shop_button, &"market", 26)
	UiIcons.set_button_icon(drawer_toggle_button, &"next_unit", 18)
	for b: Button in [rewards_button, chronicle_button, honors_button, expedition_button, generals_button, inventory_button, shop_button, drawer_toggle_button, suppression_button]:
		UiMotion.bind_button_feedback(b)

	if top_bar != null:
		top_bar.back_pressed.connect(_on_back_pressed)
		top_bar.add_currency_pressed.connect(_on_currency_info_pressed)
	if buildings_layer != null:
		buildings_layer.resized.connect(_layout_building_pins)
	if expedition_button != null:
		expedition_button.pressed.connect(_on_expedition_pressed)
	if generals_button != null:
		generals_button.pressed.connect(_on_generals_pressed)
	if inventory_button != null:
		inventory_button.pressed.connect(_on_inventory_pressed)
	if shop_button != null:
		shop_button.pressed.connect(_on_shop_pressed)
	if rewards_button != null:
		rewards_button.pressed.connect(_on_rewards_pressed)
	if chronicle_button != null:
		chronicle_button.pressed.connect(_on_chronicle_pressed)
	if honors_button != null:
		honors_button.pressed.connect(_on_honors_pressed)
	if drawer_toggle_button != null:
		drawer_toggle_button.pressed.connect(_on_toggle_drawer)

	_wire_tactic_preview(infantry_tactic_button, "CHIẾN THUẬT BỘ BINH", "Luyện tập Bộ binh giúp tăng HP và sát thương cận chiến cho toàn đội hình.")
	_wire_tactic_preview(cavalry_tactic_button, "CHIẾN THUẬT KỴ BINH", "Luyện tập Kỵ binh & Tượng binh giúp tăng uy lực đột kích và cơ động.")
	_wire_tactic_preview(archer_tactic_button, "CHIẾN THUẬT CUNG THỦ", "Luyện tập Cung Nỏ giúp tăng sát thương tầm xa và tỷ lệ chí mạng.")
	_wire_tactic_preview(naval_tactic_button, "CHIẾN THUẬT THỦY QUÂN", "Luyện tập Thủy chiến giúp tăng sức mạnh thuyền Mông Đồng và vượt sông.")
	_wire_tactic_preview(suppression_button, "BÌNH ĐỊNH & TUẦN TIỄU", "Các trận bình định hàng ngày (×3 lượt) thưởng Tiền Đồng và Huân Chương F2P.")

	if info_modal != null:
		info_modal.confirmed.connect(func() -> void: info_modal.close_modal())
		info_modal.cancelled.connect(func() -> void: info_modal.close_modal())


func _wire_tactic_preview(btn: Button, title_str: String, body_str: String) -> void:
	if btn == null:
		return
	btn.pressed.connect(func() -> void:
		if AudioService != null:
			AudioService.play_ui_click()
		_open_info(title_str, "%s\n\nTrạng thái hiện tại: Luyện tập 0/1 (Mở ở bản cập nhật Tiến trình Meta tiếp theo)." % body_str)
	)


func _rebuild_building_pins() -> void:
	building_pins.clear()
	if buildings_layer == null:
		return
	for ch: Node in buildings_layer.get_children():
		ch.queue_free()
	var bld_levels: Dictionary = _profile.get("court_buildings", {}) as Dictionary
	for entry: Dictionary in CourtProfile.get_court_buildings_catalog():
		var pin: CourtBuildingPin = PIN_SCENE.instantiate() as CourtBuildingPin
		buildings_layer.add_child(pin)
		var key_str: String = str(entry.get("key", ""))
		var lv: int = int(bld_levels.get(key_str, int(entry.get("default_level", 1))))
		pin.bind_building(entry, lv)
		pin.building_pressed.connect(_on_building_pressed)
		building_pins[key_str] = pin


func _layout_building_pins() -> void:
	if buildings_layer == null:
		return
	var area_size: Vector2 = buildings_layer.size
	if area_size.x <= 1.0 or area_size.y <= 1.0:
		area_size = Vector2(912.0, 532.0)
	for key_str: String in building_pins.keys():
		var pin: CourtBuildingPin = building_pins[key_str] as CourtBuildingPin
		if pin == null:
			continue
		var ratio: Vector2 = pin.building_data.get("pos_ratio", Vector2(0.5, 0.5)) as Vector2
		var p_size: Vector2 = pin.get_combined_minimum_size()
		var raw_pos: Vector2 = Vector2(area_size.x * ratio.x - p_size.x * 0.5, area_size.y * ratio.y - p_size.y * 0.5)
		pin.position = Vector2(
			clampf(raw_pos.x, 4.0, maxf(4.0, area_size.x - p_size.x - 4.0)),
			clampf(raw_pos.y, 4.0, maxf(4.0, area_size.y - p_size.y - 4.0))
		)


func _on_building_pressed(data: Dictionary) -> void:
	var b_name: String = str(data.get("name", "Công trình"))
	var sub: String = str(data.get("subtitle", ""))
	var lv: int = int(data.get("level", 1))
	var desc: String = str(data.get("desc", ""))
	var body: String = "%s · Cấp %d\n\n%s\n\n(Tính năng nâng cấp Công trình Kinh thành sẽ mở ở giai đoạn P3 Alpha)." % [sub, lv, desc]
	_open_info(b_name.to_upper(), body)


func _on_toggle_drawer() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	_drawer_expanded = not _drawer_expanded
	if drawer_panel != null:
		drawer_panel.visible = _drawer_expanded
	if drawer_toggle_button != null:
		UiIcons.set_button_icon(drawer_toggle_button, &"next_unit" if _drawer_expanded else &"back", 18)


func _on_generals_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	generals_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_generals(&"court")


func _on_inventory_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	var body: String = "\n".join([
		"Kho Bảo vật chuẩn niên đại Đại Việt (5 ô trang bị cho mỗi Danh tướng):",
		"",
		"• Vũ khí Cận chiến: Thuận Thiên Kiếm",
		"• Vũ khí Tầm xa: Nỏ Liên Châu Kim Quy",
		"• Hộ giáp: Khôi Giáp Thiết Lĩnh",
		"• Thú cưỡi: Thớt Voi Chiến",
		"• Binh thư: Binh Thư Yếu Lược",
		"",
		"(Hệ thống rèn và gắn Bảo vật sẽ kích hoạt ở bản cập nhật Trang bị Danh tướng).",
	])
	_open_info("HÀNH TRANG & BẢO VẬT", body)


func _on_shop_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	var body: String = "\n".join([
		"Thương Khố Quân Công (Chính sách F2P D-07):",
		"",
		"• Mọi Danh tướng Đại Việt đều có thể chiêu mộ miễn phí bằng Tiền Đồng và Huân Chương từ vượt ải 3 sao & thành tựu.",
		"• Hiện có: %d Tiền Đồng · %d Huân Chương." % [int(_profile["gold"]), int(_profile["medals"])],
		"",
		"Bạn có thể vào ngay mục DANH TƯỚNG ở bên dưới để chiêu mộ tướng mới!",
	])
	_open_info("THƯƠNG KHỐ QUÂN CÔNG", body)


func _on_rewards_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	_open_info("BỔNG LỘC TRIỀU ĐÌNH", "Rương bổng lộc theo mốc sao Chiến dịch và nhiệm vụ ngày.\n\nHoàn thành các ải Chương 0 và Chương I để tích lũy thêm Tiền Đồng & Huân Chương.")


func _on_chronicle_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	var lines: PackedStringArray = ["Bách Khoa Sử Ký Đại Việt:", ""]
	if _registry != null:
		for c: CodexEntryDef in _registry.codex_entries:
			if c != null:
				lines.append("• %s (%s): %s" % [c.title, c.historical_year, c.summary])
	_open_info("SỬ KÝ ĐẠI VIỆT", "\n".join(lines))


func _on_honors_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	var stars_map: Dictionary = _profile.get("stage_stars", {}) as Dictionary
	var total_stars: int = 0
	for k: Variant in stars_map.keys():
		total_stars += int(stars_map[k])
	var owned_count: int = CourtProfile.get_owned_general_ids(_profile).size()
	var slot_cap: int = CourtProfile.get_unlocked_slot_count(int(_profile["court_level"]))
	var body: String = "Thành tích Triều Đình:\n• Cấp Triều Đình: Lv.%d\n• Danh tướng sở hữu: %d / %d\n• Tổng sao Chiến dịch: %d sao" % [
		int(_profile["court_level"]),
		owned_count,
		slot_cap,
		total_stars,
	]
	_open_info("VINH DANH & THÀNH TỰU", body)


func _on_currency_info_pressed() -> void:
	_open_info("NGUỒN TÀI NGUYÊN F2P", "Tiền Đồng và Huân Chương được cấp miễn phí qua Chiến dịch 3 sao, Luyện quân Chương 0, Thành tựu và các trận Bình định.")


func _on_expedition_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	expedition_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_campaign()


func _on_back_pressed() -> void:
	back_to_menu_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_main_menu()


func _open_info(title_str: String, body_str: String) -> void:
	if info_modal != null:
		info_modal.open_modal(title_str, body_str, "ĐÓNG", "")
