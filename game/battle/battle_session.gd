class_name BattleSession
extends Node
## Tier-3 SceneTree bridge owning BattleGameController, AI Queue scheduling, Save hooks, and Typed Signals.

signal battle_started(stage_def: StageDef, context: BattleContext)
signal round_started(round_number: int)
signal faction_turn_started(round_number: int, faction_id: int, is_player: bool)
signal faction_turn_ended(round_number: int, faction_id: int)
signal command_executed(command_type: StringName, result: Dictionary)
signal march_undone(result: Dictionary)
signal unit_state_changed(unit_id: int)
signal map_highlights_dirty()
signal fog_updated(faction_id: int)
signal scenario_action_requested(action: Dictionary)
signal ai_turn_started(faction_id: int)
signal ai_step_executed(command_type: StringName, focus_hex: Vector2i, result: Dictionary)
signal ai_turn_finished(faction_id: int)
signal fast_ai_changed(enabled: bool)
signal camera_lock_changed(locked: bool)
signal battle_ended(winner_faction_id: int, reason: String, stars: int)

@export var registry_path: String = "res://data/registry.tres"
@export var default_stage_id: int = 10101
@export var save_dir: String = "user://saves"
@export var fast_ai: bool = false
@export var ai_difficulty: StringName = &"normal"
@export var auto_save_on_turn_boundary: bool = true

var controller: BattleGameController = BattleGameController.new()
var ai_planner: AIFactionTurnPlanner = AIFactionTurnPlanner.new()
var save_manager: BattleSaveManager = BattleSaveManager.new(save_dir)

var _is_ai_running: bool = false
var _ai_wait_timer: float = 0.0
var _camera_locked: bool = false


func _ready() -> void:
	save_manager = BattleSaveManager.new(save_dir)
	controller.on_event_callback = _on_controller_event
	set_process(false)


func _process(delta: float) -> void:
	advance_ai_queue(delta)


func start_battle(stage_id: int = 0, seed_val: int = 1258, custom_registry: DataRegistry = null) -> bool:
	var reg: DataRegistry = custom_registry if custom_registry != null else (ResourceLoader.load(registry_path) as DataRegistry)
	if reg == null:
		return false
	var target_id: int = stage_id if stage_id > 0 else default_stage_id
	var stage: StageDef = reg.get_stage(target_id)
	return start_battle_with_stage(stage, reg, seed_val)


func start_battle_with_stage(stage: StageDef, p_registry: DataRegistry, seed_val: int = 1258) -> bool:
	if stage == null or p_registry == null:
		return false
	save_manager = BattleSaveManager.new(save_dir)
	controller = BattleGameController.new()
	controller.on_event_callback = _on_controller_event
	if not stage.ai_difficulty.is_empty():
		ai_difficulty = StringName(stage.ai_difficulty)
	_is_ai_running = false
	_ai_wait_timer = 0.0
	set_process(false)
	_set_camera_locked(false)

	controller.start_battle(stage, p_registry, seed_val)
	if stage.enable_economy:
		var prof: Dictionary = save_manager.load_player_profile()
		VeteranCorps.apply_to_context(prof, controller.ctx)
	battle_started.emit(stage, controller.ctx)
	map_highlights_dirty.emit()
	fog_updated.emit(get_player_faction_id())

	if not is_player_turn() and not is_battle_over():
		_begin_ai_turn()
	return true


func load_saved_battle(custom_registry: DataRegistry = null) -> bool:
	var reg: DataRegistry = custom_registry if custom_registry != null else (ResourceLoader.load(registry_path) as DataRegistry)
	if reg == null:
		return false
	save_manager = BattleSaveManager.new(save_dir)
	var loaded_ctx := BattleContext.new()
	if not save_manager.load_battle_session(loaded_ctx, reg):
		return false
	controller = BattleGameController.new()
	controller.ctx = loaded_ctx
	controller.on_event_callback = _on_controller_event
	_is_ai_running = false
	_ai_wait_timer = 0.0
	set_process(false)
	_set_camera_locked(false)

	battle_started.emit(loaded_ctx.stage_def, loaded_ctx)
	map_highlights_dirty.emit()
	fog_updated.emit(get_player_faction_id())
	if not is_player_turn() and not is_battle_over():
		_begin_ai_turn()
	return true


