extends SceneTree
## Generates GDD v4.0 seed Custom Resources (.tres) and DataRegistry (P1-T1).

const PH := "res://assets_placeholder/gc_rome"


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--force"):
		push_warning("build_seed_data_tres.gd is legacy P1-T1 seed generator; data/*.tres is now Editor-First SSOT. Pass -- --force to overwrite.")
		quit(0)
		return
	for dir_path: String in [
		"res://data/defs/troops",
		"res://data/defs/generals",
		"res://data/defs/facilities",
		"res://data/defs/tactics",
		"res://data/defs/codex",
		"res://data/defs/tables",
		"res://data/defs/ai_archetypes",
		"res://data/stages/10101_binh_le_nguyen",
	]:
		DirAccess.make_dir_recursive_absolute(dir_path)

	var reg := DataRegistry.new()
	reg.strength_table = _build_strength_table()
	reg.morale_table = _build_morale_table()
	reg.unit_level_table = _build_unit_level_table()
	reg.ai_archetypes = _build_ai_archetypes()
	reg.troops = _build_troops()
	reg.generals = _build_generals()
	reg.facilities = _build_facilities()
	reg.tactics = _build_tactics()
	reg.codex_entries = _build_codex()
	reg.stages = _build_stages()

	_save(reg, "res://data/registry.tres")
	print("BUILD_SEED_DATA_OK")
	quit(0)


