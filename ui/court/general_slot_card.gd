class_name GeneralSlotCard
extends PanelContainer
## Single slot card in the Danh Tướng horizontal gallery (Owned General / Empty "+" / Locked "Lv.X").

signal slot_activated(slot_data: Dictionary)

@onready var bg_panel: ColorRect = $ContentMargin/ContentVBox/PortraitArea/SilhouetteBg
@onready var portrait_rect: TextureRect = $ContentMargin/ContentVBox/PortraitArea/PortraitRect
@onready var lock_icon: TextureRect = $ContentMargin/ContentVBox/PortraitArea/LockIcon
@onready var center_symbol_label: Label = $ContentMargin/ContentVBox/PortraitArea/CenterSymbolLabel
@onready var lock_req_label: Label = $ContentMargin/ContentVBox/PortraitArea/LockReqLabel
@onready var footer_panel: PanelContainer = $ContentMargin/ContentVBox/FooterPanel
@onready var badge_label: Label = $ContentMargin/ContentVBox/FooterPanel/FooterHBox/BadgeLabel
@onready var name_label: Label = $ContentMargin/ContentVBox/FooterPanel/FooterHBox/NameVBox/NameLabel
@onready var sub_label: Label = $ContentMargin/ContentVBox/FooterPanel/FooterHBox/NameVBox/SubLabel
@onready var selection_border: ColorRect = $SelectionGlow
@onready var action_button: Button = $ActionButton

var slot_data: Dictionary = {}


func _ready() -> void:
	if action_button != null:
		UiMotion.bind_button_feedback(action_button)
		action_button.pressed.connect(func() -> void:
			if AudioService != null:
				AudioService.play_ui_click()
			slot_activated.emit(slot_data)
		)


func bind_slot(data: Dictionary, is_selected: bool = false) -> void:
	slot_data = data
	var state: String = str(data.get("state", "locked"))
	var req_lv: int = int(data.get("unlock_level", 1))
	var gen: GeneralDef = data.get("general", null) as GeneralDef

	if selection_border != null:
		selection_border.visible = is_selected and state == "owned"

	if state == "owned" and gen != null:
		name = "GeneralSlot_%d" % gen.general_id
		if bg_panel != null: bg_panel.color = Color(0.18, 0.13, 0.10, 0.94)
		if portrait_rect != null:
			portrait_rect.visible = true
			portrait_rect.texture = gen.portrait
		if lock_icon != null: lock_icon.visible = false
		if center_symbol_label != null: center_symbol_label.visible = false
		if lock_req_label != null: lock_req_label.visible = false
		if footer_panel != null: footer_panel.visible = true
		if badge_label != null:
			badge_label.text = "Lv.%d" % maxi(1, int(data.get("veteran_level", 1)))
			badge_label.add_theme_color_override("font_color", CourtProfile.get_rarity_color(gen.rarity))
		if name_label != null: name_label.text = gen.display_name
		if sub_label != null:
			sub_label.text = "Chỉ huy %d · %s" % [gen.command_stat, gen.unique_skill_name if not gen.unique_skill_name.is_empty() else "Tướng quân"]
		if action_button != null:
			action_button.tooltip_text = "Xem chi tiết %s" % gen.display_name
	elif state == "empty":
		name = "EmptySlot_%d" % int(data.get("slot_index", 0))
		if bg_panel != null: bg_panel.color = Color(0.20, 0.16, 0.13, 0.85)
		if portrait_rect != null: portrait_rect.visible = false
		if lock_icon != null: lock_icon.visible = false
		if center_symbol_label != null:
			center_symbol_label.visible = true
			center_symbol_label.text = "+"
			center_symbol_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.45, 0.95))
		if lock_req_label != null:
			lock_req_label.visible = true
			lock_req_label.text = "Ô Trống · Chiêu mộ"
			lock_req_label.add_theme_color_override("font_color", Color(0.88, 0.84, 0.72, 0.9))
		if footer_panel != null: footer_panel.visible = false
		if action_button != null:
			action_button.tooltip_text = "Bấm để chiêu mộ Danh tướng vào ô trống"
	else:
		name = "LockedSlot_%d" % int(data.get("slot_index", 0))
		if bg_panel != null: bg_panel.color = Color(0.13, 0.11, 0.10, 0.9)
		if portrait_rect != null: portrait_rect.visible = false
		if lock_icon != null: lock_icon.visible = true
		if center_symbol_label != null: center_symbol_label.visible = false
		if lock_req_label != null:
			lock_req_label.visible = true
			lock_req_label.text = "Triều Đình Lv.%d" % req_lv
			lock_req_label.add_theme_color_override("font_color", Color(0.86, 0.78, 0.56, 0.92))
		if footer_panel != null: footer_panel.visible = false
		if action_button != null:
			action_button.tooltip_text = "Mở khóa khi Triều Đình đạt Lv.%d" % req_lv