func save_session_snapshot() -> bool:
	if controller.ctx == null or controller.ctx.stage_def == null:
		return false
	return save_manager.save_battle_session(controller.ctx)


func get_context() -> BattleContext:
	return controller.ctx


func get_controller() -> BattleGameController:
	return controller


func get_player_faction_id() -> int:
	if controller.ctx != null and controller.ctx.stage_def != null:
		return controller.ctx.stage_def.player_faction_id
	return 1


func is_player_turn() -> bool:
	return controller.ctx != null and not is_battle_over() and controller.ctx.get_active_faction_id() == get_player_faction_id()


func is_ai_busy() -> bool:
	return _is_ai_running


func is_battle_over() -> bool:
	return controller.ctx == null or controller.ctx.is_battle_over


func can_undo_last_march() -> bool:
	return is_player_turn() and not _is_ai_running and controller.can_undo_last_march()


func undo_last_march() -> Dictionary:
	if _is_ai_running:
		return {"ok": false, "reason": "AI turn active"}
	var res: Dictionary = controller.undo_last_march()
	if bool(res.get("ok", false)):
		fog_updated.emit(get_player_faction_id())
		map_highlights_dirty.emit()
	return res


func submit_command(cmd: BattleCommand) -> Dictionary:
	var res: Dictionary = controller.submit_command(cmd)
	if bool(res.get("ok", false)):
		fog_updated.emit(get_player_faction_id())
		map_highlights_dirty.emit()
		if cmd is BattleCommands.EndTurnCommand:
			if auto_save_on_turn_boundary and not is_battle_over():
				save_session_snapshot()
			if not is_player_turn() and not is_battle_over() and not _is_ai_running:
				_begin_ai_turn()
	return res


func set_fast_ai(enabled: bool) -> void:
	if fast_ai == enabled:
		return
	fast_ai = enabled
	ai_planner.fast_ai = enabled
	fast_ai_changed.emit(fast_ai)
	if fast_ai and _is_ai_running:
		_set_camera_locked(false)
		advance_ai_queue(0.0)


func toggle_fast_ai() -> bool:
	set_fast_ai(not fast_ai)
	return fast_ai


func advance_ai_queue(delta: float) -> Array[Dictionary]:
	var executed: Array[Dictionary] = []
	if not _is_ai_running:
		return executed
	if is_battle_over() or is_player_turn():
		_finish_ai_turn()
		return executed

	if fast_ai:
		return step_ai_synchronously(256)

	_ai_wait_timer -= maxf(0.0, delta)
	if _ai_wait_timer <= 0.0:
		var step: Dictionary = _execute_single_ai_step()
		if not step.is_empty():
			executed.append(step)
	return executed


func step_ai_synchronously(max_steps: int = 256) -> Array[Dictionary]:
	var executed: Array[Dictionary] = []
	var count: int = 0
	while _is_ai_running and not is_battle_over() and not is_player_turn() and count < max_steps:
		var step: Dictionary = _execute_single_ai_step()
		if step.is_empty():
			break
		executed.append(step)
		count += 1
		if bool(step.get("done", false)):
			break
	return executed


func get_next_ready_player_unit(after_unit_id: int = -1) -> BattleUnit:
	if controller.ctx == null:
		return null
	var ready: Array[BattleUnit] = []
	for u: BattleUnit in controller.ctx.get_faction_units(get_player_faction_id(), true):
		if not u.has_acted:
			ready.append(u)
	if ready.is_empty():
		return null
	ready.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.unit_id < b.unit_id)
	if after_unit_id >= 0:
		for u: BattleUnit in ready:
			if u.unit_id > after_unit_id:
				return u
	return ready[0]


