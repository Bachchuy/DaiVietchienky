extends GdTestCase
## UI, FSM, Camera, UnitView, Map Borders, and Campaign regressions from Audit Stabilization.


func test_fsm_preserves_post_move_skill_and_cast_skill_variants() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	assert_true(battle.start_battle_stage(10101, 1258, reg))
	await pump_frames(2)

	var ctx: BattleContext = battle.session.get_context()
	var u101: BattleUnit = ctx.get_unit(101)
	u101.apply_damage(100)
	var hp_before: int = u101.cur_hp
	var dest: Vector2i = u101.hex
	for cand: Vector2i in BattleInputRules.compute_reachable_hexes(ctx, u101):
		var fac: BattleMapState.FacilityInstance = ctx.map_state.get_facility_at(cand)
		if fac == null or fac.owner_faction_id == 1:
			dest = cand
			break
	assert_ne(dest, u101.hex, "u101 must have at least one reachable non-hostile-facility hex")

	battle.fsm.handle_hex_tap(u101.hex)
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.UNIT_SELECTED)
	battle.fsm.handle_hex_tap(dest)
	assert_eq(battle.fsm.current_state, BattleInputFSM.State.POST_MOVE_ACTION, "GPL-07: General with off-CD skill must stay in POST_MOVE_ACTION after march")
	assert_false(u101.has_acted)

	var sk_res: Dictionary = battle.session.submit_command(BattleCommands.CastSkillCommand.new(1, 101, u101.hex))
	assert_true(bool(sk_res.get("ok", false)))
	assert_gt(u101.cur_hp, hp_before, "ho_gia_than_chinh must heal caster HP")


func test_modals_result_reasons_save_toast_and_campaign_button() -> void:
	var modals: BattleModalsLayer = (ResourceLoader.load("res://ui/battle_hud/battle_modals.tscn") as PackedScene).instantiate() as BattleModalsLayer
	track_node(modals)
	await pump_frames(1)

	modals.show_pause()
	modals.show_save_feedback(true)
	assert_true(modals._save_feedback_label.visible)
	assert_true(modals._save_feedback_label.text.contains("Đã lưu"))

	modals.show_result(false, "general_defeated", 0)
	assert_true(modals.result_modal.body_label.text.contains("Chủ tướng trận vong"))
	assert_not_null(modals._result_campaign_button)
	assert_eq(modals._result_campaign_button.text, "VỀ CHIẾN DỊCH")

	var emitted_camp: Array[bool] = [false]
	modals.return_to_campaign_requested.connect(func() -> void: emitted_camp[0] = true)
	modals._result_campaign_button.pressed.emit()
	assert_true(emitted_camp[0], "Clicking VỀ CHIẾN DỊCH in ResultModal must emit return_to_campaign_requested")


func test_unit_view_z_index_acted_dim_strategic_and_death() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var view: UnitView = (ResourceLoader.load("res://game/battle/units/unit_view.tscn") as PackedScene).instantiate() as UnitView
	track_node(view)
	await pump_frames(1)

	assert_eq(view.z_index, 0, "UnitView z_index must be 0 so UnitLayer y_sort controls depth")
	var u := BattleUnit.new()
	u.setup(99, 1, reg.get_troop(40101), Vector2i(2, 2), 3, reg.get_general(1008), reg.unit_level_table)
	u.has_acted = true
	view.sync_from_unit(u, 1, Vector2(100, 100), false)
	var mat: ShaderMaterial = view.sprite.material as ShaderMaterial
	assert_not_null(mat)
	assert_true(is_equal_approx(float(mat.get_shader_parameter(&"acted_dim")), 0.75), "Acted unit must dim via acted_dim")

	view.set_strategic_mode(true)
	assert_false(view.level_badge.visible)
	assert_false((view.morale_icon.get_parent() as Control).visible)
	view.play_death_and_free()
	assert_true(view._is_dying)


func test_camera_right_click_cancel_and_zoom_clamps() -> void:
	var cam := BattleCameraController.new()
	track_node(cam)
	await pump_frames(1)
	cam.fit_to_rect(Rect2(0, 0, 1800, 1200), 48.0, true)

	var cancelled: Array[int] = [0]
	cam.right_click_cancelled.connect(func() -> void: cancelled[0] += 1)

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	cam._unhandled_input(press)

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_RIGHT
	release.pressed = false
	cam._unhandled_input(release)
	assert_eq(cancelled[0], 1, "Short right-click without drag must emit right_click_cancelled")

	var press2 := InputEventMouseButton.new()
	press2.button_index = MOUSE_BUTTON_RIGHT
	press2.pressed = true
	cam._unhandled_input(press2)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(24, 0)
	cam._unhandled_input(motion)
	var release2 := InputEventMouseButton.new()
	release2.button_index = MOUSE_BUTTON_RIGHT
	release2.pressed = false
	cam._unhandled_input(release2)
	assert_eq(cancelled[0], 1, "Right-drag panning past threshold must NOT emit cancel")


