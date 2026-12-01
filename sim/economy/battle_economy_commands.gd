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
		BattleTechAndTactics.apply_tech_to_unit(ctx, unit)
		unit.has_acted = true
		unit.has_moved = true
		unit.current_mp = 0
		ctx.register_unit(unit)
		ctx.sync_unit_presence(unit)
		var player_fid: int = ctx.stage_def.player_faction_id if ctx.stage_def != null else 1
		if unit.faction_id == player_fid:
			ctx.initial_player_total_hp += unit.total_max_hp
		elif not ctx.get_allied_factions(player_fid).has(unit.faction_id):
			ctx.initial_enemy_unit_count += 1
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


class RobAreaIncomeCommand extends BattleCommand:
	var unit_id: int = 0
	var target_hex: Vector2i = Vector2i.ZERO

	func _init(p_faction: int = 1, p_unit_id: int = 0, p_hex: Vector2i = Vector2i.ZERO) -> void:
		command_type = &"rob_area_income"
		actor_faction_id = p_faction
		unit_id = p_unit_id
		target_hex = p_hex

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleTechAndTactics.can_rob_facility(ctx, actor_faction_id, ctx.get_unit(unit_id) if ctx != null else null, target_hex)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var u: BattleUnit = ctx.get_unit(unit_id)
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(target_hex)
		var loot: Dictionary = check["loot"] as Dictionary
		var fd: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		fd["coin"] = int(fd.get("coin", 0)) + int(loot["coin"])
		fd["food"] = int(fd.get("food", 0)) + int(loot["food"])
		fd["tech"] = int(fd.get("tech", 0)) + int(loot["tech"])
		fac.turns_unrobbed = 0
		fac.just_captured_by_faction = 0
		u.has_acted = true
		u.current_mp = 0
		return {"ok": true, "unit_id": unit_id, "hex": target_hex, "loot": loot}

	func to_dict() -> Dictionary:
		return {"type": "rob_area_income", "faction_id": actor_faction_id, "unit_id": unit_id, "hex": [target_hex.x, target_hex.y]}


class TradeCommand extends BattleCommand:
	var hex: Vector2i = Vector2i.ZERO
	var trade_mode: StringName = &"buy_food"
	var batches: int = 1

	func _init(p_faction: int = 1, p_hex: Vector2i = Vector2i.ZERO, p_mode: StringName = &"buy_food", p_batches: int = 1) -> void:
		command_type = &"trade"
		actor_faction_id = p_faction
		hex = p_hex
		trade_mode = p_mode
		batches = maxi(1, p_batches)

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleEconomy.can_trade(ctx, actor_faction_id, hex, trade_mode, batches)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var fd: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		fd["coin"] = int(fd.get("coin", 0)) + int(check["coin_delta"])
		fd["food"] = int(fd.get("food", 0)) + int(check["food_delta"])
		return {"ok": true, "hex": hex, "mode": str(trade_mode), "coin_delta": int(check["coin_delta"]), "food_delta": int(check["food_delta"])}

	func to_dict() -> Dictionary:
		return {"type": "trade", "faction_id": actor_faction_id, "hex": [hex.x, hex.y], "mode": str(trade_mode), "batches": batches}


class ApplyTacticCommand extends BattleCommand:
	var tactic_id: int = 0
	var target_hex: Vector2i = Vector2i.ZERO

	func _init(p_faction: int = 1, p_tactic_id: int = 0, p_hex: Vector2i = Vector2i.ZERO) -> void:
		command_type = &"apply_tactic"
		actor_faction_id = p_faction
		tactic_id = p_tactic_id
		target_hex = p_hex

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleTechAndTactics.can_apply_tactic(ctx, actor_faction_id, tactic_id)

	func execute(ctx: BattleContext) -> Dictionary:
		return BattleTechAndTactics.apply_tactic(ctx, actor_faction_id, tactic_id, target_hex)

	func to_dict() -> Dictionary:
		return {"type": "apply_tactic", "faction_id": actor_faction_id, "tactic_id": tactic_id, "hex": [target_hex.x, target_hex.y]}


class UnlockBattleTechCommand extends BattleCommand:
	var track_id: StringName = &""

	func _init(p_faction: int = 1, p_track: StringName = &"") -> void:
		command_type = &"unlock_tech"
		actor_faction_id = p_faction
		track_id = p_track

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleTechAndTactics.can_unlock_tech(ctx, actor_faction_id, track_id)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var fd: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		fd["tech"] = int(fd.get("tech", 0)) - int(check["cost_tech"])
		var tl: Dictionary = fd.get("tech_levels", {"weapons": 0, "armor": 0, "logistics": 0}) as Dictionary
		var next_tier: int = int(check["next_tier"])
		tl[str(track_id)] = next_tier
		fd["tech_levels"] = tl
		for u: BattleUnit in ctx.get_faction_units(actor_faction_id, true):
			BattleTechAndTactics.apply_tech_to_unit(ctx, u)
			ctx.sync_unit_presence(u)
		return {"ok": true, "track_id": str(track_id), "tier": next_tier}

	func to_dict() -> Dictionary:
		return {"type": "unlock_tech", "faction_id": actor_faction_id, "track": str(track_id)}


class RepairFacilityCommand extends BattleCommand:
	var hex: Vector2i = Vector2i.ZERO

	func _init(p_faction: int = 1, p_hex: Vector2i = Vector2i.ZERO) -> void:
		command_type = &"repair_facility"
		actor_faction_id = p_faction
		hex = p_hex

	func validate(ctx: BattleContext) -> Dictionary:
		return BattleEconomy.can_repair_facility(ctx, actor_faction_id, hex)

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(hex)
		var cost: Dictionary = check["cost"] as Dictionary
		var fd: Dictionary = ctx.factions[actor_faction_id] as Dictionary
		fd["coin"] = int(fd.get("coin", 0)) - int(cost["coin"])
		fd["tech"] = int(fd.get("tech", 0)) - int(cost["tech"])
		var before: int = fac.building_hp
		fac.building_hp = mini(fac.max_hp, fac.building_hp + int(check["heal"]))
		return {"ok": true, "hex": hex, "building_hp": fac.building_hp, "healed": fac.building_hp - before}

	func to_dict() -> Dictionary:
		return {"type": "repair_facility", "faction_id": actor_faction_id, "hex": [hex.x, hex.y]}
