class_name BattleGameController
extends RefCounted
## Orchestrates the 7-phase Battle Loop, Command validation/execution, Replay, and Victory/Round limits (GDD v4.0 §2.2).

var ctx: BattleContext = BattleContext.new()
var _last_march_cmd: BattleCommands.MarchCommand = null
var on_event_callback: Callable = Callable()


func start_battle(stage: StageDef, registry: DataRegistry, seed_val: int = 1258) -> void:
	_last_march_cmd = null
	ctx.init_from_stage(stage, registry, seed_val)
	_begin_round()
	_begin_faction_turn()


func _emit_loop_event(event_name: StringName, payload: Dictionary = {}) -> void:
	if on_event_callback.is_valid():
		on_event_callback.call(event_name, payload)


func _begin_round() -> void:
	if ctx.current_round > 1:
		for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
			fac.turns_unrobbed = mini(3, fac.turns_unrobbed + 1)
	_run_scenario_phase(&"RoundStart")
	_evaluate_victory(false)
	_emit_loop_event(&"round_started", {"round": ctx.current_round})


func _begin_faction_turn() -> void:
	var active_fid: int = ctx.get_active_faction_id()
	if ctx.factions.has(active_fid):
		var fd: Dictionary = ctx.factions[active_fid] as Dictionary
		var cds: Dictionary = fd.get("tactic_cooldowns", {}) as Dictionary
		var next_cds: Dictionary = {}
		for tid_k: Variant in cds.keys():
			var rem: int = int(cds[tid_k]) - 1
			if rem > 0:
				next_cds[tid_k] = rem
		fd["tactic_cooldowns"] = next_cds
	if ctx.enable_economy and ctx.current_round > 1:
		BattleEconomy.apply_turn_economy(ctx, active_fid)
	var morale_tbl: MoraleTableDef = ctx.registry.morale_table if ctx.registry != null else null
	for u: BattleUnit in ctx.get_faction_units(active_fid, true):
		u.begin_turn(morale_tbl)
		ctx.sync_unit_presence(u)

	var lv_tbl: UnitLevelTableDef = ctx.registry.unit_level_table if ctx.registry != null else null
	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.owner_faction_id == active_fid and fac.is_military:
			if fac.city_recovery > 0:
				fac.recover_building_hp()
			var bonuses: Dictionary = BattleEconomy.get_city_bonuses(fac)
			var extra_pct: int = int(bonuses.get("city_recover_pct", 0))
			if extra_pct > 0 and fac.max_hp > 0:
				fac.building_hp = mini(fac.max_hp, fac.building_hp + maxi(1, int(fac.max_hp * extra_pct / 100)))
			var exp_bonus: int = int(bonuses.get("garrison_exp_bonus", 0))
			if exp_bonus > 0:
				var gar: BattleUnit = ctx.get_unit_at(fac.hex)
				if gar != null and gar.is_alive() and gar.faction_id == active_fid:
					gar.gain_exp(exp_bonus, lv_tbl)

	_recompute_active_and_player_fog(active_fid)
	_run_scenario_phase(&"TurnStart")
	_evaluate_victory(false)
	_emit_loop_event(&"faction_turn_started", {"round": ctx.current_round, "faction_id": active_fid})


func _recompute_active_and_player_fog(active_fid: int) -> void:
	ctx.map_state.recompute_fog(active_fid, ctx.get_allied_factions(active_fid))
	if ctx.stage_def != null:
		var pfid: int = ctx.stage_def.player_faction_id
		if pfid != active_fid:
			ctx.map_state.recompute_fog(pfid, ctx.get_allied_factions(pfid))


func submit_command(cmd: BattleCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "reason": "Null command"}
	if ctx.is_battle_over:
		return {"ok": false, "reason": "Battle is already over"}

	var check: Dictionary = cmd.validate(ctx)
	if not bool(check.get("ok", false)):
		return check

	ctx.command_history.append(cmd.to_dict())

	if cmd is BattleCommands.EndTurnCommand:
		_last_march_cmd = null
		_advance_turn()
		return {"ok": true, "round": ctx.current_round, "active_faction_id": ctx.get_active_faction_id(), "is_battle_over": ctx.is_battle_over}

	var res: Dictionary = cmd.execute(ctx)
	if not bool(res.get("ok", false)):
		return res

	if cmd is BattleCommands.MarchCommand and cmd.can_undo():
		_last_march_cmd = cmd as BattleCommands.MarchCommand
	elif cmd is BattleCommands.WaitCommand and (cmd as BattleCommands.WaitCommand).is_auto_wait and _last_march_cmd != null and _last_march_cmd.unit_id == (cmd as BattleCommands.WaitCommand).unit_id:
		_last_march_cmd._auto_waited = true
	else:
		_last_march_cmd = null

	if _run_scenario_phase(&"AfterAction") > 0:
		_last_march_cmd = null
	_evaluate_victory(false)
	_emit_loop_event(&"command_executed", {"type": str(cmd.command_type), "result": res})
	return res


