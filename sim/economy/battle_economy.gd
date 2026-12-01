class_name BattleEconomy
extends RefCounted
## Battlefield Economy Engine: City Levels, 5 EasyTech Districts + 10 Sub-Buildings, Coin/Food/Tech, Recruit & Replenish.

const MAX_CITY_LEVEL: int = 5
const MAX_DISTRICT_LEVEL: int = 3
const DISTRICT_COUNT: int = 5
const TRADE_BUY_COIN_COST: int = 60
const TRADE_BUY_FOOD_GAIN: int = 100
const TRADE_SELL_FOOD_COST: int = 100
const TRADE_SELL_COIN_GAIN: int = 50
const REPAIR_COIN_COST: int = 30
const REPAIR_TECH_COST: int = 5
const REPAIR_HP_GAIN: int = 60

const DISTRICTS: Array[Dictionary] = [
	{
		"id": &"commercial",
		"name": "Khu Thương Nghiệp",
		"desc": "Mở mang phố thị, tăng nguồn thu Vàng cho thành trì.",
		"bonus_text": "🪙 Vàng +%d/lượt   |   🏰 Hồi thành +%d%%",
		"coin_cost": 80, "tech_cost": 8,
		"coin_per_lvl": 12, "food_per_lvl": 0, "tech_per_lvl": 0,
		"subs": [
			{"id": &"library", "name": "Thư Viện / Giảng Võ", "desc": "Tăng +50% sản lượng Kỹ nghệ của thành.", "coin_cost": 80, "tech_cost": 10},
			{"id": &"mint", "name": "Tiền Trang / Xưởng Đúc", "desc": "Tăng +25% sản lượng Vàng của thành.", "coin_cost": 80, "tech_cost": 10},
		],
	},
	{
		"id": &"industrial",
		"name": "Khu Công Xưởng",
		"desc": "Đúc binh khí, khai thác công nghệ & rèn luyện quân.",
		"bonus_text": "⚙ Kỹ nghệ +%d/lượt   |   🏰 Hồi thành +%d%%",
		"coin_cost": 80, "tech_cost": 8,
		"coin_per_lvl": 0, "food_per_lvl": 0, "tech_per_lvl": 8,
		"subs": [
			{"id": &"quarry", "name": "Xưởng Rèn / Mỏ Đá", "desc": "Tăng +40% sản lượng Kỹ nghệ của thành.", "coin_cost": 80, "tech_cost": 10},
			{"id": &"arena", "name": "Thao Trường", "desc": "Quân đồn trú trong thành nhận +10 EXP mỗi lượt.", "coin_cost": 90, "tech_cost": 10},
		],
	},
	{
		"id": &"military_camp",
		"name": "Khu Quân Doanh",
		"desc": "Chiêu mộ bộ binh và giảm chi phí tuyển quân tại thành.",
		"bonus_text": "⚔ Giảm 10% giá tuyển Bộ binh   |   🏰 Hồi thành +%d%%",
		"coin_cost": 80, "tech_cost": 8,
		"coin_per_lvl": 0, "food_per_lvl": 0, "tech_per_lvl": 0,
		"subs": [
			{"id": &"stables", "name": "Trại Kỵ / Tượng Binh", "desc": "Cường hóa Kỵ & Tượng binh tuyển tại đây (+15% HP, -15% giá).", "coin_cost": 90, "tech_cost": 10},
			{"id": &"archery_range", "name": "Trường Bắn Nỏ", "desc": "Cường hóa Cung Nỏ tuyển tại đây (+15% HP, -15% giá).", "coin_cost": 90, "tech_cost": 10},
		],
	},
	{
		"id": &"residential",
		"name": "Khu Dân Cư & Điền Trang",
		"desc": "Khai khẩn quân điền, tăng lượng Lương thực dự trữ.",
		"bonus_text": "🌾 Lương +%d/lượt   |   🏰 Hồi thành +%d%%",
		"coin_cost": 80, "tech_cost": 8,
		"coin_per_lvl": 0, "food_per_lvl": 40, "tech_per_lvl": 0,
		"subs": [
			{"id": &"tax_hall", "name": "Thuế Quán", "desc": "Tăng bậc thuế, cộng thêm +20 Vàng mỗi lượt.", "coin_cost": 80, "tech_cost": 10},
			{"id": &"granary", "name": "Kho Lương Điền", "desc": "Tăng +50% sản lượng Lương thực của thành.", "coin_cost": 80, "tech_cost": 10},
		],
	},
	{
		"id": &"defense_area",
		"name": "Khu Phòng Thủ",
		"desc": "Củng cố tường lũy và tăng sức đánh cho quân giữ thành.",
		"bonus_text": "⚔ Công đồn trú +%d%%   |   🏰 Hồi thành +%d%%",
		"coin_cost": 60, "tech_cost": 8,
		"coin_per_lvl": 0, "food_per_lvl": 0, "tech_per_lvl": 0,
		"subs": [
			{"id": &"citadel", "name": "Nội Thành / Vọng Lâu", "desc": "Giảm 10% sát thương địch đánh vào thành & quân giữ thành.", "coin_cost": 90, "tech_cost": 12},
			{"id": &"temple", "name": "Đền Miếu", "desc": "Quân đồn trú hồi thêm +5% HP mỗi lượt.", "coin_cost": 80, "tech_cost": 10},
		],
	},
]


