class_name UnitInspectorPanel
extends Control
## EasyTech-style On-Demand Unit Information Modal opened via [!] button (DEC-026: NO CombatPreviewBox).

signal opened()
signal closed()

const MORALE_NAMES: Dictionary = {
	UnitCombatState.MoraleLevel.CHAOS: "Hoảng loạn",
	UnitCombatState.MoraleLevel.LOW: "Thấp",
	UnitCombatState.MoraleLevel.NORMAL: "Ổn định",
	UnitCombatState.MoraleLevel.HIGH: "Hăng hái",
}
const MORALE_ICONS: Dictionary = {
	UnitCombatState.MoraleLevel.HIGH: preload("res://assets_clean/daiviet/ui/morale/morale_elevated.png"),
	UnitCombatState.MoraleLevel.NORMAL: preload("res://assets_clean/icons/morale_normal.svg"),
	UnitCombatState.MoraleLevel.LOW: preload("res://assets_clean/daiviet/ui/morale/morale_weakened.png"),
	UnitCombatState.MoraleLevel.CHAOS: preload("res://assets_clean/daiviet/ui/morale/morale_chaos.png"),
}
const MORALE_COLORS: Dictionary = {
	UnitCombatState.MoraleLevel.HIGH: Color(0.55, 0.96, 0.45, 1.0),
	UnitCombatState.MoraleLevel.NORMAL: Color(0.86, 0.93, 0.98, 1.0),
	UnitCombatState.MoraleLevel.LOW: Color(0.98, 0.68, 0.28, 1.0),
	UnitCombatState.MoraleLevel.CHAOS: Color(0.98, 0.36, 0.42, 1.0),
}
const TERRAIN_ATLAS_PATH := "res://assets_clean/daiviet/map/terrain_hex_atlas.png"
const TERRAIN_NAMES: Dictionary = {
	BattleMapState.TerrainType.PLAINS: "Đồng bằng",
	BattleMapState.TerrainType.FOREST: "Rừng rậm",
	BattleMapState.TerrainType.HILLS: "Đồi núi",
	BattleMapState.TerrainType.SWAMP: "Đầm lầy",
	BattleMapState.TerrainType.SHALLOW_RIVER: "Sông nông",
	BattleMapState.TerrainType.DEEP_WATER: "Sông sâu",
	BattleMapState.TerrainType.FORT: "Thành lũy",
	BattleMapState.TerrainType.ROAD_PORT: "Đường / Bến",
	BattleMapState.TerrainType.STAKED_WATER: "Bãi cọc",
	BattleMapState.TerrainType.HIGH_MOUNTAIN: "Núi cao",
}
const TERRAIN_ATLAS_ROWS: Dictionary = {
	BattleMapState.TerrainType.PLAINS: 0,
	BattleMapState.TerrainType.FOREST: 1,
	BattleMapState.TerrainType.HILLS: 2,
	BattleMapState.TerrainType.SWAMP: 3,
	BattleMapState.TerrainType.SHALLOW_RIVER: 4,
	BattleMapState.TerrainType.DEEP_WATER: 5,
	BattleMapState.TerrainType.FORT: 6,
	BattleMapState.TerrainType.ROAD_PORT: 7,
	BattleMapState.TerrainType.STAKED_WATER: 8,
	BattleMapState.TerrainType.HIGH_MOUNTAIN: 13,
}
const TERRAIN_EFFECTS: Dictionary = {
	BattleMapState.TerrainType.PLAINS: "Địa hình quang đãng, thuận lợi cho kỵ binh xung kích.",
	BattleMapState.TerrainType.FOREST: "Giảm 20% sát thương nhận; quân Phục kích đánh không bị phản kích.",
	BattleMapState.TerrainType.HILLS: "Giảm 15% sát thương nhận; Cung/Nỏ trên đồi tăng +10% Công.",
	BattleMapState.TerrainType.SWAMP: "Nhận thêm +10% sát thương; Kỵ binh & Công thành giảm -15% Công.",
	BattleMapState.TerrainType.SHALLOW_RIVER: "Xuống nước hoặc lên bờ đều phải đứng sẵn sát mép và dừng di chuyển (-50% Công, -10% thủ khi trên sông).",
	BattleMapState.TerrainType.DEEP_WATER: "Vùng nước sâu cho Thủy quân; Bộ/Kỵ không đi thẳng vào từ bờ.",
	BattleMapState.TerrainType.FORT: "Giảm 25% sát thương nhận; cứ điểm phòng ngự vững chắc.",
	BattleMapState.TerrainType.ROAD_PORT: "Đường giao thông / bến bãi, hành quân cực nhanh (1 MP).",
	BattleMapState.TerrainType.STAKED_WATER: "Bãi cọc cản thuyền địch (tốn 4 MP, nhận thêm +15% sát thương).",
	BattleMapState.TerrainType.HIGH_MOUNTAIN: "Núi cao hiểm trở, chặn hoàn toàn mọi binh chủng.",
}
static var _terrain_tile_cache: Dictionary = {}