func _begin_ai_turn() -> void:
	if controller.ctx == null or is_battle_over():
		return
	var active_fid: int = controller.ctx.get_active_faction_id()
	ai_planner.difficulty = ai_difficulty
	ai_planner.fast_ai = fast_ai
	ai_planner.begin_faction_turn(controller.ctx, active_fid)
	_is_ai_running = true
	_ai_wait_timer = 0.0
	set_process(true)
	_set_camera_locked(not fast_ai)
	ai_turn_started.emit(active_fid)
	if fast_ai:
		step_ai_synchronously(256)


func _execute_single_ai_step() -> Dictionary:
	var active_fid: int = controller.ctx.get_active_faction_id()
	var step: Dictionary = ai_planner.execute_next_step(controller)
	var cmd_type: StringName = step.get("command_type", &"") as StringName
	var focus: Vector2i = step.get("focus_hex", Vector2i.ZERO) as Vector2i
	var res: Dictionary = step.get("result", {}) as Dictionary
	ai_step_executed.emit(cmd_type, focus, res)
	fog_updated.emit(get_player_faction_id())
	map_highlights_dirty.emit()
	_ai_wait_timer = float(step.get("delay_sec", 0.0))

	if bool(step.get("done", false)) or is_battle_over():
		_finish_ai_turn(active_fid)
		if auto_save_on_turn_boundary and not is_battle_over() and is_player_turn():
			save_session_snapshot()
	return step


func _finish_ai_turn(finished_fid: int = 0) -> void:
	var fid: int = finished_fid if finished_fid > 0 else (controller.ctx.get_active_faction_id() if controller.ctx != null else 0)
	_is_ai_running = false
	_ai_wait_timer = 0.0
	set_process(false)
	_set_camera_locked(false)
	ai_turn_finished.emit(fid)
	if not is_player_turn() and not is_battle_over() and controller.ctx.get_active_faction_id() != fid:
		_begin_ai_turn()


func is_camera_locked() -> bool:
	return _camera_locked


func _set_camera_locked(locked: bool) -> void:
	if _camera_locked == locked:
		return
	_camera_locked = locked
	camera_lock_changed.emit(_camera_locked)


func _on_controller_event(event_name: StringName, payload: Dictionary) -> void:
	match event_name:
		&"round_started":
			round_started.emit(int(payload.get("round", 1)))
		&"faction_turn_started":
			var fid: int = int(payload.get("faction_id", 1))
			faction_turn_started.emit(int(payload.get("round", 1)), fid, fid == get_player_faction_id())
		&"faction_turn_ended":
			faction_turn_ended.emit(int(payload.get("round", 1)), int(payload.get("faction_id", 1)))
		&"command_executed":
			var ctype := StringName(str(payload.get("type", "")))
			var res: Dictionary = payload.get("result", {}) as Dictionary
			command_executed.emit(ctype, res)
			if res.has("unit_id"):
				unit_state_changed.emit(int(res["unit_id"]))
		&"march_undone":
			march_undone.emit(payload)
		&"scenario_action":
			scenario_action_requested.emit(payload)
		&"battle_ended":
			_is_ai_running = false
			_set_camera_locked(false)
			var winner_fid: int = int(payload.get("winner", 0))
			var stars_val: int = int(payload.get("stars", 0))
			if winner_fid == get_player_faction_id() and controller.ctx != null and controller.ctx.stage_def != null:
				var prof: Dictionary = save_manager.load_player_profile()
				var stages_map: Dictionary = prof.get("stage_stars", {}) as Dictionary
				var sid_key: String = str(controller.ctx.stage_def.stage_id)
				stages_map[sid_key] = maxi(int(stages_map.get(sid_key, 0)), stars_val)
				prof["stage_stars"] = stages_map
				if not controller.ctx.stage_def.is_tutorial():
					prof = VeteranCorps.record_stage_victory(prof, controller.ctx)
					prof = CapturedGenerals.record_battle_defeats(prof, controller.ctx)
				save_manager.save_player_profile(prof)
			battle_ended.emit(winner_fid, str(payload.get("reason", "")), stars_val)
