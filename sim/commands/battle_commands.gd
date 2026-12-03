class_name BattleCommands
extends RefCounted
## Concrete battle commands: MarchCommand (5-condition Undo), AttackCommand, CastSkillCommand, WaitCommand, EndTurnCommand.


class MarchCommand extends BattleCommand:
	var unit_id: int = 0
	var dest_hex: Vector2i = Vector2i.ZERO
	var _undoable: bool = false
	var _auto_waited: bool = false
	var _from_hex: Vector2i = Vector2i.ZERO
	var _prev_mp: int = 0
	var _prev_has_moved: bool = false
	var _prev_facing: int = 1
	var _prev_is_embarked: bool = false

	func _init(p_faction: int = 1, p_unit_id: int = 0, p_dest: Vector2i = Vector2i.ZERO) -> void:
		command_type = &"march"
		actor_faction_id = p_faction
		unit_id = p_unit_id
		dest_hex = p_dest

	func can_undo() -> bool:
		return _undoable

	func validate(ctx: BattleContext) -> Dictionary:
		if ctx == null:
			return {"ok": false, "reason": "Missing BattleContext"}
		var u: BattleUnit = ctx.get_unit(unit_id)
		if u == null or not u.is_alive():
			return {"ok": false, "reason": "Unit is null or dead"}
		if u.faction_id != actor_faction_id or u.faction_id != ctx.get_active_faction_id():
			return {"ok": false, "reason": "Unit does not belong to active faction"}
		if u.has_acted or u.has_moved or not u.combat_state.can_march() or u.current_mp <= 0:
			return {"ok": false, "reason": "Unit cannot march"}
		var allies: Array[int] = ctx.get_allied_factions(u.faction_id)
		var friendly_stakes: Array[int] = [u.faction_id]
		friendly_stakes.append_array(allies)
		var presence: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(u.unit_id)
		var reach: Dictionary = ctx.navigator.compute_reachable_hexes(ctx.map_state, presence, u.current_mp, allies, friendly_stakes)
		var reachable: Array[Vector2i] = reach.get("reachable", []) as Array[Vector2i]
		if not reachable.has(dest_hex):
			return {"ok": false, "reason": "Destination hex %s is not reachable" % str(dest_hex)}
		return {"ok": true, "reason": ""}

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var u: BattleUnit = ctx.get_unit(unit_id)
		var allies: Array[int] = ctx.get_allied_factions(u.faction_id)
		var presence: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(u.unit_id)

		_from_hex = u.hex
		_prev_mp = u.current_mp
		_prev_has_moved = u.has_moved
		_prev_facing = u.facing_dir
		_prev_is_embarked = u.is_embarked
		var enemies_before: Dictionary = _collect_visible_enemy_ids(ctx, u.faction_id, allies)

		var friendly_stakes: Array[int] = [u.faction_id]
		friendly_stakes.append_array(allies)
		var planned: Array[Vector2i] = ctx.navigator.find_tactical_path(ctx.map_state, presence, dest_hex, u.current_mp, allies, friendly_stakes)
		var march_res: Dictionary = ctx.navigator.resolve_march_path(ctx.map_state, presence, planned, u.current_mp, allies, friendly_stakes)
		var final_hex: Vector2i = march_res["final_hex"] as Vector2i
		if final_hex.x != u.hex.x:
			u.facing_dir = 1 if final_hex.x > u.hex.x else -1
		u.hex = final_hex
		u.current_mp = int(march_res["remaining_mp"])
		u.has_moved = true
		if u.troop_def != null and u.troop_def.domain != TroopDef.Domain.NAVAL:
			var t_land: int = ctx.map_state.get_terrain(final_hex)
			u.is_embarked = (t_land == BattleMapState.TerrainType.SHALLOW_RIVER or t_land == BattleMapState.TerrainType.DEEP_WATER or t_land == BattleMapState.TerrainType.STAKED_WATER)
		ctx.sync_unit_presence(u)

		var newly_visible: Array[Vector2i] = ctx.map_state.recompute_fog(u.faction_id, allies)
		var enemies_after: Dictionary = _collect_visible_enemy_ids(ctx, u.faction_id, allies)
		var revealed_new_enemy: bool = false
		for eid_v: Variant in enemies_after.keys():
			if not enemies_before.has(eid_v):
				revealed_new_enemy = true
				break

		var captured: bool = false
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(final_hex)
		if fac != null and ctx.map_state.can_capture_facility(fac, ctx.map_state.get_unit(u.unit_id), final_hex):
			captured = ctx.map_state.capture_facility(final_hex, u.faction_id)
			if captured:
				u.combat_state.shift_morale(1)

		var ambushed: bool = bool(march_res["ambushed"])
		var entered_zoc: bool = bool(march_res["entered_zoc"])
		var trapped_res: Dictionary = MoraleEngine.update_adjacent_enemy_trapped(
			u, _from_hex, final_hex, ctx.map_state, ctx.get_all_units(), allies, ctx.get_allied_factions
		)
		for eu_v: Variant in (trapped_res.get("updated_units", []) as Array):
			ctx.sync_unit_presence(eu_v as BattleUnit)
		var trapped_chaos_hexes: Array = trapped_res.get("chaos_hexes", []) as Array
		_undoable = (
			(not u.has_acted)
			and (not u.has_used_undo_this_turn)
			and (not ambushed)
			and (not revealed_new_enemy)
			and (not entered_zoc)
			and (not captured)
			and trapped_chaos_hexes.is_empty()
		)
		return {
			"ok": true, "unit_id": unit_id, "from_hex": _from_hex, "final_hex": final_hex,
			"actual_path": march_res["actual_path"], "ambushed": ambushed,
			"ambusher_unit_id": int(march_res["ambusher_unit_id"]),
			"entered_zoc": entered_zoc, "captured_facility": captured,
			"revealed_new_enemy": revealed_new_enemy,
			"trapped_chaos_hexes": trapped_chaos_hexes,
			"newly_visible_count": newly_visible.size(), "can_undo": _undoable,
		}


	static func _collect_visible_enemy_ids(ctx: BattleContext, faction_id: int, allies: Array[int]) -> Dictionary:
		var vis: Dictionary = {}
		for other: BattleUnit in ctx.get_all_units():
			if other == null or not other.is_alive():
				continue
			if other.faction_id == faction_id or allies.has(other.faction_id):
				continue
			var op: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(other.unit_id)
			if ctx.map_state.is_unit_visible_to(op, faction_id, allies):
				vis[other.unit_id] = true
		return vis

	func undo(ctx: BattleContext) -> Dictionary:
		var u: BattleUnit = ctx.get_unit(unit_id)
		if not _undoable or u == null or (u.has_acted and not _auto_waited) or u.has_used_undo_this_turn:
			return {"ok": false, "reason": "March cannot be undone"}
		u.hex = _from_hex
		u.current_mp = _prev_mp
		u.has_moved = _prev_has_moved
		u.has_acted = false
		u.facing_dir = _prev_facing
		u.is_embarked = _prev_is_embarked
		u.has_used_undo_this_turn = true
		_undoable = false
		_auto_waited = false
		ctx.sync_unit_presence(u)
		ctx.map_state.recompute_fog(u.faction_id, ctx.get_allied_factions(u.faction_id))
		return {"ok": true, "unit_id": unit_id, "restored_hex": _from_hex}

	func to_dict() -> Dictionary:
		return {"type": "march", "faction_id": actor_faction_id, "unit_id": unit_id, "dest": [dest_hex.x, dest_hex.y]}


