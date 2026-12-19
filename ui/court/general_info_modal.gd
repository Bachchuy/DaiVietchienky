class_name GeneralInfoModal
extends Control
## EasyTech-style two-column General Information modal for both owned Danh Tuong and recruitable candidates.

signal recruit_requested(general_def: GeneralDef)
signal closed()

const PIP_COUNT: int = 8

@onready var _panel: PanelContainer = $Center/Panel
@onready var close_button: Button = $Center/Panel/Margin/MainVBox/HeaderBar/HBox/CloseButton
@onready var title_label: Label = $Center/Panel/Margin/MainVBox/HeaderBar/HBox/TitleLabel
@onready var portrait_rect: TextureRect = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/PortraitRect
@onready var rarity_label: Label = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/RarityPill/RarityLabel
@onready var gear_slots_vbox: VBoxContainer = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/GearSlotsVBox
@onready var info_button: Button = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/SideToolsVBox/InfoButton
@onready var talent_desc_label: Label = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/SideToolsVBox/TalentDescLabel
@onready var level_label: Label = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/RankBanner/HBox/LevelLabel
@onready var general_name_label: Label = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/RankBanner/HBox/VBox/GeneralNameLabel
@onready var exp_bar: ProgressBar = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/RankBanner/HBox/VBox/ExpBar
@onready var exp_value_label: Label = $Center/Panel/Margin/MainVBox/BodyHBox/PortraitStage/RankBanner/HBox/VBox/ExpBar/ExpValueLabel
@onready var header_stats_label: Label = $Center/Panel/Margin/MainVBox/BodyHBox/StatsVBox/HeaderStatsBar/HeaderStatsLabel
@onready var capability_list: VBoxContainer = $Center/Panel/Margin/MainVBox/BodyHBox/StatsVBox/CapabilityList
@onready var skills_row: HBoxContainer = $Center/Panel/Margin/MainVBox/BodyHBox/StatsVBox/SkillsRow
@onready var bio_hint_label: Label = $Center/Panel/Margin/MainVBox/BodyHBox/StatsVBox/BioHintLabel
@onready var recruit_button: Button = $Center/Panel/Margin/MainVBox/BodyHBox/StatsVBox/ActionRow/RecruitButton
@onready var confirm_button: Button = $Center/Panel/Margin/MainVBox/BodyHBox/StatsVBox/ActionRow/ConfirmButton

var _current_general: GeneralDef = null


func _ready() -> void:
	visible = false
	var esc := InputEventAction.new()
	esc.action = &"battle_cancel"
	var sc := Shortcut.new()
	sc.events = [esc]
	if close_button != null:
		UiIcons.set_button_icon(close_button, &"close", 18)
		UiMotion.bind_button_feedback(close_button)
		close_button.shortcut = sc
		close_button.pressed.connect(close_modal)
	if confirm_button != null:
		UiMotion.bind_button_feedback(confirm_button)
		confirm_button.pressed.connect(close_modal)
	if info_button != null:
		UiIcons.set_button_icon(info_button, &"info", 18)
		UiMotion.bind_button_feedback(info_button)
		info_button.pressed.connect(func() -> void:
			if AudioService != null: AudioService.play_ui_click()
			if bio_hint_label != null: bio_hint_label.visible = not bio_hint_label.visible
		)
	if recruit_button != null:
		UiIcons.set_button_icon(recruit_button, &"general", 18)
		UiMotion.bind_button_feedback(recruit_button)
		recruit_button.pressed.connect(func() -> void:
			if AudioService != null: AudioService.play_ui_click()
			if _current_general != null:
				recruit_requested.emit(_current_general)
		)


