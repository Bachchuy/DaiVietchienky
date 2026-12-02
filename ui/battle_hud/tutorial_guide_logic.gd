class_name TutorialGuideLogic
extends RefCounted
## Pure state-evaluation and resilient dynamic beacon/button guidance for Chapter 0 tutorials.

const _Pickers := preload("res://ui/battle_hud/tutorial_guide_pickers.gd")


static func has_captured_any_objective(ctx: BattleContext, player_fid: int) -> bool:
	if ctx == null:
		return false
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.is_objective and fac.owner_faction_id == player_fid:
			return true
	return false


static func _net_player_march_count(ctx: BattleContext, player_fid: int) -> int:
	if ctx == null:
		return 0
	var count: int = 0
	for entry: Dictionary in ctx.command_history:
		if int(entry.get("faction_id", 0)) != player_fid:
			continue
		var t: String = str(entry.get("type", ""))
		if t == "march":
			count += 1
		elif t == "undo_march":
			count = maxi(0, count - 1)
	return count


static func _has_player_command(ctx: BattleContext, player_fid: int, cmd_types: Array[String]) -> bool:
	if ctx == null:
		return false
	for entry: Dictionary in ctx.command_history:
		if int(entry.get("faction_id", 0)) == player_fid and cmd_types.has(str(entry.get("type", ""))):
			return true
	return false


static func _has_player_ranged_attack(ctx: BattleContext, player_fid: int) -> bool:
	if ctx == null:
		return false
	for entry: Dictionary in ctx.command_history:
		if int(entry.get("faction_id", 0)) == player_fid and str(entry.get("type", "")) == "attack":
			var u: BattleUnit = ctx.get_unit(int(entry.get("unit_id", 0)))
			if u != null and u.troop_def != null and u.troop_def.max_range > 1:
				return true
	return false


static func _has_chaos_or_trapped_enemy(ctx: BattleContext, player_fid: int) -> bool:
	for eu: BattleUnit in ctx.get_all_units():
		if eu != null and eu.is_alive() and eu.faction_id != player_fid:
			if eu.combat_state.is_chaos() or eu.combat_state.trapped_level >= 1:
				return true
	return false


static func is_step_already_satisfied(step: TutorialStepDef, session: BattleSession) -> bool:
	if step == null or session == null or session.get_context() == null:
		return false
	var ctx: BattleContext = session.get_context()
	var player_fid: int = session.get_player_faction_id()
	if ctx.is_battle_over and ctx.winner_faction_id == player_fid:
		return true
	match step.completion_trigger:
		"march_executed":
			return _net_player_march_count(ctx, player_fid) > 0
		"terrain_move":
			if _net_player_march_count(ctx, player_fid) <= 0:
				return false
			for u: BattleUnit in ctx.get_faction_units(player_fid, true):
				if _Pickers.is_defensive_terrain(ctx.map_state.get_terrain(u.hex)):
					return true
			return false
		"attack_executed":
			return _has_player_command(ctx, player_fid, ["attack"])
		"ranged_attack_executed":
			return _has_player_ranged_attack(ctx, player_fid)
		"flank_or_chaos":
			return _has_chaos_or_trapped_enemy(ctx, player_fid)
		"skill_cast":
			if _has_player_command(ctx, player_fid, ["cast_skill"]):
				return true
			for u: BattleUnit in ctx.get_faction_units(player_fid, true):
				if u.general_def != null and u.skill_cooldown_remaining > 0:
					return true
		"recruit_or_replenish":
			return _has_player_command(ctx, player_fid, ["recruit", "replenish", "build_district", "build_sub", "upgrade_city"])
		"tactic_applied":
			if _has_player_command(ctx, player_fid, ["apply_tactic"]):
				return true
			if ctx.registry != null:
				for tac: TacticDef in ctx.registry.tactics:
					if tac != null and BattleTechAndTactics.get_tactic_cooldown(ctx, player_fid, tac.tactic_id) > 0:
						return true
		"facility_captured":
			return has_captured_any_objective(ctx, player_fid)
		"battle_won", "end_turn":
			return ctx.is_battle_over and ctx.winner_faction_id == player_fid
	return false


