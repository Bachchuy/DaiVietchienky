extends SceneTree
## Builds canonical Godot 4.7 Theme (res://ui/common/theme.tres) and LabelSettings resources.

const STYLES_DIR := "res://assets_clean/daiviet/ui/styles/"
const FONT_MED := "res://assets_clean/fonts/BeVietnamPro-Medium.ttf"
const FONT_BOLD := "res://assets_clean/fonts/BeVietnamPro-Bold.ttf"
const FONT_SERIF := "res://assets_clean/fonts/EBGaramond-Bold.tres"

const C_CREAM := Color(0.97, 0.94, 0.86, 1.0)
const C_GOLD := Color(0.96, 0.84, 0.45, 1.0)
const C_GOLD_HOV := Color(1.0, 0.95, 0.72, 1.0)
const C_MUTED := Color(0.76, 0.71, 0.62, 0.92)
const C_DISABLED := Color(0.58, 0.54, 0.48, 0.72)
const C_INK := Color(0.14, 0.10, 0.08, 1.0)
const C_OUTLINE := Color(0.08, 0.05, 0.04, 0.92)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ui/common/styles"))
	_build_theme()
	_build_label_settings()
	print("OK: built theme.tres and LabelSettings resources.")
	quit(0)


func _sb(name: String) -> StyleBox:
	return ResourceLoader.load(STYLES_DIR + name + ".tres") as StyleBox


