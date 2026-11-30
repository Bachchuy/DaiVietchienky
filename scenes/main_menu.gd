class_name MainMenuScreen
extends Control
## EasyTech-styled Main Menu: Hero Splash + Right Parchment Menu Stack -> Campaign Map / Continue / Settings.

signal campaign_start_requested(stage_id: int)
signal continue_save_requested()

@onready var start_button: Button = $MenuColumn/StartButton
@onready var continue_button: Button = $MenuColumn/ContinueButton
@onready var generals_button: Button = $MenuColumn/GeneralsButton
@onready var settings_button: Button = $MenuColumn/SettingsButton
@onready var quit_button: Button = $BottomIcons/QuitButton
@onready var icon_settings_button: Button = $BottomIcons/IconSettingsButton
@onready var icon_audio_button: Button = $BottomIcons/IconAudioButton
@onready var settings_modal: ModalFrame = $SettingsModal
@onready var generals_modal: ModalFrame = $GeneralsModal

var _reduce_flash_cb: CheckBox = null
var _mute_bgm_cb: CheckBox = null


func _ready() -> void:
	_refresh_continue_button()
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)
	if continue_button != null:
		continue_button.pressed.connect(_on_continue_pressed)
	if generals_button != null:
		generals_button.pressed.connect(_on_generals_pressed)
	if settings_button != null:
		settings_button.pressed.connect(_on_settings_pressed)
	if icon_settings_button != null:
		icon_settings_button.pressed.connect(_on_settings_pressed)
	if icon_audio_button != null:
		icon_audio_button.pressed.connect(_on_toggle_audio_icon)
	if quit_button != null:
		quit_button.visible = OS.get_name() != "Web"
		quit_button.pressed.connect(_on_quit_pressed)
	_build_settings_modal()
	if generals_modal != null:
		generals_modal.confirmed.connect(func() -> void: generals_modal.close_modal())
		generals_modal.cancelled.connect(func() -> void: generals_modal.close_modal())


func _refresh_continue_button() -> void:
	if continue_button == null:
		return
	var has_save: bool = FileAccess.file_exists("user://saves/battle_session.json") or FileAccess.file_exists("user://saves/battle_session.json.bak")
	continue_button.disabled = not has_save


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


func _on_continue_pressed() -> void:
	AudioService.play_ui_click()
	continue_save_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_battle(10101, true, 1258, true)


func _on_generals_pressed() -> void:
	AudioService.play_ui_click()
	if generals_modal == null:
		return
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var lines: PackedStringArray = ["Danh sách Tướng lĩnh Đại Việt & Đối phương:", ""]
	if reg != null:
		for g: GeneralDef in reg.generals:
			if g != null:
				lines.append("• %s (Chỉ huy %d | May mắn %d | %s)" % [g.display_name, g.command_stat, g.luck, str(g.unique_skill_id)])
	generals_modal.open_modal("TRIỀU ĐÌNH & DANH TƯỚNG", "\n".join(lines), "ĐÓNG", "")


func _on_settings_pressed() -> void:
	AudioService.play_ui_click()
	if settings_modal != null:
		settings_modal.open_modal("CÀI ĐẶT & TRỢ NĂNG", "Tùy chỉnh âm thanh và hiệu ứng hình ảnh:", "ĐÓNG", "")


func _on_toggle_audio_icon() -> void:
	var muted: bool = not AudioService.bgm_muted
	AudioService.set_bus_muted(&"BGM", muted)
	if _mute_bgm_cb != null:
		_mute_bgm_cb.set_pressed_no_signal(muted)


func _on_quit_pressed() -> void:
	AudioService.play_ui_cancel()
	get_tree().quit()