@onready var panel: PanelContainer = $Center/Panel
@onready var close_button: Button = $Center/Panel/VBox/HeaderBar/HBox/CloseButton
@onready var header_title_label: Label = $Center/Panel/VBox/HeaderBar/HBox/HeaderTitle
@onready var portrait_rect: TextureRect = $Center/Panel/VBox/ContentMargin/BodyHBox/LeftCard/VBox/Portrait
@onready var title_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/LeftCard/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/LeftCard/VBox/SubtitleLabel
@onready var level_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/LevelLabel
@onready var hp_bar: ProgressBar = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/HpBar
@onready var hp_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/HpLabel
@onready var sword_icon: TextureRect = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/CombatRow/SwordIcon
@onready var shield_icon: TextureRect = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/CombatRow/ShieldIcon
@onready var combat_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/CombatRow/CombatLabel
@onready var boots_icon: TextureRect = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/MobilityRow/BootsIcon
@onready var mobility_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/MobilityRow/MobilityLabel
@onready var morale_row: HBoxContainer = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/MoraleRow
@onready var morale_icon: TextureRect = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/MoraleRow/MoraleIcon
@onready var morale_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/MoraleRow/MoraleLabel
@onready var facility_label: Label = $Center/Panel/VBox/ContentMargin/BodyHBox/RightStats/FacilityLabel

var _cached_info: Dictionary = {}
var _cached_ctx: BattleContext = null
var _tight_icon_cache: Dictionary = {}


func _ready() -> void:
	visible = false
	for lbl: Label in [level_label, hp_label, combat_label, mobility_label, morale_label]:
		if lbl != null:
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if close_button != null:
		UiIcons.set_button_icon(close_button, &"close", 18)
		UiMotion.bind_button_feedback(close_button)
		close_button.pressed.connect(close_inspector)
		var esc := InputEventAction.new()
		esc.action = &"battle_cancel"
		var sc := Shortcut.new()
		sc.events = [esc]
		close_button.shortcut = sc


static func get_terrain_tile_texture(terrain_id: int) -> Texture2D:
	if terrain_id < 0:
		return null
	if _terrain_tile_cache.has(terrain_id):
		return _terrain_tile_cache[terrain_id] as Texture2D
	if not ResourceLoader.exists(TERRAIN_ATLAS_PATH):
		return null
	var atlas_tex: Texture2D = ResourceLoader.load(TERRAIN_ATLAS_PATH) as Texture2D
	if atlas_tex == null:
		return null
	var row: int = int(TERRAIN_ATLAS_ROWS.get(terrain_id, 0))
	var region := AtlasTexture.new()
	region.atlas = atlas_tex
	region.region = Rect2(0.0, float(row) * 148.0, 128.0, 148.0)
	_terrain_tile_cache[terrain_id] = region
	return region


