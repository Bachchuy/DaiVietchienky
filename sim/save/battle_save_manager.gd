class_name BattleSaveManager
extends RefCounted
## Two-tier JSON Save/Load manager with Dual-Backup (.bak) recovery for Web/Android (GDD v4.0 §12.3).

const SAVE_VERSION: int = 400

var save_dir: String = "user://saves"


func _init(p_save_dir: String = "user://saves") -> void:
	save_dir = p_save_dir


func _file_path(filename: String) -> String:
	return save_dir.path_join(filename)


func _ensure_dir() -> bool:
	var err: Error = DirAccess.make_dir_recursive_absolute(save_dir)
	return err == OK


func _is_valid_json_dict(path: String, required_keys: PackedStringArray) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return null
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return null
	var d: Dictionary = json.data as Dictionary
	for k: String in required_keys:
		if not d.has(k):
			return null
	return d


func _write_json_with_backup(filename: String, data: Dictionary, required_keys: PackedStringArray) -> bool:
	if not _ensure_dir():
		return false
	var main_path: String = _file_path(filename)
	var bak_path: String = main_path + ".bak"

	if _is_valid_json_dict(main_path, required_keys) != null:
		var prev_text: String = FileAccess.get_file_as_string(main_path)
		var bf: FileAccess = FileAccess.open(bak_path, FileAccess.WRITE)
		if bf != null:
			bf.store_string(prev_text)
			bf.close()

	var f: FileAccess = FileAccess.open(main_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func _read_json_with_fallback(filename: String, required_keys: PackedStringArray) -> Dictionary:
	var main_path: String = _file_path(filename)
	var main_data: Variant = _is_valid_json_dict(main_path, required_keys)
	if main_data is Dictionary:
		return main_data as Dictionary

	var bak_data: Variant = _is_valid_json_dict(main_path + ".bak", required_keys)
	if bak_data is Dictionary:
		return bak_data as Dictionary
	return {}


static func has_battle_save(p_save_dir: String = "user://saves") -> bool:
	return FileAccess.file_exists(p_save_dir.path_join("battle_session.json")) or FileAccess.file_exists(p_save_dir.path_join("battle_session.json.bak"))


func save_player_profile(profile: Dictionary) -> bool:
	var out: Dictionary = profile.duplicate(true)
	if not out.has("version"):
		out["version"] = SAVE_VERSION
	return _write_json_with_backup("player_profile.json", out, PackedStringArray(["version"]))


func load_player_profile() -> Dictionary:
	return _read_json_with_fallback("player_profile.json", PackedStringArray(["version"]))


func serialize_battle_context(ctx: BattleContext) -> Dictionary:
	var turn_arr: Array[int] = ctx.turn_order.duplicate()
	var evts: Array[String] = []
	for e: StringName in ctx.triggered_event_ids:
		evts.append(str(e))

	var hex_cells: Array[Dictionary] = []
	for h: Vector2i in ctx.map_state.get_all_hexes():
		hex_cells.append({"q": h.x, "r": h.y, "terrain": ctx.map_state.get_terrain(h)})

	var raw_fog: Dictionary = ctx.map_state.export_fog_state()
	var fog_out: Dictionary = {"visible": {}, "explored": {}}
	for layer_key: String in ["visible", "explored"]:
		var layer_in: Dictionary = raw_fog.get(layer_key, {}) as Dictionary
		var layer_out: Dictionary = {}
		for fid: Variant in layer_in.keys():
			var pts: Array = []
			for pt: Variant in (layer_in[fid] as Array):
				var v: Vector2i = pt as Vector2i
				pts.append([v.x, v.y])
			layer_out[str(fid)] = pts
		fog_out[layer_key] = layer_out

	var fac_states: Array[Dictionary] = []
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		var slots_out: Array[Dictionary] = []
		for sl: Dictionary in fac.building_slots:
			slots_out.append({"lvl": int(sl.get("lvl", 0)), "s0": bool(sl.get("s0", false)), "s1": bool(sl.get("s1", false))})
		fac_states.append({
			"facility_instance_id": str(fac.facility_instance_id),
			"owner_faction_id": fac.owner_faction_id,
			"building_hp": fac.building_hp,
			"city_level": fac.city_level,
			"turns_unrobbed": fac.turns_unrobbed,
			"just_captured_by_faction": fac.just_captured_by_faction,
			"building_slots": slots_out,
		})

	var unit_states: Array[Dictionary] = []
	for uid: int in ctx.units_order:
		var u: BattleUnit = ctx.units_by_id[uid] as BattleUnit
		var pres: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(u.unit_id)
		var rev_fids: Array[int] = pres.revealed_for_factions.duplicate() if pres != null else ([] as Array[int])
		unit_states.append({
			"unit_id": u.unit_id, "faction_id": u.faction_id,
			"troop_id": u.troop_def.troop_id if u.troop_def != null else 0,
			"general_id": u.general_def.general_id if u.general_def != null else 0,
			"q": u.hex.x, "r": u.hex.y, "facing_dir": u.facing_dir,
			"num_stacks": u.num_stacks, "max_stacks": u.max_stacks,
			"cur_hp": u.cur_hp, "total_max_hp": u.total_max_hp,
			"hp_scale": u.hp_scale, "exp": u.exp, "exp_mult": u.exp_mult,
			"level": u.level, "level_cap": u.level_cap, "current_mp": u.current_mp,
			"tech_hp": u.tech_hp, "tech_attack": u.tech_attack, "tech_defense": u.tech_defense,
			"general_gear_defense": u.general_gear_defense,
			"flat_attack": u.flat_attack, "flat_defense": u.flat_defense,
			"passive_atk_mult": u.passive_atk_mult, "passive_def_pct": u.passive_def_pct,
			"tactic_atk_pct": u.tactic_atk_pct, "tactic_def_pct": u.tactic_def_pct,
			"tactic_turns_remaining": u.tactic_turns_remaining,
			"has_moved": u.has_moved, "has_acted": u.has_acted,
			"has_used_undo_this_turn": u.has_used_undo_this_turn,
			"skill_cooldown_remaining": u.skill_cooldown_remaining,
			"is_embarked": u.is_embarked, "last_ai_behavior": str(u.last_ai_behavior),
			"revealed_for_factions": rev_fids,
			"combat_state": u.combat_state.to_dict(),
		})

	return {
		"version": SAVE_VERSION,
		"stage_id": ctx.stage_def.stage_id if ctx.stage_def != null else 0,
		"current_round": ctx.current_round, "max_rounds": ctx.max_rounds,
		"active_faction_index": ctx.active_faction_index, "turn_order": turn_arr,
		"is_battle_over": ctx.is_battle_over, "winner_faction_id": ctx.winner_faction_id,
		"result_reason": ctx.result_reason, "achieved_stars": ctx.achieved_stars,
		"initial_player_total_hp": ctx.initial_player_total_hp,
		"initial_enemy_unit_count": ctx.initial_enemy_unit_count,
		"enable_economy": ctx.enable_economy,
		"rng_seed": ctx.combat_rng.initial_seed, "rng_state": ctx.combat_rng.get_state_str(),
		"ai_rng_seed": ctx.ai_rng.initial_seed, "ai_rng_state": ctx.ai_rng.get_state_str(),
		"triggered_event_ids": evts, "hex_cell_states": hex_cells, "fog_state": fog_out,
		"facility_states": fac_states, "unit_states": unit_states,
		"faction_economies": _export_faction_economies(ctx),
		"command_history": ctx.command_history.duplicate(true),
		"combat_log": ctx.combat_log.duplicate(true),
	}


func _export_faction_economies(ctx: BattleContext) -> Dictionary:
	var out: Dictionary = {}
	for fid_v: Variant in ctx.factions.keys():
		var fd: Dictionary = ctx.factions[fid_v] as Dictionary
		var tl: Dictionary = fd.get("tech_levels", {}) as Dictionary
		var cds_raw: Dictionary = fd.get("tactic_cooldowns", {}) as Dictionary
		var cds_out: Dictionary = {}
		for tid_k: Variant in cds_raw.keys():
			cds_out[str(tid_k)] = int(cds_raw[tid_k])
		out[str(fid_v)] = {
			"coin": int(fd.get("coin", 0)),
			"food": int(fd.get("food", 0)),
			"tech": int(fd.get("tech", 0)),
			"mana": int(fd.get("mana", 0)),
			"tech_levels": {
				"weapons": int(tl.get("weapons", 0)),
				"armor": int(tl.get("armor", 0)),
				"logistics": int(tl.get("logistics", 0)),
			},
			"tactic_cooldowns": cds_out,
		}
	return out


func deserialize_into_context(data: Dictionary, ctx: BattleContext, registry: DataRegistry) -> bool:
	if data.is_empty() or registry == null or ctx == null:
		return false
	var stage: StageDef = registry.get_stage(int(data.get("stage_id", 0)))
	if stage == null:
		return false

	ctx.init_from_stage(stage, registry, int(data.get("rng_seed", 1258)))
	ctx.current_round = int(data.get("current_round", 1))
	ctx.max_rounds = int(data.get("max_rounds", stage.max_rounds))
	ctx.active_faction_index = int(data.get("active_faction_index", 0))
	ctx.is_battle_over = bool(data.get("is_battle_over", false))
	ctx.winner_faction_id = int(data.get("winner_faction_id", 0))
	ctx.result_reason = str(data.get("result_reason", ""))
	ctx.achieved_stars = int(data.get("achieved_stars", 0))
	ctx.initial_player_total_hp = int(data.get("initial_player_total_hp", ctx.initial_player_total_hp))
	ctx.initial_enemy_unit_count = int(data.get("initial_enemy_unit_count", ctx.initial_enemy_unit_count))
	ctx.enable_economy = bool(data.get("enable_economy", stage.enable_economy))

	ctx.turn_order.clear()
	for fid: Variant in (data.get("turn_order", []) as Array):
		ctx.turn_order.append(int(fid))

	ctx.combat_rng.set_state_str(str(data.get("rng_state", "")))
	ctx.ai_rng.reset_seed(int(data.get("ai_rng_seed", 0)))
	ctx.ai_rng.set_state_str(str(data.get("ai_rng_state", "")))

	ctx.triggered_event_ids.clear()
	for eid: Variant in (data.get("triggered_event_ids", []) as Array):
		ctx.triggered_event_ids.append(StringName(str(eid)))

	for cell_raw: Variant in (data.get("hex_cell_states", []) as Array):
		var cell: Dictionary = cell_raw as Dictionary
		ctx.map_state.set_terrain(Vector2i(int(cell["q"]), int(cell["r"])), int(cell["terrain"]))

	var fog_in: Dictionary = data.get("fog_state", {}) as Dictionary
	var fog_parsed: Dictionary = {"visible": {}, "explored": {}}
	for layer_key: String in ["visible", "explored"]:
		var lin: Dictionary = fog_in.get(layer_key, {}) as Dictionary
		var lout: Dictionary = {}
		for fid_str: Variant in lin.keys():
			var pts: Array[Vector2i] = []
			for pair_raw: Variant in (lin[fid_str] as Array):
				var pair: Array = pair_raw as Array
				pts.append(Vector2i(int(pair[0]), int(pair[1])))
			lout[int(str(fid_str))] = pts
		fog_parsed[layer_key] = lout
	ctx.map_state.import_fog_state(fog_parsed)

	for f_raw: Variant in (data.get("facility_states", []) as Array):
		var fd: Dictionary = f_raw as Dictionary
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_by_id(StringName(str(fd["facility_instance_id"])))
		if fac != null:
			fac.owner_faction_id = int(fd["owner_faction_id"])
			fac.building_hp = int(fd["building_hp"])
			fac.city_level = maxi(1, int(fd.get("city_level", 1)))
			fac.turns_unrobbed = maxi(0, int(fd.get("turns_unrobbed", 1)))
			fac.just_captured_by_faction = int(fd.get("just_captured_by_faction", 0))
			if fd.has("building_slots"):
				fac.building_slots.clear()
				for sr: Variant in (fd["building_slots"] as Array):
					var sd: Dictionary = sr as Dictionary
					fac.building_slots.append({"lvl": int(sd.get("lvl", 0)), "s0": bool(sd.get("s0", false)), "s1": bool(sd.get("s1", false))})

	var eco_in: Dictionary = data.get("faction_economies", {}) as Dictionary
	for fid_str: Variant in eco_in.keys():
		var fid: int = int(str(fid_str))
		if ctx.factions.has(fid):
			var ed: Dictionary = eco_in[fid_str] as Dictionary
			var target_fd: Dictionary = ctx.factions[fid] as Dictionary
			target_fd["coin"] = int(ed.get("coin", target_fd.get("coin", 0)))
			target_fd["food"] = int(ed.get("food", target_fd.get("food", 0)))
			target_fd["tech"] = int(ed.get("tech", target_fd.get("tech", 0)))
			target_fd["mana"] = int(ed.get("mana", target_fd.get("mana", 0)))
			if ed.has("tech_levels"):
				var tl_in: Dictionary = ed["tech_levels"] as Dictionary
				target_fd["tech_levels"] = {
					"weapons": int(tl_in.get("weapons", 0)),
					"armor": int(tl_in.get("armor", 0)),
					"logistics": int(tl_in.get("logistics", 0)),
				}
			if ed.has("tactic_cooldowns"):
				var cds_out: Dictionary = {}
				var cds_in: Dictionary = ed["tactic_cooldowns"] as Dictionary
				for tk: Variant in cds_in.keys():
					cds_out[str(tk)] = int(cds_in[tk])
				target_fd["tactic_cooldowns"] = cds_out

	ctx.units_by_id.clear()
	ctx.units_order.clear()
	for u_raw: Variant in (data.get("unit_states", []) as Array):
		var ud: Dictionary = u_raw as Dictionary
		var tr: TroopDef = registry.get_troop(int(ud.get("troop_id", 0)))
		var gen: GeneralDef = registry.get_general(int(ud.get("general_id", 0))) if int(ud.get("general_id", 0)) > 0 else null
		var u := BattleUnit.new()
		u.setup(int(ud["unit_id"]), int(ud["faction_id"]), tr, Vector2i(int(ud["q"]), int(ud["r"])), maxi(1, int(ud["num_stacks"])), gen, registry.unit_level_table, int(ud.get("facing_dir", 1)))
		u.level = int(ud.get("level", 1))
		u.level_cap = clampi(int(ud.get("level_cap", 6)), 1, 6)
		u.exp = int(ud.get("exp", 0))
		u.exp_mult = float(ud.get("exp_mult", u.exp_mult))
		u.hp_scale = int(ud.get("hp_scale", 100))
		u.num_stacks = int(ud.get("num_stacks", 0))
		u.max_stacks = int(ud.get("max_stacks", u.max_stacks))
		u.tech_hp = int(ud.get("tech_hp", 0))
		u.tech_attack = int(ud.get("tech_attack", 0))
		u.tech_defense = int(ud.get("tech_defense", 0))
		u.general_gear_defense = int(ud.get("general_gear_defense", 0))
		u.flat_attack = int(ud.get("flat_attack", 0))
		u.flat_defense = int(ud.get("flat_defense", 0))
		u.passive_atk_mult = float(ud.get("passive_atk_mult", 1.0))
		u.passive_def_pct = int(ud.get("passive_def_pct", 0))
		u.tactic_atk_pct = int(ud.get("tactic_atk_pct", 0))
		u.tactic_def_pct = int(ud.get("tactic_def_pct", 0))
		u.tactic_turns_remaining = int(ud.get("tactic_turns_remaining", 0))
		u.recalculate_max_hp(registry.unit_level_table)
		u.total_max_hp = int(ud.get("total_max_hp", u.total_max_hp))
		u.cur_hp = int(ud.get("cur_hp", 0))
		u.current_mp = int(ud.get("current_mp", 0))
		u.has_moved = bool(ud.get("has_moved", false))
		u.has_acted = bool(ud.get("has_acted", false))
		u.has_used_undo_this_turn = bool(ud.get("has_used_undo_this_turn", false))
		u.skill_cooldown_remaining = int(ud.get("skill_cooldown_remaining", 0))
		u.is_embarked = bool(ud.get("is_embarked", false))
		u.last_ai_behavior = StringName(str(ud.get("last_ai_behavior", "")))
		u.combat_state.from_dict(ud.get("combat_state", {}) as Dictionary)
		ctx.register_unit(u)
		var pres: BattleMapState.MapUnitPresence = ctx.map_state.get_unit(u.unit_id)
		if pres != null:
			pres.revealed_for_factions.clear()
			for rf: Variant in (ud.get("revealed_for_factions", []) as Array):
				pres.revealed_for_factions.append(int(rf))
	ctx.sync_all_presences()

	ctx.command_history.clear()
	for ch: Variant in (data.get("command_history", []) as Array):
		ctx.command_history.append((ch as Dictionary).duplicate(true))
	ctx.combat_log.clear()
	for cl: Variant in (data.get("combat_log", []) as Array):
		ctx.combat_log.append((cl as Dictionary).duplicate(true))
	return true


func save_battle_session(ctx: BattleContext) -> bool:
	var payload: Dictionary = serialize_battle_context(ctx)
	return _write_json_with_backup("battle_session.json", payload, PackedStringArray(["version", "stage_id", "unit_states"]))


func load_battle_session(ctx: BattleContext, registry: DataRegistry) -> bool:
	var data: Dictionary = _read_json_with_fallback("battle_session.json", PackedStringArray(["version", "stage_id", "unit_states"]))
	if data.is_empty():
		return false
	return deserialize_into_context(data, ctx, registry)