class AttackCommand extends BattleCommand:
	var unit_id: int = 0
	var target_hex: Vector2i = Vector2i.ZERO
	var options: Dictionary = {}

	func _init(p_faction: int = 1, p_unit_id: int = 0, p_target: Vector2i = Vector2i.ZERO, p_options: Dictionary = {}) -> void:
		command_type = &"attack"
		actor_faction_id = p_faction
		unit_id = p_unit_id
		target_hex = p_target
		options = p_options.duplicate(true)

	func validate(ctx: BattleContext) -> Dictionary:
		if ctx == null:
			return {"ok": false, "reason": "Missing BattleContext"}
		var u: BattleUnit = ctx.get_unit(unit_id)
		if u == null or not u.is_alive() or u.troop_def == null:
			return {"ok": false, "reason": "Attacker invalid"}
		if u.faction_id != actor_faction_id or u.faction_id != ctx.get_active_faction_id():
			return {"ok": false, "reason": "Not attacker's faction turn"}
		if u.has_acted or not u.combat_state.can_attack():
			return {"ok": false, "reason": "Unit cannot attack"}
		var dist: int = HexMath.hex_distance(u.hex, target_hex)
		if dist < u.troop_def.min_range or dist > u.troop_def.max_range:
			return {"ok": false, "reason": "Target out of range"}

		var allies: Array[int] = ctx.get_allied_factions(u.faction_id)
		var def: BattleUnit = ctx.get_unit_at(target_hex)
		if def != null and def.is_alive():
			if def.faction_id == u.faction_id or allies.has(def.faction_id):
				return {"ok": false, "reason": "Cannot attack ally"}
			var def_p: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(def.unit_id)
			if not ctx.map_state.is_unit_visible_to(def_p, u.faction_id, allies):
				return {"ok": false, "reason": "Target is hidden in fog/stealth"}
			return {"ok": true, "reason": ""}

		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(target_hex)
		if fac != null and fac.is_military and fac.has_active_wall() and fac.owner_faction_id != u.faction_id and not allies.has(fac.owner_faction_id):
			return {"ok": true, "reason": ""}
		return {"ok": false, "reason": "No valid enemy target at %s" % str(target_hex)}

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var u: BattleUnit = ctx.get_unit(unit_id)
		var def: BattleUnit = ctx.get_unit_at(target_hex)
		var allies: Array[int] = ctx.get_allied_factions(u.faction_id)
		var opts: Dictionary = options.duplicate()
		opts["attacker_allies"] = allies
		opts["attacker_starving"] = ctx.is_faction_starving(u.faction_id)
		if def != null:
			opts["defender_allies"] = ctx.get_allied_factions(def.faction_id)
			opts["defender_starving"] = ctx.is_faction_starving(def.faction_id)

		var result: Dictionary = CombatResolver.resolve_attack(
			u, def, target_hex, ctx.map_state, ctx.get_all_units(), ctx.registry, ctx.combat_rng, opts
		)
		var prev_lv: int = u.level
		u.has_acted = true
		u.current_mp = 0
		ctx.sync_unit_presence(u)
		if def != null:
			ctx.sync_unit_presence(def)
			if def.is_alive():
				var tl: int = MoraleEngine.evaluate_trapped_level(def, ctx.map_state, ctx.get_all_units(), ctx.get_allied_factions(def.faction_id))
				MoraleEngine.apply_trapped_effect(def, tl, false)
				ctx.sync_unit_presence(def)

		ctx.map_state.recompute_fog(u.faction_id, allies)
		result["ok"] = true
		result["attacker_id"] = unit_id
		result["defender_id"] = def.unit_id if def != null else 0
		result["target_hex"] = target_hex
		result["attacker_leveled_up"] = u.level > prev_lv
		ctx.combat_log.append({"round": ctx.current_round, "attacker": unit_id, "target_hex": [target_hex.x, target_hex.y], "damage": int(result["damage_to_defender"]), "building_damage": int(result["building_damage"])})
		return result

	func to_dict() -> Dictionary:
		return {"type": "attack", "faction_id": actor_faction_id, "unit_id": unit_id, "target": [target_hex.x, target_hex.y], "options": options}