static func matches_command_trigger(
		step: TutorialStepDef,
		command_type: StringName,
		result: Dictionary,
		session: BattleSession
) -> bool:
	if step == null or session == null or session.get_context() == null:
		return false
	var ctx: BattleContext = session.get_context()
	var player_fid: int = session.get_player_faction_id()
	match step.completion_trigger:
		"march_executed":
			return command_type == &"march" and bool(result.get("ok", false))
		"attack_executed":
			return command_type == &"attack" and bool(result.get("ok", false))
		"ranged_attack_executed":
			if command_type == &"attack" and bool(result.get("ok", false)):
				var au: BattleUnit = ctx.get_unit(int(result.get("attacker_id", 0)))
				return au != null and au.troop_def != null and au.troop_def.max_range > 1
		"terrain_move":
			if command_type == &"march" and bool(result.get("ok", false)):
				var u: BattleUnit = ctx.get_unit(int(result.get("unit_id", 0)))
				return u != null and _Pickers.is_defensive_terrain(ctx.map_state.get_terrain(u.hex))
		"flank_or_chaos":
			if command_type == &"attack" and bool(result.get("ok", false)) and bool(result.get("is_flank", false)):
				return true
			if command_type == &"march" or command_type == &"attack":
				return _has_chaos_or_trapped_enemy(ctx, player_fid)
		"skill_cast":
			return command_type == &"cast_skill" and bool(result.get("ok", false))
		"recruit_or_replenish":
			return command_type in [&"recruit", &"replenish", &"build_district", &"build_sub", &"upgrade_city"] and bool(result.get("ok", false))
		"tactic_applied":
			return command_type == &"apply_tactic" and bool(result.get("ok", false))
		"facility_captured":
			return has_captured_any_objective(ctx, player_fid)
		"end_turn":
			return command_type == &"end_turn"
	return false


static func needs_end_turn_for_step(step: TutorialStepDef, session: BattleSession) -> bool:
	if step == null or session == null or session.get_context() == null:
		return false
	if not session.is_player_turn() or session.is_ai_busy() or session.is_battle_over():
		return false
	var ctx: BattleContext = session.get_context()
	var units: Array[BattleUnit] = ctx.get_faction_units(session.get_player_faction_id(), true)
	if units.is_empty():
		return false
	match step.completion_trigger:
		"skill_cast":
			var has_eligible_general: bool = false
			for u: BattleUnit in units:
				if u.general_def != null and not u.general_def.unique_skill_id.is_empty() and u.skill_cooldown_remaining == 0:
					has_eligible_general = true
					if not u.has_acted and not BattleInputRules.compute_skill_target_hexes(ctx, u).is_empty():
						return false
			return has_eligible_general
		"ranged_attack_executed":
			var has_ranged: bool = false
			for u: BattleUnit in units:
				if u.troop_def != null and u.troop_def.max_range > 1:
					has_ranged = true
					if not u.has_acted and u.combat_state.can_attack():
						return false
			return has_ranged
		"terrain_move", "march_executed":
			for u: BattleUnit in units:
				if not u.has_acted and not u.has_moved and u.combat_state.can_march() and u.current_mp > 0:
					return false
			return true
		"attack_executed", "flank_or_chaos":
			for u: BattleUnit in units:
				if not u.has_acted:
					return false
			return true
	return false


