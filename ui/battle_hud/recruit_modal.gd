class_name RecruitModal
extends Control
## EasyTech-styled City Management Modal switching between Recruit Units, City Construction, and Market/Tech.

signal troop_recruited(hex: Vector2i, troop_id: int)
signal facility_updated(hex: Vector2i)
signal closed()

const BRANCH_TITLES: Dictionary = {
	TroopDef.CommandBranch.INFANTRY: "Bộ Binh",
	TroopDef.CommandBranch.ARCHERY: "Cung Nỏ",
	TroopDef.CommandBranch.CAVALRY: "Kỵ / Tượng Binh",
	TroopDef.CommandBranch.SIEGE: "Công Thành",
	TroopDef.CommandBranch.NAVAL: "Thủy Quân",
}

@onready var _panel: PanelContainer = $Center/OuterRow/Panel
@onready var prev_district_button: Button = $Center/OuterRow/PrevDistrictButton
@onready var next_district_button: Button = $Center/OuterRow/NextDistrictButton
@onready var close_button: Button = $Center/OuterRow/Panel/VBox/HeaderBar/HBox/CloseButton
@onready var title_label: Label = $Center/OuterRow/Panel/VBox/HeaderBar/HBox/TitleLabel
@onready var recruit_tab_button: Button = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/ModeRow/RecruitTabButton
@onready var build_tab_button: Button = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/ModeRow/BuildTabButton
@onready var market_tech_tab_button: Button = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/ModeRow/MarketTechTabButton
@onready var summary_label: Label = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/ModeRow/SummaryLabel
@onready var repair_facility_button: Button = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/ModeRow/RepairFacilityButton
@onready var upgrade_city_button: Button = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/ModeRow/UpgradeCityButton
@onready var recruit_view: VBoxContainer = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/RecruitView
@onready var branch_label: Label = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/RecruitView/BranchBannerRow/BranchBanner/HBox/BranchLabel
@onready var card_row: HBoxContainer = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/RecruitView/CardScroll/CardRow
@onready var hp_label: Label = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/RecruitView/DetailBar/Margin/HBox/HpLabel
@onready var stats_label: Label = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/RecruitView/DetailBar/Margin/HBox/StatsLabel
@onready var cost_label: Label = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/RecruitView/DetailBar/Margin/HBox/CostLabel
@onready var recruit_confirm_button: Button = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/RecruitView/DetailBar/Margin/HBox/RecruitConfirmButton
@onready var city_view: CityConstructionView = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/CityConstructionView
@onready var market_tech_view: CityMarketTechView = $Center/OuterRow/Panel/VBox/Margin/InnerVBox/CityMarketTechView

var target_hex: Vector2i = Vector2i.ZERO
var _ctx: BattleContext = null
var _session: BattleSession = null
var _troops: Array[TroopDef] = []
var _selected_idx: int = 0
var _card_panels: Array[PanelContainer] = []
var _active_tab: StringName = &"recruit"
var _tight_icon_cache: Dictionary = {}


func _ready() -> void:
	visible = false
	_wire_controls()


func _wire_controls() -> void:
	UiIcons.set_button_icon(close_button, &"close", 18)
	UiIcons.set_button_icon(recruit_tab_button, &"sword", 16)
	UiIcons.set_button_icon(build_tab_button, &"city", 16)
	UiIcons.set_button_icon(market_tech_tab_button, &"tech", 16)
	UiIcons.set_button_icon(repair_facility_button, &"shield", 15)
	UiIcons.set_button_icon(prev_district_button, &"back", 22)
	UiIcons.set_button_icon(next_district_button, &"next_unit", 22)
	for b: Button in [close_button, recruit_tab_button, build_tab_button, market_tech_tab_button, repair_facility_button, upgrade_city_button, recruit_confirm_button]:
		UiMotion.bind_button_feedback(b)

	if close_button != null:
		close_button.pressed.connect(close_modal)
		var esc := InputEventAction.new()
		esc.action = &"battle_cancel"
		var sc := Shortcut.new()
		sc.events = [esc]
		close_button.shortcut = sc
	if recruit_tab_button != null:
		recruit_tab_button.pressed.connect(func() -> void: AudioService.play_ui_click(); _set_active_tab(&"recruit"))
	if build_tab_button != null:
		build_tab_button.pressed.connect(func() -> void: AudioService.play_ui_click(); _set_active_tab(&"build"))
	if market_tech_tab_button != null:
		market_tech_tab_button.pressed.connect(func() -> void: AudioService.play_ui_click(); _set_active_tab(&"market"))
	if repair_facility_button != null:
		repair_facility_button.pressed.connect(_on_repair_facility_pressed)
	if prev_district_button != null:
		prev_district_button.pressed.connect(func() -> void: AudioService.play_ui_click(); if city_view != null: city_view.step_district(-1))
	if next_district_button != null:
		next_district_button.pressed.connect(func() -> void: AudioService.play_ui_click(); if city_view != null: city_view.step_district(1))
	if upgrade_city_button != null:
		upgrade_city_button.pressed.connect(_on_upgrade_city_pressed)
	if recruit_confirm_button != null:
		recruit_confirm_button.pressed.connect(_on_recruit_confirm_pressed)
	if city_view != null:
		city_view.district_action_done.connect(_on_subview_action_done)
		city_view.replenish_done.connect(func() -> void: facility_updated.emit(target_hex); close_modal())
	if market_tech_view != null:
		market_tech_view.economy_action_done.connect(_on_subview_action_done)