class CastSkillCommand extends BattleCommand:
	var unit_id: int = 0
	var target_hex: Vector2i = Vector2i.ZERO

	func _init(p_faction: int = 1, p_unit_id: int = 0, p_target: Vector2i = Vector2i.ZERO) -> void:
		command_type = &"cast_skill"
		actor_faction_id = p_faction
		unit_id = p_unit_id
		target_hex = p_target

	func validate(ctx: BattleContext) -> Dictionary:
		if ctx == null:
			return {"ok": false, "reason": "Missing BattleContext"}
		var u: BattleUnit = ctx.get_unit(unit_id)
		if u == null or not u.is_alive() or u.general_def == null:
			return {"ok": false, "reason": "Unit has no living general"}
		if u.faction_id != actor_faction_id or u.faction_id != ctx.get_active_faction_id():
			return {"ok": false, "reason": "Not active faction"}
		if u.has_acted or not u.combat_state.can_cast_skill():
			return {"ok": false, "reason": "Unit cannot cast skill"}
		if u.general_def.unique_skill_id.is_empty() or u.skill_cooldown_remaining > 0:
			return {"ok": false, "reason": "Skill on cooldown or unavailable"}
		return {"ok": true, "reason": ""}

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var u: BattleUnit = ctx.get_unit(unit_id)
		var skill_id: StringName = u.general_def.unique_skill_id
		var allies: Array[int] = ctx.get_allied_factions(u.faction_id)
		var buffed_ids: Array[int] = []
		var debuffed_ids: Array[int] = []
		var radius: int = maxi(1, u.general_def.aura_radius_hex)
		for ally: BattleUnit in ctx.get_all_units():
			if ally != null and ally.is_alive() and (ally.faction_id == u.faction_id or allies.has(ally.faction_id)):
				if HexMath.hex_distance(u.hex, ally.hex) <= radius:
					ally.combat_state.shift_morale(1)
					if skill_id == &"ho_gia_than_chinh":
						ally.heal_hp(BattleUnit.pct_round(ally.single_max_hp, 15))
					elif skill_id == &"ho_tong_dot_vay":
						ally.combat_state.chaos_turns = 0
						if ally.unit_id != u.unit_id and not ally.has_acted:
							ally.current_mp += 2
					buffed_ids.append(ally.unit_id)
					ctx.sync_unit_presence(ally)
		if skill_id == &"thiet_ky_vu_hoi":
			for enemy: BattleUnit in ctx.get_all_units():
				if enemy != null and enemy.is_alive() and enemy.faction_id != u.faction_id and not allies.has(enemy.faction_id):
					var ep: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(enemy.unit_id)
					if ctx.map_state.is_unit_visible_to(ep, u.faction_id, allies) and HexMath.hex_distance(u.hex, enemy.hex) <= 2:
						enemy.combat_state.shift_morale(-1)
						debuffed_ids.append(enemy.unit_id)
						ctx.sync_unit_presence(enemy)

		u.skill_cooldown_remaining = maxi(1, u.general_def.skill_cooldown)
		u.has_acted = true
		u.current_mp = 0
		ctx.sync_unit_presence(u)
		return {"ok": true, "skill_id": str(skill_id), "buffed_unit_ids": buffed_ids, "debuffed_unit_ids": debuffed_ids}

	func to_dict() -> Dictionary:
		return {"type": "cast_skill", "faction_id": actor_faction_id, "unit_id": unit_id, "target": [target_hex.x, target_hex.y]}


