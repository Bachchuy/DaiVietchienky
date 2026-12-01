extends SceneTree
## Read-only runtime capture & performance measurement script for Project Health Audit.
## Uses dynamic Node/Variant access so SceneTree autoloads register before game scripts compile.

const SCREENS_DIR := "res://docs/audit/evidence/screens"
const PERF_JSON_PATH := "res://docs/audit/evidence/11_perf_capture.json"


func _initialize() -> void:
	_run.call_deferred()


func _pump(frames: int = 3) -> void:
	for _i: int in range(frames):
		await process_frame


func _capture(filename: String) -> String:
	await _pump(2)
	var img: Image = root.get_viewport().get_texture().get_image()
	if img == null:
		return "NULL_IMAGE"
	var abs_path: String = ProjectSettings.globalize_path(SCREENS_DIR.path_join(filename))
	var err: Error = img.save_png(abs_path)
	return "OK" if err == OK else "ERR_%d" % err


func _click_control(ctrl: Control) -> void:
	if ctrl == null or not ctrl.is_visible_in_tree():
		return
	var rect: Rect2 = ctrl.get_global_rect()
	var center: Vector2 = rect.position + rect.size * 0.5
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = center
	press.global_position = center
	root.push_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = center
	release.global_position = center
	root.push_input(release)


