class_name CityMarketTechView
extends VBoxContainer
## EasyTech-styled City Market (TradeCommand) & Battle Tech Research (UnlockBattleTechCommand Tiers 1-3) tab.

signal economy_action_done()

const ROMAN_TIERS: Array[String] = ["0", "I", "II", "III"]

var _ctx: BattleContext = null
var _session: BattleSession = null
var _hex: Vector2i = Vector2i.ZERO
var _fac: BattleMapState.FacilityInstance = null
var _built: bool = false

var _trade_hint_lbl: Label = null
var _buy_food_btn: Button = null
var _sell_food_btn: Button = null
var _academy_lbl: Label = null
var _track_rows: Array[Dictionary] = []


func _ready() -> void:
	if not _built:
		_build_layout()


func bind_data(ctx: BattleContext, session: BattleSession, hex: Vector2i, fac: BattleMapState.FacilityInstance) -> void:
	if not _built:
		_build_layout()
	_ctx = ctx
	_session = session
	_hex = hex
	_fac = fac
	refresh()


func get_first_trade_button() -> Button:
	return _buy_food_btn


func get_first_tech_button() -> Button:
	return _track_rows[0]["btn"] as Button if not _track_rows.is_empty() else null


func refresh() -> void:
	if not _built or _ctx == null or _fac == null:
		return
	var player_fid: int = _session.get_player_faction_id() if _session != null else 1
	var can_buy: Dictionary = BattleEconomy.can_trade(_ctx, player_fid, _hex, &"buy_food", 1)
	var can_sell: Dictionary = BattleEconomy.can_trade(_ctx, player_fid, _hex, &"sell_food", 1)
	var has_market_access: bool = _fac.facility_type == &"Market" or (_fac.is_military and _fac.building_slots.size() > 0 and int(_fac.building_slots[0].get("lvl", 0)) >= 1)

	if _trade_hint_lbl != null:
		_trade_hint_lbl.text = "Giao thương không tốn lượt quân" if has_market_access else "Cần Chợ hoặc Khu Thương Nghiệp Lv1 để giao thương"
	if _buy_food_btn != null:
		_buy_food_btn.text = "MUA LƯƠNG (%d Vàng -> +%d Lương)" % [BattleEconomy.TRADE_BUY_COIN_COST, BattleEconomy.TRADE_BUY_FOOD_GAIN]
		_buy_food_btn.disabled = not bool(can_buy.get("ok", false))
	if _sell_food_btn != null:
		_sell_food_btn.text = "BÁN LƯƠNG (%d Lương -> +%d Vàng)" % [BattleEconomy.TRADE_SELL_FOOD_COST, BattleEconomy.TRADE_SELL_COIN_GAIN]
		_sell_food_btn.disabled = not bool(can_sell.get("ok", false))

	var has_acad: bool = BattleTechAndTactics.has_friendly_academy(_ctx, player_fid)
	if _academy_lbl != null:
		_academy_lbl.text = "Kỹ nghệ phe — Giảng Võ Đường đang giảm 20% chi phí" if has_acad else "Nghiên cứu Khí giới Bậc I–III cho toàn quân"

	for row: Dictionary in _track_rows:
		var track_id: StringName = row["id"] as StringName
		var info: Dictionary = BattleTechAndTactics.get_track_info(track_id)
		var tier: int = BattleTechAndTactics.get_tech_level(_ctx, player_fid, track_id)
		var b_lbl: Label = row["title"] as Label
		var d_lbl: Label = row["desc"] as Label
		var btn: Button = row["btn"] as Button
		b_lbl.text = "%s  [Bậc %s/%s]" % [str(info["name"]), ROMAN_TIERS[tier], ROMAN_TIERS[BattleTechAndTactics.MAX_TECH_TIER]]
		var bonus_per: int = int(info["bonus_per_tier"])
		d_lbl.text = (str(info["desc"]) % (bonus_per * maxi(1, tier))) if tier > 0 else (str(info["desc"]) % bonus_per) + " (Bậc I)"
		if tier >= BattleTechAndTactics.MAX_TECH_TIER:
			btn.text = "TỐI ĐA"
			btn.disabled = true
		else:
			var chk: Dictionary = BattleTechAndTactics.can_unlock_tech(_ctx, player_fid, track_id)
			var cost_t: int = BattleTechAndTactics.calc_tech_unlock_cost(_ctx, player_fid, tier)
			btn.text = "NGHIÊN CỨU (%d Kỹ)" % cost_t
			btn.disabled = not bool(chk.get("ok", false))


