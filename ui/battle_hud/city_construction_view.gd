class_name CityConstructionView
extends VBoxContainer
## EasyTech-styled City Construction panel (5 Districts via </> arrows + 2 Sub-Buildings + Build/Upgrade action).

signal district_action_done()
signal replenish_done()

const ROMAN_LEVELS: Array[String] = ["0", "I", "II", "III"]
const EMBL_DV := "res://assets_clean/emblems/dai_viet_emblem.png"
const DISTRICT_ICON_PATHS: Dictionary = {
	&"commercial": "res://assets_clean/daiviet/ui/icons/ic_market.tres",
	&"library": "res://assets_clean/daiviet/ui/icons/ic_scroll.tres",
	&"mint": "res://assets_clean/daiviet/ui/icons/ic_coin.tres",
	&"industrial": "res://assets_clean/daiviet/ui/icons/ic_tech.tres",
	&"quarry": "res://assets_clean/daiviet/ui/icons/ic_city.tres",
	&"arena": "res://assets_clean/daiviet/ui/icons/ic_trophy.tres",
	&"military_camp": "res://assets_clean/daiviet/ui/icons/ic_sword.tres",
	&"stables": "res://assets_clean/icons/token_cavalry.svg",
	&"archery_range": "res://assets_clean/daiviet/ui/icons/ic_bow.tres",
	&"residential": "res://assets_clean/daiviet/ui/icons/ic_food.tres",
	&"tax_hall": "res://assets_clean/daiviet/props/dv_kinh_thien_hall.png",
	&"granary": "res://assets_clean/daiviet/ui/icons/ic_food.tres",
	&"defense_area": "res://assets_clean/daiviet/ui/icons/ic_shield.tres",
	&"citadel": "res://assets_clean/daiviet/props/dv_hue_citadel.png",
	&"temple": "res://assets_clean/daiviet/ui/icons/ic_court.tres",
}

var _icon_cache: Dictionary = {}
var _ctx: BattleContext = null
var _session: BattleSession = null
var _hex: Vector2i = Vector2i.ZERO
var _fac: BattleMapState.FacilityInstance = null
var _district_idx: int = 0
var _selected_target: int = 0

var _replenish_btn: Button = null
var _left_panel: PanelContainer = null
var _sub0_panel: PanelContainer = null
var _sub1_panel: PanelContainer = null
var _lvl_badge: Label = null
var _dist_name_lbl: Label = null
var _dist_tex: TextureRect = null
var _dist_desc_lbl: Label = null
var _dist_bonus_lbl: Label = null
var _cost_lbl: Label = null
var _sub0_name: Label = null
var _sub0_desc: Label = null
var _sub0_tex: TextureRect = null
var _sub1_name: Label = null
var _sub1_desc: Label = null
var _sub1_tex: TextureRect = null
var _build_btn: Button = null
var _built: bool = false


func _ready() -> void:
	if not _built:
		_build_layout()


func step_district(delta: int) -> void:
	_district_idx = posmod(_district_idx + delta, BattleEconomy.DISTRICT_COUNT)
	_selected_target = 0
	refresh()


func get_build_button() -> Button:
	return _build_btn


func bind_data(ctx: BattleContext, session: BattleSession, hex: Vector2i, fac: BattleMapState.FacilityInstance) -> void:
	if not _built:
		_build_layout()
	_ctx = ctx
	_session = session
	_hex = hex
	_fac = fac
	refresh()


func refresh() -> void:
	if _ctx == null or _fac == null or not _built:
		return
	var player_fid: int = _session.get_player_faction_id() if _session != null else 1
	var occ: BattleUnit = _ctx.get_unit_at(_hex)
	if _replenish_btn != null:
		var can_rep: bool = occ != null and bool(BattleEconomy.can_replenish(_ctx, player_fid, occ).get("ok", false))
		_replenish_btn.visible = can_rep
		if can_rep:
			var rcost: Dictionary = BattleEconomy.calc_replenish_cost(occ)
			_replenish_btn.text = "BỔ SUNG +1 ĐỘI (%d Vàng · %d Lương)" % [int(rcost["coin"]), int(rcost["food"])]

	var d: Dictionary = BattleEconomy.DISTRICTS[_district_idx]
	var sl: Dictionary = _fac.building_slots[_district_idx] if _district_idx < _fac.building_slots.size() else {"lvl": 0, "s0": false, "s1": false}
	var lvl: int = clampi(int(sl.get("lvl", 0)), 0, BattleEconomy.MAX_DISTRICT_LEVEL)

	_lvl_badge.text = "Cấp %s" % ROMAN_LEVELS[lvl]
	_lvl_badge.modulate = Color(0.55, 0.96, 0.42, 1.0) if lvl > 0 else Color(0.75, 0.75, 0.78, 1.0)
	_dist_name_lbl.text = str(d["name"])
	_dist_desc_lbl.text = str(d["desc"])
	_dist_tex.texture = _load_district_icon(d.get("id", &"") as StringName)

	var next_lvl: int = mini(BattleEconomy.MAX_DISTRICT_LEVEL, maxi(1, lvl + (0 if lvl >= BattleEconomy.MAX_DISTRICT_LEVEL else 1)))
	var b_txt: String = str(d["bonus_text"])
	if _district_idx == 0:
		_dist_bonus_lbl.text = b_txt % [int(d["coin_per_lvl"]) * next_lvl, 4 * next_lvl]
	elif _district_idx == 1:
		_dist_bonus_lbl.text = b_txt % [int(d["tech_per_lvl"]) * next_lvl, 4 * next_lvl]
	elif _district_idx == 2:
		_dist_bonus_lbl.text = b_txt % [4 * next_lvl]
	elif _district_idx == 3:
		_dist_bonus_lbl.text = b_txt % [int(d["food_per_lvl"]) * next_lvl, 4 * next_lvl]
	else:
		_dist_bonus_lbl.text = b_txt % [5 * next_lvl, 4 * next_lvl]

	var subs: Array = d["subs"] as Array
	_sync_sub_card(subs[0] as Dictionary, bool(sl.get("s0", false)), _sub0_name, _sub0_desc, _sub0_tex)
	_sync_sub_card(subs[1] as Dictionary, bool(sl.get("s1", false)), _sub1_name, _sub1_desc, _sub1_tex)
	_sync_selection_and_action(player_fid, lvl, sl)