static func compute_guidance(
		step: TutorialStepDef,
		session: BattleSession,
		fsm: BattleInputFSM,
		has_inspectable: bool = true
) -> Dictionary:
	if step == null:
		return _empty_guidance()
	if needs_end_turn_for_step(step, session):
		return _btn_only(&"end_turn")

	var ctx: BattleContext = session.get_context() if session != null else null
	var player_fid: int = session.get_player_faction_id() if session != null else 1
	var sel_u: BattleUnit = ctx.get_unit(fsm.selected_unit_id) if (ctx != null and fsm != null and fsm.selected_unit_id >= 0) else null
	var has_src: bool = step.target_hex_odd_r.x >= 0 and step.target_hex_odd_r.y >= 0
	var has_dst: bool = step.destination_hex_odd_r.x >= 0 and step.destination_hex_odd_r.y >= 0
	var src_ax: Vector2i = HexMath.odd_r_to_axial(step.target_hex_odd_r) if has_src else Vector2i(-999, -999)
	var dst_ax: Vector2i = HexMath.odd_r_to_axial(step.destination_hex_odd_r) if has_dst else Vector2i(-999, -999)

	match step.completion_trigger:
		"unit_selected":
			var u0: BattleUnit = _Pickers.pick_ready_unit(ctx, player_fid, src_ax, false)
			var u0_odd: Vector2i = HexMath.axial_to_odd_r(u0.hex) if u0 != null else step.target_hex_odd_r
			return _beacon(u0_odd, step.beacon_label if not step.beacon_label.is_empty() else "CHỌN QUÂN", Vector2i(-1, -1), step.highlight_button_id)

		"unit_inspected":
			if not has_inspectable and sel_u == null:
				var ui_u: BattleUnit = _Pickers.pick_ready_unit(ctx, player_fid, Vector2i(-999, -999), false)
				if ui_u != null:
					return _beacon(HexMath.axial_to_odd_r(ui_u.hex), "CHỌN QUÂN", Vector2i(-1, -1), &"")
			return _btn_only(step.highlight_button_id)

		"skill_cast":
			return _guide_skill_step(step, ctx, player_fid, sel_u, fsm)

		"march_executed", "terrain_move":
			return _guide_march_step(step, ctx, player_fid, sel_u, fsm, has_src, has_dst, src_ax, dst_ax)

		"attack_executed", "ranged_attack_executed":
			return _guide_attack_step(step, ctx, player_fid, sel_u, fsm, has_src, has_dst, src_ax, dst_ax)

		"flank_or_chaos":
			return _guide_flank_step(step, ctx, player_fid, sel_u, fsm, has_src, has_dst, src_ax, dst_ax)

		"recruit_or_replenish":
			var fac_hex: Vector2i = _Pickers.find_player_manageable_facility_hex(ctx, player_fid, src_ax)
			if fac_hex.x > -900:
				var f_odd: Vector2i = HexMath.axial_to_odd_r(fac_hex)
				var btn: StringName = &"city" if (sel_u != null and sel_u.hex == fac_hex) else step.highlight_button_id
				return _beacon(f_odd, step.beacon_label if not step.beacon_label.is_empty() else "CHẠM THÀNH", Vector2i(-1, -1), btn)

		"facility_captured":
			var obj_hex: Vector2i = _Pickers.find_target_objective_hex(ctx, player_fid, src_ax)
			if obj_hex.x > -900:
				return _beacon(HexMath.axial_to_odd_r(obj_hex), step.beacon_label if not step.beacon_label.is_empty() else "CHIẾM ĐỒN", Vector2i(-1, -1), step.highlight_button_id)

	if has_src:
		var lbl: String = step.beacon_label if not step.beacon_label.is_empty() else "ĐÂY"
		return _beacon(step.target_hex_odd_r, lbl, step.destination_hex_odd_r if has_dst else Vector2i(-1, -1), step.highlight_button_id)
	return _btn_only(step.highlight_button_id)


static func _guide_skill_step(
		step: TutorialStepDef, ctx: BattleContext, player_fid: int, sel_u: BattleUnit, fsm: BattleInputFSM
) -> Dictionary:
	var skill_u: BattleUnit = _Pickers.find_ready_skill_unit(ctx, player_fid, sel_u)
	var tgt_odd: Vector2i = HexMath.axial_to_odd_r(skill_u.hex) if skill_u != null else step.target_hex_odd_r
	if fsm != null and fsm.current_state == BattleInputFSM.State.SKILL_TARGETING and not fsm.skill_hexes.is_empty():
		var sk_odd: Vector2i = HexMath.axial_to_odd_r(fsm.skill_hexes[0])
		return _beacon(sk_odd, "CHẠM XÁC NHẬN", Vector2i(-1, -1), &"")
	if ctx != null and sel_u != null and not BattleInputRules.compute_skill_target_hexes(ctx, sel_u).is_empty():
		return {"show_beacon": false, "world_odd_r": tgt_odd, "dest_odd_r": Vector2i(-1, -1), "label": "", "button_id": step.highlight_button_id, "focus_odd_r": tgt_odd}
	var sk_lbl: String = step.beacon_label if not step.beacon_label.is_empty() else "CHỌN TƯỚNG"
	return _beacon(tgt_odd, sk_lbl, Vector2i(-1, -1), &"")


