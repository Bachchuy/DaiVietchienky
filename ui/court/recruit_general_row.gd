class_name RecruitGeneralRow
extends PanelContainer
## Single recruitable general item inside the Danh Tướng RecruitModal.

signal recruit_requested(general_def: GeneralDef)

@onready var portrait_rect: TextureRect = $Margin/HBox/PortraitRect
@onready var name_label: Label = $Margin/HBox/InfoVBox/NameLabel
@onready var stats_label: Label = $Margin/HBox/InfoVBox/StatsLabel
@onready var cost_label: Label = $Margin/HBox/InfoVBox/CostLabel
@onready var recruit_button: Button = $Margin/HBox/RecruitActionButton

var general_def: GeneralDef = null


func _ready() -> void:
	if recruit_button != null:
		UiIcons.set_button_icon(recruit_button, &"sword", 16)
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

	if portrait_rect != null:
		portrait_rect.texture = g.portrait
	if name_label != null:
		name_label.text = "%s  [%s]" % [g.display_name, CourtProfile.get_rarity_label(g.rarity)]
		name_label.add_theme_color_override("font_color", CourtProfile.get_rarity_color(g.rarity))
	if stats_label != null:
		stats_label.text = "Chỉ huy +%d | Khí vận %d | %s" % [
			g.command_stat,
			g.luck,
			g.unique_skill_name if not g.unique_skill_name.is_empty() else str(g.unique_skill_id),
		]
	if cost_label != null:
		var gold_c: int = int(cost.get("gold", 0))
		var medal_c: int = int(cost.get("medals", 0))
		cost_label.text = "Chi phí: %d Tiền Đồng  |  %d Huân Chương" % [gold_c, medal_c]
		cost_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.45) if ok else Color(0.92, 0.48, 0.44))
	if recruit_button != null:
		recruit_button.disabled = not ok
		recruit_button.text = "CHIÊU MỘ" if ok else "CHƯA ĐỦ"
		recruit_button.tooltip_text = "" if ok else str(check.get("reason", ""))
