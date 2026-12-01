class_name BattleTechAndTactics
extends RefCounted
## P5-T2 Economy Extensions: UnlockBattleTech (Tiers 1-3), ApplyTactic (Faction Mana), and RobAreaIncome (Plunder).

const MAX_TECH_TIER: int = 3
const TECH_COSTS: Array[int] = [20, 35, 55]

const TECH_TRACKS: Array[Dictionary] = [
	{"id": &"weapons", "name": "Rèn Binh Khí", "stat": "attack", "bonus_per_tier": 3, "desc": "+%d Sức đánh toàn quân"},
	{"id": &"armor", "name": "Đúc Khôi Giáp", "stat": "defense", "bonus_per_tier": 2, "desc": "+%d Phòng thủ toàn quân"},
	{"id": &"logistics", "name": "Quân Nhu & Y Dược", "stat": "hp", "bonus_per_tier": 12, "desc": "+%d HP nền toàn quân"},
]


static func get_track_info(track_id: StringName) -> Dictionary:
	for tr: Dictionary in TECH_TRACKS:
		if tr["id"] == track_id:
			return tr
	return {}


static func has_friendly_academy(ctx: BattleContext, faction_id: int) -> bool:
	if ctx == null or ctx.map_state == null:
		return false
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.owner_faction_id == faction_id and fac.facility_type == &"Academy":
			return true
	return false


static func get_tech_level(ctx: BattleContext, faction_id: int, track_id: StringName) -> int:
	if ctx == null or not ctx.factions.has(faction_id):
		return 0
	var fd: Dictionary = ctx.factions[faction_id] as Dictionary
	var tl: Dictionary = fd.get("tech_levels", {}) as Dictionary
	return clampi(int(tl.get(str(track_id), 0)), 0, MAX_TECH_TIER)


static func calc_tech_unlock_cost(ctx: BattleContext, faction_id: int, current_tier: int) -> int:
	if current_tier < 0 or current_tier >= MAX_TECH_TIER:
		return 0
	var base_cost: int = TECH_COSTS[current_tier]
	if has_friendly_academy(ctx, faction_id):
		return maxi(5, roundi(float(base_cost) * 0.80))
	return base_cost


static func can_unlock_tech(ctx: BattleContext, faction_id: int, track_id: StringName) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Economy inactive or not faction turn"}
	if get_track_info(track_id).is_empty():
		return {"ok": false, "reason": "Unknown tech track"}
	var cur_tier: int = get_tech_level(ctx, faction_id, track_id)
	if cur_tier >= MAX_TECH_TIER:
		return {"ok": false, "reason": "Tech track at max tier"}
	var cost: int = calc_tech_unlock_cost(ctx, faction_id, cur_tier)
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	if int(fd.get("tech", 0)) < cost:
		return {"ok": false, "reason": "Insufficient Tech"}
	return {"ok": true, "reason": "", "cost_tech": cost, "next_tier": cur_tier + 1}


static func apply_tech_to_unit(ctx: BattleContext, unit: BattleUnit) -> void:
	if ctx == null or unit == null:
		return
	var w_lvl: int = get_tech_level(ctx, unit.faction_id, &"weapons")
	var a_lvl: int = get_tech_level(ctx, unit.faction_id, &"armor")
	var l_lvl: int = get_tech_level(ctx, unit.faction_id, &"logistics")
	var old_total: int = unit.total_max_hp
	unit.tech_attack = w_lvl * 3
	unit.tech_defense = a_lvl * 2
	unit.tech_hp = l_lvl * 12
	var lv_tbl: UnitLevelTableDef = ctx.registry.unit_level_table if ctx.registry != null else null
	unit.recalculate_max_hp(lv_tbl)
	if unit.total_max_hp > old_total and unit.is_alive():
		unit.cur_hp = mini(unit.total_max_hp, unit.cur_hp + (unit.total_max_hp - old_total))


static func get_tactic_cooldown(ctx: BattleContext, faction_id: int, tactic_id: int) -> int:
	if ctx == null or not ctx.factions.has(faction_id):
		return 0
	var fd: Dictionary = ctx.factions[faction_id] as Dictionary
	var cds: Dictionary = fd.get("tactic_cooldowns", {}) as Dictionary
	return maxi(0, int(cds.get(str(tactic_id), cds.get(tactic_id, 0))))


static func can_apply_tactic(ctx: BattleContext, faction_id: int, tactic_id: int) -> Dictionary:
	if ctx == null or ctx.registry == null or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Not active faction"}
	var tac: TacticDef = ctx.registry.get_tactic(tactic_id)
	if tac == null:
		return {"ok": false, "reason": "Unknown tactic"}
	var fd: Dictionary = ctx.factions.get(faction_id, {}) as Dictionary
	var mana: int = int(fd.get("mana", 0))
	if mana < tac.mana_cost:
		return {"ok": false, "reason": "Insufficient Mana"}
	if get_tactic_cooldown(ctx, faction_id, tactic_id) > 0:
		return {"ok": false, "reason": "Tactic on cooldown"}
	return {"ok": true, "reason": "", "mana_cost": tac.mana_cost, "tactic": tac}