static func _guide_march_step(
		step: TutorialStepDef, ctx: BattleContext, player_fid: int, sel_u: BattleUnit,
		fsm: BattleInputFSM, has_src: bool, has_dst: bool, src_ax: Vector2i, dst_ax: Vector2i
) -> Dictionary:
	var is_terr: bool = step.completion_trigger == "terrain_move"
	var pref_dest: Vector2i = dst_ax if has_dst else (src_ax if has_src else Vector2i(-999, -999))
	if sel_u != null and not sel_u.has_acted and not sel_u.has_moved and sel_u.combat_state.can_march() and sel_u.current_mp > 0:
		var mv: Array[Vector2i] = _Pickers.get_reachable(ctx, sel_u, fsm)
		if not mv.is_empty():
			if mv.has(pref_dest) and (not is_terr or _Pickers.is_defensive_terrain(ctx.map_state.get_terrain(pref_dest))):
				return _beacon(HexMath.axial_to_odd_r(pref_dest), "ĐI TỚI", Vector2i(-1, -1), step.highlight_button_id)
			var best_hex: Vector2i = _Pickers.pick_best_move_hex(ctx, sel_u, mv, is_terr)
			return _beacon(HexMath.axial_to_odd_r(best_hex), "VÀO ĐỊA HÌNH" if is_terr else "ĐI TỚI", Vector2i(-1, -1), step.highlight_button_id)

	var mover: BattleUnit = _Pickers.pick_ready_unit(ctx, player_fid, src_ax if has_dst else Vector2i(-999, -999), true)
	if mover != null:
		return _beacon(HexMath.axial_to_odd_r(mover.hex), "CHỌN QUÂN", Vector2i(-1, -1), step.highlight_button_id)
	return _btn_only(step.highlight_button_id)


static func _guide_attack_step(
		step: TutorialStepDef, ctx: BattleContext, player_fid: int, sel_u: BattleUnit,
		fsm: BattleInputFSM, has_src: bool, has_dst: bool, src_ax: Vector2i, dst_ax: Vector2i
) -> Dictionary:
	var need_ranged: bool = step.completion_trigger == "ranged_attack_executed"
	var sel_ok: bool = sel_u != null and not sel_u.has_acted and sel_u.combat_state.can_attack() and (not need_ranged or (sel_u.troop_def != null and sel_u.troop_def.max_range > 1))
	if sel_ok:
		var atk_hexes: Array[Vector2i] = _Pickers.get_attackable(ctx, sel_u, fsm)
		if not atk_hexes.is_empty():
			var atk_tgt: Vector2i = src_ax if (not has_dst and has_src and atk_hexes.has(src_ax)) else atk_hexes[0]
			return _beacon(HexMath.axial_to_odd_r(atk_tgt), "BẮN ĐỊCH" if need_ranged else "ĐÁNH ĐỊCH", Vector2i(-1, -1), step.highlight_button_id)
		if not sel_u.has_moved:
			var mv: Array[Vector2i] = _Pickers.get_reachable(ctx, sel_u, fsm)
			if has_dst and sel_u.hex == src_ax and mv.has(dst_ax):
				return _beacon(step.destination_hex_odd_r, "ĐI TỚI", Vector2i(-1, -1), step.highlight_button_id)
			var approach: Vector2i = _Pickers.pick_attack_approach_hex(ctx, sel_u, mv)
			if approach.x > -900:
				return _beacon(HexMath.axial_to_odd_r(approach), "ÁP SÁT ĐỊCH", Vector2i(-1, -1), step.highlight_button_id)

	var best_u: BattleUnit = _Pickers.pick_ready_attacker(ctx, player_fid, need_ranged, src_ax if has_dst else Vector2i(-999, -999))
	if best_u != null:
		return _beacon(HexMath.axial_to_odd_r(best_u.hex), "CHỌN NỎ BINH" if need_ranged else "CHỌN QUÂN", Vector2i(-1, -1), step.highlight_button_id)
	return _btn_only(step.highlight_button_id)


