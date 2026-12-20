class_name TerrainInfoCard
extends PanelContainer
## Compact top-left terrain & facility badge shown whenever a map hex (empty or occupied) is tapped.

signal detail_requested()
signal dismissed()

@onready var tile_icon_rect: TextureRect = $Margin/VBox/TileIcon
@onready var title_label: Label = $Margin/VBox/HeaderRow/TerrainTitleLabel
@onready var detail_button: Button = $Margin/VBox/HeaderRow/DetailButton
@onready var close_button: Button = $Margin/VBox/HeaderRow/CloseButton
@onready var defense_label: Label = $Margin/VBox/DefenseRow/DefenseTagLabel
@onready var move_label: Label = $Margin/VBox/MoveRow/MoveCostLabel
@onready var effect_label: Label = $Margin/VBox/EffectLabel


func _ready() -> void:
	visible = false
	# Load the shared preview regions before the first hex tap.
	TerrainCatalog.defaults()
	if detail_button != null:
		UiIcons.set_button_icon(detail_button, &"info", 12)
		UiMotion.bind_button_feedback(detail_button)
		detail_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			detail_requested.emit()
		)
	if close_button != null:
		UiIcons.set_button_icon(close_button, &"close", 10)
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
	var fac: BattleMapState.FacilityInstance = info.get("facility", null) as BattleMapState.FacilityInstance

	if tile_icon_rect != null:
		var icon_tex: Texture2D = td.get("tile_icon", null) as Texture2D
		tile_icon_rect.texture = icon_tex
		tile_icon_rect.visible = icon_tex != null

	if title_label != null:
		title_label.text = fac.display_name if (fac != null and explored) else str(td.get("title", "Địa hình"))

	if defense_label != null:
		defense_label.text = str(td.get("defense_text", ""))
		var tone: String = str(td.get("defense_tone", "neutral"))
		var col: Color = Color(0.55, 0.94, 0.60, 1.0) if tone == "good" else (Color(1.0, 0.56, 0.44, 1.0) if tone == "hazard" else Color(0.92, 0.90, 0.84, 1.0))
		defense_label.add_theme_color_override("font_color", col)

	if move_label != null:
		move_label.text = str(td.get("move_text", ""))

	if effect_label != null:
		if fac != null and explored:
			effect_label.visible = true
			if fac.max_hp > 0:
				effect_label.text = "Cấp %d · Tường %d/%d" % [fac.city_level, fac.building_hp, fac.max_hp]
			else:
				effect_label.text = "Cấp %d" % fac.city_level
		else:
			effect_label.visible = false
			effect_label.text = ""

	visible = true
	if was_hidden:
		UiMotion.animate_card_pop(self)


func hide_card() -> void:
	visible = false