static func apply_tactic(ctx: BattleContext, faction_id: int, tactic_id: int, target_hex: Vector2i = Vector2i.ZERO) -> Dictionary:
	var check: Dictionary = can_apply_tactic(ctx, faction_id, tactic_id)
	if not bool(check.get("ok", false)):
		return check
	var tac: TacticDef = check["tactic"] as TacticDef
	var fd: Dictionary = ctx.factions[faction_id] as Dictionary
	fd["mana"] = int(fd.get("mana", 0)) - tac.mana_cost
	var cds: Dictionary = fd.get("tactic_cooldowns", {}) as Dictionary
	cds[str(tactic_id)] = maxi(1, tac.cooldown_rounds)
	fd["tactic_cooldowns"] = cds

	var allies: Array[int] = ctx.get_allied_factions(faction_id)
	var affected_ids: Array[int] = []
	var scope: StringName = tac.target_scope
	for u: BattleUnit in ctx.get_all_units():
		if u == null or not u.is_alive():
			continue
		var is_ally: bool = (u.faction_id == faction_id or allies.has(u.faction_id))
		var matches_scope: bool = false
		if scope == &"ally_all":
			matches_scope = is_ally
		elif scope == &"enemy_all":
			matches_scope = not is_ally
		elif scope == &"ally_hex":
			matches_scope = is_ally and HexMath.hex_distance(target_hex, u.hex) <= 2
		elif scope == &"enemy_hex":
			matches_scope = (not is_ally) and HexMath.hex_distance(target_hex, u.hex) <= 2
		else:
			matches_scope = is_ally
		if not matches_scope:
			continue
		if tac.morale_delta != 0:
			u.combat_state.shift_morale(tac.morale_delta)
		if tac.atk_bonus_pct != 0 or tac.def_bonus_pct != 0:
			u.tactic_atk_pct = tac.atk_bonus_pct
			u.tactic_def_pct = tac.def_bonus_pct
			u.tactic_turns_remaining = maxi(1, tac.duration_turns)
		ctx.sync_unit_presence(u)
		affected_ids.append(u.unit_id)

	return {"ok": true, "tactic_id": tactic_id, "mana_spent": tac.mana_cost, "affected_unit_ids": affected_ids}


static func is_protected_by_granary(ctx: BattleContext, fac: BattleMapState.FacilityInstance) -> bool:
	if ctx == null or fac == null:
		return false
	if fac.facility_type == &"Granary":
		return true
	if fac.building_slots.size() > 3 and bool(fac.building_slots[3].get("s1", false)):
		return true
	for other: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if other != null and other.facility_type == &"Granary" and other.owner_faction_id == fac.owner_faction_id:
			if HexMath.hex_distance(fac.hex, other.hex) <= 2:
				return true
	return false


static func get_plunder_rate(unit: BattleUnit) -> float:
	if unit == null or unit.troop_def == null:
		return 0.80
	if unit.troop_def.has_feature("raider") or unit.troop_def.code == &"dai_viet_scout_cavalry":
		return 1.00
	return 0.80


static func calc_rob_loot(ctx: BattleContext, unit: BattleUnit, fac: BattleMapState.FacilityInstance) -> Dictionary:
	if ctx == null or fac == null:
		return {"coin": 0, "food": 0, "tech": 0, "turns": 0, "plunder_rate": 0.80, "m_granary": 1.0}
	var turns: int = mini(3, maxi(0, fac.turns_unrobbed))
	var rate: float = get_plunder_rate(unit)
	var m_gran: float = 0.50 if is_protected_by_granary(ctx, fac) else 1.00
	var inc: Dictionary = BattleEconomy.calc_facility_income(ctx, fac)
	var mult: float = float(turns) * rate * m_gran
	return {
		"coin": int(floor(float(inc.get("coin", 0)) * mult + 0.5)),
		"food": int(floor(float(inc.get("food", 0)) * mult + 0.5)),
		"tech": int(floor(float(inc.get("tech", 0)) * mult + 0.5)),
		"turns": turns,
		"plunder_rate": rate,
		"m_granary": m_gran,
	}


static func can_rob_facility(ctx: BattleContext, faction_id: int, unit: BattleUnit, target_hex: Vector2i) -> Dictionary:
	if ctx == null or not ctx.enable_economy or ctx.get_active_faction_id() != faction_id:
		return {"ok": false, "reason": "Economy inactive or not faction turn"}
	if unit == null or not unit.is_alive() or unit.faction_id != faction_id or unit.has_acted or not unit.combat_state.can_attack():
		return {"ok": false, "reason": "Unit cannot plunder"}
	if HexMath.hex_distance(unit.hex, target_hex) > 1:
		return {"ok": false, "reason": "Facility out of plunder range"}
	var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(target_hex)
	if fac == null or fac.turns_unrobbed <= 0:
		return {"ok": false, "reason": "Nothing left to plunder"}
	var allies: Array[int] = ctx.get_allied_factions(faction_id)
	var is_hostile: bool = (fac.owner_faction_id != faction_id) and (not allies.has(fac.owner_faction_id))
	var is_just_captured: bool = (unit.hex == target_hex and fac.owner_faction_id == faction_id and fac.just_captured_by_faction == faction_id)
	if not is_hostile and not is_just_captured:
		return {"ok": false, "reason": "Cannot plunder friendly facility"}
	var loot: Dictionary = calc_rob_loot(ctx, unit, fac)
	if int(loot["coin"]) + int(loot["food"]) + int(loot["tech"]) <= 0:
		return {"ok": false, "reason": "Facility yields no loot"}
	return {"ok": true, "reason": "", "loot": loot}


static func find_first_robbable_hex(ctx: BattleContext, faction_id: int, unit: BattleUnit) -> Vector2i:
	if ctx == null or unit == null:
		return Vector2i(-999, -999)
	if bool(can_rob_facility(ctx, faction_id, unit, unit.hex).get("ok", false)):
		return unit.hex
	for nh: Vector2i in HexMath.get_neighbors(unit.hex):
		if bool(can_rob_facility(ctx, faction_id, unit, nh).get("ok", false)):
			return nh
	return Vector2i(-999, -999)