func _build_layout() -> void:
	_built = true
	add_theme_constant_override("separation", 10)

	var trade_panel := PanelContainer.new()
	trade_panel.theme_type_variation = &"PanelCardDark"
	add_child(trade_panel)
	var trade_vb := VBoxContainer.new()
	trade_vb.add_theme_constant_override("separation", 6)
	trade_panel.add_child(trade_vb)

	_trade_hint_lbl = Label.new()
	_trade_hint_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.65, 1.0))
	_trade_hint_lbl.add_theme_font_size_override("font_size", 13)
	trade_vb.add_child(_trade_hint_lbl)

	var trade_row := HBoxContainer.new()
	trade_row.add_theme_constant_override("separation", 10)
	trade_vb.add_child(trade_row)

	_buy_food_btn = Button.new()
	_buy_food_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_food_btn.custom_minimum_size = Vector2(0, 40)
	_buy_food_btn.theme_type_variation = &"ButtonSecondary"
	UiIcons.set_button_icon(_buy_food_btn, &"food", 16)
	UiMotion.bind_button_feedback(_buy_food_btn)
	_buy_food_btn.pressed.connect(_on_trade_pressed.bind(&"buy_food"))
	trade_row.add_child(_buy_food_btn)

	_sell_food_btn = Button.new()
	_sell_food_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_food_btn.custom_minimum_size = Vector2(0, 40)
	_sell_food_btn.theme_type_variation = &"ButtonSecondary"
	UiIcons.set_button_icon(_sell_food_btn, &"coin", 16)
	UiMotion.bind_button_feedback(_sell_food_btn)
	_sell_food_btn.pressed.connect(_on_trade_pressed.bind(&"sell_food"))
	trade_row.add_child(_sell_food_btn)

	_academy_lbl = Label.new()
	_academy_lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0, 1.0))
	_academy_lbl.add_theme_font_size_override("font_size", 13)
	add_child(_academy_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	var tech_vb := VBoxContainer.new()
	tech_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tech_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(tech_vb)

	for tr: Dictionary in BattleTechAndTactics.TECH_TRACKS:
		var card := PanelContainer.new()
		card.theme_type_variation = &"PanelCardDark"
		tech_vb.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info_vb)

		var t_lbl := Label.new()
		t_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
		t_lbl.add_theme_font_size_override("font_size", 15)
		info_vb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.theme_type_variation = &"LabelMuted"
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(188, 42)
		btn.theme_type_variation = &"ButtonPrimary"
		UiIcons.set_button_icon(btn, &"tech", 16)
		UiMotion.bind_button_feedback(btn)
		var track_id: StringName = tr["id"] as StringName
		btn.pressed.connect(_on_unlock_tech_pressed.bind(track_id))
		hb.add_child(btn)

		_track_rows.append({"id": track_id, "title": t_lbl, "desc": d_lbl, "btn": btn})


func _on_trade_pressed(mode: StringName) -> void:
	if _session == null: return
	var player_fid: int = _session.get_player_faction_id()
	if bool(_session.submit_command(BattleEconomyCommands.TradeCommand.new(player_fid, _hex, mode, 1)).get("ok", false)):
		AudioService.play_ui_click()
		refresh()
		economy_action_done.emit()


func _on_unlock_tech_pressed(track_id: StringName) -> void:
	if _session == null: return
	var player_fid: int = _session.get_player_faction_id()
	if bool(_session.submit_command(BattleEconomyCommands.UnlockBattleTechCommand.new(player_fid, track_id)).get("ok", false)):
		AudioService.play_ui_click()
		refresh()
		economy_action_done.emit()