class WaitCommand extends BattleCommand:
	var unit_id: int = 0
	var is_auto_wait: bool = false

	func _init(p_faction: int = 1, p_unit_id: int = 0, p_auto: bool = false) -> void:
		command_type = &"wait"
		actor_faction_id = p_faction
		unit_id = p_unit_id
		is_auto_wait = p_auto

	func validate(ctx: BattleContext) -> Dictionary:
		var u: BattleUnit = ctx.get_unit(unit_id) if ctx != null else null
		if u == null or not u.is_alive() or u.faction_id != actor_faction_id or u.faction_id != ctx.get_active_faction_id():
			return {"ok": false, "reason": "Cannot wait"}
		return {"ok": true, "reason": ""}

	func execute(ctx: BattleContext) -> Dictionary:
		var check: Dictionary = validate(ctx)
		if not bool(check.get("ok", false)):
			return check
		var u: BattleUnit = ctx.get_unit(unit_id)
		u.has_acted = true
		u.current_mp = 0
		return {"ok": true}

	func to_dict() -> Dictionary:
		return {"type": "wait", "faction_id": actor_faction_id, "unit_id": unit_id, "auto": is_auto_wait}


class EndTurnCommand extends BattleCommand:
	func _init(p_faction: int = 1) -> void:
		command_type = &"end_turn"
		actor_faction_id = p_faction

	func validate(ctx: BattleContext) -> Dictionary:
		if ctx == null or ctx.get_active_faction_id() != actor_faction_id:
			return {"ok": false, "reason": "Not this faction's turn"}
		return {"ok": true, "reason": ""}

	func to_dict() -> Dictionary:
		return {"type": "end_turn", "faction_id": actor_faction_id}


