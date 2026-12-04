class_name BattleFxBridge
extends Node
## Bridges BattleSession events -> BattleUnitLayer, BattleCameraController, CombatJuiceHelper, BattleAudioManager & Dialogue.

signal dialogue_triggered(speaker_name: String, text: String, speaker_general_id: int)

@export var session: BattleSession = null
@export var map_view: BattleMapView = null
@export var unit_layer: BattleUnitLayer = null
@export var camera: BattleCameraController = null
@export var juice: CombatJuiceHelper = null
@export var audio_mgr: BattleAudioManager = null


func bind_all(
		p_session: BattleSession,
		p_map_view: BattleMapView,
		p_unit_layer: BattleUnitLayer,
		p_camera: BattleCameraController,
		p_juice: CombatJuiceHelper,
		p_audio: BattleAudioManager
) -> void:
	session = p_session
	map_view = p_map_view
	unit_layer = p_unit_layer
	camera = p_camera
	juice = p_juice
	audio_mgr = p_audio

	if session == null:
		return
	if not session.command_executed.is_connected(_on_command_executed):
		session.command_executed.connect(_on_command_executed)
	if not session.march_undone.is_connected(_on_march_undone):
		session.march_undone.connect(_on_march_undone)
	if not session.scenario_action_requested.is_connected(_on_scenario_action):
		session.scenario_action_requested.connect(_on_scenario_action)
	if not session.faction_turn_started.is_connected(_on_faction_turn_started):
		session.faction_turn_started.connect(_on_faction_turn_started)
	if not session.ai_turn_finished.is_connected(_on_ai_turn_finished):
		session.ai_turn_finished.connect(_on_ai_turn_finished)
	if not session.camera_lock_changed.is_connected(_on_camera_lock_changed):
		session.camera_lock_changed.connect(_on_camera_lock_changed)
	if not session.battle_ended.is_connected(_on_battle_ended):
		session.battle_ended.connect(_on_battle_ended)


func _on_camera_lock_changed(locked: bool) -> void:
	if camera != null:
		camera.set_camera_locked(locked)


func _on_faction_turn_started(_round: int, _fid: int, is_player: bool) -> void:
	if audio_mgr != null:
		audio_mgr.set_bgm_state(&"calm" if is_player else &"combat")
	_sync_all_unit_views()


func _on_ai_turn_finished(_faction_id: int) -> void:
	_sync_all_unit_views()


func _sync_all_unit_views() -> void:
	if unit_layer != null and session != null and session.get_context() != null and map_view != null:
		unit_layer.sync_all_units(session.get_context(), map_view, session.get_player_faction_id())


func _on_march_undone(_res: Dictionary) -> void:
	if unit_layer == null or session == null or map_view == null:
		return
	var ctx: BattleContext = session.get_context()
	unit_layer.stop_all_move_tweens(ctx, map_view)
	unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())