func open_general(g: GeneralDef, profile: Dictionary, is_owned: bool, vet_entry: Dictionary = {}) -> void:
	if g == null:
		return
	_current_general = g
	if title_label != null:
		title_label.text = "THÔNG TIN · %s" % g.display_name.to_upper()
	if portrait_rect != null:
		portrait_rect.texture = Portraits.defaults().general(g.general_id)
	var is_captured: bool = CapturedGenerals.is_enemy_general(g)
	if rarity_label != null:
		var cap_tag: String = " · Hàng tướng · Giả định" if is_captured else ""
		rarity_label.text = "%s%s%s" % [CourtProfile.get_rarity_label(g.rarity), " · Chủ Soái" if g.is_commander_in_chief else "", cap_tag]
	if gear_slots_vbox != null:
		gear_slots_vbox.visible = is_owned
	if talent_desc_label != null:
		talent_desc_label.text = "%d hex (+%d%%/+%d%%)" % [g.aura_radius_hex, g.aura_deepen_pct, g.aura_resist_pct]
	if general_name_label != null:
		general_name_label.text = g.display_name

	var vet_lv: int = maxi(1, int(vet_entry.get("level", 1)))
	var vet_exp: int = int(vet_entry.get("exp", 0))
	if level_label != null:
		level_label.text = "Lv.%d" % vet_lv
		level_label.add_theme_color_override("font_color", CourtProfile.get_rarity_color(g.rarity))
	if exp_bar != null and exp_value_label != null:
		if not vet_entry.is_empty():
			exp_bar.max_value = 100.0
			exp_bar.value = clampf(float(vet_exp % 100), 10.0, 100.0)
			exp_value_label.text = "%d EXP · %d trận" % [vet_exp, int(vet_entry.get("battles_survived", 0))]
		else:
			exp_bar.max_value = 50.0
			exp_bar.value = clampf(float(g.general_hp_pct), 5.0, 50.0)
			exp_value_label.text = "HP +%d%% · Chỉ huy +%d" % [g.general_hp_pct, g.command_stat]

	if header_stats_label != null:
		header_stats_label.text = "Chỉ huy: +%d   |   Khí vận: %d   |   HP thưởng: +%d%%" % [
			g.command_stat, g.luck, g.general_hp_pct
		]
	if bio_hint_label != null:
		bio_hint_label.visible = false
		var src_str: String = g.source_ref if not g.source_ref.is_empty() else "Danh tướng Đại Việt thời Trần"
		var cap_note: String = "Hàng tướng (Giả định — không phải sử thật). " if is_captured else ""
		bio_hint_label.text = "%sTư liệu: %s · Hào quang %d ô (+%d%% Công, +%d%% Kháng%s)." % [
			cap_note, src_str, g.aura_radius_hex, g.aura_deepen_pct, g.aura_resist_pct,
			", chống sốc mất đồng minh" if g.aura_prevents_ally_death_shock else ""
		]

	_rebuild_capability_bars(g)
	_rebuild_skill_medallions(g, vet_lv)
	_sync_recruit_button(g, profile, is_owned)

	visible = true
	UiMotion.animate_modal_open(self, _panel)


func close_modal() -> void:
	visible = false
	closed.emit()


func _sync_recruit_button(g: GeneralDef, profile: Dictionary, is_owned: bool) -> void:
	if recruit_button == null:
		return
	recruit_button.visible = not is_owned
	if is_owned:
		return
	var chk: Dictionary = CourtProfile.can_recruit_general(profile, g)
	var cost: Dictionary = chk.get("cost", {}) as Dictionary
	var ok: bool = bool(chk.get("ok", false))
	var cost_txt: String = "%d Đồng · %d HC" % [int(cost.get("gold", 0)), int(cost.get("medals", 0))]
	var verb: String = "CHIÊU HÀNG" if CapturedGenerals.is_enemy_general(g) else "CHIÊU MỘ"
	recruit_button.text = ("%s — %s" % [cost_txt, verb]) if ok else ("%s (CHƯA ĐỦ)" % cost_txt)
	recruit_button.disabled = not ok
	recruit_button.tooltip_text = "" if ok else str(chk.get("reason", ""))