func _sample_perf(frames: int = 180) -> Dictionary:
	var fps_sum: float = 0.0
	var proc_sum: float = 0.0
	var dc_max: float = 0.0
	var dc_sum: float = 0.0
	var obj_max: float = 0.0
	var nodes_max: float = 0.0
	var mem_static_max: float = 0.0
	var tex_mem_max: float = 0.0
	for _i: int in range(frames):
		await process_frame
		fps_sum += Performance.get_monitor(Performance.TIME_FPS)
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS)
		var dc: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		dc_sum += dc
		dc_max = maxf(dc_max, dc)
		obj_max = maxf(obj_max, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		nodes_max = maxf(nodes_max, Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		mem_static_max = maxf(mem_static_max, Performance.get_monitor(Performance.MEMORY_STATIC))
		tex_mem_max = maxf(tex_mem_max, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	return {
		"platform": OS.get_name(),
		"renderer": ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"),
		"viewport_size": [root.get_viewport().size.x, root.get_viewport().size.y],
		"sample_frames": frames,
		"avg_fps": snappedf(fps_sum / float(frames), 0.01),
		"avg_process_ms": snappedf((proc_sum / float(frames)) * 1000.0, 0.001),
		"avg_draw_calls": snappedf(dc_sum / float(frames), 0.1),
		"max_draw_calls": int(dc_max),
		"max_render_objects": int(obj_max),
		"max_node_count": int(nodes_max),
		"max_memory_static_mb": snappedf(mem_static_max / (1024.0 * 1024.0), 0.01),
		"max_texture_mem_mb": snappedf(tex_mem_max / (1024.0 * 1024.0), 0.01),
	}


func _run() -> void:
	var report: Dictionary = {
		"environment": "Windows Desktop (NOT Web/Android)",
		"captures": {},
		"gameplay_checks": {},
		"ai_turn_timings_ms": [],
	}

	# 1. MainMenu
	var menu: Node = (ResourceLoader.load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _pump(5)
	report["captures"]["01_main_menu"] = await _capture("01_main_menu.png")
	menu.queue_free()
	await _pump(2)

	# 2. CampaignScreen
	var camp: Node = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate()
	root.add_child(camp)
	await _pump(5)
	report["captures"]["02_campaign_screen"] = await _capture("02_campaign_screen.png")
	camp.queue_free()
	await _pump(2)

	# 3. StageBriefingScreen
	var brief: Node = (ResourceLoader.load("res://ui/campaign/stage_briefing_screen.tscn") as PackedScene).instantiate()
	brief.set("auto_load_stage", false)
	root.add_child(brief)
	await _pump(2)
	brief.call("load_stage", 10101)
	await _pump(4)
	report["captures"]["03_stage_briefing"] = await _capture("03_stage_briefing.png")
	brief.queue_free()
	await _pump(2)

	# 4. BattleScreen (Stage 10101)
	var battle: Node = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate()
	battle.set("auto_start_on_ready", false)
	battle.set("show_briefing_on_start", true)
	root.add_child(battle)
	await _pump(2)
	var session: Node = battle.get("session")
	session.set("save_dir", "user://audit_isolated_saves")
	session.set("auto_save_on_turn_boundary", false)
	var started: bool = battle.call("start_battle_stage", 10101, 1258)
	report["gameplay_checks"]["battle_started"] = started
	await _pump(5)
	report["captures"]["04_battle_briefing_modal"] = await _capture("04_battle_briefing_modal.png")

	# Dismiss briefing
	var modals: Node = battle.get("modals")
	var briefing_modal: Control = modals.get("briefing_modal")
	if briefing_modal != null and briefing_modal.get("confirm_button") != null:
		_click_control(briefing_modal.get("confirm_button") as Control)
	await _pump(60)
	report["captures"]["05_battle_map_idle"] = await _capture("05_battle_map_idle.png")
	report["performance_battle_idle"] = await _sample_perf(180)

	# 5. Select unit & preview movement
	var ctx: Variant = session.call("get_context")
	var fsm: Node = battle.get("fsm")
	var command_dock: Control = battle.get("command_dock")
	var unit_inspector: Control = battle.get("unit_inspector")
	var recruit_modal: Control = battle.get("recruit_modal")
	var u102: Variant = ctx.call("get_unit", 102)
	if u102 != null:
		fsm.call("handle_hex_tap", u102.get("hex"))
		await _pump(4)
		var mv_hexes: Array = fsm.get("move_hexes")
		report["gameplay_checks"]["selected_u102_state"] = int(fsm.get("current_state"))
		report["gameplay_checks"]["u102_move_hexes_count"] = mv_hexes.size()
		report["captures"]["06_unit_selected_move_preview"] = await _capture("06_unit_selected_move_preview.png")

		# Open UnitInspector
		var inspect_btn: Button = command_dock.get("inspect_button")
		if inspect_btn != null and not inspect_btn.disabled:
			_click_control(inspect_btn)
			await _pump(4)
			report["captures"]["07_unit_inspector"] = await _capture("07_unit_inspector.png")
			var close_insp: Control = unit_inspector.get("close_button")
			if close_insp != null:
				_click_control(close_insp)
				await _pump(3)

		# Move u102 to top-most reachable hex
		if not mv_hexes.is_empty():
			var target_hex: Vector2i = mv_hexes[0]
			for h: Vector2i in mv_hexes:
				if h.y < target_hex.y:
					target_hex = h
			fsm.call("handle_hex_tap", target_hex)
			await _pump(10)
			var u102_hex: Vector2i = u102.get("hex")
			var atk_hexes: Array = fsm.get("attack_hexes")
			report["gameplay_checks"]["u102_moved_to"] = [u102_hex.x, u102_hex.y]
			report["gameplay_checks"]["post_move_state"] = int(fsm.get("current_state"))
			report["gameplay_checks"]["post_move_attack_hexes"] = atk_hexes.size()
			report["captures"]["08_post_move"] = await _capture("08_post_move.png")
			if not atk_hexes.is_empty():
				fsm.call("handle_hex_tap", atk_hexes[0])
				await _pump(15)
				report["gameplay_checks"]["attacked_in_turn_1"] = true
				report["captures"]["08b_after_attack"] = await _capture("08b_after_attack.png")
			else:
				report["gameplay_checks"]["attacked_in_turn_1"] = false
				fsm.call("wait_selected")
				await _pump(3)

	# 6. Open Facility modal at odd_r (3,10) -> axial = (3 - int(10/2), 10) = (-2, 10)
	var hex_math_script: Script = ResourceLoader.load("res://sim/math/hex_math.gd") as Script
	var camp_hex: Vector2i = hex_math_script.call("odd_r_to_axial", Vector2i(3, 10))
	fsm.call("handle_hex_tap", camp_hex)
	await _pump(4)
	report["gameplay_checks"]["facility_modal_opened"] = recruit_modal.visible
	if recruit_modal.visible:
		report["captures"]["09_facility_modal"] = await _capture("09_facility_modal.png")
		var close_rec: Control = recruit_modal.get("close_button")
		if close_rec != null:
			_click_control(close_rec)
			await _pump(3)

	# 7. Run multiple turns & measure AI turn duration
	session.call("set_fast_ai", false)
	var t_start: int = Time.get_ticks_usec()
	fsm.call("end_player_turn")
	var safety: int = 0
	while not session.call("is_player_turn") and not bool(ctx.get("is_battle_over")) and safety < 1800:
		await process_frame
		safety += 1
	var ai_ms_normal: float = float(Time.get_ticks_usec() - t_start) / 1000.0
	report["ai_turn_timings_ms"].append({
		"round": int(ctx.get("current_round")),
		"fast_ai": false,
		"ms": snappedf(ai_ms_normal, 0.1),
		"frames": safety,
	})

	session.call("set_fast_ai", true)
	var captured_r4: bool = false
	for _turn_i: int in range(7):
		if bool(ctx.get("is_battle_over")):
			break
		var ts: int = Time.get_ticks_usec()
		fsm.call("end_player_turn")
		var s2: int = 0
		while not session.call("is_player_turn") and not bool(ctx.get("is_battle_over")) and s2 < 600:
			await process_frame
			s2 += 1
		var ms_fast: float = float(Time.get_ticks_usec() - ts) / 1000.0
		report["ai_turn_timings_ms"].append({
			"round": int(ctx.get("current_round")),
			"fast_ai": true,
			"ms": snappedf(ms_fast, 0.1),
			"frames": s2,
		})
		if int(modals.get("active_modal")) == 3 and not captured_r4: # ActiveModal.DIALOGUE
			captured_r4 = true
			report["captures"]["10_round4_dialogue"] = await _capture("10_round4_dialogue.png")
			var dlg_modal: Control = modals.get("dialogue_modal")
			while int(modals.get("active_modal")) == 3:
				_click_control(dlg_modal.get("confirm_button") as Control)
				await _pump(3)

	report["gameplay_checks"]["final_round_reached"] = int(ctx.get("current_round"))
	report["gameplay_checks"]["is_battle_over"] = bool(ctx.get("is_battle_over"))
	report["captures"]["11_after_turns"] = await _capture("11_after_turns.png")

	var abs_json: String = ProjectSettings.globalize_path(PERF_JSON_PATH)
	var fa: FileAccess = FileAccess.open(abs_json, FileAccess.WRITE)
	if fa != null:
		fa.store_string(JSON.stringify(report, "\t") + "\n")
		fa.close()
	print("AUDIT_CAPTURE_DONE round=%d battle_over=%s" % [int(ctx.get("current_round")), str(ctx.get("is_battle_over"))])
	battle.queue_free()
	await _pump(2)
	quit(0)