func _load_district_icon(item_id: StringName) -> Texture2D:
	if _icon_cache.has(item_id):
		return _icon_cache[item_id] as Texture2D
	var p: String = str(DISTRICT_ICON_PATHS.get(item_id, ""))
	var tex: Texture2D = ResourceLoader.load(p) as Texture2D if (not p.is_empty() and ResourceLoader.exists(p)) else null
	_icon_cache[item_id] = tex
	return tex


func _sync_sub_card(sub: Dictionary, is_built: bool, n_lbl: Label, d_lbl: Label, tex_rect: TextureRect) -> void:
	n_lbl.text = "%s%s" % [str(sub["name"]), "  [ĐÃ XÂY]" if is_built else ""]
	n_lbl.add_theme_color_override("font_color", Color(0.46, 0.96, 0.45, 1.0) if is_built else Color(1.0, 0.90, 0.56, 1.0))
	d_lbl.text = str(sub["desc"])
	tex_rect.texture = _load_district_icon(sub.get("id", &"") as StringName)
	tex_rect.modulate = Color(1.0, 1.0, 1.0, 0.95) if is_built else Color(0.55, 0.52, 0.48, 0.85)


func _sync_selection_and_action(player_fid: int, lvl: int, sl: Dictionary) -> void:
	var panels: Array[PanelContainer] = [_left_panel, _sub0_panel, _sub1_panel]
	for i: int in range(panels.size()):
		var selected: bool = (i == _selected_target)
		panels[i].theme_type_variation = &"PanelCardDark"
		panels[i].modulate = Color(1.12, 1.08, 0.95, 1.0) if selected else Color(0.85, 0.83, 0.80, 0.94)

	if _selected_target == 0:
		if lvl >= BattleEconomy.MAX_DISTRICT_LEVEL:
			_cost_lbl.text = "Đã đạt cấp tối đa (III)"
			_build_btn.text = "Cấp Tối Đa"
			_build_btn.disabled = true
		else:
			var dc: Dictionary = BattleEconomy.calc_district_cost(_district_idx, lvl)
			_cost_lbl.text = "Vàng: %d   ·   Kỹ nghệ: %d" % [int(dc["coin"]), int(dc["tech"])]
			_build_btn.text = "Xây dựng" if lvl == 0 else "Nâng cấp"
			_build_btn.disabled = not bool(BattleEconomy.can_build_district(_ctx, player_fid, _hex, _district_idx).get("ok", false))
	else:
		var sub_idx: int = _selected_target - 1
		var is_built: bool = bool(sl.get("s%d" % sub_idx, false))
		var sc: Dictionary = BattleEconomy.calc_sub_cost(_district_idx, sub_idx)
		_cost_lbl.text = "Vàng: %d   ·   Kỹ nghệ: %d" % [int(sc["coin"]), int(sc["tech"])]
		if is_built:
			_build_btn.text = "Đã xây"
			_build_btn.disabled = true
		elif lvl <= 0:
			_build_btn.text = "Cần Khu cấp I"
			_build_btn.disabled = true
		else:
			_build_btn.text = "Xây dựng"
			_build_btn.disabled = not bool(BattleEconomy.can_build_sub(_ctx, player_fid, _hex, _district_idx, sub_idx).get("ok", false))