static func _slot(fac: BattleMapState.FacilityInstance, idx: int) -> Dictionary:
	if fac == null or idx < 0 or idx >= fac.building_slots.size():
		return {"lvl": 0, "s0": false, "s1": false}
	return fac.building_slots[idx]


static func get_city_bonuses(fac: BattleMapState.FacilityInstance) -> Dictionary:
	var total_lvl: int = 0
	for i: int in range(DISTRICT_COUNT):
		total_lvl += int(_slot(fac, i).get("lvl", 0))
	var s_ind: Dictionary = _slot(fac, 1)
	var s_mil: Dictionary = _slot(fac, 2)
	var s_def: Dictionary = _slot(fac, 4)
	return {
		"city_recover_pct": total_lvl * 4,
		"army_recover_bonus_pct": 5 if bool(s_def.get("s1", false)) else 0,
		"garrison_atk_pct": int(s_def.get("lvl", 0)) * 5,
		"wonder_red_pct": 10 if bool(s_def.get("s0", false)) else 0,
		"garrison_exp_bonus": 10 if bool(s_ind.get("s1", false)) else 0,
		"inf_discount_pct": mini(30, int(s_mil.get("lvl", 0)) * 10),
		"stables_ready": bool(s_mil.get("s0", false)),
		"archery_ready": bool(s_mil.get("s1", false)),
	}


static func calc_facility_income(ctx: BattleContext, fac: BattleMapState.FacilityInstance) -> Dictionary:
	var inc: Dictionary = {"coin": 0, "food": 0, "tech": 0, "mana": 0}
	if ctx == null or ctx.registry == null or fac == null:
		return inc
	var def: FacilityDef = ctx.registry.get_facility(fac.facility_type)
	var base_coin: int = 0
	var base_food: int = 0
	var base_tech: int = 0
	var base_mana: int = 0
	if def != null:
		base_coin = (maxi(15, def.coin_income) + maxi(0, fac.city_level - 1) * 15) if fac.is_military else def.coin_income
		base_food = def.food_income
		base_tech = def.tech_income
		base_mana = def.mana_income

	for i: int in range(DISTRICT_COUNT):
		var sl: Dictionary = _slot(fac, i)
		var lvl: int = int(sl.get("lvl", 0))
		if lvl <= 0:
			continue
		var d: Dictionary = DISTRICTS[i]
		base_coin += int(d["coin_per_lvl"]) * lvl
		base_food += int(d["food_per_lvl"]) * lvl
		base_tech += int(d["tech_per_lvl"]) * lvl

	if bool(_slot(fac, 3).get("s0", false)):
		base_coin += 20 # Tax hall

	var coin_mult: float = 1.25 if bool(_slot(fac, 0).get("s1", false)) else 1.0 # Mint +25%
	var food_mult: float = 1.50 if bool(_slot(fac, 3).get("s1", false)) else 1.0 # Granary +50%
	var tech_pct: int = 0
	if bool(_slot(fac, 0).get("s0", false)):
		tech_pct += 50 # Library +50%
	if bool(_slot(fac, 1).get("s0", false)):
		tech_pct += 40 # Quarry +40%

	inc["coin"] = roundi(float(base_coin) * coin_mult)
	inc["food"] = roundi(float(base_food) * food_mult)
	inc["tech"] = roundi(float(base_tech) * (1.0 + float(tech_pct) / 100.0))
	inc["mana"] = base_mana
	return inc