static func get_terrain_details(terrain_id: int, landform_name: String = "", explored: bool = true) -> Dictionary:
	if not explored or terrain_id < 0:
		return {
			"explored": false, "title": "Vùng sương mù", "subtitle": "Chưa thám hiểm",
			"defense_text": "Chưa rõ địa hình", "defense_tone": "neutral",
			"move_text": "Cử quân trinh sát tới gần để mở tầm nhìn.",
			"effect_text": "Sương mù che phủ thông tin địa hình, công trình và quân địch.",
			"tile_icon": null,
		}
	var base_name: String = str(TERRAIN_NAMES.get(terrain_id, "Địa hình"))
	var title_txt: String = landform_name if not landform_name.is_empty() else base_name
	var land_red: int = BattleMapState.get_terrain_reduction_pct(terrain_id, TroopDef.Domain.LAND)
	var def_txt: String = "Trung tính (0%)"
	var def_tone: String = "neutral"
	if terrain_id == BattleMapState.TerrainType.HIGH_MOUNTAIN:
		def_txt = "Không thể vượt qua"
		def_tone = "hazard"
	elif land_red > 0:
		def_txt = "Giảm %d%% ST nhận" % land_red
		def_tone = "good"
	elif land_red < 0:
		def_txt = "Nhận thêm %d%% ST" % absi(land_red)
		def_tone = "hazard"

	var inf_cost: int = int(BattleMapState.INF_MOVE_COSTS.get(terrain_id, BattleMapState.IMPASSABLE))
	var cav_cost: int = int(BattleMapState.CAV_MOVE_COSTS.get(terrain_id, BattleMapState.IMPASSABLE))
	var move_parts: PackedStringArray = []
	if terrain_id == BattleMapState.TerrainType.HIGH_MOUNTAIN:
		move_parts.append("Không thể đi qua")
	elif terrain_id == BattleMapState.TerrainType.DEEP_WATER or terrain_id == BattleMapState.TerrainType.STAKED_WATER:
		move_parts.append("Thủy quân: 2 MP%s" % (" (địch 4)" if terrain_id == BattleMapState.TerrainType.STAKED_WATER else ""))
		move_parts.append("Thuyền chở: %d MP" % (3 if terrain_id == BattleMapState.TerrainType.DEEP_WATER else 4))
	else:
		if inf_cost != BattleMapState.IMPASSABLE:
			move_parts.append("Bộ/Cung: %d MP" % inf_cost)
		if cav_cost != BattleMapState.IMPASSABLE:
			move_parts.append("Kỵ/Pháo: %d MP" % cav_cost)
		if terrain_id == BattleMapState.TerrainType.SWAMP:
			move_parts.append("Thủy: 4 MP")
		elif terrain_id == BattleMapState.TerrainType.SHALLOW_RIVER:
			move_parts.append("Thủy: 2-3 MP")
		elif terrain_id == BattleMapState.TerrainType.ROAD_PORT:
			move_parts.append("Thủy: 2 MP")
	var move_txt: String = " · ".join(move_parts) if not move_parts.is_empty() else "Hạn chế di chuyển"
	return {
		"explored": true, "title": title_txt,
		"subtitle": base_name if title_txt != base_name else "Địa hình chiến thuật",
		"defense_text": def_txt, "defense_tone": def_tone,
		"move_text": move_txt, "effect_text": str(TERRAIN_EFFECTS.get(terrain_id, "")),
		"tile_icon": get_terrain_tile_texture(terrain_id),
	}


func clear_inspection() -> void:
	_cached_info.clear()
	_cached_ctx = null
	visible = false


func has_inspectable_target() -> bool:
	return bool(_cached_info.get("valid", false))


func set_inspected_data(info: Dictionary, ctx: BattleContext) -> void:
	_cached_info = info
	_cached_ctx = ctx
	_populate_fields(info, ctx)


func open_inspector() -> bool:
	if not has_inspectable_target():
		return false
	_populate_fields(_cached_info, _cached_ctx)
	visible = true
	UiMotion.animate_modal_open(self, panel)
	opened.emit()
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
		UiMotion.animate_modal_open(self, panel)
	else:
		visible = false


func _faction_name(ctx: BattleContext, fid: int) -> String:
	if fid == 0:
		return "Trung lập"
	if ctx != null and ctx.factions.has(fid):
		var fname: String = str((ctx.factions[fid] as Dictionary).get("display_name", ""))
		if not fname.is_empty():
			return fname
	return "Phe %d" % fid


