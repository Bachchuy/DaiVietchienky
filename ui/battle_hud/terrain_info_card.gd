class_name TerrainInfoCard
extends PanelContainer
## Non-blocking floating terrain summary card displayed when tapping a map hex.

signal detail_requested()
signal dismissed()

@onready var tile_icon_rect: TextureRect = $Margin/VBox/TopRow/TileIcon
@onready var title_label: Label = $Margin/VBox/TopRow/TitleBox/TerrainTitleLabel
@onready var defense_label: Label = $Margin/VBox/TopRow/TitleBox/DefenseTagLabel
@onready var detail_button: Button = $Margin/VBox/TopRow/DetailButton
@onready var close_button: Button = $Margin/VBox/TopRow/CloseButton
@onready var move_label: Label = $Margin/VBox/MoveRow/MoveCostLabel
@onready var effect_label: Label = $Margin/VBox/EffectLabel


func _ready() -> void:
	visible = false
	if detail_button != null:
		UiIcons.set_button_icon(detail_button, &"info", 18)
		UiMotion.bind_button_feedback(detail_button)
		detail_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			detail_requested.emit()
		)
	if close_button != null:
		UiIcons.set_button_icon(close_button, &"close", 16)
		UiMotion.bind_button_feedback(close_button)
		close_button.pressed.connect(func() -> void:
			AudioService.play_ui_cancel()
			hide_card()
			dismissed.emit()
		)


func show_hex_info(info: Dictionary, _ctx: BattleContext = null) -> void:
	if not bool(info.get("valid", false)):
		hide_card()
		return
	var was_hidden: bool = not visible
	var explored: bool = bool(info.get("explored", true))
	var terrain_id: int = int(info.get("terrain", -1))
	var td: Dictionary = UnitInspectorPanel.get_terrain_details(terrain_id, str(info.get("landform_name", "")), explored)
	var u: BattleUnit = info.get("unit", null) as BattleUnit
	var fac: BattleMapState.FacilityInstance = info.get("facility", null) as BattleMapState.FacilityInstance

	if tile_icon_rect != null:
		var icon_tex: Texture2D = td.get("tile_icon", null) as Texture2D
		tile_icon_rect.texture = icon_tex
		tile_icon_rect.visible = icon_tex != null

	if title_label != null:
		var title_txt: String = str(td.get("title", "Địa hình"))
		if fac != null and explored:
			title_txt += " · %s" % fac.display_name
		title_label.text = title_txt

	if defense_label != null:
		defense_label.text = str(td.get("defense_text", ""))
		var tone: String = str(td.get("defense_tone", "neutral"))
		var col: Color = Color(0.55, 0.94, 0.60, 1.0) if tone == "good" else (Color(1.0, 0.56, 0.44, 1.0) if tone == "hazard" else Color(0.92, 0.90, 0.84, 1.0))
		defense_label.add_theme_color_override("font_color", col)

	if move_label != null:
		var m_txt: String = str(td.get("move_text", ""))
		if u != null and u.troop_def != null and explored:
			m_txt = "%s (%d/%d HP) · %s" % [u.troop_def.display_name, u.cur_hp, u.total_max_hp, m_txt]
		move_label.text = m_txt

	if effect_label != null:
		effect_label.text = str(td.get("effect_text", ""))

	visible = true
	if was_hidden:
		UiMotion.animate_card_pop(self)


func hide_card() -> void:
	visible = false
