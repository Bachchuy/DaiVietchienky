class_name CourtProfile
extends RefCounted
## Pure simulation helper for Triều Đình (Court) meta-profile, currency, buildings, and Danh Tướng roster.

const DEFAULT_COURT_LEVEL: int = 2
const DEFAULT_GOLD: int = 2100
const DEFAULT_MEDALS: int = 245
const DEFAULT_SELECTED_GENERAL_ID: int = 1008
const DEFAULT_OWNED_GENERAL_IDS: Array[int] = [1008]
const SLOT_UNLOCK_LEVELS: PackedInt32Array = [1, 1, 2, 3, 5, 7, 9, 11, 14, 15]

const BRANCH_NAMES: Array[String] = ["Bộ Binh", "Cung Nỏ", "Kỵ Binh", "Công Thành", "Thủy Quân"]


static func get_court_buildings_catalog() -> Array[Dictionary]:
	return [
		{
			"key": &"tac_phong",
			"name": "Tác Phòng",
			"subtitle": "Chế tác Khí giới",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/facility_mine.tres",
			"branch_icon_path": "",
			"pos_ratio": Vector2(0.18, 0.27),
			"default_level": 1,
			"desc": "Xưởng rèn binh khí và bảo giáp triều Trần. Nâng cấp giúp tăng sản lượng rèn đúc và mở khóa bảo vật cao cấp.",
		},
		{
			"key": &"doanh_trai",
			"name": "Doanh Trại",
			"subtitle": "Huấn luyện Bộ binh",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/camp_east_asian.tres",
			"branch_icon_path": "res://assets_clean/icons/token_infantry.svg",
			"pos_ratio": Vector2(0.14, 0.45),
			"default_level": 1,
			"desc": "Doanh trại cấm quân và hương binh. Bồi dưỡng chiến thuật Bộ binh và tăng quân số dự bị.",
		},
		{
			"key": &"thuy_trai",
			"name": "Thủy Trại",
			"subtitle": "Đóng Thuyền Chiến",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/dock_ship_1.tres",
			"branch_icon_path": "res://assets_clean/icons/token_naval.svg",
			"pos_ratio": Vector2(0.13, 0.67),
			"default_level": 1,
			"desc": "Bến thuyền chiến Mông Đồng và thủy quân Bạch Đằng. Tăng uy lực chiến thuyền và vượt sông.",
		},
		{
			"key": &"dien_vo_truong",
			"name": "Diễn Võ Trường",
			"subtitle": "Thao luyện Cung Nỏ",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/fort_tier_2.tres",
			"branch_icon_path": "res://assets_clean/icons/token_archer.svg",
			"pos_ratio": Vector2(0.58, 0.59),
			"default_level": 1,
			"desc": "Trường bắn nỏ liên châu và kíp hỏa tiễn. Củng cố hỏa lực tầm xa cho các đội cung thủ.",
		},
		{
			"key": &"chinh_dien",
			"name": "Chính Điện",
			"subtitle": "Trung tâm Triều Đình",
			"icon_path": "res://assets_clean/daiviet/props/dv_kinh_thien_hall.png",
			"branch_icon_path": "",
			"pos_ratio": Vector2(0.58, 0.34),
			"default_level": 2,
			"desc": "Điện Diên Hồng — trung tâm nghị sự quốc gia. Tăng cấp Chính Điện sẽ nâng cấp Triều Đình, mở thêm ô Danh tướng và giới hạn công trình.",
		},
		{
			"key": &"thai_mieu",
			"name": "Thái Miếu",
			"subtitle": "Tế lễ & Khí vận",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/city_tier_3.tres",
			"branch_icon_path": "",
			"pos_ratio": Vector2(0.58, 0.12),
			"default_level": 1,
			"desc": "Nơi thờ tự tiên đế và anh linh tướng sĩ. Gia tăng sĩ khí xuất trận và khí vận cho quân đội.",
		},
		{
			"key": &"tang_thu_cac",
			"name": "Tàng Thư Các",
			"subtitle": "Binh thư & Học thuật",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/facility_academy.tres",
			"branch_icon_path": "",
			"pos_ratio": Vector2(0.87, 0.25),
			"default_level": 1,
			"desc": "Kho lưu trữ Binh Thư Yếu Lược và chiến sử Đại Việt. Nghiên cứu mưu lược toàn phe.",
		},
		{
			"key": &"vo_truong",
			"name": "Võ Trường",
			"subtitle": "Kỵ binh & Tượng binh",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/city_tier_2.tres",
			"branch_icon_path": "res://assets_clean/icons/token_cavalry.svg",
			"pos_ratio": Vector2(0.88, 0.72),
			"default_level": 1,
			"desc": "Sân luyện kỵ binh trinh sát và thớt voi xung kích. Tăng sức đột kích và cơ động.",
		},
		{
			"key": &"doan_mon",
			"name": "Đoan Môn",
			"subtitle": "Vinh danh Khải hoàn",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/fort_tier_3.tres",
			"branch_icon_path": "",
			"pos_ratio": Vector2(0.58, 0.85),
			"default_level": 1,
			"desc": "Cổng thành Hoàng thành Thăng Long ghi công các chiến thắng lịch sử 3 sao.",
		},
		{
			"key": &"giang_vo_duong",
			"name": "Giảng Võ Đường",
			"subtitle": "Bồi dưỡng Danh tướng",
			"icon_path": "res://assets_placeholder/gc_rome/facilities/facility_market.tres",
			"branch_icon_path": "",
			"pos_ratio": Vector2(0.86, 0.48),
			"default_level": 1,
			"desc": "Học viện võ bị tuyển chọn hiền tài và luận công ban thưởng quân công.",
		},
	]