static func _guide_flank_step(
		step: TutorialStepDef, ctx: BattleContext, player_fid: int, sel_u: BattleUnit,
		fsm: BattleInputFSM, has_src: bool, has_dst: bool, src_ax: Vector2i, dst_ax: Vector2i
) -> Dictionary:
	if sel_u != null and not sel_u.has_acted:
		var atk_hexes: Array[Vector2i] = _Pickers.get_attackable(ctx, sel_u, fsm)
		var allies: Array[int] = ctx.get_allied_factions(player_fid)
		var all_units: Array[BattleUnit] = ctx.get_all_units()
		for ah: Vector2i in atk_hexes:
			var enemy: BattleUnit = ctx.get_unit_at(ah)
			if enemy != null and MoraleEngine.is_flanking_attack(sel_u, enemy, all_units, allies):
				return _beacon(HexMath.axial_to_odd_r(ah), "ĐÁNH ĐỊCH", Vector2i(-1, -1), step.highlight_button_id)
		if not sel_u.has_moved:
			var mv: Array[Vector2i] = _Pickers.get_reachable(ctx, sel_u, fsm)
			if has_dst and sel_u.hex == src_ax and mv.has(dst_ax):
				return _beacon(step.destination_hex_odd_r, "ĐI TỚI", Vector2i(-1, -1), step.highlight_button_id)
			var pincer_hex: Vector2i = _Pickers.pick_pincer_move_hex(ctx, sel_u, mv)
			if pincer_hex.x > -900:
				return _beacon(HexMath.axial_to_odd_r(pincer_hex), "KẸP 2 ĐẦU", Vector2i(-1, -1), step.highlight_button_id)
		if not atk_hexes.is_empty():
			return _beacon(HexMath.axial_to_odd_r(atk_hexes[0]), "ĐÁNH ĐỊCH", Vector2i(-1, -1), step.highlight_button_id)

	var flanker: BattleUnit = _Pickers.pick_ready_unit(
		ctx,
		player_fid,
		src_ax if (has_src and ctx != null and ctx.get_unit_at(src_ax) != null) else (dst_ax if has_dst else Vector2i(-999, -999)),
		false
	)
	if flanker != null:
		var lbl: String = step.beacon_label if (has_src and flanker.hex == src_ax and not step.beacon_label.is_empty()) else "CHỌN QUÂN"
		var dst_show: Vector2i = step.destination_hex_odd_r if (has_dst and flanker.hex == src_ax) else Vector2i(-1, -1)
		return _beacon(HexMath.axial_to_odd_r(flanker.hex), lbl, dst_show, step.highlight_button_id)
	return _btn_only(step.highlight_button_id)


static func _beacon(world_odd: Vector2i, lbl: String, dest_odd: Vector2i, btn_id: StringName) -> Dictionary:
	return {
		"show_beacon": world_odd.x >= 0 and world_odd.y >= 0,
		"world_odd_r": world_odd,
		"dest_odd_r": dest_odd,
		"label": lbl,
		"button_id": btn_id,
		"focus_odd_r": world_odd,
	}


static func _btn_only(btn_id: StringName) -> Dictionary:
	return {
		"show_beacon": false,
		"world_odd_r": Vector2i(-1, -1),
		"dest_odd_r": Vector2i(-1, -1),
		"label": "",
		"button_id": btn_id,
		"focus_odd_r": Vector2i(-1, -1),
	}


static func _empty_guidance() -> Dictionary:
	return _btn_only(&"")
