class_name DialogueBox
extends Control
## EasyTech-styled bottom dialogue panel: frameless speaker bust + warm Do parchment banner; any key or tap advances.

signal confirmed()
signal cancelled()

const IGNORED_MODIFIER_KEYS: Array[int] = [
	KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK,
]

@onready var panel: PanelContainer = $Panel
@onready var panel_margin: MarginContainer = $Panel/Margin
@onready var portrait_rect: TextureRect = $PortraitRect
@onready var title_label: Label = $Panel/Margin/RightVBox/TitleLabel
@onready var body_scroll: ScrollContainer = $Panel/Margin/RightVBox/BodyScroll
@onready var body_label: Label = $Panel/Margin/RightVBox/BodyScroll/BodyLabel
@onready var confirm_button: Button = $ConfirmButton

var _opened_frame: int = -1


func _ready() -> void:
	visible = false
	if confirm_button != null:
		confirm_button.pressed.connect(_on_confirm_pressed)


func _input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.is_echo() and not IGNORED_MODIFIER_KEYS.has(kev.keycode):
			get_viewport().set_input_as_handled()
			_on_confirm_pressed()
	elif event is InputEventMouseButton:
		var mev: InputEventMouseButton = event as InputEventMouseButton
		if mev.pressed and mev.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			_on_confirm_pressed()
	elif event is InputEventJoypadButton:
		var jev: InputEventJoypadButton = event as InputEventJoypadButton
		if jev.pressed:
			get_viewport().set_input_as_handled()
			_on_confirm_pressed()


func open_dialogue(
		speaker_name: String,
		text: String,
		portrait: Texture2D = null,
		_confirm_text: String = "TIẾP TỤC"
) -> void:
	if title_label != null:
		title_label.text = speaker_name
	if body_label != null:
		body_label.text = text
	var has_portrait: bool = portrait != null
	if portrait_rect != null:
		portrait_rect.texture = portrait
		portrait_rect.visible = has_portrait
	if panel != null:
		panel.offset_left = 148.0 if has_portrait else 120.0
	if panel_margin != null:
		panel_margin.add_theme_constant_override("margin_left", 168 if has_portrait else 24)
	if body_scroll != null:
		body_scroll.scroll_vertical = 0
	_opened_frame = Engine.get_process_frames()
	visible = true
	UiMotion.animate_modal_open(self, panel)


func open_modal(
		title_text: String,
		body_text: String,
		confirm_text: String = "TIẾP TỤC",
		_cancel_text: String = ""
) -> void:
	open_dialogue(title_text, body_text, null, confirm_text)


func close_modal() -> void:
	visible = false


func _on_confirm_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	confirmed.emit()
