class_name AIFactionTurnPlanner
extends RefCounted
## Sequential Faction Action Queue coordinator with pacing (0.22s / 0.12s / 0.14s / fast_ai) (GDD v4.0 §6.4).

const DELAY_COMBAT_OR_CAPTURE: float = 0.22
const DELAY_MARCH: float = 0.12
const DELAY_END_TURN: float = 0.14

var difficulty: StringName = &"normal"
var fast_ai: bool = false
var archetype_override: AIArchetypeDef = null

var _faction_id: int = 0
var _ready_unit_ids: Array[int] = []
var _pending_commands: Array[Dictionary] = []
var _turn_finished: bool = true
var _cached_view: AIVisibleMapView = null
var _cached_director: ScenarioDirector = null
var _view_dirty: bool = true


func begin_faction_turn(ctx: BattleContext, faction_id: int) -> void:
	_faction_id = faction_id
	_ready_unit_ids.clear()
	_pending_commands.clear()
	_turn_finished = false
	_cached_view = null
	_cached_director = null
	_view_dirty = true
	if ctx == null:
		_turn_finished = true
		return
	_cached_view = AIVisibleMapView.build(ctx, faction_id)
	_cached_director = ScenarioDirector.build(ctx, _cached_view)
	_view_dirty = false
	_sort_ready_units(ctx)


func _sort_ready_units(ctx: BattleContext) -> void:
	var prof: Dictionary = AIUtilityScorer.get_difficulty_profile(difficulty)
	var use_smart: bool = bool(prof.get("use_smart_order", false))
	var entries: Array[Dictionary] = []
	for u: BattleUnit in ctx.get_faction_units(_faction_id, true):
		if u.has_acted:
			continue
		var domain: int = u.troop_def.domain if u.troop_def != null else TroopDef.Domain.LAND
		var d_enemy: int = _cached_director.get_enemy_distance(u.hex, domain) if _cached_director != null else -1
		var d_obj: int = _cached_director.get_objective_distance(u.hex, domain) if _cached_director != null else -1
		var dist_metric: int = 999
		if d_enemy >= 0 and d_obj >= 0:
			dist_metric = mini(d_enemy, d_obj)
		elif d_enemy >= 0:
			dist_metric = d_enemy
		elif d_obj >= 0:
			dist_metric = d_obj

		var bucket: int = 0
		if use_smart:
			var hp_ratio: float = float(u.cur_hp) / float(maxi(1, u.total_max_hp))
			var is_leader: bool = (_cached_director != null and _cached_director.friendly_leader_unit != null and _cached_director.friendly_leader_unit.unit_id == u.unit_id)
			if hp_ratio < 0.35:
				bucket = 0
			elif u.troop_def != null and u.troop_def.max_range >= 2:
				bucket = 1
			elif is_leader:
				bucket = 3
			else:
				bucket = 2
		entries.append({"id": u.unit_id, "bucket": bucket, "dist": dist_metric})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["bucket"]) != int(b["bucket"]):
			return int(a["bucket"]) < int(b["bucket"])
		if int(a["dist"]) != int(b["dist"]):
			return int(a["dist"]) < int(b["dist"])
		return int(a["id"]) < int(b["id"])
	)
	for e: Dictionary in entries:
		_ready_unit_ids.append(int(e["id"]))


func has_pending_steps() -> bool:
	return not _turn_finished


func get_delay_for_command(cmd: BattleCommand, action_kind: StringName) -> float:
	if fast_ai or cmd == null:
		return 0.0
	if cmd is BattleCommands.EndTurnCommand:
		return DELAY_END_TURN
	if cmd is BattleCommands.AttackCommand or cmd is BattleCommands.CastSkillCommand or action_kind == &"capture":
		return DELAY_COMBAT_OR_CAPTURE
	if cmd is BattleCommands.MarchCommand:
		return DELAY_MARCH
	return 0.0