static func calc_faction_income(ctx: BattleContext, faction_id: int) -> Dictionary:
	var income: Dictionary = {"coin": 0, "food": 0, "tech": 0, "mana": 0}
	if ctx == null or ctx.registry == null:
		return income
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.owner_faction_id != faction_id:
			continue
		var fi: Dictionary = calc_facility_income(ctx, fac)
		income["coin"] = int(income["coin"]) + int(fi["coin"])
		income["food"] = int(income["food"]) + int(fi["food"])
		income["tech"] = int(income["tech"]) + int(fi["tech"])
		income["mana"] = int(income["mana"]) + int(fi["mana"])
	return income


static func calc_total_meal_food(ctx: BattleContext, faction_id: int) -> int:
	if ctx == null:
		return 0
	var total: int = 0
	for u: BattleUnit in ctx.get_faction_units(faction_id, true):
		if u.troop_def != null and u.troop_def.meal_food > 0:
			total += u.troop_def.meal_food * maxi(1, u.num_stacks)
	return total


static func apply_turn_economy(ctx: BattleContext, faction_id: int) -> Dictionary:
	if ctx == null or not ctx.enable_economy or not ctx.factions.has(faction_id):
		return {}
	var f_data: Dictionary = ctx.factions[faction_id] as Dictionary
	var inc: Dictionary = calc_faction_income(ctx, faction_id)
	var meal_food: int = calc_total_meal_food(ctx, faction_id)
	f_data["coin"] = int(f_data.get("coin", 0)) + int(inc["coin"])
	f_data["food"] = int(f_data.get("food", 0)) + int(inc["food"]) - meal_food
	f_data["tech"] = int(f_data.get("tech", 0)) + int(inc["tech"])
	f_data["mana"] = int(f_data.get("mana", 0)) + int(inc["mana"])

	var starving: bool = int(f_data["food"]) < 0
	if starving:
		for u: BattleUnit in ctx.get_faction_units(faction_id, true):
			if u.combat_state.morale > UnitCombatState.MoraleLevel.LOW:
				u.combat_state.morale = maxi(UnitCombatState.MoraleLevel.LOW, u.combat_state.morale - 1)
	return {
		"faction_id": faction_id, "income": inc, "meal_food": meal_food,
		"coin": int(f_data["coin"]), "food": int(f_data["food"]), "tech": int(f_data["tech"]),
		"starving": starving,
	}


static func calc_city_upgrade_cost(fac: BattleMapState.FacilityInstance) -> Dictionary:
	if fac == null:
		return {"coin": 0, "tech": 0}
	return {"coin": 100 * fac.city_level, "tech": 0 if fac.city_level < 2 else 15 * (fac.city_level - 1)}


static func calc_district_cost(district_idx: int, current_lvl: int) -> Dictionary:
	var d: Dictionary = DISTRICTS[clampi(district_idx, 0, DISTRICT_COUNT - 1)]
	var mult: int = maxi(1, current_lvl + 1)
	return {"coin": int(d["coin_cost"]) * mult, "tech": int(d["tech_cost"]) * mult}


static func calc_sub_cost(district_idx: int, sub_idx: int) -> Dictionary:
	var d: Dictionary = DISTRICTS[clampi(district_idx, 0, DISTRICT_COUNT - 1)]
	var sub: Dictionary = (d["subs"] as Array)[clampi(sub_idx, 0, 1)] as Dictionary
	return {"coin": int(sub["coin_cost"]), "tech": int(sub["tech_cost"])}


static func can_upgrade_city(ctx: BattleContext, faction_id: int, hex: Vector2i) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Cannot upgrade right now"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
	if fac == null or fac.owner_faction_id != faction_id or not fac.is_military or fac.city_level >= MAX_CITY_LEVEL:
		return {"ok": false, "reason": "Max city level or invalid facility"}
	var cost: Dictionary = calc_city_upgrade_cost(fac)
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if int(fd.get("coin", 0)) < int(cost["coin"]) or int(fd.get("tech", 0)) < int(cost["tech"]):
		return {"ok": false, "reason": "Insufficient Coin or Tech"}
	return {"ok": true, "reason": "", "cost": cost}


