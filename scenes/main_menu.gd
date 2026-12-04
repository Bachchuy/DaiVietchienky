class_name MainMenuScreen
extends Control
## EasyTech-styled Main Menu: Hero Splash + 4 Right Stack Buttons (Chiến Dịch, Chinh Phạt, Triều Đình, Lưu Trữ) + Bottom Settings/Audio/Continue/Codex/Quit.

signal campaign_start_requested(stage_id: int)
signal conquest_requested()
signal court_requested()
signal archive_requested()
signal continue_save_requested()

const REGISTRY_PATH := "res://data/registry.tres"

@onready var start_button: Button = $MenuColumn/StartButton
@onready var conquest_button: Button = $MenuColumn/ConquestButton
@onready var court_button: Button = $MenuColumn/CourtButton
@onready var archive_button: Button = $MenuColumn/ArchiveButton
@onready var continue_button: Button = $BottomIcons/ContinueButton
@onready var icon_settings_button: Button = $BottomIcons/IconSettingsButton
@onready var icon_audio_button: Button = $BottomIcons/IconAudioButton
@onready var icon_codex_button: Button = $BottomIcons/IconCodexButton
@onready var quit_button: Button = $BottomIcons/QuitButton
@onready var settings_modal: ModalFrame = $SettingsModal
@onready var info_modal: ModalFrame = $InfoModal

var save_dir: String = "user://saves"
var _reduce_flash_cb: CheckBox = null
var _mute_bgm_cb: CheckBox = null
var _archive_can_resume: bool = false


func _ready() -> void:
	_refresh_continue_button()
	UiIcons.set_button_icon(start_button, &"sword", 22)
	UiIcons.set_button_icon(conquest_button, &"map", 20)
	UiIcons.set_button_icon(court_button, &"court", 20)
	UiIcons.set_button_icon(archive_button, &"scroll", 20)
	UiIcons.set_button_icon(continue_button, &"next_unit", 18)
	UiIcons.set_button_icon(icon_settings_button, &"settings", 20)
	UiIcons.set_button_icon(icon_audio_button, &"audio", 20)
	UiIcons.set_button_icon(icon_codex_button, &"codex", 20)
	for b: Button in [start_button, conquest_button, court_button, archive_button, continue_button, icon_settings_button, icon_audio_button, icon_codex_button, quit_button]:
		UiMotion.bind_button_feedback(b)
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)
		start_button.grab_focus()
	if conquest_button != null:
		conquest_button.pressed.connect(_on_conquest_pressed)
	if court_button != null:
		court_button.pressed.connect(_on_court_pressed)
	if archive_button != null:
		archive_button.pressed.connect(_on_archive_pressed)
	if continue_button != null:
		continue_button.pressed.connect(_on_continue_pressed)
	if icon_settings_button != null:
		icon_settings_button.pressed.connect(_on_settings_pressed)
	if icon_audio_button != null:
		icon_audio_button.pressed.connect(_on_toggle_audio_icon)
	if icon_codex_button != null:
		icon_codex_button.pressed.connect(_on_codex_pressed)
	if quit_button != null:
		quit_button.visible = OS.get_name() != "Web"
		quit_button.pressed.connect(_on_quit_pressed)
	_build_settings_modal()
	if info_modal != null:
		info_modal.confirmed.connect(_on_info_modal_confirmed)
		info_modal.cancelled.connect(func() -> void:
			_archive_can_resume = false
			info_modal.close_modal()
		)


func _refresh_continue_button() -> void:
	if continue_button == null:
		return
	continue_button.disabled = not BattleSaveManager.has_battle_save(save_dir)


func _build_settings_modal() -> void:
	if settings_modal == null:
		return
	settings_modal.confirmed.connect(func() -> void: settings_modal.close_modal())
	settings_modal.cancelled.connect(func() -> void: settings_modal.close_modal())
	if settings_modal.extra_slot != null:
		_reduce_flash_cb = CheckBox.new()
		_reduce_flash_cb.text = "Giảm chớp sáng (Reduce Flashing)"
		_reduce_flash_cb.button_pressed = AudioService.reduce_flashing
		_reduce_flash_cb.toggled.connect(func(v: bool) -> void: AudioService.set_reduce_flashing(v))
		settings_modal.extra_slot.add_child(_reduce_flash_cb)

		_mute_bgm_cb = CheckBox.new()
		_mute_bgm_cb.text = "Tắt nhạc nền (BGM)"
		_mute_bgm_cb.button_pressed = AudioService.bgm_muted
		_mute_bgm_cb.toggled.connect(func(v: bool) -> void: AudioService.set_bus_muted(&"BGM", v))
		settings_modal.extra_slot.add_child(_mute_bgm_cb)