static func from_dict(d: Dictionary) -> BattleCommand:
	var t: String = str(d.get("type", ""))
	var fid: int = int(d.get("faction_id", 1))
	match t:
		"march":
			var dest_arr: Array = d.get("dest", [0, 0]) as Array
			return MarchCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(dest_arr[0]), int(dest_arr[1])))
		"attack":
			var tgt_arr: Array = d.get("target", [0, 0]) as Array
			var opts: Dictionary = d.get("options", {}) as Dictionary
			return AttackCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(tgt_arr[0]), int(tgt_arr[1])), opts)
		"cast_skill":
			var st_arr: Array = d.get("target", [0, 0]) as Array
			return CastSkillCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(st_arr[0]), int(st_arr[1])))
		"wait":
			return WaitCommand.new(fid, int(d.get("unit_id", 0)), bool(d.get("auto", false)))
		"end_turn":
			return EndTurnCommand.new(fid)
		"recruit":
			var hx_arr: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.RecruitCommand.new(fid, Vector2i(int(hx_arr[0]), int(hx_arr[1])), int(d.get("troop_id", 0)), int(d.get("num_stacks", 1)))
		"replenish":
			return BattleEconomyCommands.ReplenishCommand.new(fid, int(d.get("unit_id", 0)))
		"upgrade_city":
			var ucx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.UpgradeCityCommand.new(fid, Vector2i(int(ucx[0]), int(ucx[1])))
		"build_district":
			var bdx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.BuildDistrictCommand.new(fid, Vector2i(int(bdx[0]), int(bdx[1])), int(d.get("district", 0)))
		"build_sub":
			var bsx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.BuildSubBuildingCommand.new(fid, Vector2i(int(bsx[0]), int(bsx[1])), int(d.get("district", 0)), int(d.get("sub", 0)))
		"rob_area_income":
			var rbx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.RobAreaIncomeCommand.new(fid, int(d.get("unit_id", 0)), Vector2i(int(rbx[0]), int(rbx[1])))
		"trade":
			var trx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.TradeCommand.new(fid, Vector2i(int(trx[0]), int(trx[1])), StringName(str(d.get("mode", "buy_food"))), int(d.get("batches", 1)))
		"apply_tactic":
			var atx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.ApplyTacticCommand.new(fid, int(d.get("tactic_id", 0)), Vector2i(int(atx[0]), int(atx[1])))
		"unlock_tech":
			return BattleEconomyCommands.UnlockBattleTechCommand.new(fid, StringName(str(d.get("track", ""))))
		"repair_facility":
			var rfx: Array = d.get("hex", [0, 0]) as Array
			return BattleEconomyCommands.RepairFacilityCommand.new(fid, Vector2i(int(rfx[0]), int(rfx[1])))
		_:
			return null