func _populate_fields(info: Dictionary, ctx: BattleContext) -> void:
	if not bool(info.get("valid", false)):
		return
	var u: BattleUnit = info.get("unit", null) as BattleUnit
	var fac: BattleMapState.FacilityInstance = info.get("facility", null) as BattleMapState.FacilityInstance
	var terrain: int = int(info.get("terrain", BattleMapState.TerrainType.PLAINS))
	var terrain_name: String = str(TERRAIN_NAMES.get(terrain, "Địa hình"))
	var t_pct: int = int(BattleMapState.TERRAIN_REDUCTION_PCT.get(terrain, 0))
	var t_mod_str: String = " (%+d%% giáp)" % t_pct if t_pct != 0 else ""

	if u != null:
		_populate_unit(u, ctx, terrain, terrain_name, t_mod_str)
	elif fac != null:
		_populate_facility(fac, info, ctx, terrain_name, t_mod_str)
	else:
		_populate_terrain(info, terrain, terrain_name)

	if fac != null and fac.max_hp > 0:
		facility_label.visible = true
		facility_label.text = "Công trình: %s (%d/%d HP)" % [fac.display_name, fac.building_hp, fac.max_hp]
	else:
		facility_label.visible = false


func _populate_unit(u: BattleUnit, ctx: BattleContext, terrain: int, terrain_name: String, t_mod_str: String) -> void:
	if header_title_label != null:
		header_title_label.text = "Thông tin Đơn vị"
	var t_name: String = u.troop_def.display_name if u.troop_def != null else "Đơn vị #%d" % u.unit_id
	var fac_label: String = _faction_name(ctx, u.faction_id)
	if u.general_def != null:
		title_label.text = u.general_def.display_name
		subtitle_label.text = "%s · %s" % [t_name, fac_label]
		portrait_rect.texture = u.general_def.portrait
		portrait_rect.visible = u.general_def.portrait != null
	else:
		title_label.text = t_name
		subtitle_label.text = fac_label
		var tight_tex: Texture2D = extract_tight_unit_texture(u.troop_def, _tight_icon_cache)
		portrait_rect.texture = tight_tex
		portrait_rect.visible = tight_tex != null

	var need_exp: int = _get_need_exp(u, ctx)
	var fond_match: bool = (u.troop_def != null and u.troop_def.fond_terrain == terrain) or (u.general_def != null and u.general_def.fond_terrain == terrain)
	var fond_str: String = " · Sở trường (+15%)" if fond_match else ""
	level_label.text = "Cấp %d (EXP %d/%d) · %s%s%s" % [u.level, u.exp, need_exp, terrain_name, t_mod_str, fond_str]
	var embark_str: String = " | Vượt sông (-50% Công)" if u.is_embarked else ""
	hp_bar.visible = true
	hp_bar.max_value = maxf(1.0, float(u.total_max_hp))
	hp_bar.value = float(u.cur_hp)
	hp_label.text = "HP: %d/%d (%dx cờ)%s" % [u.cur_hp, u.total_max_hp, u.num_stacks, embark_str]

	var map_state: BattleMapState = ctx.map_state if ctx != null else null
	var reg: DataRegistry = ctx.registry if ctx != null else null
	var eff_atk: Vector2i = CombatResolver.calc_effective_attack_range(u, map_state, reg)
	var eff_def: int = CombatResolver.calc_effective_defense(u, map_state, reg)
	sword_icon.visible = true
	shield_icon.visible = true
	boots_icon.visible = true
	combat_label.text = "Công: %d–%d | Thủ: %d" % [eff_atk.x, eff_atk.y, eff_def]

	var min_r: int = u.troop_def.min_range if u.troop_def != null else 1
	var max_r: int = u.troop_def.max_range if u.troop_def != null else 1
	var vis: int = u.troop_def.vision_range if u.troop_def != null else 2
	mobility_label.text = "Đi: %d | Tầm: %d-%d | Nhìn: %d" % [u.current_mp, min_r, max_r, vis]
	var m_lv: int = u.combat_state.get_effective_morale()
	var m_pct: int = 100
	if reg != null and reg.morale_table != null:
		var m_row: MoraleLevelDef = reg.morale_table.get_level(m_lv)
		if m_row != null:
			m_pct = m_row.attack_rate
	morale_row.visible = true
	morale_icon.texture = MORALE_ICONS.get(m_lv, null) as Texture2D
	morale_icon.visible = morale_icon.texture != null
	morale_label.text = "Sĩ khí: %s (%d%% Công)" % [str(MORALE_NAMES.get(m_lv, "Ổn định")), m_pct]
	morale_label.add_theme_color_override("font_color", MORALE_COLORS.get(m_lv, Color(0.96, 0.93, 0.86, 1.0)) as Color)