func _on_start_pressed() -> void:
	AudioService.play_ui_click()
	campaign_start_requested.emit(10101)
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_campaign()


func _on_conquest_pressed() -> void:
	AudioService.play_ui_click()
	conquest_requested.emit()
	_archive_can_resume = false
	if info_modal != null:
		var body: String = "\n".join([
			"Chế độ Chinh Phạt Toàn Cục (Conquest — P3 Alpha):",
			"",
			"• Chọn thế lực trên bản đồ trục dọc Bắc – Nam Đại Việt.",
			"• Bật đầy đủ kinh tế hậu cần (Tiền Đồng, Lương Thảo, Kỹ Nghệ, Khí Lực), ngoại giao và bổ sung cờ (+1 ĐỘI).",
			"",
			"Hiện bạn có thể trải nghiệm trước Chiến dịch Chương 0 & Chương I tại mục CHIẾN DỊCH hoặc vào TRIỀU ĐÌNH chiêu mộ Danh tướng!",
		])
		info_modal.open_modal("CHINH PHẠT TOÀN CỤC", body, "ĐÓNG", "")


func _on_court_pressed() -> void:
	AudioService.play_ui_click()
	court_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_court()


func _on_archive_pressed() -> void:
	AudioService.play_ui_click()
	archive_requested.emit()
	if info_modal == null:
		return
	var sm := BattleSaveManager.new(save_dir)
	var prof: Dictionary = CourtProfile.ensure_defaults(sm.load_player_profile())
	var owned_count: int = CourtProfile.get_owned_general_ids(prof).size()
	var slot_cap: int = CourtProfile.get_unlocked_slot_count(int(prof["court_level"]))
	var stars_map: Dictionary = prof.get("stage_stars", {}) as Dictionary
	var total_stars: int = 0
	for k: Variant in stars_map.keys():
		total_stars += int(stars_map[k])
	var has_save: bool = BattleSaveManager.has_battle_save(save_dir)
	_archive_can_resume = has_save

	var lines: PackedStringArray = [
		"Hồ sơ Lưu trữ cục bộ (user://saves/player_profile.json · Dual-Backup .bak):",
		"",
		"• Triều Đình: Cấp %d" % int(prof["court_level"]),
		"• Danh tướng sở hữu: %d / %d" % [owned_count, slot_cap],
		"• Tài nguyên: %d Tiền Đồng  |  %d Huân Chương" % [int(prof["gold"]), int(prof["medals"])],
		"• Tổng sao Chiến dịch: %d sao" % total_stars,
		"• Bản lưu trận đang đánh: %s" % ("Có thể tiếp tục ngay" if has_save else "Chưa có trận đang lưu"),
	]
	if has_save:
		info_modal.open_modal("LƯU TRỮ & HỒ SƠ", "\n".join(lines), "TIẾP TỤC TRẬN", "ĐÓNG")
	else:
		info_modal.open_modal("LƯU TRỮ & HỒ SƠ", "\n".join(lines), "ĐÓNG", "")


func _on_info_modal_confirmed() -> void:
	var should_resume: bool = _archive_can_resume
	_archive_can_resume = false
	if info_modal != null:
		info_modal.close_modal()
	if should_resume:
		_on_continue_pressed()


func _on_continue_pressed() -> void:
	AudioService.play_ui_click()
	continue_save_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_battle(10101, true, 1258, true)


func _on_settings_pressed() -> void:
	AudioService.play_ui_click()
	if settings_modal != null:
		settings_modal.open_modal("CÀI ĐẶT & TRỢ NĂNG", "Tùy chỉnh âm thanh và hiệu ứng hình ảnh:", "ĐÓNG", "")


func _on_codex_pressed() -> void:
	AudioService.play_ui_click()
	_archive_can_resume = false
	if info_modal == null:
		return
	var reg: DataRegistry = ResourceLoader.load(REGISTRY_PATH) as DataRegistry if ResourceLoader.exists(REGISTRY_PATH) else null
	var lines: PackedStringArray = ["Bách Khoa Sử Ký Đại Việt:", ""]
	if reg != null:
		for c: CodexEntryDef in reg.codex_entries:
			if c != null:
				lines.append("• %s (%s): %s" % [c.title, c.historical_year, c.summary])
	info_modal.open_modal("SỬ KÝ & TRỢ GIÚP", "\n".join(lines), "ĐÓNG", "")


func _on_toggle_audio_icon() -> void:
	var muted: bool = not AudioService.bgm_muted
	AudioService.set_bus_muted(&"BGM", muted)
	if _mute_bgm_cb != null:
		_mute_bgm_cb.set_pressed_no_signal(muted)


func _on_quit_pressed() -> void:
	AudioService.play_ui_cancel()
	get_tree().quit()