func _save(res: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		push_error("Failed to save %s (err=%d)" % [path, err])
		quit(1)


func _tex(rel: String) -> Texture2D:
	return ResourceLoader.load(PH + "/" + rel) as Texture2D


func _frames(slug: String) -> SpriteFrames:
	return ResourceLoader.load("%s/units/%s_frames.tres" % [PH, slug]) as SpriteFrames


func _sfx(rel: String) -> AudioStream:
	return ResourceLoader.load(PH + "/audio/" + rel) as AudioStream


func _build_strength_table() -> StrengthTableDef:
	var tbl := StrengthTableDef.new()
	var rows: Array[Array] = [
		[1, 24, 55], [25, 49, 70], [50, 74, 85], [75, 100, 100],
		[101, 124, 115], [125, 149, 130], [150, 174, 148], [175, 200, 165],
		[201, 224, 180], [225, 249, 195], [250, 274, 208], [275, 300, 220],
	]
	for r: Array in rows:
		var band := StrengthBandDef.new()
		band.min_pct = int(r[0])
		band.max_pct = int(r[1])
		band.strength_rate = int(r[2])
		tbl.bands.append(band)
	_save(tbl, "res://data/defs/tables/strength_table.tres")
	return tbl


func _build_morale_table() -> MoraleTableDef:
	var tbl := MoraleTableDef.new()
	var rows: Array[Array] = [
		[0, &"CHAOS", "Hỗn Loạn", 65, -25, -100, 0, true],
		[1, &"LOW", "Dao Động", 85, -10, -5, -1, false],
		[2, &"NORMAL", "Ổn Định", 100, 0, 0, 0, false],
		[3, &"HIGH", "Hưng Phấn", 115, 10, 15, 0, false],
	]
	for r: Array in rows:
		var m := MoraleLevelDef.new()
		m.level_code = int(r[0])
		m.code = r[1] as StringName
		m.display_name = str(r[2])
		m.attack_rate = int(r[3])
		m.morale_def_pct = int(r[4])
		m.morale_crit_mod = int(r[5])
		m.mp_mod = int(r[6])
		m.locks_all_actions = bool(r[7])
		tbl.levels.append(m)
	_save(tbl, "res://data/defs/tables/morale_table.tres")
	return tbl


func _build_unit_level_table() -> UnitLevelTableDef:
	var tbl := UnitLevelTableDef.new()
	var rows: Array[Array] = [
		[1, 0, 0, 0, 0, 0],
		[2, 2, 1, 4, 45, 50],
		[3, 4, 2, 8, 100, 110],
		[4, 6, 3, 12, 165, 180],
		[5, 8, 4, 16, 240, 260],
		[6, 10, 5, 20, 325, 350],
	]
	for r: Array in rows:
		var s := UnitLevelStepDef.new()
		s.level = int(r[0])
		s.add_attack = int(r[1])
		s.add_defense = int(r[2])
		s.add_hp = int(r[3])
		s.need_exp_standard = int(r[4])
		s.need_exp_heavy = int(r[5])
		tbl.steps.append(s)
	_save(tbl, "res://data/defs/tables/unit_level_table.tres")
	return tbl


func _build_ai_archetypes() -> Array[AIArchetypeDef]:
	var specs: Array[Array] = [
		["aggressive_cavalry", &"AggressiveCavalry", "Thiết Kỵ Đột Kích", 1.25, 1.10, 1.30, 0.75, 1.00],
		["aggressive_naval", &"AggressiveNaval", "Thủy quân Tấn công", 1.25, 1.15, 1.20, 0.80, 1.05],
		["balanced_tactical", &"BalancedTactical", "Cân bằng Chiến thuật", 1.00, 1.00, 1.00, 1.00, 1.00],
		["defensive_garrison", &"DefensiveGarrison", "Phòng thủ Cứ điểm", 0.85, 0.90, 0.75, 1.30, 1.25],
	]
	var out: Array[AIArchetypeDef] = []
	for sp: Array in specs:
		var a := AIArchetypeDef.new()
		a.archetype_id = sp[1] as StringName
		a.display_name = str(sp[2])
		a.aggression_mult = float(sp[3])
		a.capture_mult = float(sp[4])
		a.march_mult = float(sp[5])
		a.caution_mult = float(sp[6])
		a.protect_leader_mult = float(sp[7])
		_save(a, "res://data/defs/ai_archetypes/%s.tres" % str(sp[0]))
		out.append(a)
	return out


func _make_troop(d: Dictionary) -> TroopDef:
	var t := TroopDef.new()
	t.troop_id = int(d["id"])
	t.code = StringName(str(d["code"]))
	t.display_name = str(d["name"])
	t.domain = int(d["domain"]) as TroopDef.Domain
	t.command_branch = int(d["branch"]) as TroopDef.CommandBranch
	t.attack_mode = int(d["atk_mode"]) as TroopDef.AttackMode
	t.defense_mode = int(d["def_mode"]) as TroopDef.DefenseMode
	t.base_hp = int(d["hp"])
	t.min_attack = int(d["min_atk"])
	t.max_attack = int(d["max_atk"])
	t.base_def = int(d["def"])
	t.vs_city_army = int(d.get("vs_army", 0))
	t.vs_city_wall = int(d.get("vs_wall", 0))
	t.mobility = int(d["mp"])
	t.min_range = int(d.get("min_r", 1))
	t.max_range = int(d.get("max_r", 1))
	t.vision_range = int(d["vis"])
	t.fond_terrain = int(d.get("fond", -1))
	t.ignore_zoc = bool(d.get("ign_zoc", false))
	t.devoid_zoc = bool(d.get("dev_zoc", false))
	t.features = PackedStringArray(d.get("feat", []))
	t.cost_coin = int(d.get("coin", 120))
	t.cost_food = int(d.get("food", 60))
	t.meal_food = int(d.get("meal", 10))
	t.sprite_frames = _frames(str(d["frames"]))
	t.attack_sound = _sfx(str(d["atk_sfx"]))
	t.move_sound = _sfx(str(d["mv_sfx"]))
	_save(t, "res://data/defs/troops/%d_%s.tres" % [t.troop_id, str(d["code"])])
	return t


func _build_troops() -> Array[TroopDef]:
	var specs: Array[Dictionary] = [
		{"id": 40101, "code": "dai_viet_spear_infantry", "name": "Bộ Binh Trường Giáo", "domain": 0, "branch": 0, "atk_mode": 1, "def_mode": 2, "hp": 160, "min_atk": 30, "max_atk": 40, "def": 12, "mp": 6, "vis": 2, "fond": 1, "feat": ["anti_cavalry_brace"], "meal": 10, "frames": "infantry_spearman", "atk_sfx": "sfx_melee_spear_rand.tres", "mv_sfx": "sfx_infantry_move.wav"},
		{"id": 40102, "code": "dai_viet_crossbow", "name": "Cung Nỏ Thủy Lục", "domain": 0, "branch": 1, "atk_mode": 3, "def_mode": 1, "hp": 120, "min_atk": 28, "max_atk": 38, "def": 8, "mp": 6, "min_r": 2, "max_r": 2, "vis": 2, "fond": 2, "meal": 12, "frames": "archer_crossbow", "atk_sfx": "sfx_ranged_bow_rand.tres", "mv_sfx": "sfx_infantry_move.wav"},
		{"id": 40103, "code": "dai_viet_scout_cavalry", "name": "Khinh Kỵ Trinh Sát", "domain": 0, "branch": 2, "atk_mode": 2, "def_mode": 2, "hp": 145, "min_atk": 32, "max_atk": 42, "def": 10, "mp": 10, "vis": 3, "fond": 0, "meal": 20, "frames": "cavalry_light", "atk_sfx": "sfx_melee_spear_rand.tres", "mv_sfx": "sfx_cavalry_move.wav"},
		{"id": 40104, "code": "dai_viet_war_elephant", "name": "Tượng Binh Xung Kích", "domain": 0, "branch": 2, "atk_mode": 2, "def_mode": 4, "hp": 220, "min_atk": 42, "max_atk": 54, "def": 16, "vs_army": 15, "vs_wall": 20, "mp": 7, "vis": 3, "dev_zoc": true, "feat": ["elephant"], "meal": 30, "frames": "cavalry_elephant", "atk_sfx": "sfx_melee_sword_rand.tres", "mv_sfx": "sfx_cavalry_move.wav"},
		{"id": 40201, "code": "dai_viet_light_warboat", "name": "Mông Đồng Khinh Chu", "domain": 1, "branch": 4, "atk_mode": 5, "def_mode": 2, "hp": 165, "min_atk": 30, "max_atk": 40, "def": 11, "mp": 8, "vis": 3, "fond": 5, "meal": 15, "frames": "navy_light_boat", "atk_sfx": "sfx_ship_hit.wav", "mv_sfx": "sfx_naval_move.wav"},
		{"id": 40202, "code": "dai_viet_fire_boat", "name": "Thuyền Hỏa Công", "domain": 1, "branch": 4, "atk_mode": 6, "def_mode": 2, "hp": 140, "min_atk": 36, "max_atk": 48, "def": 9, "vs_wall": 20, "mp": 8, "vis": 3, "fond": 4, "feat": ["fire_attack"], "meal": 15, "frames": "navy_galley", "atk_sfx": "sfx_fire_burn.wav", "mv_sfx": "sfx_naval_move.wav"},
		{"id": 40502, "code": "dai_viet_river_ambush", "name": "Quân Phục Kích Bờ Sông", "domain": 2, "branch": 0, "atk_mode": 1, "def_mode": 2, "hp": 170, "min_atk": 34, "max_atk": 44, "def": 13, "mp": 7, "vis": 2, "fond": 1, "ign_zoc": true, "feat": ["ambush_forest"], "meal": 10, "frames": "infantry_swordsman", "atk_sfx": "sfx_melee_sword_rand.tres", "mv_sfx": "sfx_infantry_move.wav"},
		{"id": 40601, "code": "siege_trebuchet", "name": "Hồi Hồi Pháo / Máy Bắn Đá", "domain": 0, "branch": 3, "atk_mode": 4, "def_mode": 5, "hp": 130, "min_atk": 35, "max_atk": 46, "def": 9, "vs_wall": 30, "mp": 4, "min_r": 2, "max_r": 3, "vis": 2, "meal": 20, "frames": "siege_catapult", "atk_sfx": "sfx_siege_fire.wav", "mv_sfx": "sfx_infantry_move.wav"},
		{"id": 40901, "code": "dai_nguyen_heavy_warship", "name": "Chiến Thuyền Đại Nguyên", "domain": 1, "branch": 4, "atk_mode": 5, "def_mode": 3, "hp": 185, "min_atk": 32, "max_atk": 42, "def": 14, "vs_wall": 10, "mp": 6, "vis": 3, "fond": 5, "meal": 15, "frames": "navy_galley", "atk_sfx": "sfx_ship_hit.wav", "mv_sfx": "sfx_naval_move.wav"},
		{"id": 40902, "code": "dai_nguyen_flagship", "name": "Lâu Thuyền Soái Hạm", "domain": 1, "branch": 4, "atk_mode": 5, "def_mode": 5, "hp": 240, "min_atk": 38, "max_atk": 50, "def": 18, "vs_wall": 15, "mp": 5, "vis": 3, "fond": 5, "meal": 20, "frames": "navy_heavy_ship", "atk_sfx": "sfx_ship_hit.wav", "mv_sfx": "sfx_naval_move.wav"},
		{"id": 40903, "code": "dai_nguyen_heavy_cavalry", "name": "Thiết Kỵ Đại Nguyên", "domain": 0, "branch": 2, "atk_mode": 2, "def_mode": 3, "hp": 175, "min_atk": 34, "max_atk": 45, "def": 14, "mp": 9, "vis": 3, "fond": 0, "meal": 20, "frames": "cavalry_heavy", "atk_sfx": "sfx_melee_spear_rand.tres", "mv_sfx": "sfx_cavalry_move.wav"},
		{"id": 40904, "code": "dai_nguyen_horse_archer", "name": "Cung Kỵ Thảo Nguyên", "domain": 0, "branch": 2, "atk_mode": 3, "def_mode": 2, "hp": 140, "min_atk": 29, "max_atk": 39, "def": 10, "mp": 9, "min_r": 1, "max_r": 2, "vis": 3, "fond": 0, "meal": 20, "frames": "cavalry_archer", "atk_sfx": "sfx_ranged_bow_rand.tres", "mv_sfx": "sfx_cavalry_move.wav"},
	]
	var out: Array[TroopDef] = []
	for sp: Dictionary in specs:
		out.append(_make_troop(sp))
	return out


func _build_generals() -> Array[GeneralDef]:
	var specs: Array[Array] = [
		[1008, &"tran_thai_tong", "Vua Trần Thái Tông", 1, "red", true, "historical_claim", "[S12]", 25, 75, 10, 0, 1.25, 1.08, 1.15, 1.00, 1.08, 2, 10, 5, true, &"ho_gia_than_chinh", "Ngự Giá Thân Chinh", "portrait_01.webp"],
		[1009, &"le_phu_tran", "Tướng Quân Lê Phụ Trần", 1, "orange", false, "historical_claim", "[S12]", 24, 70, 5, 1, 1.08, 1.00, 1.25, 0.90, 1.00, 1, 5, 5, false, &"ho_tong_dot_vay", "Hộ Tống Đột Vây", "portrait_03.webp"],
		[1001, &"tran_quoc_tuan", "Hưng Đạo Vương Trần Quốc Tuấn", 1, "red", true, "historical_claim", "[S12][S13]", 28, 80, 10, 1, 1.15, 1.08, 1.08, 1.00, 1.25, 2, 10, 5, true, &"hich_tuong_si_aura", "Đại Phá Bạch Đằng", "portrait_04.webp"],
		[9004, &"ngot_luong_hop_thai", "Đại Tướng Ngột Lương Hợp Thai", 2, "red", true, "historical_claim", "[S12]", 27, 75, 10, 0, 1.08, 1.08, 1.25, 1.08, 0.90, 2, 10, 5, true, &"thiet_ky_vu_hoi", "Thiết Kỵ Vu Hồi", "portrait_02.webp"],
		[9005, &"a_truat", "Tướng Tiên Phong A Truật", 2, "orange", false, "historical_claim", "[S12]", 23, 65, 5, 0, 1.00, 1.08, 1.15, 0.90, 0.90, 1, 5, 0, false, &"tien_phong_xung_kich", "Tiên Phong Xung Kích", "portrait_08.webp"],
		[9001, &"o_ma_nhi", "Đô Nguyên Soái Ô Mã Nhi", 2, "orange", true, "historical_claim", "[S12][S13]", 26, 70, 10, 5, 1.08, 1.00, 1.15, 1.00, 1.25, 2, 8, 5, true, &"thuy_chien_tong_luc", "Thúc Thuyền Xung Trận", "portrait_05.webp"],
	]
	var out: Array[GeneralDef] = []
	for s: Array in specs:
		var g := GeneralDef.new()
		g.general_id = int(s[0]); g.code = s[1] as StringName; g.display_name = str(s[2])
		g.faction_id = int(s[3]); g.rarity = str(s[4]); g.is_commander_in_chief = bool(s[5])
		g.modeling_type = str(s[6]); g.source_ref = str(s[7]); g.command_stat = int(s[8])
		g.luck = int(s[9]); g.general_hp_pct = int(s[10]); g.fond_terrain = int(s[11])
		g.infantry_mult = float(s[12]); g.archer_mult = float(s[13]); g.cavalry_mult = float(s[14])
		g.siege_mult = float(s[15]); g.naval_mult = float(s[16]); g.aura_radius_hex = int(s[17])
		g.aura_deepen_pct = int(s[18]); g.aura_resist_pct = int(s[19]); g.aura_prevents_ally_death_shock = bool(s[20])
		g.unique_skill_id = s[21] as StringName; g.unique_skill_name = str(s[22])
		g.portrait = _tex("portraits/" + str(s[23]))
		_save(g, "res://data/defs/generals/%d_%s.tres" % [g.general_id, str(g.code)])
		out.append(g)
	return out


func _build_facilities() -> Array[FacilityDef]:
	var specs: Array[Array] = [
		["city", &"City", "Thành Trì", true, true, false, 300, 22, 10, 18, 25, 3, 25, 10, 0, 0, "city_tier_1.tres"],
		["fort", &"Fort", "Đồn Lũy", true, true, false, 220, 25, 15, 14, 20, 3, 10, 0, 0, 0, "fort_tier_1.tres"],
		["camp", &"Camp", "Doanh Trại", true, true, false, 150, 12, 5, 10, 10, 2, 0, 5, 0, 0, "camp_east_asian.tres"],
		["dock", &"Dock", "Thủy Trại / Bến", true, true, true, 160, 14, 5, 10, 10, 2, 10, 5, 0, 0, "dock_ship_1.tres"],
		["farm", &"Farm", "Ruộng Quân Điền", false, true, false, 0, 0, 0, 0, 0, 1, 0, 35, 0, 0, "facility_farm.tres"],
		["market", &"Market", "Chợ Bến Sông", false, true, false, 0, 0, 0, 0, 0, 1, 35, 0, 0, 0, "facility_market.tres"],
		["mine", &"Mine", "Xưởng Rèn Vũ Khí", false, true, false, 0, 0, 0, 0, 0, 1, 20, 0, 10, 0, "facility_mine.tres"],
		["temple", &"Temple", "Đền Quân Kỳ", false, true, false, 0, 0, 0, 0, 0, 1, 0, 0, 0, 2, "facility_academy.tres"],
		["granary", &"Granary", "Kho Lương", false, true, false, 0, 0, 0, 0, 0, 1, 0, 20, 0, 0, "facility_farm.tres"],
		["academy", &"Academy", "Giảng Võ Đường", false, true, false, 0, 0, 0, 0, 0, 1, 0, 0, 20, 0, "facility_academy.tres"],
	]
	var out: Array[FacilityDef] = []
	for s: Array in specs:
		var f := FacilityDef.new()
		f.facility_type = s[1] as StringName; f.display_name = str(s[2]); f.is_military = bool(s[3])
		f.capturable_by_land = bool(s[4]); f.capturable_by_naval = bool(s[5]); f.max_hp = int(s[6])
		f.defense = int(s[7]); f.facility_red_pct = int(s[8]); f.army_recovery = int(s[9])
		f.city_recovery = int(s[10]); f.vision_range = int(s[11]); f.coin_income = int(s[12])
		f.food_income = int(s[13]); f.tech_income = int(s[14]); f.mana_income = int(s[15])
		f.icon_texture = _tex("facilities/" + str(s[16]))
		_save(f, "res://data/defs/facilities/%s.tres" % str(s[0]))
		out.append(f)
	return out


func _build_tactics() -> Array[TacticDef]:
	var t := TacticDef.new()
	t.tactic_id = 10001
	t.code = &"hich_tuong_si"
	t.display_name = "Hịch Tướng Sĩ"
	t.description = "Tăng +1 bậc Sĩ khí cho toàn quân Đại Việt trong lượt."
	t.mana_cost = 2
	t.cooldown_rounds = 3
	t.morale_delta = 1
	t.atk_bonus_pct = 10
	t.icon_texture = _tex("ui/tactic_01.tres")
	t.cast_sound = _sfx("sfx_horn.wav")
	_save(t, "res://data/defs/tactics/10001_hich_tuong_si.tres")
	var out: Array[TacticDef] = []
	out.append(t)
	return out


func _build_codex() -> Array[CodexEntryDef]:
	var specs: Array[Array] = [
		["binh_le_nguyen_1258", "Trận Bình Lệ Nguyên 1258", "Tran_Nguyen", "1258", "A", "historical_claim", "Vua Trần Thái Tông và Lê Phụ Trần dùng tượng binh chặn đứng mũi thiết kỵ Ngột Lương Hợp Thai trước khi rút chiến lược về Phù Lỗ.", "[S12]"],
		["bach_dang_938", "Chiến Thắng Bạch Đằng 938", "Ngo_Quyen", "938", "A", "historical_claim", "Ngô Quyền đóng cọc gỗ đầu bịt sắt dưới lòng sông Bạch Đằng, lợi dụng thủy triều đánh tan quân Nam Hán.", "[S6][S12]"],
		["bach_dang_981", "Trận Bạch Đằng 981", "Tien_Le", "981", "A", "historical_claim", "Lê Hoàn chỉ huy quân Đại Cồ Việt đánh bại thủy binh nhà Tống trên cửa sông Bạch Đằng.", "[S7][S12]"],
		["bach_dang_1288", "Đại Chiến Bạch Đằng 1288", "Tran_Nguyen", "1288", "A", "historical_claim", "Trần Quốc Tuấn bày trận địa cọc ngầm đón thủy triều rút, bắt sống Ô Mã Nhi và Phàn Tiếp.", "[S12][S13][S15]"],
	]
	var out: Array[CodexEntryDef] = []
	for s: Array in specs:
		var c := CodexEntryDef.new()
		c.entry_id = StringName(str(s[0]))
		c.title = str(s[1])
		c.historical_era = str(s[2])
		c.year_label = str(s[3])
		c.evidence_grade = str(s[4])
		c.modeling_type = str(s[5])
		c.summary = str(s[6])
		c.source_refs = PackedStringArray([str(s[7])])
		c.portrait = _tex("portraits/portrait_01.webp")
		_save(c, "res://data/defs/codex/%s.tres" % str(s[0]))
		out.append(c)
	return out


func _build_stages() -> Array[StageDef]:
	var st := StageDef.new()
	st.stage_id = 10101; st.campaign_id = &"tran_1258"; st.campaign_name = "Kháng Nguyên Lần I (1258)"
	st.stage_order = 1; st.theater = "land"; st.code = &"binh_le_nguyen_1258"
	st.stage_name = "Trận Bình Lệ Nguyên 1258"; st.historical_era = "Tran_Nguyen"; st.modeling_type = "fixture"
	st.briefing_summary = "Giữ Đồn Bình Lệ (2,5), chặn mũi thiết kỵ Ngột Lương Hợp Thai trước khi phục binh sườn rừng xuất kích ở Vòng 4."
	st.map_width = 12; st.map_height = 10; st.default_terrain = 0
	st.max_rounds = 10; st.enable_economy = false; st.enable_fog = true
	st.player_faction_id = 1; st.ai_difficulty = "normal"

	var f1 := StageFactionDef.new()
	f1.faction_id = 1; f1.display_name = "Đại Việt"; f1.is_player = true
	var f2 := StageFactionDef.new()
	f2.faction_id = 2; f2.display_name = "Quân Mông Cổ"; f2.is_player = false; f2.ai_archetype_id = &"AggressiveCavalry"
	st.factions.append(f1); st.factions.append(f2)

	for cell: Array in [
		[3, 2, 1], [3, 3, 2], [4, 2, 1], [5, 2, 1], [5, 3, 1], [6, 2, 2],
		[6, 3, 1], [2, 7, 1], [2, 8, 2], [4, 7, 1], [5, 7, 2], [6, 6, 1], [6, 7, 1],
	]:
		var ov := TerrainOverrideDef.new()
		ov.hex_odd_r = Vector2i(int(cell[0]), int(cell[1])); ov.terrain_type = int(cell[2])
		st.terrain_overrides.append(ov)

	for fac_raw: Array in [
		[&"fort_binh_le", &"Fort", "Đồn Bình Lệ", 1, Vector2i(2, 5), 220, true],
		[&"camp_bach_hac", &"Camp", "Trại Bạch Hạc", 1, Vector2i(3, 7), 150, false],
		[&"camp_mong_co", &"Camp", "Tiền Đồn Mông Cổ", 2, Vector2i(9, 4), 150, false],
	]:
		var sf := StageFacilityDef.new()
		sf.facility_instance_id = fac_raw[0] as StringName; sf.facility_type = fac_raw[1] as StringName
		sf.display_name = str(fac_raw[2]); sf.owner_faction_id = int(fac_raw[3])
		sf.hex_odd_r = fac_raw[4] as Vector2i; sf.initial_hp = int(fac_raw[5]); sf.is_objective = bool(fac_raw[6])
		st.facilities.append(sf)

	var area_forest := NamedAreaDef.new()
	area_forest.area_id = &"area_rung_binh_le"; area_forest.display_name = "Sườn Rừng Bình Lệ"
	area_forest.cells_odd_r.append_array([Vector2i(5, 2), Vector2i(5, 3), Vector2i(6, 2), Vector2i(6, 3)])
	var area_fort := NamedAreaDef.new()
	area_fort.area_id = &"fort_binh_le"; area_fort.display_name = "Đồn Bình Lệ"
	area_fort.cells_odd_r.append(Vector2i(2, 5))
	st.named_areas.append(area_forest); st.named_areas.append(area_fort)

	var units_raw: Array[Array] = [
		[101, 1, 40101, 1008, 2, 5, 3, 1], [102, 1, 40104, 1009, 3, 4, 3, 1],
		[103, 1, 40101, 0, 3, 6, 3, 1], [104, 1, 40102, 0, 2, 6, 3, 1], [105, 1, 40103, 0, 4, 5, 3, 1],
		[201, 2, 40903, 9004, 9, 4, 3, -1], [202, 2, 40904, 9005, 8, 5, 3, -1],
		[203, 2, 40903, 0, 8, 3, 3, -1], [204, 2, 40903, 0, 9, 5, 3, -1],
		[205, 2, 40904, 0, 8, 6, 3, -1], [206, 2, 40904, 0, 10, 4, 2, -1], [207, 2, 40601, 0, 10, 5, 2, -1],
	]
	for u: Array in units_raw:
		var p := UnitPlacementDef.new()
		p.unit_id = int(u[0]); p.faction_id = int(u[1]); p.troop_id = int(u[2]); p.general_id = int(u[3])
		p.hex_odd_r = Vector2i(int(u[4]), int(u[5])); p.num_stacks = int(u[6]); p.facing_dir = int(u[7])
		st.placements.append(p)

	var v1 := StageConditionDef.new()
	v1.condition_type = &"defeat_general_and_hold"; v1.target_id = &"9004"; v1.description = "Hạ Ngột Lương Hợp Thai khi giữ Đồn Bình Lệ"
	var v2 := StageConditionDef.new()
	v2.condition_type = &"hold_and_kill_ratio"; v2.target_id = &"fort_binh_le"; v2.threshold = 75; v2.description = "Giữ Đồn Bình Lệ hết Vòng 10 và diệt >= 75% địch"
	st.victory_conditions.append(v1); st.victory_conditions.append(v2)

	var d1 := StageConditionDef.new()
	d1.condition_type = &"lose_facility"; d1.target_id = &"fort_binh_le"; d1.description = "Mất Đồn Bình Lệ (2,5)"
	var d2 := StageConditionDef.new()
	d2.condition_type = &"general_defeated"; d2.target_id = &"1008"; d2.description = "Vua Trần Thái Tông trọng thương"
	st.defeat_conditions.append(d1); st.defeat_conditions.append(d2)

	for sc: Array in [[&"star_1", 1, "Thắng trận"], [&"star_2", 8, "Thắng <= 8 vòng"], [&"star_3", 20, "Tổn thất HP <= 20%"]]:
		var scond := StageConditionDef.new()
		scond.condition_type = sc[0] as StringName; scond.threshold = int(sc[1]); scond.description = str(sc[2])
		st.star_conditions.append(scond)

	var evt := ScenarioEventDef.new()
	evt.event_id = &"evt_10101_forest_ambush"; evt.trigger_round = 4; evt.trigger_phase = &"RoundStart"
	evt.actions = [
		{"type": "CameraFocus", "hex": Vector2i(5, 2), "duration": 1.0},
		{"type": "PlayDialogue", "dialogue_id": "talk_phuc_binh"},
		{"type": "ApplyAreaEffect", "area_id": "area_rung_binh_le", "faction": 2, "morale_delta": -1},
		{"type": "SpawnReinforcements", "policy": "find_nearest_free_hex", "unit_id": 106, "troop_id": 40502, "faction": 1, "hex": Vector2i(5, 2)},
	]
	st.scripted_events.append(evt)

	for dl: Array in [
		[&"talk_khai_tran", 1008, "Vua Trần Thái Tông", "Thiết kỵ giặc tuy mạnh, nhưng rừng đồi Bình Lệ chính là nơi chặn bước chúng!"],
		[&"talk_phuc_binh", 1009, "Lê Phụ Trần", "Phục binh sườn rừng xuất kích! Đánh thẳng vào sườn kỵ binh Mông Cổ!"],
		[&"talk_dich_hoang", 9004, "Ngột Lương Hợp Thai", "Cẩn thận mai phục trong rừng! Chấn chỉnh đội hình kỵ binh!"],
	]:
		var line := DialogueLineDef.new()
		line.dialogue_id = dl[0] as StringName; line.speaker_general_id = int(dl[1]); line.speaker_name = str(dl[2]); line.text = str(dl[3])
		st.dialogues.append(line)

	_save(st, "res://data/stages/10101_binh_le_nguyen/stage_10101.tres")
	var out: Array[StageDef] = []
	out.append(st)
	return out