func _populate_facility(fac: BattleMapState.FacilityInstance, info: Dictionary, ctx: BattleContext, terrain_name: String, t_mod_str: String) -> void:
	if header_title_label != null:
		header_title_label.text = "Thông tin Công trình"
	portrait_rect.visible = false
	var part_suffix: String = ""
	if fac.footprint_radius > 0 and info.has("hex"):
		part_suffix = " (Tâm thành)" if fac.is_center_hex(info["hex"] as Vector2i) else " (Ngoại vi)"
	title_label.text = fac.display_name + part_suffix
	subtitle_label.text = "%s · %s%s" % [str(fac.facility_type), terrain_name, t_mod_str]
	level_label.text = "Chủ sở hữu: %s" % _faction_name(ctx, fac.owner_faction_id)
	hp_bar.visible = fac.max_hp > 0
	if fac.max_hp > 0:
		hp_bar.max_value = float(fac.max_hp)
		hp_bar.value = float(fac.building_hp)
	hp_label.text = ("Độ bền thành: %d/%d" % [fac.building_hp, fac.max_hp]) if fac.max_hp > 0 else ""
	sword_icon.visible = false
	shield_icon.visible = true
	boots_icon.visible = false
	combat_label.text = "Giáp công trình: %d | Giảm ST: %d%%" % [fac.defense, fac.facility_red_pct]
	mobility_label.text = "Tầm nhìn: %d" % fac.vision_range
	morale_row.visible = false
	morale_icon.texture = null
	morale_label.text = ""


func _populate_terrain(info: Dictionary, terrain: int, terrain_name: String) -> void:
	var explored: bool = bool(info.get("explored", true))
	var td: Dictionary = get_terrain_details(terrain, str(info.get("landform_name", "")), explored)
	if header_title_label != null:
		header_title_label.text = "Thông tin Địa hình"
	var tile_icon: Texture2D = td.get("tile_icon", null) as Texture2D
	portrait_rect.texture = tile_icon
	portrait_rect.visible = tile_icon != null
	title_label.text = str(td.get("title", terrain_name))
	subtitle_label.text = str(td.get("subtitle", ""))
	level_label.text = str(td.get("defense_text", ""))
	hp_bar.visible = false
	hp_label.text = str(td.get("move_text", ""))
	sword_icon.visible = false
	shield_icon.visible = false
	boots_icon.visible = false
	combat_label.text = str(td.get("effect_text", ""))
	mobility_label.text = "Chưa có đơn vị hoặc công trình trên ô này"
	morale_row.visible = false
	morale_icon.texture = null
	morale_label.text = ""


func _get_need_exp(u: BattleUnit, ctx: BattleContext) -> int:
	if ctx != null and ctx.registry != null and ctx.registry.unit_level_table != null:
		var branch: int = u.troop_def.command_branch if u.troop_def != null else TroopDef.CommandBranch.INFANTRY
		var need: int = ctx.registry.unit_level_table.get_need_exp(u.level, branch)
		if need > 0:
			return need
	return 100


static func extract_tight_unit_texture(tr: TroopDef, cache: Dictionary) -> Texture2D:
	if tr == null or tr.sprite_frames == null:
		return null
	if cache.has(tr.troop_id):
		return cache[tr.troop_id] as Texture2D
	var anim_names: PackedStringArray = tr.sprite_frames.get_animation_names()
	if anim_names.is_empty():
		return null
	var anim: StringName = &"idle" if tr.sprite_frames.has_animation(&"idle") else StringName(anim_names[0])
	var raw_tex: Texture2D = tr.sprite_frames.get_frame_texture(anim, 0)
	var img: Image = raw_tex.get_image() if raw_tex != null else null
	var used: Rect2i = img.get_used_rect() if (img != null and not img.is_empty()) else Rect2i()
	if raw_tex == null or used.size.x <= 0 or used.size.y <= 0:
		cache[tr.troop_id] = raw_tex
		return raw_tex
	var tight: Rect2i = used.grow(4).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var out_tex: Texture2D = ImageTexture.create_from_image(img.get_region(tight))
	if raw_tex is AtlasTexture:
		var src_atlas := raw_tex as AtlasTexture
		var cropped := AtlasTexture.new()
		cropped.atlas = src_atlas.atlas
		cropped.region = Rect2(src_atlas.region.position + Vector2(tight.position), Vector2(tight.size))
		out_tex = cropped
	cache[tr.troop_id] = out_tex
	return out_tex
