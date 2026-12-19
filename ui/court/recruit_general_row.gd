class_name RecruitGeneralRow
extends PanelContainer
## Circular portrait medallion card for a recruitable Danh Tướng inside RecruitModal's 5-column grid.

signal recruit_requested(general_def: GeneralDef)
signal inspect_requested(general_def: GeneralDef)

@onready var circle_frame: PanelContainer = $VBox/CircleFrame
@onready var portrait_rect: TextureRect = $VBox/CircleFrame/PortraitCrop/PortraitRect
@onready var inspect_button: Button = $VBox/CircleFrame/InspectButton
@onready var name_label: Label = $VBox/NameBar/NameLabel
@onready var cost_label: Label = $VBox/CostLabel
@onready var recruit_button: Button = $VBox/RecruitActionButton

var general_def: GeneralDef = null


func _ready() -> void:
	if inspect_button != null:
		UiMotion.bind_button_feedback(inspect_button)
		inspect_button.pressed.connect(func() -> void:
			if AudioService != null:
				AudioService.play_ui_click()
			if general_def != null:
				inspect_requested.emit(general_def)
		)
	if recruit_button != null:
		UiIcons.set_button_icon(recruit_button, &"general", 14)
		UiMotion.bind_button_feedback(recruit_button)
		recruit_button.pressed.connect(func() -> void:
			if AudioService != null:
				AudioService.play_ui_click()
			if general_def != null:
				recruit_requested.emit(general_def)
		)


func bind_candidate(g: GeneralDef, profile: Dictionary) -> void:
	general_def = g
	if g == null:
		return
	name = "RecruitRow_%d" % g.general_id
	var check: Dictionary = CourtProfile.can_recruit_general(profile, g)
	var cost: Dictionary = check.get("cost", {}) as Dictionary
	var ok: bool = bool(check.get("ok", false))

	var is_captured: bool = CapturedGenerals.is_enemy_general(g)
	if portrait_rect != null:
		portrait_rect.texture = Portraits.defaults().general(g.general_id)
	if name_label != null:
		name_label.text = "%s (Hàng tướng)" % g.display_name if is_captured else g.display_name
	if inspect_button != null:
		var sk_name: String = g.unique_skill_name if not g.unique_skill_name.is_empty() else str(g.unique_skill_id)
		var tag_prefix: String = "[Hàng tướng · Giả định] " if is_captured else ""
		inspect_button.tooltip_text = "%s%s (%s) · Chỉ huy +%d · %s" % [
			tag_prefix, g.display_name, CourtProfile.get_rarity_label(g.rarity), g.command_stat, sk_name
		]
	if cost_label != null:
		var gold_c: int = int(cost.get("gold", 0))
		var medal_c: int = int(cost.get("medals", 0))
		cost_label.text = "%d Đồng · %d HC" % [gold_c, medal_c]
		cost_label.add_theme_color_override("font_color", Color(0.14, 0.42, 0.14) if ok else Color(0.58, 0.14, 0.12))
	if recruit_button != null:
		recruit_button.disabled = not ok
		var action_txt: String = "CHIÊU HÀNG" if is_captured else "CHIÊU MỘ"
		recruit_button.text = action_txt if ok else "CHƯA ĐỦ"
		recruit_button.tooltip_text = "" if ok else str(check.get("reason", ""))
