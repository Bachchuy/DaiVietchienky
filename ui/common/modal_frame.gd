class_name ModalFrame
extends Control
## Standard modal shell: PanelContainer > MarginContainer > VBoxContainer, long text inside ScrollContainer, ButtonRow outside + Enter/Esc.

signal confirmed()
signal cancelled()

@onready var panel: PanelContainer = $Center/Panel
@onready var title_label: Label = $Center/Panel/Margin/VBox/HeaderRibbon/TitleLabel
@onready var body_scroll: ScrollContainer = $Center/Panel/Margin/VBox/BodyScroll
@onready var body_label: Label = $Center/Panel/Margin/VBox/BodyScroll/BodyVBox/BodyLabel
@onready var extra_slot: VBoxContainer = $Center/Panel/Margin/VBox/BodyScroll/BodyVBox/ExtraSlot
@onready var button_row: HBoxContainer = $Center/Panel/Margin/VBox/ButtonRow
@onready var cancel_button: Button = $Center/Panel/Margin/VBox/ButtonRow/CancelButton
@onready var confirm_button: Button = $Center/Panel/Margin/VBox/ButtonRow/ConfirmButton


func _ready() -> void:
	visible = false
	_wire_shortcuts()
	if confirm_button != null:
		confirm_button.pressed.connect(_on_confirm_pressed)
		UiMotion.bind_button_feedback(confirm_button)
	if cancel_button != null:
		cancel_button.pressed.connect(_on_cancel_pressed)
		UiMotion.bind_button_feedback(cancel_button)


func _wire_shortcuts(escape_confirms: bool = false) -> void:
	if confirm_button != null:
		var enter_ev := InputEventAction.new()
		enter_ev.action = &"battle_confirm"
		var sc_ok := Shortcut.new()
		if escape_confirms:
			var esc_confirm := InputEventAction.new()
			esc_confirm.action = &"battle_cancel"
			sc_ok.events = [enter_ev, esc_confirm]
		else:
			sc_ok.events = [enter_ev]
		confirm_button.shortcut = sc_ok
	if cancel_button != null:
		if escape_confirms:
			cancel_button.shortcut = null
		else:
			var esc_ev := InputEventAction.new()
			esc_ev.action = &"battle_cancel"
			var sc_cancel := Shortcut.new()
			sc_cancel.events = [esc_ev]
			cancel_button.shortcut = sc_cancel


func set_escape_triggers_confirm() -> void:
	_wire_shortcuts(true)


func open_modal(
		title_text: String,
		body_text: String,
		confirm_text: String = "ĐỒNG Ý",
		cancel_text: String = ""
) -> void:
	if title_label != null:
		title_label.text = title_text
	if body_label != null:
		body_label.text = body_text
	if confirm_button != null:
		confirm_button.text = confirm_text
		confirm_button.visible = not confirm_text.is_empty()
	if cancel_button != null:
		cancel_button.text = cancel_text
		cancel_button.visible = not cancel_text.is_empty()
	if body_scroll != null:
		body_scroll.scroll_vertical = 0
	_wire_shortcuts(cancel_text.is_empty())
	visible = true
	UiMotion.animate_modal_open(self, panel)


func close_modal() -> void:
	visible = false


func _on_confirm_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_click()
	confirmed.emit()


func _on_cancel_pressed() -> void:
	if AudioService != null:
		AudioService.play_ui_cancel()
	cancelled.emit()
