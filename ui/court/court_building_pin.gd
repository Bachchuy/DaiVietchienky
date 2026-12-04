class_name CourtBuildingPin
extends PanelContainer
## Interactive building badge on the Triều Đình (Court) capital hub.

signal building_pressed(building_data: Dictionary)

@onready var level_label: Label = $HBox/LevelBadge/LevelLabel
@onready var branch_icon: TextureRect = $HBox/BranchIcon
@onready var name_label: Label = $HBox/NameLabel
@onready var upgrade_label: Label = $HBox/UpgradeLabel
@onready var action_button: Button = $ActionButton

var building_data: Dictionary = {}
var building_level: int = 1


func _ready() -> void:
	if action_button != null:
		UiMotion.bind_button_feedback(action_button)
		action_button.pressed.connect(func() -> void:
			if AudioService != null:
				AudioService.play_ui_click()
			building_pressed.emit(building_data)
		)


func bind_building(data: Dictionary, level: int) -> void:
	building_data = data.duplicate(true)
	building_level = maxi(1, level)
	building_data["level"] = building_level
	name = "BuildingPin_%s" % str(data.get("key", "building"))

	if level_label != null:
		level_label.text = str(building_level)
	if branch_icon != null:
		var bkey: StringName = data.get("branch_key", &"") as StringName
		var btex: Texture2D = CourtBuildingVisuals.get_branch_texture(bkey) if not bkey.is_empty() else null
		branch_icon.texture = btex
		branch_icon.visible = btex != null
	if name_label != null:
		name_label.text = str(data.get("name", ""))
	if upgrade_label != null:
		upgrade_label.visible = building_level < 5
	if action_button != null:
		action_button.tooltip_text = "%s (Cấp %d) — %s" % [str(data.get("name", "")), building_level, str(data.get("subtitle", ""))]