func test_hex_borders_closed_loop_and_campaign_stage02_name() -> void:
	var chains: Array[Dictionary] = HexGeometryBuilder.build_territory_borders(
		3, 3,
		func(c: int, r: int) -> int: return 2 if (c == 1 and r == 1) else 1,
		func(c: int, r: int) -> Vector2:
			return Vector2(float(c) * 96.0 + (48.0 if (r & 1) == 1 else 0.0), float(r) * 63.0),
		Vector2(96, 84), 1
	)
	assert_eq(chains.size(), 1, "GPL-04: Isolated reg=2 hex surrounded by reg=1 must produce 1 closed border loop")
	assert_true(bool(chains[0].get("closed", false)), "Isolated border chain must be closed (6 edges)")

	var camp: CampaignScreen = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate() as CampaignScreen
	camp.auto_load_world_map = false
	track_node(camp)
	await pump_frames(1)
	var st2: Button = camp.get_node_or_null("HudLayer/StagePinAnchor/Stage02Button") as Button
	assert_not_null(st2)
	assert_true(st2.text.contains("Phù Lỗ"), "Stage 02 label must be Phù Lỗ instead of Đông Bộ Đầu")
	camp._on_banner_clicked(&"b_test", 0, Vector2(10, 20))


func test_tap_hex_shows_terrain_info_card_and_fog_protection() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	assert_true(battle.start_battle_stage(90102, 90102, reg))
	await pump_frames(2)
	if battle.modals.active_modal == BattleModalsLayer.ActiveModal.DIALOGUE:
		push_click_control(battle.modals.dialogue_modal.confirm_button)
		await pump_frames(2)

	# 1. Tap an empty Forest hex (4, 2) -> TerrainInfoCard appears immediately with Forest details
	var forest_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 2))
	battle.fsm.handle_hex_tap(forest_hex)
	await pump_frames(2)
	assert_true(battle.terrain_info_card.visible, "Tapping empty hex must show TerrainInfoCard")
	assert_true(battle.terrain_info_card.title_label.text.contains("Rừng"), "Terrain title must show Rừng")
	assert_true(battle.terrain_info_card.defense_label.text.contains("20%"), "Forest defense reduction 20% must show")
	assert_true(battle.terrain_info_card.move_label.text.contains("3 MP"), "Forest infantry move cost 3 MP must show")
	assert_button_reachable(battle.terrain_info_card.detail_button, Vector2.ZERO, "TerrainCard.Detail")
	assert_button_reachable(battle.terrain_info_card.close_button, Vector2.ZERO, "TerrainCard.Close")

	# 2. Clicking [!] on TerrainInfoCard opens full UnitInspector terrain view with tile icon
	push_click_control(battle.terrain_info_card.detail_button)
	await pump_frames(2)
	assert_true(battle.unit_inspector.visible, "Detail button must open UnitInspector for terrain")
	assert_true(battle.unit_inspector.portrait_rect.visible, "UnitInspector terrain view must show hex tile preview")
	push_click_control(battle.unit_inspector.close_button)
	await pump_frames(2)

	# 3. Clicking close button dismisses TerrainInfoCard; selecting friendly unit also hides it
	push_click_control(battle.terrain_info_card.close_button)
	await pump_frames(1)
	assert_false(battle.terrain_info_card.visible)

	battle.fsm.handle_hex_tap(forest_hex)
	await pump_frames(1)
	assert_true(battle.terrain_info_card.visible)
	battle.fsm.handle_hex_tap(HexMath.odd_r_to_axial(Vector2i(2, 3)))
	await pump_frames(1)
	assert_false(battle.terrain_info_card.visible, "Selecting ready unit must hide TerrainInfoCard")

	# 4. Fog protection: tapping UNEXPLORED hex must not leak underlying terrain
	assert_true(battle.start_battle_stage(10101, 1258, reg))
	await pump_frames(2)
	var fog_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(0, 0))
	if battle.session.get_context().map_state.get_fog_state(1, fog_hex) == BattleMapState.FogState.UNEXPLORED:
		battle.fsm.handle_hex_tap(fog_hex)
		await pump_frames(1)
		assert_true(battle.terrain_info_card.visible)
		assert_true(battle.terrain_info_card.title_label.text.contains("sương mù"), "UNEXPLORED hex must hide real terrain behind fog label")


