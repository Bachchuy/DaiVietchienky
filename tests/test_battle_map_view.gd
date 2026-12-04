extends GdTestCase
## Map view borders, edge clouds, ready-ring, 7-hex Capital rendering, and tactical river decoupling tests.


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

	assert_lt(battle.map_view.edge_clouds.z_index, battle.unit_layer.z_index, "EdgeClouds must stay beneath UnitLayer")
	var map_rect: Rect2 = battle.map_view.get_map_world_rect()
	var play_rect_vec: Vector4 = (battle.map_view.edge_clouds.material as ShaderMaterial).get_shader_parameter(&"play_rect") as Vector4
	assert_lt(play_rect_vec.x, map_rect.position.x, "Tactical play_rect left edge must pad outward")
	assert_lt(play_rect_vec.y, map_rect.position.y, "Tactical play_rect top edge must pad outward")
	assert_gt(play_rect_vec.z, map_rect.end.x, "Tactical play_rect right edge must pad outward")
	assert_gt(play_rect_vec.w, map_rect.end.y, "Tactical play_rect bottom edge must pad outward")

	var p_view: UnitView = battle.unit_layer.get_unit_view(101)
	var e_view: UnitView = battle.unit_layer.get_unit_view(201)
	assert_not_null(p_view)
	assert_not_null(e_view)
	assert_true(p_view.ready_ring.visible, "Player unit must show ready_ring on player turn")
	assert_false(e_view.ready_ring.visible, "Enemy unit must NEVER show ready_ring")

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


func test_capital_7_hex_world_map_and_inspector_rendering() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var wm: WorldMapDef = ResourceLoader.load("res://data/maps/vietnam_master_map.res") as WorldMapDef
	assert_not_null(wm)

	assert_true(str(BattleMapView.FACILITY_SPRITE_SPECS[&"City"].get("path", "")).contains("city_tier_3.tres"), "1-hex City keeps placeholder sprite")
	assert_true(str(BattleMapView.FACILITY_SPRITE_SPECS[&"Capital"].get("path", "")).ends_with("dv_hue_citadel.png"), "7-hex Capital uses dv_hue_citadel.png")

	var map_view: BattleMapView = (ResourceLoader.load("res://game/battle/map/battle_map.tscn") as PackedScene).instantiate() as BattleMapView
	track_node(map_view)
	await pump_frames(1)

	map_view.load_world_map(wm)
	await pump_frames(1)
	assert_eq(map_view.building_layer.get_child_count(), 3, "World map must render 3 major 7-hex Citadels (Thang Long, Phu Xuan, Gia Dinh)")
	for ch: Node in map_view.building_layer.get_children():
		var sp := ch as Sprite2D
		assert_not_null(sp)
		assert_eq(sp.scale, Vector2(0.25, 0.25), "World citadel must use 0.25 scale (2048 -> 512)")

	var map_state := BattleMapState.new()
	map_state.init_empty(7, 7, BattleMapState.TerrainType.PLAINS, false)
	var center: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 3))
	var fac := BattleMapState.FacilityInstance.new()
	fac.facility_instance_id = &"hue_cap"
	fac.facility_type = &"Capital"
	fac.display_name = "Thành Huế"
	fac.owner_faction_id = 1
	fac.hex = center
	fac.footprint_radius = 1
	fac.max_hp = 500
	fac.building_hp = 500
	fac.is_military = true
	map_state.add_facility(fac)

	map_view.bind_battle_map(map_state)
	await pump_frames(1)
	assert_eq(map_view.building_layer.get_child_count(), 1, "Tactical 7-hex Capital must spawn 1 combined citadel sprite")
	assert_eq(map_view.get_cell_summary(HexMath.axial_to_odd_r(center)).get("facility", ""), "Thành Huế")
	assert_eq(map_view.get_cell_summary(HexMath.axial_to_odd_r(center + Vector2i(1, 0))).get("facility", ""), "Thành Huế")

	var inspector: UnitInspectorPanel = (ResourceLoader.load("res://ui/battle_hud/unit_inspector.tscn") as PackedScene).instantiate() as UnitInspectorPanel
	track_node(inspector)
	await pump_frames(1)
	var ctx := BattleContext.new()
	ctx.registry = reg
	ctx.factions = {1: {"display_name": "Đại Việt"}}
	inspector.set_inspected_data({"valid": true, "hex": center, "unit": null, "facility": fac, "terrain": BattleMapState.TerrainType.PLAINS}, ctx)
	assert_true(inspector.title_label.text.contains("Tâm thành"), "Center hex inspector must show Tâm thành")
	inspector.set_inspected_data({"valid": true, "hex": center + Vector2i(1, 0), "unit": null, "facility": fac, "terrain": BattleMapState.TerrainType.PLAINS}, ctx)
	assert_true(inspector.title_label.text.contains("Ngoại vi"), "Outer hex inspector must show Ngoại vi")


func test_tactical_stage_omits_macro_crop_rivers() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = ResourceLoader.load("res://data/stages/10101_binh_le_nguyen/stage_10101.tres") as StageDef
	var wm: WorldMapDef = ResourceLoader.load("res://data/maps/vietnam_master_map.res") as WorldMapDef
	assert_not_null(stage)
	assert_not_null(wm)
	assert_true(stage.use_master_map_base)

	var map_view: BattleMapView = (ResourceLoader.load("res://game/battle/map/battle_map.tscn") as PackedScene).instantiate() as BattleMapView
	track_node(map_view)
	await pump_frames(1)

	map_view.load_world_map(wm)
	await pump_frames(1)
	var rivers_root: Node = map_view.vector_layers.get_node("RiversRoot")
	assert_gt(rivers_root.get_node("RiverWaters").get_child_count(), 0, "World map must keep macro vector rivers")

	var map_state := BattleMapState.new()
	map_state.init_from_stage(stage, reg)
	map_view.bind_battle_map(map_state, stage, wm)
	await pump_frames(1)

	assert_gt(map_view.vector_layers.get_node("ShorelinesRoot").get_child_count(), 0, "Binh Le Nguyen must keep Chaikin river shorelines")
	assert_eq(rivers_root.get_node("RiverBanks").get_child_count(), 0, "Tactical map must not draw macro river banks")
	assert_eq(rivers_root.get_node("RiverWaters").get_child_count(), 0, "Tactical map must not draw macro river waters")
	assert_eq(rivers_root.get_node("RiverGlints").get_child_count(), 0, "Tactical map must not draw macro river glints")
