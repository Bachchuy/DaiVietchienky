class_name TacticModal
extends Control
## Faction-wide Stratagem (ApplyTacticCommand, Mana-based) selection modal.

signal tactic_applied(tactic_id: int)
signal closed()

var _ctx: BattleContext = null
var _session: BattleSession = null
var _built: bool = false

var _mana_label: Label = null
var _list_box: VBoxContainer = null
var _close_btn: Button = null
var _first_cast_btn: Button = null


func _ready() -> void:
	visible = false
	if not _built:
		_build_layout()


func open_for_context(ctx: BattleContext, session: BattleSession) -> bool:
	if ctx == null or session == null or ctx.registry == null:
		return false
	if not _built:
		_build_layout()
	_ctx = ctx
	_session = session
	refresh()
	visible = true
	return true


func close_modal() -> void:
	visible = false
	closed.emit()


func get_first_cast_button() -> Button:
	return _first_cast_btn


func refresh() -> void:
	if not _built or _ctx == null or _ctx.registry == null:
		return
	var player_fid: int = _session.get_player_faction_id() if _session != null else 1
	var fd: Dictionary = _ctx.factions.get(player_fid, {}) as Dictionary
	var mana: int = int(fd.get("mana", 0))
	if _mana_label != null:
		_mana_label.text = "Khí lực hiện có: ✨ %d" % mana

	_first_cast_btn = null
	if _list_box != null:
		for ch: Node in _list_box.get_children():
			ch.queue_free()
		for tac: TacticDef in _ctx.registry.tactics:
			if tac == null:
				continue
			var card := PanelContainer.new()
			_list_box.add_child(card)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			card.add_child(hb)

			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(vb)

			var title_lbl := Label.new()
			var cd: int = BattleTechAndTactics.get_tactic_cooldown(_ctx, player_fid, tac.tactic_id)
			title_lbl.text = "%s  (✨ %d%s)" % [tac.display_name, tac.mana_cost, " • Hồi %d lượt" % cd if cd > 0 else ""]
			title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
			title_lbl.add_theme_font_size_override("font_size", 16)
			vb.add_child(title_lbl)

			var desc_lbl := Label.new()
			desc_lbl.text = tac.description
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 1.0))
			desc_lbl.add_theme_font_size_override("font_size", 13)
			vb.add_child(desc_lbl)

			var cast_btn := Button.new()
			cast_btn.custom_minimum_size = Vector2(140, 44)
			var chk: Dictionary = BattleTechAndTactics.can_apply_tactic(_ctx, player_fid, tac.tactic_id)
			cast_btn.text = "HỒI (%d)" % cd if cd > 0 else "THI TRIỂN"
			cast_btn.disabled = not bool(chk.get("ok", false))
			cast_btn.pressed.connect(_on_cast_pressed.bind(tac.tactic_id))
			hb.add_child(cast_btn)
			if _first_cast_btn == null:
				_first_cast_btn = cast_btn


func _build_layout() -> void:
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = ResourceLoader.load("res://ui/common/theme.tres") as Theme

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.04, 0.06, 0.62)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 360)
	var pstyle := ResourceLoader.load("res://assets_placeholder/gc_rome/ui/panel_modal.tres") as StyleBox
	if pstyle != null:
		panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = "✨ MƯU LƯỢC QUÂN SƯ"
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	title.add_theme_font_size_override("font_size", 18)
	hdr.add_child(title)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(44, 36)
	_close_btn.text = "✕"
	var esc := InputEventAction.new()
	esc.action = &"battle_cancel"
	var sc := Shortcut.new()
	sc.events = [esc]
	_close_btn.shortcut = sc
	_close_btn.pressed.connect(close_modal)
	hdr.add_child(_close_btn)

	_mana_label = Label.new()
	_mana_label.add_theme_color_override("font_color", Color(0.84, 0.72, 1.0, 1.0))
	_mana_label.add_theme_font_size_override("font_size", 14)
	vb.add_child(_mana_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)


func _on_cast_pressed(tactic_id: int) -> void:
	if _session == null:
		return
	var player_fid: int = _session.get_player_faction_id()
	var res: Dictionary = _session.submit_command(BattleEconomyCommands.ApplyTacticCommand.new(player_fid, tactic_id))
	if bool(res.get("ok", false)):
		AudioService.play_ui_click()
		tactic_applied.emit(tactic_id)
		close_modal()