func _on_command_executed(cmd_type: StringName, res: Dictionary) -> void:
	if session == null or session.get_context() == null or map_view == null:
		return
	var ctx: BattleContext = session.get_context()

	if cmd_type == &"march":
		var uid: int = int(res.get("unit_id", 0))
		var axial_path: Array[Vector2i] = []
		for raw_pt: Variant in (res.get("actual_path", []) as Array):
			if raw_pt is Vector2i:
				axial_path.append(raw_pt as Vector2i)
		var final_ax: Vector2i = res.get("final_hex", Vector2i.ZERO) as Vector2i
		if axial_path.is_empty():
			axial_path.append(final_ax)
		if unit_layer != null and uid > 0:
			unit_layer.animate_unit_march(uid, axial_path, map_view, 0.16)
			unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())
		var pos: Vector2 = map_view.axial_to_pixel(final_ax)
		if juice != null:
			juice.emit_particles(&"dust_trail", pos)
			if bool(res.get("captured_facility", false)):
				juice.spawn_floating_text(pos, "CHIẾM ĐỒN!", Color(1.0, 0.9, 0.35, 1.0))
			for chaos_v: Variant in (res.get("trapped_chaos_hexes", []) as Array):
				if chaos_v is Vector2i:
					juice.spawn_floating_text(map_view.axial_to_pixel(chaos_v as Vector2i), "HỖN LOẠN!", Color(1.0, 0.42, 0.28, 1.0))
		if audio_mgr != null:
			var move_u: BattleUnit = ctx.get_unit(uid)
			if bool(res.get("captured_facility", false)):
				audio_mgr.play_battle_sfx(&"capture", pos)
			elif move_u != null and move_u.troop_def != null and move_u.troop_def.move_sound != null:
				audio_mgr.play_stream_at(move_u.troop_def.move_sound, pos)
			else:
				audio_mgr.play_battle_sfx(_move_sfx_key(move_u), pos)
		if bool(res.get("captured_facility", false)):
			map_view.refresh_facilities(ctx.map_state)

	elif cmd_type == &"attack":
		var atk_id: int = int(res.get("attacker_id", 0))
		var def_id: int = int(res.get("defender_id", 0))
		var atk_uv: UnitView = unit_layer.get_unit_view(atk_id) if unit_layer != null else null
		if atk_uv != null and atk_uv.is_moving():
			var atk_u: BattleUnit = ctx.get_unit(atk_id)
			var snap_pt: Vector2 = map_view.axial_to_pixel(atk_u.hex) if atk_u != null else Vector2.INF
			atk_uv.stop_move_tween(snap_pt)
		var dying_def_uv: UnitView = unit_layer.detach_dying_view(def_id) if (unit_layer != null and bool(res.get("defender_killed", false))) else null
		var dying_atk_uv: UnitView = unit_layer.detach_dying_view(atk_id) if (unit_layer != null and bool(res.get("attacker_killed", false))) else null
		if unit_layer != null:
			unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())
		_handle_attack_fx(res, dying_atk_uv, dying_def_uv)

	elif cmd_type == &"cast_skill":
		if unit_layer != null:
			unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())
		if audio_mgr != null:
			audio_mgr.play_battle_sfx(&"cast_skill", Vector2.ZERO)
		for uid_v: Variant in (res.get("buffed_unit_ids", []) as Array):
			var uv: UnitView = unit_layer.get_unit_view(int(uid_v)) if unit_layer != null else null
			if uv != null and juice != null:
				juice.emit_particles(&"morale_aura", uv.position)

	elif cmd_type == &"recruit" or cmd_type == &"replenish":
		if unit_layer != null:
			unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())
		var target_ax: Vector2i = res.get("hex", Vector2i.ZERO) as Vector2i
		var fx_pos: Vector2 = map_view.axial_to_pixel(target_ax)
		if juice != null:
			juice.emit_particles(&"morale_aura", fx_pos)
			var msg: String = "CHIÊU MỘ!" if cmd_type == &"recruit" else "+1 ĐỘI!"
			juice.spawn_floating_text(fx_pos, msg, Color(1.0, 0.90, 0.35, 1.0))
		if audio_mgr != null:
			audio_mgr.play_battle_sfx(&"cast_skill", fx_pos)

	elif cmd_type == &"assign_general":
		if unit_layer != null:
			unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())
		var fx_pos: Vector2 = map_view.axial_to_pixel(res.get("hex", Vector2i.ZERO) as Vector2i)
		if juice != null:
			juice.emit_particles(&"morale_aura", fx_pos)
			juice.spawn_floating_text(fx_pos, "TƯỚNG: %s" % str(res.get("general_name", "")), Color(1.0, 0.90, 0.35, 1.0))
		if audio_mgr != null:
			audio_mgr.play_battle_sfx(&"cast_skill", fx_pos)

	elif cmd_type == &"upgrade_city" or cmd_type == &"build_district" or cmd_type == &"build_sub":
		var fx_pos: Vector2 = map_view.axial_to_pixel(res.get("hex", Vector2i.ZERO) as Vector2i)
		if juice != null:
			var label_msg: String = "THÀNH CẤP %d!" % int(res.get("city_level", 2)) if cmd_type == &"upgrade_city" else "XÂY XONG!"
			juice.spawn_floating_text(fx_pos, label_msg, Color(1.0, 0.88, 0.36, 1.0))
		if audio_mgr != null:
			audio_mgr.play_battle_sfx(&"cast_skill", fx_pos)

	else:
		if unit_layer != null:
			unit_layer.sync_all_units(ctx, map_view, session.get_player_faction_id())


