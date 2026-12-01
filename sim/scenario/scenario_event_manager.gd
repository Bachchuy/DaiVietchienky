class_name ScenarioEventManager
extends RefCounted
## Evaluates scripted ScenarioEventDef triggers (AND/OR conditions) and executes 5 deterministic actions.


static func evaluate_phase(ctx: BattleContext, phase: StringName, action_callback: Callable = Callable()) -> Array[Dictionary]:
	var outputs: Array[Dictionary] = []
	if ctx == null or ctx.stage_def == null:
		return outputs

	for evt: ScenarioEventDef in ctx.stage_def.scripted_events:
		if evt == null or evt.trigger_phase != phase:
			continue
		if evt.trigger_round > 0 and ctx.current_round < evt.trigger_round:
			continue
		if evt.once and ctx.triggered_event_ids.has(evt.event_id):
			continue
		if not _evaluate_conditions(ctx, evt):
			continue

		if not ctx.triggered_event_ids.has(evt.event_id):
			ctx.triggered_event_ids.append(evt.event_id)

		for raw_act: Dictionary in evt.actions:
			var act_out: Dictionary = _execute_action(ctx, evt.event_id, raw_act)
			if not act_out.is_empty():
				outputs.append(act_out)
				ctx.last_event_outputs.append(act_out)
				if action_callback.is_valid():
					action_callback.call(act_out)
	return outputs


static func _evaluate_conditions(ctx: BattleContext, evt: ScenarioEventDef) -> bool:
	if evt.conditions.is_empty():
		return true
	var use_or: bool = evt.condition_logic.strip_edges().to_upper() == "OR"
	for cond_expr: String in evt.conditions:
		var matched: bool = _evaluate_single_condition(ctx, cond_expr.strip_edges())
		if use_or and matched:
			return true
		if not use_or and not matched:
			return false
	return not use_or


static func _evaluate_single_condition(ctx: BattleContext, expr: String) -> bool:
	if expr.is_empty():
		return true
	if expr.begins_with("round>="):
		return ctx.current_round >= int(expr.substr(7))
	if expr.begins_with("round=="):
		return ctx.current_round == int(expr.substr(7))
	if expr.begins_with("round<="):
		return ctx.current_round <= int(expr.substr(7))
	if expr.begins_with("facility_owner:"):
		var body: String = expr.substr(15)
		if body.contains("!="):
			var parts: PackedStringArray = body.split("!=", false, 1)
			if parts.size() == 2:
				var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_by_id(StringName(parts[0]))
				return fac != null and fac.owner_faction_id != int(parts[1])
		elif body.contains("=="):
			var parts: PackedStringArray = body.split("==", false, 1)
			if parts.size() == 2:
				var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_by_id(StringName(parts[0]))
				return fac != null and fac.owner_faction_id == int(parts[1])
		return false
	if expr.begins_with("general_dead:"):
		var gid: int = int(expr.substr(13))
		return not _is_general_alive(ctx, gid)
	if expr.begins_with("general_alive:"):
		var gid: int = int(expr.substr(14))
		return _is_general_alive(ctx, gid)
	if expr.begins_with("unit_in_area:"):
		var parts: PackedStringArray = expr.substr(13).split(":", false)
		if parts.size() >= 2:
			var area_hexes: Array[Vector2i] = ctx.map_state.get_named_area(StringName(parts[0]))
			var target_fid: int = int(parts[1])
			for h: Vector2i in area_hexes:
				var u: BattleUnit = ctx.get_unit_at(h)
				if u != null and u.is_alive() and (target_fid <= 0 or u.faction_id == target_fid):
					return true
		return false
	if expr.begins_with("event_triggered:"):
		var target_evt := StringName(expr.substr(16))
		return ctx.triggered_event_ids.has(target_evt)
	return false


static func _is_general_alive(ctx: BattleContext, general_id: int) -> bool:
	for uid: int in ctx.units_order:
		var u: BattleUnit = ctx.units_by_id.get(uid, null) as BattleUnit
		if u != null and u.is_alive() and u.general_def != null and u.general_def.general_id == general_id:
			return true
	return false


static func _execute_action(ctx: BattleContext, event_id: StringName, act: Dictionary) -> Dictionary:
	var act_type: String = str(act.get("type", ""))
	match act_type:
		"CameraFocus":
			return {
				"type": "CameraFocus",
				"event_id": event_id,
				"hex": HexMath.odd_r_to_axial(_parse_vec2i(act.get("hex", Vector2i.ZERO))),
				"duration": float(act.get("duration", 1.0)),
			}
		"PlayDialogue":
			return _exec_play_dialogue(ctx, event_id, act)
		"AlterTerrain":
			return _exec_alter_terrain(ctx, event_id, act)
		"ApplyAreaEffect":
			return _exec_apply_area_effect(ctx, event_id, act)
		"SpawnReinforcements":
			return _exec_spawn_reinforcements(ctx, event_id, act)
	return {}