func _on_subview_action_done() -> void:
	facility_updated.emit(target_hex)
	var fac: BattleMapState.FacilityInstance = _ctx.map_state.get_facility_at(target_hex) if _ctx != null else null
	if fac != null and _session != null:
		_refresh_contents(fac, _session.get_player_faction_id())


func open_for_facility(ctx: BattleContext, session: BattleSession, hex: Vector2i) -> bool:
	if ctx == null or session == null:
		return false
	var player_fid: int = session.get_player_faction_id()
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
	if fac == null or fac.owner_faction_id != player_fid or (not fac.is_military and fac.facility_type != &"Market"):
		return false
	_ctx = ctx
	_session = session
	target_hex = hex
	_set_active_tab(&"recruit" if fac.is_military else &"market")
	_refresh_contents(fac, player_fid)
	var occ: BattleUnit = _ctx.get_unit_at(target_hex)
	if fac.is_military and occ != null and occ.is_alive() and occ.faction_id == player_fid and occ.troop_def != null:
		for ti: int in range(_troops.size()):
			if _troops[ti].troop_id == occ.troop_def.troop_id:
				_select_troop_card(ti, player_fid)
				break
	visible = true
	UiMotion.animate_modal_open(self, _panel)
	return true


func close_modal() -> void:
	visible = false
	closed.emit()


func get_first_recruit_button() -> Button:
	return recruit_confirm_button


func get_first_build_button() -> Button:
	return city_view.get_build_button() if city_view != null else null


func _get_tight_unit_texture(tr: TroopDef) -> Texture2D:
	return UnitInspectorPanel.extract_tight_unit_texture(tr, _tight_icon_cache)


func _set_active_tab(tab_name: StringName) -> void:
	_active_tab = tab_name
	var fac: BattleMapState.FacilityInstance = _ctx.map_state.get_facility_at(target_hex) if _ctx != null else null
	var is_mil: bool = fac == null or fac.is_military
	var is_build: bool = (tab_name == &"build") and is_mil
	var is_market: bool = (tab_name == &"market") or not is_mil
	var is_recruit: bool = (not is_build) and (not is_market)
	if recruit_view != null: recruit_view.visible = is_recruit
	if city_view != null: city_view.visible = is_build
	if market_tech_view != null: market_tech_view.visible = is_market
	if prev_district_button != null: prev_district_button.visible = is_build
	if next_district_button != null: next_district_button.visible = is_build
	if recruit_tab_button != null:
		recruit_tab_button.visible = is_mil
		recruit_tab_button.disabled = is_recruit
	if build_tab_button != null:
		build_tab_button.visible = is_mil
		build_tab_button.disabled = is_build
	if market_tech_tab_button != null:
		market_tech_tab_button.disabled = is_market
	if title_label != null and fac != null:
		var prefix: String = "GIAO THƯƠNG & KHÍ GIỚI" if is_market else ("XÂY DỰNG THÀNH TRÌ" if is_build else "CHIÊU MỘ BINH SĨ")
		title_label.text = "%s — %s (Cấp %d/%d)" % [prefix, fac.display_name, fac.city_level, BattleEconomy.MAX_CITY_LEVEL] if is_mil else "%s — %s" % [prefix, fac.display_name]