func _flat(bg: Color, border: Color, bw: int = 1, rad: int = 4, cm: Vector4 = Vector4(6, 4, 6, 4)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.content_margin_left = cm.x
	s.content_margin_top = cm.y
	s.content_margin_right = cm.z
	s.content_margin_bottom = cm.w
	return s


func _set_btn_styles(t: Theme, type_name: StringName, base: String, focus_sb: StyleBox) -> void:
	t.set_stylebox(&"normal", type_name, _sb(base + "_normal"))
	t.set_stylebox(&"hover", type_name, _sb(base + "_hover"))
	t.set_stylebox(&"pressed", type_name, _sb(base + "_pressed"))
	t.set_stylebox(&"disabled", type_name, _sb("btn_disabled"))
	t.set_stylebox(&"focus", type_name, focus_sb)


func _build_theme() -> void:
	var f_med: Font = ResourceLoader.load(FONT_MED) as Font
	var f_bold: Font = ResourceLoader.load(FONT_BOLD) as Font
	var f_serif: Font = ResourceLoader.load(FONT_SERIF) as Font

	var t := Theme.new()
	t.default_font = f_med
	t.default_font_size = 15

	var focus_rim := _flat(Color(0.0, 0.0, 0.0, 0.0), Color(0.98, 0.85, 0.42, 0.9), 2, 8, Vector4(0, 0, 0, 0))

	# Base Button (defaults to Secondary Lacquer Wood + Bronze)
	t.set_font(&"font", &"Button", f_bold)
	t.set_font_size(&"font_size", &"Button", 15)
	t.set_color(&"font_color", &"Button", C_CREAM)
	t.set_color(&"font_hover_color", &"Button", C_GOLD_HOV)
	t.set_color(&"font_pressed_color", &"Button", C_GOLD)
	t.set_color(&"font_focus_color", &"Button", C_GOLD_HOV)
	t.set_color(&"font_disabled_color", &"Button", C_DISABLED)
	t.set_color(&"icon_normal_color", &"Button", Color.WHITE)
	t.set_color(&"icon_hover_color", &"Button", Color(1.05, 1.05, 1.05, 1.0))
	t.set_color(&"icon_disabled_color", &"Button", Color(0.6, 0.6, 0.6, 0.55))
	t.set_constant(&"h_separation", &"Button", 6)
	_set_btn_styles(t, &"Button", "btn_secondary", focus_rim)

	# Button Variations
	for v: StringName in [&"ButtonPrimary", &"ButtonSecondary", &"ButtonDanger", &"ButtonIconSquare", &"ButtonEndTurn", &"ButtonTab", &"ButtonStageOpen", &"ButtonStageLocked"]:
		t.set_type_variation(v, &"Button")

	_set_btn_styles(t, &"ButtonPrimary", "btn_primary", focus_rim)
	t.set_color(&"font_color", &"ButtonPrimary", Color(1.0, 0.95, 0.78, 1.0))
	t.set_color(&"font_hover_color", &"ButtonPrimary", Color(1.0, 0.98, 0.88, 1.0))

	_set_btn_styles(t, &"ButtonSecondary", "btn_secondary", focus_rim)
	_set_btn_styles(t, &"ButtonDanger", "btn_danger", focus_rim)

	_set_btn_styles(t, &"ButtonIconSquare", "btn_secondary", focus_rim)
	t.set_constant(&"h_separation", &"ButtonIconSquare", 0)

	_set_btn_styles(t, &"ButtonEndTurn", "btn_end_turn", focus_rim)
	t.set_color(&"font_color", &"ButtonEndTurn", Color(1.0, 0.95, 0.76, 1.0))
	t.set_font_size(&"font_size", &"ButtonEndTurn", 14)

	_set_btn_styles(t, &"ButtonTab", "btn_secondary", focus_rim)
	t.set_stylebox(&"pressed", &"ButtonTab", _sb("btn_primary_normal"))
	t.set_color(&"font_pressed_color", &"ButtonTab", C_GOLD_HOV)

	t.set_stylebox(&"normal", &"ButtonStageOpen", _sb("btn_stage_open"))
	t.set_stylebox(&"hover", &"ButtonStageOpen", _sb("btn_primary_hover"))
	t.set_stylebox(&"pressed", &"ButtonStageOpen", _sb("btn_primary_pressed"))
	t.set_stylebox(&"disabled", &"ButtonStageOpen", _sb("btn_disabled"))
	t.set_stylebox(&"focus", &"ButtonStageOpen", focus_rim)
	t.set_color(&"font_color", &"ButtonStageOpen", Color(1.0, 0.94, 0.74, 1.0))

	t.set_stylebox(&"normal", &"ButtonStageLocked", _sb("btn_stage_locked"))
	t.set_stylebox(&"hover", &"ButtonStageLocked", _sb("btn_stage_locked"))
	t.set_stylebox(&"pressed", &"ButtonStageLocked", _sb("btn_stage_locked"))
	t.set_stylebox(&"disabled", &"ButtonStageLocked", _sb("btn_stage_locked"))
	t.set_stylebox(&"focus", &"ButtonStageLocked", focus_rim)
	t.set_color(&"font_disabled_color", &"ButtonStageLocked", Color(0.72, 0.68, 0.60, 0.85))

	# Base Label & Variations
	t.set_font(&"font", &"Label", f_med)
	t.set_font_size(&"font_size", &"Label", 15)
	t.set_color(&"font_color", &"Label", C_CREAM)
	t.set_color(&"font_outline_color", &"Label", C_OUTLINE)
	t.set_constant(&"outline_size", &"Label", 2)

	for lv: StringName in [&"LabelTitleGold", &"LabelHeading", &"LabelInk", &"LabelMuted", &"LabelStat"]:
		t.set_type_variation(lv, &"Label")

	t.set_font(&"font", &"LabelTitleGold", f_serif)
	t.set_font_size(&"font_size", &"LabelTitleGold", 46)
	t.set_color(&"font_color", &"LabelTitleGold", C_GOLD)
	t.set_color(&"font_outline_color", &"LabelTitleGold", Color(0.12, 0.07, 0.03, 0.98))
	t.set_constant(&"outline_size", &"LabelTitleGold", 5)

	t.set_font(&"font", &"LabelHeading", f_serif)
	t.set_font_size(&"font_size", &"LabelHeading", 24)
	t.set_color(&"font_color", &"LabelHeading", C_GOLD)
	t.set_color(&"font_outline_color", &"LabelHeading", Color(0.10, 0.06, 0.03, 0.95))
	t.set_constant(&"outline_size", &"LabelHeading", 3)

	t.set_font(&"font", &"LabelInk", f_med)
	t.set_font_size(&"font_size", &"LabelInk", 15)
	t.set_color(&"font_color", &"LabelInk", C_INK)
	t.set_color(&"font_outline_color", &"LabelInk", Color(1.0, 1.0, 1.0, 0.0))
	t.set_constant(&"outline_size", &"LabelInk", 0)

	t.set_color(&"font_color", &"LabelMuted", C_MUTED)
	t.set_font_size(&"font_size", &"LabelMuted", 13)

	t.set_font(&"font", &"LabelStat", f_bold)
	t.set_font_size(&"font_size", &"LabelStat", 14)
	t.set_color(&"font_color", &"LabelStat", C_CREAM)

	# PanelContainer & Variations
	t.set_stylebox(&"panel", &"PanelContainer", _sb("panel_hud_dark"))
	var panel_map: Dictionary = {
		&"PanelHudDark": "panel_hud_dark",
		&"PanelModal": "panel_modal",
		&"PanelParchment": "panel_parchment",
		&"PanelPill": "panel_pill",
		&"PanelCardDark": "panel_card_dark",
		&"HeaderRibbon": "header_ribbon",
	}
	for pv: StringName in panel_map.keys():
		t.set_type_variation(pv, &"PanelContainer")
		t.set_stylebox(&"panel", pv, _sb(str(panel_map[pv])))

	# ProgressBar (HP / EXP)
	t.set_stylebox(&"background", &"ProgressBar", _flat(Color(0.08, 0.06, 0.05, 0.92), Color(0.55, 0.42, 0.22, 0.85), 1, 4, Vector4(0, 0, 0, 0)))
	t.set_stylebox(&"fill", &"ProgressBar", _flat(Color(0.24, 0.72, 0.38, 0.95), Color(0.45, 0.92, 0.56, 0.9), 1, 3, Vector4(0, 0, 0, 0)))
	t.set_font(&"font", &"ProgressBar", f_bold)
	t.set_font_size(&"font_size", &"ProgressBar", 11)
	t.set_color(&"font_color", &"ProgressBar", C_CREAM)

	# ScrollBars & Tooltips & CheckBox
	var sb_scroll := _flat(Color(0.10, 0.08, 0.06, 0.6), Color(0.35, 0.27, 0.16, 0.5), 1, 4, Vector4(2, 2, 2, 2))
	var sb_grab := _flat(Color(0.62, 0.48, 0.25, 0.85), Color(0.88, 0.72, 0.35, 0.95), 1, 4, Vector4(2, 2, 2, 2))
	for sbar: StringName in [&"VScrollBar", &"HScrollBar"]:
		t.set_stylebox(&"scroll", sbar, sb_scroll)
		t.set_stylebox(&"grabber", sbar, sb_grab)
		t.set_stylebox(&"grabber_highlight", sbar, _flat(Color(0.78, 0.62, 0.32, 0.95), C_GOLD_HOV, 1, 4, Vector4(2, 2, 2, 2)))
		t.set_stylebox(&"grabber_pressed", sbar, sb_grab)

	t.set_stylebox(&"panel", &"TooltipPanel", _sb("panel_pill"))
	t.set_color(&"font_color", &"TooltipLabel", C_CREAM)
	t.set_font_size(&"font_size", &"TooltipLabel", 13)

	t.set_font(&"font", &"CheckBox", f_med)
	t.set_color(&"font_color", &"CheckBox", C_CREAM)
	t.set_color(&"font_hover_color", &"CheckBox", C_GOLD_HOV)

	ResourceSaver.save(t, "res://ui/common/theme.tres")


func _build_label_settings() -> void:
	var f_serif: Font = ResourceLoader.load(FONT_SERIF) as Font

	var title_ls := LabelSettings.new()
	title_ls.font = f_serif
	title_ls.font_size = 48
	title_ls.font_color = Color(0.98, 0.87, 0.48, 1.0)
	title_ls.outline_size = 4
	title_ls.outline_color = Color(0.14, 0.07, 0.03, 0.98)
	title_ls.add_stacked_outline()
	title_ls.set_stacked_outline_size(0, 7)
	title_ls.set_stacked_outline_color(0, Color(0.45, 0.14, 0.08, 0.85))
	title_ls.add_stacked_shadow()
	title_ls.set_stacked_shadow_offset(0, Vector2(0, 4))
	title_ls.set_stacked_shadow_color(0, Color(0.0, 0.0, 0.0, 0.65))
	title_ls.set_stacked_shadow_outline_size(0, 4)
	ResourceSaver.save(title_ls, "res://ui/common/styles/title_main_settings.tres")

	var banner_ls := LabelSettings.new()
	banner_ls.font = f_serif
	banner_ls.font_size = 25
	banner_ls.font_color = Color(0.98, 0.88, 0.50, 1.0)
	banner_ls.outline_size = 3
	banner_ls.outline_color = Color(0.14, 0.06, 0.03, 0.96)
	banner_ls.add_stacked_shadow()
	banner_ls.set_stacked_shadow_offset(0, Vector2(0, 2))
	banner_ls.set_stacked_shadow_color(0, Color(0.0, 0.0, 0.0, 0.55))
	banner_ls.set_stacked_shadow_outline_size(0, 2)
	ResourceSaver.save(banner_ls, "res://ui/common/styles/banner_heading_settings.tres")