func can_undo_last_march() -> bool:
	return (
		not ctx.is_battle_over
		and _last_march_cmd != null
		and _last_march_cmd.can_undo()
		and _last_march_cmd.actor_faction_id == ctx.get_active_faction_id()
	)


func undo_last_march() -> Dictionary:
	if not can_undo_last_march():
		return {"ok": false, "reason": "No undoable march"}
	var res: Dictionary = _last_march_cmd.undo(ctx)
	if bool(res.get("ok", false)):
		ctx.command_history.append({"type": "undo_march", "faction_id": ctx.get_active_faction_id()})
		_last_march_cmd = null
		_emit_loop_event(&"march_undone", res)
	return res


func _advance_turn() -> void:
	_end_faction_turn()
	ctx.active_faction_index += 1
	var started_new_round: bool = false
	if ctx.active_faction_index >= ctx.turn_order.size():
		ctx.active_faction_index = 0
		_end_round()
		started_new_round = true

	if not ctx.is_battle_over:
		if started_new_round:
			_begin_round()
		_begin_faction_turn()


func _end_faction_turn() -> void:
	var active_fid: int = ctx.get_active_faction_id()
	var starving: bool = ctx.is_faction_starving(active_fid)
	var allies: Array[int] = ctx.get_allied_factions(active_fid)
	var all_units: Array[BattleUnit] = ctx.get_all_units()

	for u: BattleUnit in ctx.get_faction_units(active_fid, true):
		if not starving:
			var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(u.hex)
			if fac != null and fac.owner_faction_id == active_fid and fac.has_active_wall():
				var extra_rec: int = int(BattleEconomy.get_city_bonuses(fac).get("army_recover_bonus_pct", 0))
				u.apply_army_recovery(fac.army_recovery + extra_rec)
		var tl: int = MoraleEngine.evaluate_trapped_level(u, ctx.map_state, all_units, allies)
		MoraleEngine.apply_trapped_effect(u, tl, true)
		u.combat_state.tick_turn_end()
		u.tick_tactic_turn()
		ctx.sync_unit_presence(u)

	for fac: BattleMapState.FacilityInstance in ctx.map_state.get_all_facilities():
		if fac.just_captured_by_faction == active_fid:
			fac.just_captured_by_faction = 0

	_emit_loop_event(&"faction_turn_ended", {"round": ctx.current_round, "faction_id": active_fid})


func _end_round() -> void:
	_run_scenario_phase(&"RoundEnd")
	_evaluate_victory(false)
	if ctx.is_battle_over:
		return
	ctx.current_round += 1
	if ctx.current_round > ctx.max_rounds:
		_evaluate_victory(true)


func _run_scenario_phase(phase: StringName) -> int:
	return ScenarioEventManager.evaluate_phase(ctx, phase, func(act_out: Dictionary) -> void:
		_emit_loop_event(&"scenario_action", act_out)
	).size()


func _evaluate_victory(is_round_limit_reached: bool = false) -> void:
	if ctx.stage_def == null or ctx.is_battle_over:
		return
	var ev: Dictionary = ScenarioVictoryEvaluator.evaluate(ctx, is_round_limit_reached)
	if bool(ev.get("is_over", false)):
		ctx.is_battle_over = true
		ctx.winner_faction_id = int(ev.get("winner_faction_id", 0))
		ctx.result_reason = str(ev.get("reason", ""))
		ctx.achieved_stars = int(ev.get("stars", 0))
		_emit_loop_event(&"battle_ended", {
			"winner": ctx.winner_faction_id,
			"reason": ctx.result_reason,
			"stars": ctx.achieved_stars,
		})


static func replay_from_history(
		stage: StageDef,
		registry: DataRegistry,
		seed_val: int,
		history: Array[Dictionary]
) -> BattleGameController:
	var ctrl := BattleGameController.new()
	ctrl.start_battle(stage, registry, seed_val)
	for entry: Dictionary in history:
		if str(entry.get("type", "")) == "undo_march":
			ctrl.undo_last_march()
		else:
			var cmd: BattleCommand = BattleCommands.from_dict(entry)
			if cmd != null:
				ctrl.submit_command(cmd)
	return ctrl