func _refresh_contents(fac: BattleMapState.FacilityInstance, player_fid: int) -> void:
	var inc: Dictionary = BattleEconomy.calc_facility_income(_ctx, fac)
	_set_active_tab(_active_tab)
	if summary_label != null:
		summary_label.text = "+%d Vàng · +%d Lương · +%d Kỹ/lượt" % [int(inc["coin"]), int(inc["food"]), int(inc["tech"])]
	if repair_facility_button != null:
		var show_rep_fac: bool = fac.is_military and fac.max_hp > 0 and fac.building_hp < fac.max_hp
		repair_facility_button.visible = show_rep_fac
		if show_rep_fac:
			repair_facility_button.text = "GIA CỐ (%d/%d)" % [fac.building_hp, fac.max_hp]
			repair_facility_button.disabled = not bool(BattleEconomy.can_repair_facility(_ctx, player_fid, target_hex).get("ok", false))
	if upgrade_city_button != null:
		upgrade_city_button.visible = fac.is_military
		if fac.city_level >= BattleEconomy.MAX_CITY_LEVEL:
			upgrade_city_button.text = "CẤP TỐI ĐA"
			upgrade_city_button.disabled = true
		else:
			var uc: Dictionary = BattleEconomy.calc_city_upgrade_cost(fac)
			var tech_txt: String = " · %d Kỹ" % int(uc["tech"]) if int(uc["tech"]) > 0 else ""
			upgrade_city_button.text = "NÂNG THÀNH (%d Vàng%s)" % [int(uc["coin"]), tech_txt]
			upgrade_city_button.disabled = not bool(BattleEconomy.can_upgrade_city(_ctx, player_fid, target_hex).get("ok", false))

	if fac.is_military:
		_rebuild_recruit_gallery(fac, player_fid)
		if city_view != null:
			city_view.bind_data(_ctx, _session, target_hex, fac)
	if market_tech_view != null:
		market_tech_view.bind_data(_ctx, _session, target_hex, fac)


func _rebuild_recruit_gallery(fac: BattleMapState.FacilityInstance, player_fid: int) -> void:
	_card_panels.clear()
	if card_row != null:
		for ch: Node in card_row.get_children():
			ch.queue_free()

	_troops = BattleEconomy.get_recruitable_troops(_ctx, fac)
	_selected_idx = clampi(_selected_idx, 0, maxi(0, _troops.size() - 1))

	for idx: int in range(_troops.size()):
		var tr: TroopDef = _troops[idx]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(166, 224)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.theme_type_variation = &"PanelCardDark"
		var card_idx: int = idx
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				AudioService.play_ui_click()
				_select_troop_card(card_idx, player_fid)
		)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(vb)

		var hdr := PanelContainer.new()
		hdr.theme_type_variation = &"HeaderRibbon"
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(hdr)
		hdr.add_child(_make_card_label(tr.display_name, Color(1.0, 0.94, 0.76, 1.0), 13))

		var icon_pad := MarginContainer.new()
		icon_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
		icon_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			icon_pad.add_theme_constant_override(side, 6)
		vb.add_child(icon_pad)

		var sprite_pic := TextureRect.new()
		sprite_pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sprite_pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sprite_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite_pic.texture = UnitInspectorPanel.extract_tight_unit_texture(tr, _tight_icon_cache)
		icon_pad.add_child(sprite_pic)

		var foot := PanelContainer.new()
		foot.theme_type_variation = &"PanelParchment"
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(foot)

		var cost_info: Dictionary = BattleEconomy.get_troop_recruit_cost(_ctx, target_hex, tr)
		var occ_match: BattleUnit = _ctx.get_unit_at(target_hex)
		var show_rep_cost: bool = occ_match != null and occ_match.is_alive() and occ_match.faction_id == player_fid and occ_match.troop_def != null and occ_match.troop_def.troop_id == tr.troop_id
		var display_coin: int = int(BattleEconomy.calc_replenish_cost(occ_match)["coin"]) if show_rep_cost else int(cost_info["coin"])
		foot.add_child(_make_card_label("1 Đội · %d Vàng" % display_coin, Color(0.14, 0.10, 0.08, 1.0), 12, false))

		if card_row != null:
			card_row.add_child(card)
		_card_panels.append(card)

	_select_troop_card(_selected_idx, player_fid)


