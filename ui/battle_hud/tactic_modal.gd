class_name TacticModal
extends Control
## Faction-wide Stratagem (ApplyTacticCommand, Mana-based) selection modal.

signal tactic_applied(tactic_id: int)
signal closed()

@onready var _panel: PanelContainer = $Center/Panel
@onready var _close_btn: Button = $Center/Panel/VBox/HeaderBar/HBox/CloseButton
@onready var _mana_label: Label = $Center/Panel/VBox/ManaRow/ManaLabel
@onready var _list_box: VBoxContainer = $Center/Panel/VBox/ListScroll/ListBox

var _ctx: BattleContext = null
var _session: BattleSession = null
var _first_cast_btn: Button = null


func _ready() -> void:
	visible = false
	if _close_btn != null:
		UiIcons.set_button_icon(_close_btn, &"close", 18)
		UiMotion.bind_button_feedback(_close_btn)
		var esc := InputEventAction.new()
		esc.action = &"battle_cancel"
		var sc := Shortcut.new()
		sc.events = [esc]
		_close_btn.shortcut = sc
		_close_btn.pressed.connect(close_modal)


func open_for_context(ctx: BattleContext, session: BattleSession) -> bool:
	if ctx == null or session == null or ctx.registry == null:
		return false
	_ctx = ctx
	_session = session
	refresh()
	visible = true
	UiMotion.animate_modal_open(self, _panel)
	return true


func close_modal() -> void:
	visible = false
	closed.emit()


func get_first_cast_button() -> Button:
	return _first_cast_btn


func refresh() -> void:
	if _ctx == null or _ctx.registry == null:
		return
	var player_fid: int = _session.get_player_faction_id() if _session != null else 1
	var fd: Dictionary = _ctx.factions.get(player_fid, {}) as Dictionary
	var mana: int = int(fd.get("mana", 0))
	if _mana_label != null:
		_mana_label.text = "Khí lực hiện có: %d" % mana

	_first_cast_btn = null
	if _list_box == null:
		return
	for ch: Node in _list_box.get_children():
		ch.queue_free()
	for tac: TacticDef in _ctx.registry.tactics:
		if tac == null:
			continue
		var card := PanelContainer.new()
		card.theme_type_variation = &"PanelCardDark"
		_list_box.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(28, 28)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = UiIcons.get_icon(&"tactic")
		hb.add_child(ic)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)

		var title_lbl := Label.new()
		var cd: int = BattleTechAndTactics.get_tactic_cooldown(_ctx, player_fid, tac.tactic_id)
		title_lbl.text = "%s  (Khí lực: %d%s)" % [tac.display_name, tac.mana_cost, " · Hồi %d lượt" % cd if cd > 0 else ""]
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
		title_lbl.add_theme_font_size_override("font_size", 16)
		vb.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = tac.description
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.theme_type_variation = &"LabelMuted"
		vb.add_child(desc_lbl)

		var cast_btn := Button.new()
		cast_btn.custom_minimum_size = Vector2(142, 44)
		cast_btn.theme_type_variation = &"ButtonPrimary"
		var chk: Dictionary = BattleTechAndTactics.can_apply_tactic(_ctx, player_fid, tac.tactic_id)
		cast_btn.text = "HỒI (%d)" % cd if cd > 0 else "THI TRIỂN"
		cast_btn.disabled = not bool(chk.get("ok", false))
		UiIcons.set_button_icon(cast_btn, &"mana", 18)
		UiMotion.bind_button_feedback(cast_btn)
		cast_btn.pressed.connect(_on_cast_pressed.bind(tac.tactic_id))
		hb.add_child(cast_btn)
		if _first_cast_btn == null:
			_first_cast_btn = cast_btn


func _on_cast_pressed(tactic_id: int) -> void:
	if _session == null:
		return
	var player_fid: int = _session.get_player_faction_id()
	var res: Dictionary = _session.submit_command(BattleEconomyCommands.ApplyTacticCommand.new(player_fid, tactic_id))
	if bool(res.get("ok", false)):
		AudioService.play_ui_click()
		tactic_applied.emit(tactic_id)
		close_modal()