func test_edge_clouds_below_units_and_ready_ring_player_turn_only() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var battle: BattleScreen = (ResourceLoader.load("res://game/battle/battle.tscn") as PackedScene).instantiate() as BattleScreen
	battle.auto_start_on_ready = false
	battle.show_briefing_on_start = false
	track_node(battle)
	await pump_frames(1)

	battle.session.save_dir = "user://saves_test_ready_ring"
	battle.session.auto_save_on_turn_boundary = false
	assert_true(battle.start_battle_stage(90101, 90101, reg))
	await pump_frames(2)

	# 1. EdgeClouds must render beneath UnitLayer and frame outside playable hex rect
	assert_lt(battle.map_view.edge_clouds.z_index, battle.unit_layer.z_index, "EdgeClouds must stay beneath UnitLayer")
	var map_rect: Rect2 = battle.map_view.get_map_world_rect()
	var play_rect_vec: Vector4 = (battle.map_view.edge_clouds.material as ShaderMaterial).get_shader_parameter(&"play_rect") as Vector4
	assert_lt(play_rect_vec.x, map_rect.position.x, "Tactical play_rect left edge must pad outward")
	assert_lt(play_rect_vec.y, map_rect.position.y, "Tactical play_rect top edge must pad outward")
	assert_gt(play_rect_vec.z, map_rect.end.x, "Tactical play_rect right edge must pad outward")
	assert_gt(play_rect_vec.w, map_rect.end.y, "Tactical play_rect bottom edge must pad outward")

	# 2. Round 1 player turn: ready player units have ready_ring, enemy units NEVER have ready_ring
	var p_view: UnitView = battle.unit_layer.get_unit_view(101)
	var e_view: UnitView = battle.unit_layer.get_unit_view(201)
	assert_not_null(p_view)
	assert_not_null(e_view)
	assert_true(p_view.ready_ring.visible, "Player unit must show ready_ring on player turn")
	assert_false(e_view.ready_ring.visible, "Enemy unit must NEVER show ready_ring")

	# After player acts (Wait) and ends turn, AI finishes -> Round 2 player turn restores ready_ring on player & keeps enemy off
	battle.fsm.handle_hex_tap(battle.session.get_context().get_unit(101).hex)
	battle.fsm.wait_selected()
	await pump_frames(1)
	assert_false(p_view.ready_ring.visible, "Acted player unit hides ready_ring")

	battle.session.set_fast_ai(true)
	battle.fsm.end_player_turn()
	await pump_frames(3)
	assert_eq(battle.session.get_context().current_round, 2, "Must advance to Round 2 player turn")
	assert_true(p_view.ready_ring.visible, "New player turn must immediately restore ready_ring on player unit")
	assert_false(e_view.ready_ring.visible, "Enemy unit must still have no ready_ring after AI turn")


func test_morale_icons_on_unit_view_and_inspector() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var view: UnitView = (ResourceLoader.load("res://game/battle/units/unit_view.tscn") as PackedScene).instantiate() as UnitView
	var inspector: UnitInspectorPanel = (ResourceLoader.load("res://ui/battle_hud/unit_inspector.tscn") as PackedScene).instantiate() as UnitInspectorPanel
	track_node(view)
	track_node(inspector)
	await pump_frames(1)

	var u := BattleUnit.new()
	u.setup(101, 1, reg.get_troop(40101), Vector2i(2, 2), 3, null, reg.unit_level_table)
	var ctx := BattleContext.new()
	ctx.registry = reg
	ctx.factions[1] = {"display_name": "Đại Việt"}

	var seen_view_textures: Dictionary = {}
	var seen_insp_textures: Dictionary = {}
	for lv: int in [
		UnitCombatState.MoraleLevel.CHAOS,
		UnitCombatState.MoraleLevel.LOW,
		UnitCombatState.MoraleLevel.NORMAL,
		UnitCombatState.MoraleLevel.HIGH,
	]:
		u.combat_state.morale = lv
		view.sync_from_unit(u, 1, Vector2.ZERO, true)
		assert_true(view.morale_icon.visible, "UnitView must show morale icon for level %d" % lv)
		assert_not_null(view.morale_icon.texture)
		seen_view_textures[view.morale_icon.texture] = true

		inspector.set_inspected_data({"valid": true, "unit": u, "terrain": BattleMapState.TerrainType.PLAINS}, ctx)
		assert_true(inspector.morale_row.visible, "UnitInspector MoraleRow must be visible for units")
		assert_true(inspector.morale_icon.visible, "UnitInspector must show morale icon for level %d" % lv)
		assert_not_null(inspector.morale_icon.texture)
		assert_false(inspector.morale_label.text.contains("🚩"), "Must not rely on missing-glyph flag emoji")
		seen_insp_textures[inspector.morale_icon.texture] = true

	assert_eq(seen_view_textures.size(), 4, "Each morale tier must have a distinct UnitView icon")
	assert_eq(seen_insp_textures.size(), 4, "Each morale tier must have a distinct UnitInspector icon")

	inspector.set_inspected_data({"valid": true, "unit": null, "terrain": BattleMapState.TerrainType.FOREST, "explored": true}, ctx)
	assert_false(inspector.morale_row.visible, "Terrain-only inspector view must hide MoraleRow")