func _handle_attack_fx(res: Dictionary, dying_atk_uv: UnitView = null, dying_def_uv: UnitView = null) -> void:
	var dmg_def: int = int(res.get("damage_to_defender", 0))
	var b_dmg: int = int(res.get("building_damage", 0))
	var is_crit: bool = bool(res.get("is_crit", false))
	var def_id: int = int(res.get("defender_id", 0))
	var atk_id: int = int(res.get("attacker_id", 0))
	var atk_uv: UnitView = dying_atk_uv if dying_atk_uv != null else (unit_layer.get_unit_view(atk_id) if unit_layer != null else null)
	var def_uv: UnitView = dying_def_uv if dying_def_uv != null else (unit_layer.get_unit_view(def_id) if unit_layer != null else null)
	var target_hex_v: Variant = res.get("target_hex", null)
	var target_pos: Vector2 = map_view.axial_to_pixel(target_hex_v as Vector2i) if (map_view != null and target_hex_v is Vector2i) else (def_uv.position if def_uv != null else (atk_uv.position if atk_uv != null else Vector2.ZERO))

	if atk_uv != null:
		atk_uv.play_unit_anim(&"attack")
	if def_uv != null and dmg_def > 0:
		def_uv.play_unit_anim(&"hurt")

	var shake_mult: float = AudioService.shake_scale if AudioService != null else 1.0
	if camera != null and shake_mult > 0.0:
		var trauma_add: float = 0.75 if (is_crit or bool(res.get("wall_breached", false))) else 0.35
		camera.add_trauma(trauma_add * shake_mult)

	if juice != null:
		juice.trigger_hit_flash(def_uv, 0.05)
		var stop_views: Array[UnitView] = []
		if atk_uv != null:
			stop_views.append(atk_uv)
		if def_uv != null:
			stop_views.append(def_uv)
		juice.trigger_local_hit_stop(stop_views, 0.11 if is_crit else 0.05)
		juice.emit_particles(&"wall_rubble" if b_dmg > 0 else &"metal_sparks", target_pos)
		if dmg_def > 0:
			var col: Color = Color(1.0, 0.85, 0.22, 1.0) if is_crit else Color.WHITE
			juice.spawn_floating_text(target_pos, "-%d%s" % [dmg_def, "!" if is_crit else ""], col)
		if b_dmg > 0:
			juice.spawn_floating_text(target_pos + Vector2(0.0, 16.0), "-%d Tường" % b_dmg, Color(0.85, 0.65, 0.42, 1.0))
			if map_view != null and session != null:
				map_view.refresh_facilities(session.get_context().map_state)
		if bool(res.get("attacker_leveled_up", false)) and atk_uv != null:
			juice.emit_particles(&"morale_aura", atk_uv.position)
			juice.spawn_floating_text(atk_uv.position, "THĂNG CẤP!", Color(1.0, 0.92, 0.30, 1.0))
			if audio_mgr != null:
				audio_mgr.play_battle_sfx(&"level_up", atk_uv.position)

	if audio_mgr != null:
		var atk_u_sfx: BattleUnit = session.get_context().get_unit(atk_id) if (session != null and session.get_context() != null) else null
		if atk_u_sfx != null and atk_u_sfx.troop_def != null and atk_u_sfx.troop_def.attack_sound != null:
			audio_mgr.play_stream_at(atk_u_sfx.troop_def.attack_sound, target_pos)
		else:
			audio_mgr.play_battle_sfx(_attack_sfx_key(atk_u_sfx), target_pos)

	if dying_def_uv != null:
		dying_def_uv.play_death_and_free()

	var counter_dmg: int = int(res.get("counter_damage", 0))
	if bool(res.get("retaliated", false)) and counter_dmg > 0 and is_inside_tree():
		var atk_pos: Vector2 = atk_uv.position if atk_uv != null else target_pos
		var tw: Tween = create_tween()
		tw.tween_interval(0.18)
		tw.tween_callback(_play_retaliation_fx.bind(atk_id, def_id, counter_dmg, atk_pos, dying_atk_uv))
	elif dying_atk_uv != null:
		dying_atk_uv.play_death_and_free()


