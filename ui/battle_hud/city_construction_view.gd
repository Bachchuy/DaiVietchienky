class_name CityConstructionView
extends VBoxContainer
## EasyTech-styled City Construction panel (5 Districts via </> arrows + 2 Sub-Buildings + Build/Upgrade action).

signal district_action_done()
signal replenish_done()

const ROMAN_LEVELS: Array[String] = ["0", "I", "II", "III"]
const EMBL_DV := "res://assets_clean/emblems/dai_viet_emblem.png"
const DISTRICT_ICON_PATHS: Dictionary = {
	&"commercial": "res://assets_placeholder/gc_rome/facilities/facility_market.tres",
	&"library": "res://assets_placeholder/gc_rome/facilities/facility_academy.tres",
	&"mint": "res://assets_placeholder/gc_rome/facilities/city_tier_3.tres",
	&"industrial": "res://assets_placeholder/gc_rome/facilities/facility_mine.tres",
	&"quarry": "res://assets_placeholder/gc_rome/facilities/city_tier_2.tres",
	&"arena": "res://assets_placeholder/gc_rome/facilities/city_landmark.tres",
	&"military_camp": "res://assets_placeholder/gc_rome/facilities/camp_east_asian.tres",
	&"stables": "res://assets_placeholder/gc_rome/facilities/camp_nomad.tres",
	&"archery_range": "res://assets_placeholder/gc_rome/facilities/fort_tier_2.tres",
	&"residential": "res://assets_placeholder/gc_rome/facilities/facility_farm.tres",
	&"tax_hall": "res://assets_placeholder/gc_rome/facilities/city_tier_4.tres",
	&"granary": "res://assets_placeholder/gc_rome/facilities/city_tier_1.tres",
	&"defense_area": "res://assets_placeholder/gc_rome/facilities/fort_tier_1.tres",
	&"citadel": "res://assets_placeholder/gc_rome/facilities/fort_tier_3.tres",
	&"temple": "res://assets_placeholder/gc_rome/facilities/city_landmark.tres",
}

var _icon_cache: Dictionary = {}

var _ctx: BattleContext = null
var _session: BattleSession = null
var _hex: Vector2i = Vector2i.ZERO
var _fac: BattleMapState.FacilityInstance = null
var _district_idx: int = 0
var _selected_target: int = 0 # 0 = main district, 1 = sub 0, 2 = sub 1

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
			_replenish_btn.text = "BỔ SUNG +1 ĐỘI (%d🪙 %d🌾)" % [int(rcost["coin"]), int(rcost["food"])]

	var d: Dictionary = BattleEconomy.DISTRICTS[_district_idx]
	var sl: Dictionary = _fac.building_slots[_district_idx] if _district_idx < _fac.building_slots.size() else {"lvl": 0, "s0": false, "s1": false}
	var lvl: int = clampi(int(sl.get("lvl", 0)), 0, BattleEconomy.MAX_DISTRICT_LEVEL)

	_lvl_badge.text = ROMAN_LEVELS[lvl]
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
	tex_rect.modulate = Color(1.0, 1.0, 1.0, 0.95) if is_built else Color(0.45, 0.44, 0.42, 0.88)


