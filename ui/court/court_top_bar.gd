class_name CourtTopBar
extends PanelContainer
## Shared top header bar for Triều Đình and Danh Tướng screens (Back, Title, Court Level, Currencies).

signal back_pressed()
signal add_currency_pressed()

@export var title_text: String = "TRIỀU ĐÌNH"

@onready var back_button: Button = $HBox/BackButton
@onready var title_label: Label = $HBox/TitleLabel
@onready var level_label: Label = $HBox/LevelPill/LevelHBox/LevelLabel
@onready var gold_label: Label = $HBox/CurrencyGroup/GoldPill/GoldHBox/GoldLabel
@onready var medals_label: Label = $HBox/CurrencyGroup/MedalsPill/MedalsHBox/MedalsLabel
@onready var add_currency_button: Button = $HBox/CurrencyGroup/AddButton


func _ready() -> void:
	if title_label != null and not title_text.is_empty():
		title_label.text = title_text
	if back_button != null:
		UiIcons.set_button_icon(back_button, &"back", 16)
		UiMotion.bind_button_feedback(back_button)
		back_button.pressed.connect(func() -> void:
			if AudioService != null:
				AudioService.play_ui_cancel()
			back_pressed.emit()
		)
	if add_currency_button != null:
		UiMotion.bind_button_feedback(add_currency_button)
		add_currency_button.pressed.connect(func() -> void:
			if AudioService != null:
				AudioService.play_ui_click()
			add_currency_pressed.emit()
		)


func sync_from_profile(profile: Dictionary, title_override: String = "") -> void:
	var norm: Dictionary = CourtProfile.ensure_defaults(profile)
	if not title_override.is_empty():
		title_text = title_override
	if title_label != null:
		title_label.text = title_text
	if level_label != null:
		level_label.text = "Lv.%d" % int(norm["court_level"])
	if gold_label != null:
		gold_label.text = "%d" % int(norm["gold"])
	if medals_label != null:
		medals_label.text = "%d" % int(norm["medals"])