func _build_layout() -> void:
	_built = true
	add_theme_constant_override("separation", 8)

	_replenish_btn = Button.new()
	_replenish_btn.visible = false
	_replenish_btn.custom_minimum_size = Vector2(0, 36)
	_replenish_btn.theme_type_variation = &"ButtonPrimary"
	UiIcons.set_button_icon(_replenish_btn, &"reinforce", 16)
	_replenish_btn.pressed.connect(_on_replenish_pressed)
	add_child(_replenish_btn)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	add_child(split)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 8)
	split.add_child(left_col)

	_left_panel = PanelContainer.new()
	_left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_panel.theme_type_variation = &"PanelCardDark"
	_left_panel.gui_input.connect(_on_card_input.bind(0))
	left_col.add_child(_left_panel)

	var lv_vb := VBoxContainer.new()
	lv_vb.add_theme_constant_override("separation", 6)
	lv_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_panel.add_child(lv_vb)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	hdr_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv_vb.add_child(hdr_h)

	var emb := TextureRect.new()
	emb.custom_minimum_size = Vector2(22, 22)
	emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(EMBL_DV):
		emb.texture = ResourceLoader.load(EMBL_DV) as Texture2D
	hdr_h.add_child(emb)

	_dist_name_lbl = Label.new()
	_dist_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dist_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48, 1.0))
	_dist_name_lbl.add_theme_font_size_override("font_size", 16)
	hdr_h.add_child(_dist_name_lbl)

	_lvl_badge = Label.new()
	_lvl_badge.text = "Cấp 0"
	_lvl_badge.add_theme_font_size_override("font_size", 14)
	hdr_h.add_child(_lvl_badge)

	_dist_tex = TextureRect.new()
	_dist_tex.custom_minimum_size = Vector2(56, 56)
	_dist_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dist_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dist_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dist_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv_vb.add_child(_dist_tex)

	_dist_desc_lbl = Label.new()
	_dist_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dist_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dist_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dist_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv_vb.add_child(_dist_desc_lbl)

	_dist_bonus_lbl = Label.new()
	_dist_bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dist_bonus_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.78, 1.0))
	_dist_bonus_lbl.add_theme_font_size_override("font_size", 13)
	lv_vb.add_child(_dist_bonus_lbl)

	_cost_lbl = Label.new()
	_cost_lbl.custom_minimum_size = Vector2(0, 38)
	_cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
	_cost_lbl.add_theme_font_size_override("font_size", 16)
	left_col.add_child(_cost_lbl)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)
	split.add_child(right_col)

	var r0: Array = _create_sub_card(1)
	_sub0_panel = r0[0] as PanelContainer
	_sub0_tex = r0[1] as TextureRect
	_sub0_name = r0[2] as Label
	_sub0_desc = r0[3] as Label
	right_col.add_child(_sub0_panel)

	var r1: Array = _create_sub_card(2)
	_sub1_panel = r1[0] as PanelContainer
	_sub1_tex = r1[1] as TextureRect
	_sub1_name = r1[2] as Label
	_sub1_desc = r1[3] as Label
	right_col.add_child(_sub1_panel)

	var btn_center := CenterContainer.new()
	right_col.add_child(btn_center)
	_build_btn = Button.new()
	_build_btn.text = "Xây dựng"
	_build_btn.custom_minimum_size = Vector2(180, 46)
	_build_btn.theme_type_variation = &"ButtonPrimary"
	_build_btn.add_theme_font_size_override("font_size", 16)
	UiIcons.set_button_icon(_build_btn, &"city", 18)
	UiMotion.bind_button_feedback(_build_btn)
	_build_btn.pressed.connect(_on_build_pressed)
	btn_center.add_child(_build_btn)


func _create_sub_card(target_id: int) -> Array:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.theme_type_variation = &"PanelCardDark"
	p.gui_input.connect(_on_card_input.bind(target_id))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hb)
	var tex := TextureRect.new()
	tex.custom_minimum_size = Vector2(44, 44)
	tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(tex)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)
	var n_lbl := Label.new()
	n_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(n_lbl)
	var d_lbl := Label.new()
	d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.theme_type_variation = &"LabelMuted"
	vb.add_child(d_lbl)
	return [p, tex, n_lbl, d_lbl]


func _on_card_input(ev: InputEvent, target_id: int) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		AudioService.play_ui_click()
		_selected_target = target_id
		refresh()


func _on_build_pressed() -> void:
	if _ctx == null or _session == null:
		return
	var fid: int = _session.get_player_faction_id()
	var cmd: BattleCommand = BattleEconomyCommands.BuildDistrictCommand.new(fid, _hex, _district_idx) if _selected_target == 0 else BattleEconomyCommands.BuildSubBuildingCommand.new(fid, _hex, _district_idx, _selected_target - 1)
	if bool(_session.submit_command(cmd).get("ok", false)):
		AudioService.play_ui_click()
		district_action_done.emit()
		refresh()


func _on_replenish_pressed() -> void:
	if _ctx == null or _session == null:
		return
	var occ: BattleUnit = _ctx.get_unit_at(_hex)
	if occ == null:
		return
	var fid: int = _session.get_player_faction_id()
	if bool(_session.submit_command(BattleEconomyCommands.ReplenishCommand.new(fid, occ.unit_id)).get("ok", false)):
		AudioService.play_ui_click()
		replenish_done.emit()