static func _exec_play_dialogue(ctx: BattleContext, event_id: StringName, act: Dictionary) -> Dictionary:
	var dlg_id := StringName(str(act.get("dialogue_id", "")))
	var line: DialogueLineDef = null
	if ctx.stage_def != null:
		for d: DialogueLineDef in ctx.stage_def.dialogues:
			if d != null and d.dialogue_id == dlg_id:
				line = d
				break
	return {
		"type": "PlayDialogue",
		"event_id": event_id,
		"dialogue_id": dlg_id,
		"speaker_general_id": line.speaker_general_id if line != null else 0,
		"speaker_name": line.speaker_name if line != null else "",
		"text": line.text if line != null else "",
	}


static func _exec_alter_terrain(ctx: BattleContext, event_id: StringName, act: Dictionary) -> Dictionary:
	var terrain_val: int = int(act.get("terrain", BattleMapState.TerrainType.PLAINS))
	var target_hexes: Array[Vector2i] = _resolve_action_hexes(ctx, act)
	var changed: Array[Vector2i] = []
	for ax: Vector2i in target_hexes:
		if ctx.map_state.is_valid_hex(ax):
			ctx.map_state.set_terrain(ax, terrain_val)
			changed.append(ax)
	if not changed.is_empty():
		ctx.navigator.sync_graph(ctx.map_state)
		for fid: int in ctx.turn_order:
			ctx.map_state.recompute_fog(fid, ctx.get_allied_factions(fid))
	return {
		"type": "AlterTerrain",
		"event_id": event_id,
		"hexes": changed,
		"terrain": terrain_val,
	}


static func _exec_apply_area_effect(ctx: BattleContext, event_id: StringName, act: Dictionary) -> Dictionary:
	var area_id := StringName(str(act.get("area_id", "")))
	var target_fid: int = int(act.get("faction", 0))
	var target_hexes: Array[Vector2i] = _resolve_action_hexes(ctx, act)
	var gen_id: int = int(act.get("general_id", 0))
	if gen_id > 0:
		var rad: int = maxi(0, int(act.get("radius", 2)))
		for uid: int in ctx.units_order:
			var gu: BattleUnit = ctx.units_by_id.get(uid, null) as BattleUnit
			if gu != null and gu.is_alive() and gu.general_def != null and gu.general_def.general_id == gen_id:
				for h: Vector2i in HexMath.collect_hex_disk(gu.hex, rad):
					if ctx.map_state.is_valid_hex(h) and not target_hexes.has(h):
						target_hexes.append(h)
	var affected_ids: Array[int] = []

	for ax: Vector2i in target_hexes:
		var u: BattleUnit = ctx.get_unit_at(ax)
		if u == null or not u.is_alive():
			continue
		if target_fid > 0 and u.faction_id != target_fid:
			continue
		if act.has("set_morale"):
			u.combat_state.morale = maxi(u.combat_state.morale, clampi(int(act.get("set_morale", UnitCombatState.MoraleLevel.HIGH)), 0, 3))
		if act.has("morale_delta"):
			u.combat_state.shift_morale(int(act.get("morale_delta", 0)))
		if int(act.get("chaos_turns", 0)) > 0:
			u.combat_state.apply_chaos(int(act.get("chaos_turns", 1)))
		if int(act.get("march_disabled_turns", 0)) > 0:
			u.combat_state.march_disabled_turns = maxi(u.combat_state.march_disabled_turns, int(act.get("march_disabled_turns", 0)))
		if int(act.get("attack_disabled_turns", 0)) > 0:
			u.combat_state.attack_disabled_turns = maxi(u.combat_state.attack_disabled_turns, int(act.get("attack_disabled_turns", 0)))
		if int(act.get("skill_disabled_turns", 0)) > 0:
			u.combat_state.skill_disabled_turns = maxi(u.combat_state.skill_disabled_turns, int(act.get("skill_disabled_turns", 0)))
		var hp_delta: int = int(act.get("hp_delta", 0))
		if hp_delta < 0:
			u.apply_damage(-hp_delta)
		elif hp_delta > 0:
			u.heal_hp(hp_delta)
		ctx.sync_unit_presence(u)
		affected_ids.append(u.unit_id)

	return {
		"type": "ApplyAreaEffect",
		"event_id": event_id,
		"area_id": area_id,
		"affected_unit_ids": affected_ids,
	}