func execute_next_step(ctrl: BattleGameController) -> Dictionary:
	if ctrl == null or ctrl.ctx == null or ctrl.ctx.is_battle_over or ctrl.ctx.get_active_faction_id() != _faction_id:
		_turn_finished = true
		_pending_commands.clear()
		return {"done": true, "command_type": &"", "delay_sec": 0.0, "focus_hex": Vector2i.ZERO, "result": {}}

	if _pending_commands.is_empty():
		_enqueue_next_unit_plan(ctrl.ctx)

	if _pending_commands.is_empty():
		var end_cmd := BattleCommands.EndTurnCommand.new(_faction_id)
		var end_res: Dictionary = ctrl.submit_command(end_cmd)
		_turn_finished = true
		return {
			"done": true,
			"command_type": end_cmd.command_type,
			"delay_sec": get_delay_for_command(end_cmd, &"end_turn"),
			"focus_hex": Vector2i.ZERO,
			"result": end_res,
		}

	var item: Dictionary = _pending_commands.pop_front() as Dictionary
	var cmd: BattleCommand = item["cmd"] as BattleCommand
	var kind: StringName = item["action_kind"] as StringName
	var focus_hex: Vector2i = item["focus_hex"] as Vector2i
	var res: Dictionary = ctrl.submit_command(cmd)
	if bool(res.get("ok", false)) and not (cmd is BattleCommands.WaitCommand):
		_view_dirty = true

	# If a march was intercepted by ambush or stopped early, drop any queued follow-up attack for that unit.
	if cmd is BattleCommands.MarchCommand:
		var march_cmd := cmd as BattleCommands.MarchCommand
		var stopped_short: bool = bool(res.get("ambushed", false)) or (not bool(res.get("ok", false)))
		if bool(res.get("ok", false)) and (res.get("final_hex", march_cmd.dest_hex) as Vector2i) != march_cmd.dest_hex:
			stopped_short = true
		if stopped_short:
			_pending_commands.clear()
			if bool(res.get("ok", false)):
				var u: BattleUnit = ctrl.ctx.get_unit(march_cmd.unit_id)
				if u != null and u.is_alive() and not u.has_acted and not _ready_unit_ids.has(march_cmd.unit_id):
					_ready_unit_ids.push_front(march_cmd.unit_id)
		elif _pending_commands.is_empty() and bool(res.get("revealed_new_enemy", false)):
			var u_rev: BattleUnit = ctrl.ctx.get_unit(march_cmd.unit_id)
			if u_rev != null and u_rev.is_alive() and not u_rev.has_acted and not _ready_unit_ids.has(march_cmd.unit_id):
				_ready_unit_ids.push_front(march_cmd.unit_id)

	var step_delay: float = get_delay_for_command(cmd, kind)
	if cmd is BattleCommands.MarchCommand and not fast_ai:
		var path_len: int = (res.get("actual_path", []) as Array).size()
		if path_len > 1:
			step_delay = maxf(step_delay, float(path_len - 1) * 0.16)

	return {
		"done": false,
		"command_type": cmd.command_type,
		"delay_sec": step_delay,
		"focus_hex": focus_hex,
		"result": res,
	}


func run_full_faction_turn(ctrl: BattleGameController) -> Array[Dictionary]:
	var log: Array[Dictionary] = []
	if ctrl == null or ctrl.ctx == null:
		return log
	begin_faction_turn(ctrl.ctx, ctrl.ctx.get_active_faction_id())
	var safety: int = 0
	while not _turn_finished and not ctrl.ctx.is_battle_over and safety < 256:
		var step: Dictionary = execute_next_step(ctrl)
		log.append(step)
		safety += 1
		if bool(step.get("done", false)):
			break
	return log


func _enqueue_next_unit_plan(ctx: BattleContext) -> void:
	while not _ready_unit_ids.is_empty():
		var uid: int = _ready_unit_ids.pop_front()
		var u: BattleUnit = ctx.get_unit(uid)
		if u == null or not u.is_alive() or u.has_acted or u.faction_id != _faction_id:
			continue
		if _view_dirty or _cached_view == null or _cached_director == null:
			_cached_view = AIVisibleMapView.build(ctx, _faction_id)
			_cached_director = ScenarioDirector.build(ctx, _cached_view)
			_view_dirty = false
		var plan: Dictionary = AIUtilityScorer.choose_best_plan_for_unit(
			u, ctx, _cached_view, _cached_director, difficulty, archetype_override
		)
		u.last_ai_behavior = plan["behavior"] as StringName
		var cmds: Array = plan.get("commands", []) as Array
		var focus: Vector2i = plan.get("focus_hex", u.hex) as Vector2i
		var kind: StringName = plan.get("action_kind", &"wait") as StringName
		for c: Variant in cmds:
			var cmd: BattleCommand = c as BattleCommand
			if cmd != null:
				_pending_commands.append({"cmd": cmd, "action_kind": kind, "focus_hex": focus})
		if not _pending_commands.is_empty():
			return