func _play_retaliation_fx(atk_id: int, def_id: int, counter_dmg: int, fallback_pos: Vector2, dying_atk_uv: UnitView = null) -> void:
	if not is_inside_tree() or unit_layer == null:
		if dying_atk_uv != null and is_instance_valid(dying_atk_uv):
			dying_atk_uv.queue_free()
		return
	var def_uv: UnitView = unit_layer.get_unit_view(def_id)
	var atk_uv: UnitView = dying_atk_uv if (dying_atk_uv != null and is_instance_valid(dying_atk_uv)) else unit_layer.get_unit_view(atk_id)
	var atk_pos: Vector2 = atk_uv.position if atk_uv != null else fallback_pos
	if def_uv != null:
		def_uv.play_unit_anim(&"attack")
	if atk_uv != null:
		atk_uv.play_unit_anim(&"hurt")
		if juice != null:
			juice.trigger_hit_flash(atk_uv, 0.05)
			juice.emit_particles(&"metal_sparks", atk_uv.position)
			juice.spawn_floating_text(atk_uv.position + Vector2(0.0, -14.0), "-%d Phản" % counter_dmg, Color(1.0, 0.48, 0.24, 1.0))
	if audio_mgr != null:
		var def_u_sfx: BattleUnit = session.get_context().get_unit(def_id) if (session != null and session.get_context() != null) else null
		if def_u_sfx != null and def_u_sfx.troop_def != null and def_u_sfx.troop_def.attack_sound != null:
			audio_mgr.play_stream_at(def_u_sfx.troop_def.attack_sound, atk_pos)
		else:
			audio_mgr.play_battle_sfx(_attack_sfx_key(def_u_sfx), atk_pos)
	if dying_atk_uv != null and is_instance_valid(dying_atk_uv):
		dying_atk_uv.play_death_and_free()


func _attack_sfx_key(u: BattleUnit) -> StringName:
	if u == null or u.troop_def == null:
		return &"attack_sword"
	if u.is_embarked or u.troop_def.domain == TroopDef.Domain.NAVAL:
		return &"attack_naval"
	match u.troop_def.command_branch:
		TroopDef.CommandBranch.ARCHERY: return &"attack_bow"
		TroopDef.CommandBranch.SIEGE: return &"attack_siege"
		_: return &"attack_spear"


func _move_sfx_key(u: BattleUnit) -> StringName:
	if u == null or u.troop_def == null:
		return &"march_infantry"
	if u.is_embarked or u.troop_def.domain == TroopDef.Domain.NAVAL:
		return &"march_naval"
	if u.troop_def.command_branch == TroopDef.CommandBranch.CAVALRY:
		return &"march_cavalry"
	return &"march_infantry"


func _on_scenario_action(act: Dictionary) -> void:
	var act_type: String = str(act.get("type", ""))
	if act_type == "CameraFocus" and camera != null and map_view != null:
		var ax: Vector2i = act.get("hex", Vector2i.ZERO) as Vector2i
		camera.focus_world_position(map_view.axial_to_pixel(ax))
	elif act_type == "PlayDialogue":
		dialogue_triggered.emit(str(act.get("speaker_name", "")), str(act.get("text", "")), int(act.get("speaker_general_id", 0)))
	elif act_type == "SpawnReinforcements" or act_type == "AlterTerrain" or act_type == "ApplyAreaEffect":
		if session != null and session.get_context() != null and map_view != null:
			if act_type == "AlterTerrain":
				map_view.bind_battle_map(session.get_context().map_state, session.get_context().stage_def)
			if unit_layer != null:
				unit_layer.sync_all_units(session.get_context(), map_view, session.get_player_faction_id())
			if act_type == "ApplyAreaEffect" and juice != null and unit_layer != null:
				for uid_v: Variant in (act.get("affected_unit_ids", []) as Array):
					var uv: UnitView = unit_layer.get_unit_view(int(uid_v))
					if uv != null:
						juice.emit_particles(&"morale_aura", uv.position)


func _on_battle_ended(winner_fid: int, _reason: String, _stars: int) -> void:
	_sync_all_unit_views()
	if audio_mgr == null or session == null:
		return
	var is_win: bool = winner_fid == session.get_player_faction_id()
	audio_mgr.play_battle_sfx(&"victory" if is_win else &"defeat", Vector2.ZERO)