static func _exec_spawn_reinforcements(ctx: BattleContext, event_id: StringName, act: Dictionary) -> Dictionary:
	var troop_id: int = int(act.get("troop_id", 0))
	var troop: TroopDef = ctx.registry.get_troop(troop_id) if ctx.registry != null else null
	if troop == null:
		return {}
	var faction_id: int = int(act.get("faction", 1))
	var general_id: int = int(act.get("general_id", 0))
	var gen: GeneralDef = ctx.registry.get_general(general_id) if (ctx.registry != null and general_id > 0) else null
	var target_ax: Vector2i = HexMath.odd_r_to_axial(_parse_vec2i(act.get("hex", Vector2i.ZERO)))
	var policy: String = str(act.get("policy", "find_nearest_free_hex"))
	var max_radius: int = 0 if policy == "exact" else 6

	var probe := BattleMapState.MapUnitPresence.new()
	probe.faction_id = faction_id
	probe.troop_def = troop
	probe.general_fond_terrain = gen.fond_terrain if gen != null else -1

	var spawn_hex: Vector2i = _find_spawn_hex(ctx, target_ax, probe, max_radius)
	if not ctx.map_state.is_valid_hex(spawn_hex):
		return {}

	var uid: int = int(act.get("unit_id", 0))
	if uid <= 0 or ctx.units_by_id.has(uid):
		uid = _next_free_unit_id(ctx)
	var cap: int = BattleUnit.GENERAL_MAX_STACKS if gen != null else troop.max_stack
	var stacks: int = clampi(int(act.get("num_stacks", cap)), 1, cap)
	var facing: int = int(act.get("facing", 1))
	var lv_tbl: UnitLevelTableDef = ctx.registry.unit_level_table if ctx.registry != null else null

	var unit := BattleUnit.new()
	unit.setup(uid, faction_id, troop, spawn_hex, stacks, gen, lv_tbl, facing)
	var morale_tbl: MoraleTableDef = ctx.registry.morale_table if ctx.registry != null else null
	unit.begin_turn(morale_tbl)
	if act.has("initial_morale"):
		unit.combat_state.morale = clampi(int(act.get("initial_morale", UnitCombatState.MoraleLevel.NORMAL)), 0, 3)
		unit.current_mp = unit.calc_turn_mobility(morale_tbl)
	ctx.register_unit(unit)
	var player_fid: int = ctx.stage_def.player_faction_id if ctx.stage_def != null else 1
	if unit.faction_id == player_fid:
		ctx.initial_player_total_hp += unit.total_max_hp
	elif not ctx.get_allied_factions(player_fid).has(unit.faction_id):
		ctx.initial_enemy_unit_count += 1
	for fid: int in ctx.turn_order:
		ctx.map_state.recompute_fog(fid, ctx.get_allied_factions(fid))
	return {
		"type": "SpawnReinforcements",
		"event_id": event_id,
		"unit_id": uid,
		"faction_id": faction_id,
		"troop_id": troop_id,
		"hex": spawn_hex,
	}


static func _find_spawn_hex(ctx: BattleContext, center: Vector2i, probe: BattleMapState.MapUnitPresence, max_radius: int) -> Vector2i:
	for radius: int in range(0, max_radius + 1):
		for candidate: Vector2i in HexMath.collect_hex_ring(center, radius):
			if not ctx.map_state.is_valid_hex(candidate):
				continue
			if ctx.get_unit_at(candidate) != null:
				continue
			if ctx.map_state.get_terrain_move_cost(candidate, probe) != BattleMapState.IMPASSABLE:
				return candidate
	return Vector2i(-999, -999)


static func _next_free_unit_id(ctx: BattleContext) -> int:
	var max_id: int = 100
	for uid: int in ctx.units_order:
		max_id = maxi(max_id, uid)
	return max_id + 1


static func _resolve_action_hexes(ctx: BattleContext, act: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var area_id := StringName(str(act.get("area_id", "")))
	if not area_id.is_empty():
		for h: Vector2i in ctx.map_state.get_named_area(area_id):
			if not out.has(h):
				out.append(h)
	if act.has("hex"):
		var ax: Vector2i = HexMath.odd_r_to_axial(_parse_vec2i(act.get("hex")))
		if not out.has(ax):
			out.append(ax)
	if act.has("hexes") and act.get("hexes") is Array:
		for raw_h: Variant in (act.get("hexes") as Array):
			var ax: Vector2i = HexMath.odd_r_to_axial(_parse_vec2i(raw_h))
			if not out.has(ax):
				out.append(ax)
	return out


static func _parse_vec2i(v: Variant) -> Vector2i:
	if v is Vector2i:
		return v as Vector2i
	if v is Array and (v as Array).size() >= 2:
		var arr: Array = v as Array
		return Vector2i(int(arr[0]), int(arr[1]))
	if v is Dictionary:
		var d: Dictionary = v as Dictionary
		return Vector2i(int(d.get("x", 0)), int(d.get("y", 0)))
	return Vector2i.ZERO