static func can_build_district(ctx: BattleContext, faction_id: int, hex: Vector2i, district_idx: int) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Cannot build"}
	if district_idx < 0 or district_idx >= DISTRICT_COUNT:
		return {"ok": false, "reason": "Invalid district"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
	if fac == null or fac.owner_faction_id != faction_id or not fac.is_military:
		return {"ok": false, "reason": "Invalid facility"}
	var cur_lvl: int = int(_slot(fac, district_idx).get("lvl", 0))
	if cur_lvl >= MAX_DISTRICT_LEVEL:
		return {"ok": false, "reason": "District at max level"}
	var cost: Dictionary = calc_district_cost(district_idx, cur_lvl)
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if int(fd.get("coin", 0)) < int(cost["coin"]) or int(fd.get("tech", 0)) < int(cost["tech"]):
		return {"ok": false, "reason": "Insufficient Coin or Tech"}
	return {"ok": true, "reason": "", "cost": cost}


static func can_build_sub(ctx: BattleContext, faction_id: int, hex: Vector2i, district_idx: int, sub_idx: int) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Cannot build"}
	if district_idx < 0 or district_idx >= DISTRICT_COUNT or (sub_idx != 0 and sub_idx != 1):
		return {"ok": false, "reason": "Invalid sub-building"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
	if fac == null or fac.owner_faction_id != faction_id or not fac.is_military:
		return {"ok": false, "reason": "Invalid facility"}
	var sl: Dictionary = _slot(fac, district_idx)
	if int(sl.get("lvl", 0)) <= 0:
		return {"ok": false, "reason": "Build main district first"}
	if bool(sl.get("s%d" % sub_idx, false)):
		return {"ok": false, "reason": "Already built"}
	var cost: Dictionary = calc_sub_cost(district_idx, sub_idx)
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if int(fd.get("coin", 0)) < int(cost["coin"]) or int(fd.get("tech", 0)) < int(cost["tech"]):
		return {"ok": false, "reason": "Insufficient Coin or Tech"}
	return {"ok": true, "reason": "", "cost": cost}


static func get_troop_recruit_cost(ctx: BattleContext, hex: Vector2i, troop: TroopDef) -> Dictionary:
	if troop == null:
		return {"coin": 0, "food": 0, "hp_bonus_pct": 0}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex) if ctx != null else null
	var bonuses: Dictionary = get_city_bonuses(fac)
	var disc_pct: int = 0
	var hp_bonus: int = 0
	if troop.command_branch == TroopDef.CommandBranch.INFANTRY:
		disc_pct = int(bonuses.get("inf_discount_pct", 0))
	elif troop.command_branch == TroopDef.CommandBranch.CAVALRY and bool(bonuses.get("stables_ready", false)):
		disc_pct = 15
		hp_bonus = 15
	elif troop.command_branch == TroopDef.CommandBranch.ARCHERY and bool(bonuses.get("archery_ready", false)):
		disc_pct = 15
		hp_bonus = 15
	var mult: float = 1.0 - float(disc_pct) / 100.0
	return {
		"coin": maxi(10, roundi(float(troop.cost_coin) * mult)),
		"food": maxi(10, roundi(float(troop.cost_food) * mult)),
		"hp_bonus_pct": hp_bonus,
	}


static func get_recruitable_troops(ctx: BattleContext, fac: BattleMapState.FacilityInstance) -> Array[TroopDef]:
	var out: Array[TroopDef] = []
	if ctx == null or ctx.registry == null or fac == null or not fac.is_military:
		return out
	var want_naval: bool = fac.facility_type == &"Dock"
	for tr: TroopDef in ctx.registry.troops:
		if tr == null or tr.troop_id >= 40900 or tr.troop_id == 40502:
			continue
		if want_naval == (tr.domain == TroopDef.Domain.NAVAL):
			out.append(tr)
	return out


static func can_recruit(ctx: BattleContext, faction_id: int, hex: Vector2i, troop: TroopDef) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id or troop == null:
		return {"ok": false, "reason": "Recruit invalid"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
	if fac == null or fac.owner_faction_id != faction_id or not fac.is_military:
		return {"ok": false, "reason": "Facility cannot recruit"}
	var occ: BattleUnit = ctx.get_unit_at(hex)
	if occ != null and occ.is_alive():
		return {"ok": false, "reason": "Facility hex is occupied"}
	if (fac.facility_type == &"Dock") != (troop.domain == TroopDef.Domain.NAVAL):
		return {"ok": false, "reason": "Troop domain mismatch"}
	var cost: Dictionary = get_troop_recruit_cost(ctx, hex, troop)
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if int(fd.get("coin", 0)) < int(cost["coin"]) or int(fd.get("food", 0)) < int(cost["food"]):
		return {"ok": false, "reason": "Insufficient Coin or Food"}
	return {"ok": true, "reason": "", "cost": cost}


static func calc_replenish_cost(unit: BattleUnit) -> Dictionary:
	if unit == null or unit.troop_def == null:
		return {"coin": 0, "food": 0}
	var denom: float = float(maxi(1, unit.max_stacks))
	return {
		"coin": maxi(15, roundi(float(unit.troop_def.cost_coin) / denom)),
		"food": maxi(8, roundi(float(unit.troop_def.cost_food) / denom)),
	}


static func can_replenish(ctx: BattleContext, faction_id: int, unit: BattleUnit) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Economy disabled"}
	if unit == null or not unit.is_alive() or unit.faction_id != faction_id or unit.num_stacks >= unit.max_stacks:
		return {"ok": false, "reason": "Unit cannot replenish"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(unit.hex)
	if fac == null or fac.owner_faction_id != faction_id or not fac.is_military:
		return {"ok": false, "reason": "Unit must stand on friendly military facility"}
	var cost: Dictionary = calc_replenish_cost(unit)
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if int(fd.get("coin", 0)) < int(cost["coin"]) or int(fd.get("food", 0)) < int(cost["food"]):
		return {"ok": false, "reason": "Insufficient Coin or Food"}
	return {"ok": true, "reason": "", "cost": cost}


static func can_trade(ctx: BattleContext, faction_id: int, hex: Vector2i, trade_mode: StringName = &"buy_food", batches: int = 1) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id or batches <= 0:
		return {"ok": false, "reason": "Trade unavailable"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
	if fac == null or fac.owner_faction_id != faction_id:
		return {"ok": false, "reason": "Not a friendly facility"}
	var has_market_access: bool = fac.facility_type == &"Market" or (fac.is_military and int(_slot(fac, 0).get("lvl", 0)) >= 1)
	if not has_market_access:
		return {"ok": false, "reason": "Requires Market or Commercial District"}
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if trade_mode == &"buy_food":
		var cost_c: int = TRADE_BUY_COIN_COST * batches
		if int(fd.get("coin", 0)) < cost_c:
			return {"ok": false, "reason": "Insufficient Coin"}
		return {"ok": true, "reason": "", "coin_delta": -cost_c, "food_delta": TRADE_BUY_FOOD_GAIN * batches}
	elif trade_mode == &"sell_food":
		var cost_f: int = TRADE_SELL_FOOD_COST * batches
		if int(fd.get("food", 0)) < cost_f:
			return {"ok": false, "reason": "Insufficient Food"}
		return {"ok": true, "reason": "", "coin_delta": TRADE_SELL_COIN_GAIN * batches, "food_delta": -cost_f}
	return {"ok": false, "reason": "Unknown trade mode"}


static func can_repair_facility(ctx: BattleContext, faction_id: int, hex: Vector2i) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Cannot repair"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
	if fac == null or fac.owner_faction_id != faction_id or not fac.is_military or fac.max_hp <= 0:
		return {"ok": false, "reason": "Invalid military facility"}
	if fac.building_hp >= fac.max_hp:
		return {"ok": false, "reason": "Facility already at full HP"}
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if int(fd.get("coin", 0)) < REPAIR_COIN_COST or int(fd.get("tech", 0)) < REPAIR_TECH_COST:
		return {"ok": false, "reason": "Insufficient Coin or Tech"}
	return {"ok": true, "reason": "", "cost": {"coin": REPAIR_COIN_COST, "tech": REPAIR_TECH_COST}, "heal": REPAIR_HP_GAIN}