func _rebuild_capability_bars(g: GeneralDef) -> void:
	if capability_list == null:
		return
	for ch: Node in capability_list.get_children():
		ch.queue_free()
	var specs: Array[Array] = [
		[&"sword", "Bộ binh", g.infantry_mult],
		[&"boots", "Kỵ binh", g.cavalry_mult],
		[&"bow", "Cung nỏ", g.archer_mult],
		[&"shield", "Thủy quân", g.naval_mult],
	]
	for item: Array in specs:
		_add_capability_row(item[0] as StringName, str(item[1]), float(item[2]))


func _add_capability_row(icon_key: StringName, label_name: String, mult: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	capability_list.add_child(row)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(28, 28)
	icon_rect.texture = UiIcons.get_icon(icon_key)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.tooltip_text = label_name
	row.add_child(icon_rect)

	var name_lbl := Label.new()
	name_lbl.custom_minimum_size = Vector2(80, 0)
	name_lbl.text = label_name
	name_lbl.theme_type_variation = &"LabelInk"
	name_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(name_lbl)

	var filled: int = clampi(roundi((mult - 0.85) * 16.0), 1, PIP_COUNT)
	var pips_row := HBoxContainer.new()
	pips_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pips_row.add_theme_constant_override("separation", 4)
	row.add_child(pips_row)

	for i: int in range(PIP_COUNT):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(0, 11)
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = Color(0.95, 0.84, 0.56, 1.0) if i < filled else Color(0.55, 0.48, 0.36, 0.65)
		pips_row.add_child(pip)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(56, 0)
	val_lbl.text = "%d (%s)" % [filled, CourtProfile.get_branch_grade(mult)]
	val_lbl.theme_type_variation = &"LabelInk"
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(val_lbl)


func _rebuild_skill_medallions(g: GeneralDef, vet_lv: int) -> void:
	if skills_row == null:
		return
	for ch: Node in skills_row.get_children():
		ch.queue_free()
	var sk_title: String = g.unique_skill_name if not g.unique_skill_name.is_empty() else str(g.unique_skill_id)
	var medals: Array[Array] = [
		[&"skill", "Hồi %d lượt" % g.skill_cooldown, sk_title, true],
		[&"general", "%d ô" % g.aura_radius_hex, "Hào quang", true],
		[&"city", CourtProfile.get_branch_grade(g.siege_mult), "Công thành", g.siege_mult >= 1.05],
		[&"star", "Lv.%d" % vet_lv, "Khí vận %d" % g.luck, true],
	]
	for item: Array in medals:
		_add_medallion(item[0] as StringName, str(item[1]), str(item[2]), bool(item[3]))


func _add_medallion(icon_key: StringName, badge_txt: String, caption_txt: String, active: bool) -> void:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(106, 0)
	vb.add_theme_constant_override("separation", 4)
	skills_row.add_child(vb)

	var circle := PanelContainer.new()
	circle.custom_minimum_size = Vector2(72, 72)
	circle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.62, 0.42, 0.16, 0.92) if active else Color(0.45, 0.41, 0.34, 0.85)
	st.border_width_left = 3
	st.border_width_top = 3
	st.border_width_right = 3
	st.border_width_bottom = 3
	st.border_color = Color(0.96, 0.84, 0.45, 1.0) if active else Color(0.62, 0.56, 0.46, 0.9)
	st.set_corner_radius_all(36)
	circle.add_theme_stylebox_override("panel", st)
	vb.add_child(circle)

	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(40, 40)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.texture = UiIcons.get_icon(icon_key)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	circle.add_child(ic)

	var b_lbl := Label.new()
	b_lbl.text = badge_txt
	b_lbl.theme_type_variation = &"LabelInk"
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.add_theme_font_size_override("font_size", 11)
	vb.add_child(b_lbl)

	var c_lbl := Label.new()
	c_lbl.text = caption_txt
	c_lbl.theme_type_variation = &"LabelInk"
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_lbl.add_theme_font_size_override("font_size", 12)
	vb.add_child(c_lbl)
