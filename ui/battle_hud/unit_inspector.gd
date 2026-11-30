class_name UnitInspectorPanel
extends Control
## EasyTech-style On-Demand Unit Information Modal opened via [!] button (DEC-026: NO CombatPreviewBox).

signal closed()

const MORALE_NAMES: Dictionary = {
	UnitCombatState.MoraleLevel.CHAOS: "Hoảng loạn",
	UnitCombatState.MoraleLevel.LOW: "Thấp",
	UnitCombatState.MoraleLevel.NORMAL: "Ổn định",
	UnitCombatState.MoraleLevel.HIGH: "Hăng hái",
}

@onready var close_button: Button = $Center/Panel/VBox/HeaderBar/HBox/CloseButton
@onready var header_title_label: Label = $Center/Panel/VBox/HeaderBar/HBox/HeaderTitle
@onready var portrait_rect: TextureRect = $Center/Panel/VBox/ContentMargin/BodyHBox/LeftCard/VBox/Portrait
@onready var title_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/LeftCard/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/LeftCard/VBox/SubtitleLabel
@onready var level_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/LevelLabel
@onready var hp_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/HpLabel
@onready var combat_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/CombatLabel
@onready var mobility_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/MobilityLabel
@onready var morale_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/MoraleLabel
@onready var facility_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/FacilityLabel

var _cached_info: Dictionary = {}
var _cached_ctx: BattleContext = null


func _ready() -> void:
	visible = false
	if close_button != null:
		close_button.pressed.connect(close_inspector)
		var esc := InputEventAction.new()
		esc.action = &"battle_cancel"
		var sc := Shortcut.new()
		sc.events = [esc]
		close_button.shortcut = sc


func clear_inspection() -> void:
	_cached_info.clear()
	_cached_ctx = null
	visible = false


func has_inspectable_target() -> bool:
	if not bool(_cached_info.get("valid", false)):
		return false
	return (_cached_info.get("unit", null) != null) or (_cached_info.get("facility", null) != null)


func set_inspected_data(info: Dictionary, ctx: BattleContext) -> void:
	_cached_info = info
	_cached_ctx = ctx
	_populate_fields(info, ctx)


func open_inspector() -> bool:
	if not has_inspectable_target():
		return false
	_populate_fields(_cached_info, _cached_ctx)
	visible = true
	return true


func close_inspector() -> void:
	if AudioService != null:
		AudioService.play_ui_cancel()
	visible = false
	closed.emit()


func show_inspection(info: Dictionary, ctx: BattleContext) -> void:
	set_inspected_data(info, ctx)
	if has_inspectable_target():
		visible = true
	else:
		visible = false


func _populate_fields(info: Dictionary, ctx: BattleContext) -> void:
	if not bool(info.get("valid", false)):
		return
	var u: BattleUnit = info.get("unit", null) as BattleUnit
	var fac: BattleMapState.FacilityInstance = info.get("facility", null) as BattleMapState.FacilityInstance
	if u == null and fac == null:
		return

	if u != null:
		if header_title_label != null:
			header_title_label.text = "Thông tin Đơn vị"
		var t_name: String = u.troop_def.display_name if u.troop_def != null else "Đơn vị #%d" % u.unit_id
		if u.general_def != null:
			title_label.text = u.general_def.display_name
			subtitle_label.text = t_name
			if portrait_rect != null:
				portrait_rect.texture = u.general_def.portrait
				portrait_rect.visible = u.general_def.portrait != null
		else:
			title_label.text = t_name
			subtitle_label.text = "Phe %d" % u.faction_id
			if portrait_rect != null:
				if u.troop_def != null and u.troop_def.sprite_frames != null and u.troop_def.sprite_frames.has_animation(&"idle"):
					portrait_rect.texture = u.troop_def.sprite_frames.get_frame_texture(&"idle", 0)
					portrait_rect.visible = portrait_rect.texture != null
				else:
					portrait_rect.visible = false

		var need_exp: int = _get_need_exp(u, ctx)
		level_label.text = "Cấp %d (EXP %d/%d)" % [u.level, u.exp, need_exp]
		hp_label.text = "HP: %d/%d (%dx cờ)" % [u.cur_hp, u.total_max_hp, u.num_stacks]

		var map_state: BattleMapState = ctx.map_state if ctx != null else null
		var reg: DataRegistry = ctx.registry if ctx != null else null
		var eff_atk: Vector2i = CombatResolver.calc_effective_attack_range(u, map_state, reg)
		var eff_def: int = CombatResolver.calc_effective_defense(u, map_state, reg)
		combat_label.text = "⚔ Công: %d–%d | 🛡 Thủ: %d" % [eff_atk.x, eff_atk.y, eff_def]

		var min_r: int = u.troop_def.min_range if u.troop_def != null else 1
		var max_r: int = u.troop_def.max_range if u.troop_def != null else 1
		var vis: int = u.troop_def.vision_range if u.troop_def != null else 2
		mobility_label.text = "🥾 Đi: %d | Tầm: %d-%d | 👁 Nhìn: %d" % [u.current_mp, min_r, max_r, vis]
		var m_lv: int = u.combat_state.get_effective_morale()
		morale_label.text = "🚩 Sĩ khí: %s" % str(MORALE_NAMES.get(m_lv, "Ổn định"))
	else:
		if header_title_label != null:
			header_title_label.text = "Thông tin Công trình"
		if portrait_rect != null:
			portrait_rect.visible = false
		title_label.text = fac.display_name
		subtitle_label.text = str(fac.facility_type)
		level_label.text = "Chủ sở hữu: Phe %d" % fac.owner_faction_id
		hp_label.text = ""
		combat_label.text = "Giáp công trình: %d | Giảm ST: %d%%" % [fac.defense, fac.facility_red_pct]
		mobility_label.text = "Tầm nhìn: %d" % fac.vision_range
		morale_label.text = ""

	if fac != null and fac.max_hp > 0:
		facility_label.visible = true
		facility_label.text = "Công trình: %s (%d/%d HP)" % [fac.display_name, fac.building_hp, fac.max_hp]
	else:
		facility_label.visible = false


func _get_need_exp(u: BattleUnit, ctx: BattleContext) -> int:
	if ctx != null and ctx.registry != null and ctx.registry.unit_level_table != null:
		var branch: int = u.troop_def.command_branch if u.troop_def != null else TroopDef.CommandBranch.INFANTRY
		var need: int = ctx.registry.unit_level_table.get_need_exp(u.level, branch)
		if need > 0:
			return need
	return 100