func _make_card_label(txt: String, col: Color, fsize: int, with_outline: bool = true) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_size_override("font_size", fsize)
	if not with_outline:
		lbl.add_theme_constant_override("outline_size", 0)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _select_troop_card(idx: int, player_fid: int) -> void:
	_selected_idx = idx
	for i: int in range(_card_panels.size()):
		_card_panels[i].theme_type_variation = &"PanelParchment" if i == _selected_idx else &"PanelCardDark"
		_card_panels[i].modulate = Color(1.06, 1.04, 0.98, 1.0) if i == _selected_idx else Color(0.88, 0.86, 0.82, 0.95)

	if _troops.is_empty():
		if recruit_confirm_button != null:
			recruit_confirm_button.disabled = true
		return
	var tr: TroopDef = _troops[_selected_idx]
	var occ: BattleUnit = _ctx.get_unit_at(target_hex)
	var is_garrison_match: bool = (occ != null and occ.is_alive() and occ.faction_id == player_fid and occ.troop_def != null and occ.troop_def.troop_id == tr.troop_id)
	var cost_info: Dictionary = BattleEconomy.get_troop_recruit_cost(_ctx, target_hex, tr)
	var hp_val: int = occ.single_max_hp if is_garrison_match else roundi(float(tr.base_hp) * (100.0 + float(cost_info["hp_bonus_pct"])) / 100.0)
	if branch_label != null:
		var base_branch: String = str(BRANCH_TITLES.get(tr.command_branch, "Binh Chủng Đại Việt"))
		branch_label.text = "%s (%d/%d đội)" % [base_branch, occ.num_stacks, occ.max_stacks] if is_garrison_match else base_branch
	if hp_label != null:
		hp_label.text = "HP: %d/%d" % [occ.cur_hp, occ.total_max_hp] if is_garrison_match else "HP: %d/%d" % [hp_val, hp_val]
	if stats_label != null:
		stats_label.text = "Công %d–%d | Thủ %d\nĐi %d | Nhìn %d" % [tr.min_attack, tr.max_attack, tr.base_def, tr.mobility, tr.vision_range]
	if cost_label != null:
		var c_dict: Dictionary = BattleEconomy.calc_replenish_cost(occ) if is_garrison_match else cost_info
		cost_label.text = "Vàng: %d\nLương: %d" % [int(c_dict["coin"]), int(c_dict["food"])]
	if recruit_confirm_button != null:
		if occ != null and occ.is_alive():
			if not is_garrison_match:
				recruit_confirm_button.text = "Khác binh chủng"
				recruit_confirm_button.disabled = true
			elif occ.num_stacks >= occ.max_stacks:
				recruit_confirm_button.text = "Đủ đội (%d/%d)" % [occ.num_stacks, occ.max_stacks]
				recruit_confirm_button.disabled = true
			else:
				recruit_confirm_button.text = "Thêm +1 đội"
				recruit_confirm_button.disabled = not bool(BattleEconomy.can_replenish(_ctx, player_fid, occ).get("ok", false))
		else:
			recruit_confirm_button.text = "Chiêu mộ"
			recruit_confirm_button.disabled = not bool(BattleEconomy.can_recruit(_ctx, player_fid, target_hex, tr).get("ok", false))


func _on_recruit_confirm_pressed() -> void:
	if _ctx == null or _session == null or _troops.is_empty():
		return
	var tr: TroopDef = _troops[_selected_idx]
	var player_fid: int = _session.get_player_faction_id()
	var occ: BattleUnit = _ctx.get_unit_at(target_hex)
	AudioService.play_ui_click()
	if occ != null and occ.is_alive() and occ.faction_id == player_fid:
		if occ.troop_def != null and occ.troop_def.troop_id == tr.troop_id:
			var rep_res: Dictionary = _session.submit_command(BattleEconomyCommands.ReplenishCommand.new(player_fid, occ.unit_id))
			if bool(rep_res.get("ok", false)):
				facility_updated.emit(target_hex)
				var fac: BattleMapState.FacilityInstance = _ctx.map_state.get_facility_at(target_hex)
				if fac != null: _refresh_contents(fac, player_fid)
				if occ.num_stacks >= occ.max_stacks: close_modal()
		return
	var res: Dictionary = _session.submit_command(BattleEconomyCommands.RecruitCommand.new(player_fid, target_hex, tr.troop_id, 1))
	if bool(res.get("ok", false)):
		troop_recruited.emit(target_hex, tr.troop_id)
	close_modal()


func _on_upgrade_city_pressed() -> void:
	if _ctx == null or _session == null: return
	var player_fid: int = _session.get_player_faction_id()
	if bool(_session.submit_command(BattleEconomyCommands.UpgradeCityCommand.new(player_fid, target_hex)).get("ok", false)):
		AudioService.play_ui_click()
		_on_subview_action_done()


func _on_repair_facility_pressed() -> void:
	if _ctx == null or _session == null: return
	var player_fid: int = _session.get_player_faction_id()
	if bool(_session.submit_command(BattleEconomyCommands.RepairFacilityCommand.new(player_fid, target_hex)).get("ok", false)):
		AudioService.play_ui_click()
		_on_subview_action_done()