static func ensure_defaults(profile: Dictionary) -> Dictionary:
	var out: Dictionary = profile.duplicate(true) if profile != null else {}
	if not out.has("version"):
		out["version"] = BattleSaveManager.SAVE_VERSION
	out["court_level"] = maxi(1, int(out.get("court_level", DEFAULT_COURT_LEVEL)))
	if not out.has("gold"):
		out["gold"] = DEFAULT_GOLD
	else:
		out["gold"] = maxi(0, int(out.get("gold", DEFAULT_GOLD)))
	if not out.has("medals"):
		out["medals"] = DEFAULT_MEDALS
	else:
		out["medals"] = maxi(0, int(out.get("medals", DEFAULT_MEDALS)))

	var owned: Array[int] = []
	var raw_owned: Variant = out.get("owned_general_ids", null)
	if raw_owned is Array and not (raw_owned as Array).is_empty():
		for item: Variant in (raw_owned as Array):
			var gid: int = int(item)
			if gid > 0 and not owned.has(gid):
				owned.append(gid)
	if owned.is_empty():
		owned = DEFAULT_OWNED_GENERAL_IDS.duplicate()
	out["owned_general_ids"] = owned

	var sel_id: int = int(out.get("selected_general_id", 0))
	if sel_id <= 0 or not owned.has(sel_id):
		sel_id = owned[0]
	out["selected_general_id"] = sel_id

	var bld_in: Dictionary = out.get("court_buildings", {}) as Dictionary if out.get("court_buildings") is Dictionary else {}
	var bld_out: Dictionary = bld_in.duplicate(true)
	for entry: Dictionary in get_court_buildings_catalog():
		var k: String = str(entry.get("key", ""))
		if not k.is_empty() and not bld_out.has(k):
			bld_out[k] = int(entry.get("default_level", 1))
	out["court_buildings"] = bld_out
	return out


static func get_court_level(profile: Dictionary) -> int:
	return ensure_defaults(profile)["court_level"] as int


static func get_gold(profile: Dictionary) -> int:
	return ensure_defaults(profile)["gold"] as int


static func get_medals(profile: Dictionary) -> int:
	return ensure_defaults(profile)["medals"] as int


static func get_owned_general_ids(profile: Dictionary) -> Array[int]:
	var d: Dictionary = ensure_defaults(profile)
	var out: Array[int] = []
	for item: Variant in (d.get("owned_general_ids", []) as Array):
		out.append(int(item))
	return out


static func is_general_owned(profile: Dictionary, general_id: int) -> bool:
	return get_owned_general_ids(profile).has(general_id)


