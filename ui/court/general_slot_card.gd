class_name GeneralSlotCard
extends PanelContainer
## Single frameless large bust slot in the Danh Tướng horizontal carousel (Owned General / Empty "+" / Locked "Lv.X").

signal slot_activated(slot_data: Dictionary)

@onready var selection_border: ColorRect = $ContentArea/SelectionGlow
@onready var silhouette_rect: TextureRect = $ContentArea/SilhouetteRect
@onready var portrait_rect: TextureRect = $ContentArea/PortraitRect
@onready var lock_icon: TextureRect = $ContentArea/OverlayBox/LockIcon
@onready var center_symbol_label: Label = $ContentArea/OverlayBox/CenterSymbolLabel
@onready var lock_req_label: Label = $ContentArea/OverlayBox/LockReqLabel
@onready var footer_panel: PanelContainer = $ContentArea/FooterPanel
@onready var badge_label: Label = $ContentArea/FooterPanel/FooterHBox/BadgeLabel
@onready var name_label: Label = $ContentArea/FooterPanel/FooterHBox/NameVBox/NameLabel
@onready var sub_label: Label = $ContentArea/FooterPanel/FooterHBox/NameVBox/SubLabel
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
		z_index = 2 if is_selected else 1
		if silhouette_rect != null: silhouette_rect.visible = false
		if portrait_rect != null:
			portrait_rect.visible = true
			portrait_rect.texture = Portraits.defaults().general(gen.general_id)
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
		z_index = 0
		if silhouette_rect != null:
			silhouette_rect.visible = true
			silhouette_rect.modulate = Color(1.0, 1.0, 1.0, 0.92)
		if portrait_rect != null: portrait_rect.visible = false
		if lock_icon != null: lock_icon.visible = false
		if center_symbol_label != null:
			center_symbol_label.visible = true
			center_symbol_label.text = "+"
			center_symbol_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.45, 0.96))
		if lock_req_label != null: lock_req_label.visible = false
		if footer_panel != null: footer_panel.visible = false
		if action_button != null:
			action_button.tooltip_text = "Bấm để chiêu mộ Danh tướng vào ô trống"
	else:
		name = "LockedSlot_%d" % int(data.get("slot_index", 0))
		z_index = 0
		if silhouette_rect != null:
			silhouette_rect.visible = true
			silhouette_rect.modulate = Color(0.82, 0.80, 0.76, 0.85)
		if portrait_rect != null: portrait_rect.visible = false
		if lock_icon != null: lock_icon.visible = true
		if center_symbol_label != null: center_symbol_label.visible = false
		if lock_req_label != null:
			lock_req_label.visible = true
			lock_req_label.text = "Triều Đình Lv.%d" % req_lv
			lock_req_label.add_theme_color_override("font_color", Color(0.90, 0.84, 0.68, 0.94))
		if footer_panel != null: footer_panel.visible = false
		if action_button != null:
			action_button.tooltip_text = "Mở khóa khi Triều Đình đạt Lv.%d" % req_lv
