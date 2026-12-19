class_name AssignGeneralModal
extends Control
## Modal allowing the player to assign an owned, undeployed Danh Tuong from their roster to lead a selected unit.

signal general_assigned(unit_id: int, general_id: int)
signal closed()

@onready var _panel: PanelContainer = $Center/Panel
@onready var close_button: Button = $Center/Panel/VBox/HeaderBar/HBox/CloseButton
@onready var subtitle_label: Label = $Center/Panel/VBox/SubtitleLabel
@onready var list_vbox: VBoxContainer = $Center/Panel/VBox/ListScroll/ListBox

var _ctx: BattleContext = null
var _session: BattleSession = null
var _unit_id: int = -1
var _owned_ids: Array[int] = []
var assign_buttons: Dictionary = {}


func _ready() -> void:
	visible = false
	if close_button != null:
		UiIcons.set_button_icon(close_button, &"close", 18)
		UiMotion.bind_button_feedback(close_button)
		var esc := InputEventAction.new()
		esc.action = &"battle_cancel"
		var sc := Shortcut.new()
		sc.events = [esc]
		close_button.shortcut = sc
		close_button.pressed.connect(close_modal)


func open_for_unit(ctx: BattleContext, session: BattleSession, unit_id: int) -> bool:
	if ctx == null or session == null or ctx.registry == null:
		return false
	var u: BattleUnit = ctx.get_unit(unit_id)
	if u == null or not u.is_alive() or u.general_def != null:
		return false
	_ctx = ctx
	_session = session
	_unit_id = unit_id
	_refresh()
	visible = true
	UiMotion.animate_modal_open(self, _panel)
	return true


func close_modal() -> void:
	visible = false
	closed.emit()


func _refresh() -> void:
	assign_buttons.clear()
	if _ctx == null or _session == null or _ctx.registry == null or list_vbox == null:
		return
	for ch: Node in list_vbox.get_children():
		ch.queue_free()

	var u: BattleUnit = _ctx.get_unit(_unit_id)
	if subtitle_label != null and u != null and u.troop_def != null:
		subtitle_label.text = "Đơn vị: %s (%d/%d HP) · Mỗi Danh tướng chỉ lãnh đạo 1 đội trên chiến trường." % [
			u.troop_def.display_name, u.cur_hp, u.total_max_hp
		]

	var prof: Dictionary = CourtProfile.ensure_defaults(BattleSaveManager.new(_session.save_dir).load_player_profile())
	_owned_ids = CourtProfile.get_owned_general_ids(prof)
	var player_fid: int = _session.get_player_faction_id()
	var deployed_ids: Array[int] = AssignGeneralCommand.get_deployed_general_ids(_ctx, player_fid)

	var added_rows: int = 0
	for gid: int in _owned_ids:
		var gen: GeneralDef = _ctx.registry.get_general(gid)
		if gen == null or AssignGeneralCommand.is_general_present_on_other_faction(_ctx, player_fid, gid):
			continue
		added_rows += 1
		_add_general_row(gen, deployed_ids.has(gid))

	if added_rows == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = "Chưa có Danh tướng khả dụng trong Triều đình. Hãy chiêu mộ thêm tướng ở mục Danh Tướng!"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list_vbox.add_child(empty_lbl)


func _add_general_row(gen: GeneralDef, is_deployed: bool) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"PanelCardDark"
	list_vbox.add_child(card)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(48, 48)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = Portraits.defaults().general(gen.general_id) if Portraits.defaults().general(gen.general_id) != null else UiIcons.get_icon(&"general")
	hb.add_child(portrait)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var name_lbl := Label.new()
	var suffix: String = " · Hàng tướng" if CapturedGenerals.is_enemy_general(gen, _session.get_player_faction_id()) else ""
	name_lbl.text = "%s  (%s%s)" % [gen.display_name, CourtProfile.get_rarity_label(gen.rarity), suffix]
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	name_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(name_lbl)

	var sk_name: String = gen.unique_skill_name if not gen.unique_skill_name.is_empty() else str(gen.unique_skill_id)
	var stat_lbl := Label.new()
	stat_lbl.text = "Chỉ huy +%d · HP +%d%% · Kỹ năng: %s" % [gen.command_stat, gen.general_hp_pct, sk_name]
	stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat_lbl.theme_type_variation = &"LabelMuted"
	vb.add_child(stat_lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(148, 44)
	btn.text = "ĐANG XUẤT CHINH" if is_deployed else "CHỈ ĐỊNH"
	btn.theme_type_variation = &"ButtonSecondary" if is_deployed else &"ButtonPrimary"
	btn.disabled = is_deployed
	UiIcons.set_button_icon(btn, &"general", 18)
	UiMotion.bind_button_feedback(btn)
	btn.pressed.connect(_on_assign_pressed.bind(gen.general_id))
	hb.add_child(btn)
	assign_buttons[gen.general_id] = btn


func _on_assign_pressed(general_id: int) -> void:
	if _session == null:
		return
	var cmd := AssignGeneralCommand.new(_session.get_player_faction_id(), _unit_id, general_id, _owned_ids)
	var res: Dictionary = _session.submit_command(cmd)
	if bool(res.get("ok", false)):
		AudioService.play_ui_click()
		general_assigned.emit(_unit_id, general_id)
		close_modal()
	else:
		_refresh()