static func get_unlocked_slot_count(court_level: int) -> int:
	var lv: int = maxi(1, court_level)
	var count: int = 0
	for req_lv: int in SLOT_UNLOCK_LEVELS:
		if lv >= req_lv:
			count += 1
	return count


static func get_slot_descriptors(profile: Dictionary, reg: DataRegistry) -> Array[Dictionary]:
	var norm: Dictionary = ensure_defaults(profile)
	var court_lv: int = int(norm["court_level"])
	var owned: Array[int] = get_owned_general_ids(norm)
	var unlocked: int = get_unlocked_slot_count(court_lv)
	var vet_map: Dictionary = VeteranCorps.get_campaign_veterans(norm, &"tran_1258")

	var slots: Array[Dictionary] = []
	for i: int in range(SLOT_UNLOCK_LEVELS.size()):
		var req_lv: int = SLOT_UNLOCK_LEVELS[i]
		if i < unlocked and i < owned.size():
			var gid: int = owned[i]
			var gen: GeneralDef = reg.get_general(gid) if reg != null else null
			var vet: Dictionary = vet_map.get("gen_%d" % gid, {}) as Dictionary
			slots.append({
				"slot_index": i,
				"state": "owned",
				"unlock_level": req_lv,
				"general_id": gid,
				"general": gen,
				"veteran_level": maxi(1, int(vet.get("level", court_lv))),
				"veteran_exp": int(vet.get("exp", 0)),
			})
		elif i < unlocked:
			slots.append({
				"slot_index": i,
				"state": "empty",
				"unlock_level": req_lv,
				"general_id": 0,
				"general": null,
				"veteran_level": 0,
				"veteran_exp": 0,
			})
		else:
			slots.append({
				"slot_index": i,
				"state": "locked",
				"unlock_level": req_lv,
				"general_id": 0,
				"general": null,
				"veteran_level": 0,
				"veteran_exp": 0,
			})
	return slots


static func get_recruitable_generals(profile: Dictionary, reg: DataRegistry) -> Array[GeneralDef]:
	var out: Array[GeneralDef] = []
	if reg == null:
		return out
	var owned: Array[int] = get_owned_general_ids(profile)
	for g: GeneralDef in reg.generals:
		if g != null and g.faction_id == 1 and not owned.has(g.general_id):
			out.append(g)
	return out


static func get_recruit_cost(g: GeneralDef) -> Dictionary:
	var rarity: String = g.rarity if g != null else "green"
	match rarity:
		"red":
			return {"gold": 1500, "medals": 120}
		"orange":
			return {"gold": 1200, "medals": 80}
		"purple":
			return {"gold": 900, "medals": 40}
		"blue":
			return {"gold": 650, "medals": 0}
		_:
			return {"gold": 400, "medals": 0}


static func can_recruit_general(profile: Dictionary, g: GeneralDef) -> Dictionary:
	var norm: Dictionary = ensure_defaults(profile)
	var cost: Dictionary = get_recruit_cost(g)
	if g == null or g.general_id <= 0:
		return {"ok": false, "reason": "Danh tướng không hợp lệ.", "cost": cost}
	if g.faction_id != 1:
		return {"ok": false, "reason": "Chỉ có thể chiêu mộ Danh tướng Đại Việt.", "cost": cost}
	var owned: Array[int] = get_owned_general_ids(norm)
	if owned.has(g.general_id):
		return {"ok": false, "reason": "Danh tướng này đã gia nhập Triều Đình.", "cost": cost}
	var cap: int = get_unlocked_slot_count(int(norm["court_level"]))
	if owned.size() >= cap:
		return {"ok": false, "reason": "Đã đạt giới hạn ô Danh tướng (%d/%d). Cần nâng cấp Triều Đình." % [owned.size(), cap], "cost": cost}
	var cur_gold: int = int(norm["gold"])
	var cur_medals: int = int(norm["medals"])
	if cur_gold < int(cost["gold"]) or cur_medals < int(cost["medals"]):
		return {"ok": false, "reason": "Không đủ Tiền Đồng (%d) hoặc Huân Chương (%d)." % [int(cost["gold"]), int(cost["medals"])], "cost": cost}
	return {"ok": true, "reason": "", "cost": cost}


