class_name UnitQuickCard
extends PanelContainer
## Non-blocking bottom-left unit summary card (DEC-026 compliant: own stats only, zero combat damage preview).

signal detail_requested()
signal dismissed()

@onready var portrait_rect: TextureRect = $Margin/HBox/PortraitFrame/Portrait
@onready var name_label: Label = $Margin/HBox/RightVBox/HeaderRow/TitleBox/NameLabel
@onready var sub_label: Label = $Margin/HBox/RightVBox/HeaderRow/TitleBox/SubLabel
@onready var detail_button: Button = $Margin/HBox/RightVBox/HeaderRow/DetailButton
@onready var close_button: Button = $Margin/HBox/RightVBox/HeaderRow/CloseButton
@onready var hp_bar: ProgressBar = $Margin/HBox/RightVBox/HpRow/HpBar
@onready var hp_label: Label = $Margin/HBox/RightVBox/HpRow/HpLabel
@onready var atk_label: Label = $Margin/HBox/RightVBox/StatsRow/AtkLabel
@onready var def_label: Label = $Margin/HBox/RightVBox/StatsRow/DefLabel
@onready var mp_label: Label = $Margin/HBox/RightVBox/StatsRow/MpLabel
@onready var morale_icon: TextureRect = $Margin/HBox/RightVBox/StatsRow/MoraleIcon

var _tight_cache: Dictionary = {}


func _ready() -> void:
	visible = false
	if detail_button != null:
		UiIcons.set_button_icon(detail_button, &"info", 18)
		UiMotion.bind_button_feedback(detail_button)
		detail_button.pressed.connect(func() -> void:
			AudioService.play_ui_click()
			detail_requested.emit()
		)
	if close_button != null:
		UiIcons.set_button_icon(close_button, &"close", 16)
		UiMotion.bind_button_feedback(close_button)
		close_button.pressed.connect(func() -> void:
			AudioService.play_ui_cancel()
			hide_card()
			dismissed.emit()
		)


func show_unit(unit: BattleUnit, ctx: BattleContext) -> void:
	if unit == null or not unit.is_alive():
		hide_card()
		return
	var was_hidden: bool = not visible
	var t_name: String = unit.troop_def.display_name if unit.troop_def != null else "Đơn vị #%d" % unit.unit_id
	if name_label != null:
		name_label.text = unit.general_def.display_name if unit.general_def != null else t_name
	if sub_label != null:
		var prefix: String = "%s · " % t_name if unit.general_def != null else ""
		sub_label.text = "%sCấp %d (%dx cờ)" % [prefix, unit.level, unit.num_stacks]
	if portrait_rect != null:
		var tex: Texture2D = unit.general_def.portrait if (unit.general_def != null and unit.general_def.portrait != null) else UnitInspectorPanel.extract_tight_unit_texture(unit.troop_def, _tight_cache)
		portrait_rect.texture = tex
		portrait_rect.visible = tex != null
	if hp_bar != null:
		hp_bar.max_value = maxf(1.0, float(unit.total_max_hp))
		hp_bar.value = float(unit.cur_hp)
	if hp_label != null:
		hp_label.text = "%d/%d" % [unit.cur_hp, unit.total_max_hp]

	var map_state: BattleMapState = ctx.map_state if ctx != null else null
	var reg: DataRegistry = ctx.registry if ctx != null else null
	var eff_atk: Vector2i = CombatResolver.calc_effective_attack_range(unit, map_state, reg)
	var eff_def: int = CombatResolver.calc_effective_defense(unit, map_state, reg)
	if atk_label != null:
		atk_label.text = "%d–%d" % [eff_atk.x, eff_atk.y]
	if def_label != null:
		def_label.text = "%d" % eff_def
	if mp_label != null:
		mp_label.text = "%d" % unit.current_mp
	if morale_icon != null:
		var m_lv: int = unit.combat_state.get_effective_morale()
		morale_icon.texture = UnitInspectorPanel.MORALE_ICONS.get(m_lv, null) as Texture2D
		morale_icon.visible = morale_icon.texture != null

	visible = true
	if was_hidden:
		UiMotion.animate_card_pop(self)


func hide_card() -> void:
	visible = false