func _sync_selection_and_action(player_fid: int, lvl: int, sl: Dictionary) -> void:
	var panels: Array[PanelContainer] = [_left_panel, _sub0_panel, _sub1_panel]
	for i: int in range(panels.size()):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.20, 0.17, 0.14, 0.95)
		sb.set_content_margin_all(4)
		sb.border_color = Color(1.0, 0.86, 0.25, 1.0) if i == _selected_target else Color(0.42, 0.36, 0.30, 0.9)
		sb.set_border_width_all(3 if i == _selected_target else 1)
		panels[i].add_theme_stylebox_override("panel", sb)

	if _selected_target == 0:
		if lvl >= BattleEconomy.MAX_DISTRICT_LEVEL:
			_cost_lbl.text = "Đã đạt cấp tối đa (III)"
			_build_btn.text = "Cấp Tối Đa"
			_build_btn.disabled = true
		else:
			var dc: Dictionary = BattleEconomy.calc_district_cost(_district_idx, lvl)
			_cost_lbl.text = "🪙 %d     ⚙ %d" % [int(dc["coin"]), int(dc["tech"])]
			_build_btn.text = "Xây dựng" if lvl == 0 else "Nâng cấp"
			_build_btn.disabled = not bool(BattleEconomy.can_build_district(_ctx, player_fid, _hex, _district_idx).get("ok", false))
	else:
		var sub_idx: int = _selected_target - 1
		var is_built: bool = bool(sl.get("s%d" % sub_idx, false))
		var sc: Dictionary = BattleEconomy.calc_sub_cost(_district_idx, sub_idx)
		_cost_lbl.text = "🪙 %d     ⚙ %d" % [int(sc["coin"]), int(sc["tech"])]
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
	_replenish_btn.custom_minimum_size = Vector2(0, 34)
	_replenish_btn.pressed.connect(_on_replenish_pressed)
	add_child(_replenish_btn)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	add_child(split)

	# Left half: District Main Card + Cost Footer
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 8)
	split.add_child(left_col)

	_left_panel = PanelContainer.new()
	_left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_panel.gui_input.connect(_on_card_input.bind(0))
	left_col.add_child(_left_panel)

	var l_box := Control.new()
	l_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_panel.add_child(l_box)

	_dist_tex = TextureRect.new()
	_dist_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dist_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dist_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dist_tex.modulate = Color(0.85, 0.80, 0.72, 0.65)
	_dist_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l_box.add_child(_dist_tex)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.05, 0.04, 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l_box.add_child(shade)

	var lv_vb := VBoxContainer.new()
	lv_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	lv_vb.add_theme_constant_override("separation", 6)
	lv_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l_box.add_child(lv_vb)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	hdr_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv_vb.add_child(hdr_h)
	_lvl_badge = Label.new()
	_lvl_badge.text = "0"
	_lvl_badge.add_theme_font_size_override("font_size", 18)
	hdr_h.add_child(_lvl_badge)
	_dist_name_lbl = Label.new()
	_dist_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48, 1.0))
	_dist_name_lbl.add_theme_font_size_override("font_size", 16)
	hdr_h.add_child(_dist_name_lbl)

	var fac_h := HBoxContainer.new()
	fac_h.add_theme_constant_override("separation", 6)
	fac_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv_vb.add_child(fac_h)
	var emb := TextureRect.new()
	emb.custom_minimum_size = Vector2(22, 22)
	emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(EMBL_DV):
		emb.texture = ResourceLoader.load(EMBL_DV) as Texture2D
	fac_h.add_child(emb)
	var f_lbl := Label.new()
	f_lbl.text = "Đại Việt"
	f_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.65, 1.0))
	f_lbl.add_theme_font_size_override("font_size", 13)
	fac_h.add_child(f_lbl)

	_dist_desc_lbl = Label.new()
	_dist_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dist_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dist_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dist_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dist_desc_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_dist_desc_lbl.add_theme_constant_override("outline_size", 3)
	lv_vb.add_child(_dist_desc_lbl)

	_dist_bonus_lbl = Label.new()
	_dist_bonus_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.78, 1.0))
	_dist_bonus_lbl.add_theme_font_size_override("font_size", 13)
	_dist_bonus_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_dist_bonus_lbl.add_theme_constant_override("outline_size", 2)
	lv_vb.add_child(_dist_bonus_lbl)

	_cost_lbl = Label.new()
	_cost_lbl.custom_minimum_size = Vector2(0, 44)
	_cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
	_cost_lbl.add_theme_font_size_override("font_size", 17)
	left_col.add_child(_cost_lbl)

	# Right half: 2 Sub-Building Cards + Build Button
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
	_build_btn.custom_minimum_size = Vector2(168, 46)
	_build_btn.add_theme_font_size_override("font_size", 17)
	if ResourceLoader.exists("res://assets_placeholder/gc_rome/ui/button_action.tres"):
		_build_btn.add_theme_stylebox_override("normal", ResourceLoader.load("res://assets_placeholder/gc_rome/ui/button_action.tres") as StyleBox)
	_build_btn.pressed.connect(_on_build_pressed)
	btn_center.add_child(_build_btn)


func _create_sub_card(target_id: int) -> Array:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.gui_input.connect(_on_card_input.bind(target_id))
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(box)
	var tex := TextureRect.new()
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tex)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.05, 0.06, 0.50)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(shade)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vb)
	var n_lbl := Label.new()
	n_lbl.add_theme_font_size_override("font_size", 15)
	n_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	n_lbl.add_theme_constant_override("outline_size", 2)
	vb.add_child(n_lbl)
	var d_lbl := Label.new()
	d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	d_lbl.add_theme_constant_override("outline_size", 2)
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
	var cmd: BattleCommand = null
	if _selected_target == 0:
		cmd = BattleEconomyCommands.BuildDistrictCommand.new(fid, _hex, _district_idx)
	else:
		cmd = BattleEconomyCommands.BuildSubBuildingCommand.new(fid, _hex, _district_idx, _selected_target - 1)
	var res: Dictionary = _session.submit_command(cmd)
	if bool(res.get("ok", false)):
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
	var res: Dictionary = _session.submit_command(BattleEconomyCommands.ReplenishCommand.new(fid, occ.unit_id))
	if bool(res.get("ok", false)):
		AudioService.play_ui_click()
		replenish_done.emit()