static func recruit_general(profile: Dictionary, g: GeneralDef) -> Dictionary:
	var check: Dictionary = can_recruit_general(profile, g)
	if not bool(check.get("ok", false)):
		return {
			"ok": false,
			"reason": str(check.get("reason", "")),
			"cost": check.get("cost", {}),
			"profile": ensure_defaults(profile),
		}
	var out: Dictionary = ensure_defaults(profile)
	var cost: Dictionary = check["cost"] as Dictionary
	out["gold"] = int(out["gold"]) - int(cost["gold"])
	out["medals"] = int(out["medals"]) - int(cost["medals"])
	var owned: Array[int] = get_owned_general_ids(out)
	owned.append(g.general_id)
	out["owned_general_ids"] = owned
	out["selected_general_id"] = g.general_id
	return {"ok": true, "reason": "", "cost": cost, "profile": out}


static func get_branch_grade(mult: float) -> String:
	if mult >= 1.24:
		return "S"
	if mult >= 1.14:
		return "A"
	if mult >= 1.07:
		return "B"
	if mult >= 0.99:
		return "C"
	return "D"


static func get_rarity_label(rarity: String) -> String:
	match rarity:
		"red":
			return "Tuyệt Thế (Đỏ)"
		"orange":
			return "Danh Tướng (Cam)"
		"purple":
			return "Kỳ Tài (Tím)"
		"blue":
			return "Tinh Nhuệ (Lam)"
		_:
			return "Chiến Tướng (Lục)"


static func get_rarity_color(rarity: String) -> Color:
	match rarity:
		"red":
			return Color(0.92, 0.28, 0.24, 1.0)
		"orange":
			return Color(0.95, 0.62, 0.22, 1.0)
		"purple":
			return Color(0.74, 0.44, 0.92, 1.0)
		"blue":
			return Color(0.35, 0.68, 0.96, 1.0)
		_:
			return Color(0.42, 0.78, 0.48, 1.0)


static func format_general_detail_text(g: GeneralDef, vet_entry: Dictionary = {}) -> String:
	if g == null:
		return ""
	var lines: PackedStringArray = [
		"Phẩm chất: %s%s" % [get_rarity_label(g.rarity), " · Chủ Soái" if g.is_commander_in_chief else ""],
		"Chỉ huy: +%d   |   Khí vận: %d   |   HP thưởng: +%d%%" % [g.command_stat, g.luck, g.general_hp_pct],
		"",
		"Thông thạo Binh chủng:",
		"• %s: %s (×%.2f)   |   %s: %s (×%.2f)" % [BRANCH_NAMES[0], get_branch_grade(g.infantry_mult), g.infantry_mult, BRANCH_NAMES[1], get_branch_grade(g.archer_mult), g.archer_mult],
		"• %s: %s (×%.2f)   |   %s: %s (×%.2f)" % [BRANCH_NAMES[2], get_branch_grade(g.cavalry_mult), g.cavalry_mult, BRANCH_NAMES[3], get_branch_grade(g.siege_mult), g.siege_mult],
		"• %s: %s (×%.2f)" % [BRANCH_NAMES[4], get_branch_grade(g.naval_mult), g.naval_mult],
		"",
		"Kỹ năng Chủ động: %s (Hồi %d lượt)" % [g.unique_skill_name if not g.unique_skill_name.is_empty() else str(g.unique_skill_id), g.skill_cooldown],
		"Hào quang Chỉ huy: Bán kính %d hex (+%d%% Công | +%d%% Kháng%s)" % [
			g.aura_radius_hex,
			g.aura_deepen_pct,
			g.aura_resist_pct,
			" | Chống sốc mất đồng minh" if g.aura_prevents_ally_death_shock else "",
		],
	]
	if not vet_entry.is_empty():
		lines.append("")
		lines.append("Quân đoàn Cựu binh: Cấp %d (%d EXP · %d trận sống sót)" % [
			int(vet_entry.get("level", 1)),
			int(vet_entry.get("exp", 0)),
			int(vet_entry.get("battles_survived", 0)),
		])
	if not g.source_ref.is_empty():
		lines.append("Tư liệu tham chiếu: %s" % g.source_ref)
	return "\n".join(lines)
