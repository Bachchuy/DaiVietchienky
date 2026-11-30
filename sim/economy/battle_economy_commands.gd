class_name BattleEconomyCommands
extends RefCounted
## Economic BattleCommands: Recruit, Replenish, UpgradeCity, BuildDistrict & BuildSubBuilding.


class RecruitCommand extends BattleCommand:
	var hex: Vector2i = Vector2i.ZERO
	var troop_id: int = 0
	var num_stacks: int = 1

	func _init(p_faction: int = 1, p_hex: Vector2i = Vector2i.ZERO, p_troop_id: int = 0, p_stacks: int = 1) -> void:
		command_type = &"recruit"
		actor_faction_id = p_faction
		hex = p_hex
		troop_id = p_troop_id
		num_stacks = maxi(1, p_stacks)

	func validate(ctx: BattleContext) -> Dictionary:
		if ctx == null or ctx.registry == null:
			return {"ok": false, "reason": "Missing BattleContext"}
		return BattleEconomy.can_recruit(ctx, actor_faction_id, hex, ctx.registry.get_troop(troop_id))

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var troop: TroopDef = ctx.registry.get_troop(troop_id)
		var cost: Dictionary = check["cost"] as Dictionary
		var f_data: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		f_data["coin"] = int(f_data.get("coin", 0)) - int(cost["coin"])
		f_data["food"] = int(f_data.get("food", 0)) - int(cost["food"])

		var new_uid: int = ctx.get_next_unit_id()
		var unit := BattleUnit.new()
		unit.hp_scale = 100 + int(cost.get("hp_bonus_pct", 0))
		unit.setup(new_uid, actor_faction_id, troop, hex, num_stacks, null, ctx.registry.unit_level_table, 1)
		unit.has_acted = true
		unit.has_moved = true
		unit.current_mp = 0
		ctx.register_unit(unit)
		ctx.sync_unit_presence(unit)
		ctx.map_state.recompute_fog(actor_faction_id, ctx.get_allied_factions(actor_faction_id))
		return {"ok": true, "unit_id": new_uid, "troop_id": troop_id, "hex": hex}

	func to_dict() -> Dictionary:
		return {"type": "recruit", "faction_id": actor_faction_id, "hex": [hex.x, hex.y], "troop_id": troop_id, "num_stacks": num_stacks}


class ReplenishCommand extends BattleCommand:
	var unit_id: int = 0

	func _init(p_faction: int = 1, p_unit_id: int = 0) -> void:
		command_type = &"replenish"
		actor_faction_id = p_faction
		unit_id = p_unit_id

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleEconomy.can_replenish(ctx, actor_faction_id, ctx.get_unit(unit_id) if ctx != null else null)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var u: BattleUnit = ctx.get_unit(unit_id)
		var cost: Dictionary = BattleEconomy.calc_replenish_cost(u)
		var f_data: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		f_data["coin"] = int(f_data.get("coin", 0)) - int(cost["coin"])
		f_data["food"] = int(f_data.get("food", 0)) - int(cost["food"])
		u.add_stack()
		ctx.sync_unit_presence(u)
		return {"ok": true, "unit_id": unit_id, "hex": u.hex, "num_stacks": u.num_stacks, "cur_hp": u.cur_hp}

	func to_dict() -> Dictionary:
		return {"type": "replenish", "faction_id": actor_faction_id, "unit_id": unit_id}


class UpgradeCityCommand extends BattleCommand:
	var hex: Vector2i = Vector2i.ZERO

	func _init(p_faction: int = 1, p_hex: Vector2i = Vector2i.ZERO) -> void:
		command_type = &"upgrade_city"
		actor_faction_id = p_faction
		hex = p_hex

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleEconomy.can_upgrade_city(ctx, actor_faction_id, hex)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
		var cost: Dictionary = check["cost"] as Dictionary
		var fd: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		fd["coin"] = int(fd.get("coin", 0)) - int(cost["coin"])
		fd["tech"] = int(fd.get("tech", 0)) - int(cost["tech"])
		fac.city_level += 1
		fac.max_hp += 40
		fac.building_hp += 40
		return {"ok": true, "hex": hex, "city_level": fac.city_level}

	func to_dict() -> Dictionary:
		return {"type": "upgrade_city", "faction_id": actor_faction_id, "hex": [hex.x, hex.y]}


class BuildDistrictCommand extends BattleCommand:
	var hex: Vector2i = Vector2i.ZERO
	var district_index: int = 0

	func _init(p_faction: int = 1, p_hex: Vector2i = Vector2i.ZERO, p_district: int = 0) -> void:
		command_type = &"build_district"
		actor_faction_id = p_faction
		hex = p_hex
		district_index = p_district

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleEconomy.can_build_district(ctx, actor_faction_id, hex, district_index)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
		var cost: Dictionary = check["cost"] as Dictionary
		var fd: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		fd["coin"] = int(fd.get("coin", 0)) - int(cost["coin"])
		fd["tech"] = int(fd.get("tech", 0)) - int(cost["tech"])
		var sl: Dictionary = fac.building_slots[district_index]
		sl["lvl"] = int(sl.get("lvl", 0)) + 1
		fac.building_slots[district_index] = sl
		return {"ok": true, "hex": hex, "district_index": district_index, "level": int(sl["lvl"])}

	func to_dict() -> Dictionary:
		return {"type": "build_district", "faction_id": actor_faction_id, "hex": [hex.x, hex.y], "district": district_index}


class BuildSubBuildingCommand extends BattleCommand:
	var hex: Vector2i = Vector2i.ZERO
	var district_index: int = 0
	var sub_index: int = 0

	func _init(p_faction: int = 1, p_hex: Vector2i = Vector2i.ZERO, p_district: int = 0, p_sub: int = 0) -> void:
		command_type = &"build_sub"
		actor_faction_id = p_faction
		hex = p_hex
		district_index = p_district
		sub_index = p_sub

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleEconomy.can_build_sub(ctx, actor_faction_id, hex, district_index, sub_index)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
		var cost: Dictionary = check["cost"] as Dictionary
		var fd: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		fd["coin"] = int(fd.get("coin", 0)) - int(cost["coin"])
		fd["tech"] = int(fd.get("tech", 0)) - int(cost["tech"])
		var sl: Dictionary = fac.building_slots[district_index]
		sl["s%d" % sub_index] = true
		fac.building_slots[district_index] = sl
		return {"ok": true, "hex": hex, "district_index": district_index, "sub_index": sub_index}

	func to_dict() -> Dictionary:
		return {"type": "build_sub", "faction_id": actor_faction_id, "hex": [hex.x, hex.y], "district": district_index, "sub": sub_index}
