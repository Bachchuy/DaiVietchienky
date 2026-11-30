extends GdTestCase
## Tests for WorldMapDef crop, Chaikin geometry builder, Stage 10101 master crop, and BattleMapView (171x247 & tactical).


func test_master_map_loads_and_crop_preserves_even_row_parity() -> void:
	var wm: WorldMapDef = ResourceLoader.load("res://data/maps/vietnam_master_map.res") as WorldMapDef
	assert_not_null(wm, "vietnam_master_map.res must load")
	if wm == null:
		return
	assert_eq(wm.cols, 171)
	assert_eq(wm.rows, 247)
	assert_eq(wm.terrain_cells.size(), 171 * 247)
	assert_eq(wm.elevation_u8.size(), 171 * 247, "Master map must include DEM elevation_u8")
	assert_eq(wm.landform_class.size(), 171 * 247, "Master map must include landform_class")
	assert_gt(wm.rivers.size(), 20, "Master map must contain simplified rivers")
	assert_ge(wm.landmarks.size(), 10, "Master map must contain historical landmarks")

	var has_high_mtn: bool = false
	var has_plateau: bool = false
	var has_karst: bool = false
	var has_valley: bool = false
	for i: int in range(wm.terrain_cells.size()):
		if int(wm.terrain_cells[i]) == BattleMapState.TerrainType.HIGH_MOUNTAIN:
			has_high_mtn = true
		var lf: int = int(wm.landform_class[i])
		if lf == WorldMapDef.Landform.PLATEAU_TOP:
			has_plateau = true
		elif lf == WorldMapDef.Landform.KARST_LIMESTONE:
			has_karst = true
		elif lf == WorldMapDef.Landform.VALLEY_CORRIDOR:
			has_valley = true
	assert_true(has_high_mtn, "Master map must classify impassable HIGH_MOUNTAIN ridges")
	assert_true(has_plateau, "Master map must separate PLATEAU_TOP from mountains")
	assert_true(has_karst, "Master map must classify KARST_LIMESTONE regions")
	assert_true(has_valley, "Master map must classify VALLEY_CORRIDOR passes")

	# Odd y origin must align down to even row to preserve odd-r neighbor parity
	var aligned: Vector2i = WorldMapDef.align_crop_origin(Vector2i(39, 31))
	assert_eq(aligned, Vector2i(39, 30))

	var crop: Dictionary = wm.extract_crop(Vector2i(39, 31), 12, 10)
	assert_eq(crop["origin"], Vector2i(39, 30))
	assert_eq((crop["terrain_cells"] as PackedByteArray).size(), 120)
	assert_eq(int((crop["terrain_cells"] as PackedByteArray)[0]), wm.get_terrain(Vector2i(39, 30)))


func test_stage_10101_uses_master_crop_plus_overrides() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	assert_true(stage.use_master_map_base)
	assert_eq(stage.crop_origin_odd_r, Vector2i(39, 30))

	var ms := BattleMapState.new()
	ms.init_from_stage(stage, reg)
	# Override (3, 2) -> FOREST, (3, 3) -> HILLS must win over master base
	assert_eq(ms.get_terrain(HexMath.odd_r_to_axial(Vector2i(3, 2))), BattleMapState.TerrainType.FOREST)
	assert_eq(ms.get_terrain(HexMath.odd_r_to_axial(Vector2i(3, 3))), BattleMapState.TerrainType.HILLS)
	# Placement & facility hexes must remain passable for land units
	for pl: UnitPlacementDef in stage.placements:
		var t: int = ms.get_terrain(HexMath.odd_r_to_axial(pl.hex_odd_r))
		assert_ne(t, BattleMapState.TerrainType.DEEP_WATER, "Land unit spawn %d must not be deep water" % pl.unit_id)
		assert_ne(t, BattleMapState.TerrainType.HIGH_MOUNTAIN, "Land unit spawn %d must not be high mountain" % pl.unit_id)
	for fac: StageFacilityDef in stage.facilities:
		var ft: int = ms.get_terrain(HexMath.odd_r_to_axial(fac.hex_odd_r))
		assert_ne(ft, BattleMapState.TerrainType.HIGH_MOUNTAIN, "Facility %s must not be high mountain" % str(fac.facility_instance_id))
	var stage_high_mtn_count: int = 0
	for h: Vector2i in ms.get_all_hexes():
		if ms.get_terrain(h) == BattleMapState.TerrainType.HIGH_MOUNTAIN:
			stage_high_mtn_count += 1
	assert_gt(stage_high_mtn_count, 0, "Stage 10101 Tam Dao / Ba Vi flanks must contain impassable HIGH_MOUNTAIN hexes")


func test_chaikin_shorelines_smooth_and_finite() -> void:
	var is_water := func(c: int, r: int) -> bool:
		return c >= 2 and r >= 1
	var center_fn := func(c: int, r: int) -> Vector2:
		var ts := Vector2(128.0, 148.0)
		return Vector2((float(c) + 0.5 * float(r & 1)) * ts.x, float(r) * ts.y * 0.75)

	var chains: Array[Dictionary] = HexGeometryBuilder.build_chaikin_shorelines(
		5, 4, is_water, center_fn, Vector2(128.0, 148.0), 2
	)
	assert_gt(chains.size(), 0, "Should build at least one shoreline chain")
	var pts: PackedVector2Array = chains[0]["points"] as PackedVector2Array
	assert_gt(pts.size(), 6, "Chaikin 2 iterations should subdivide shoreline points")
	for p: Vector2 in pts:
		assert_false(is_nan(p.x) or is_nan(p.y), "Shoreline point must be finite")


func test_battle_map_view_binds_stage_and_master_map() -> void:
	var scene: PackedScene = ResourceLoader.load("res://game/battle/map/battle_map.tscn") as PackedScene
	assert_not_null(scene, "battle_map.tscn must load")
	if scene == null:
		return
	var view: BattleMapView = scene.instantiate() as BattleMapView
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	root.add_child(view)

	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var wm: WorldMapDef = ResourceLoader.load("res://data/maps/vietnam_master_map.res") as WorldMapDef
	var ms := BattleMapState.new()
	ms.init_from_stage(stage, reg)
	ms.recompute_fog(1)

	view.bind_battle_map(ms, stage, wm)
	assert_eq(view.get_map_size(), Vector2i(12, 10))
	assert_eq(view.building_layer.get_child_count(), 3, "Stage 10101 has 3 facility sprites")
	assert_gt(view.prop_layer.get_prop_count(), 0, "Forest/hill cells must get GC Rome 2.5D props")
	assert_eq(view.grid_layer.get_used_cells().size(), 120, "Faint hex grid covers all 12x10 cells")
	assert_not_null(view.fog_painter.texture, "Dark feathered fog painter texture must be built")
	assert_true(view.fog_painter.visible, "Fog painter must be visible when fog is enabled")
	assert_true(view.edge_clouds.visible, "Outer edge clouds must frame the tactical map")

	# Verify odd & even row pixel round-trip matches TileMapLayer exactly
	for r: int in range(stage.map_height):
		for c: int in range(stage.map_width):
			var ax: Vector2i = HexMath.odd_r_to_axial(Vector2i(c, r))
			var px: Vector2 = view.axial_to_pixel(ax)
			assert_eq(view.pixel_to_axial(px), ax, "Pixel round-trip failed at odd_r (%d,%d)" % [c, r])

	view.set_highlights([HexMath.odd_r_to_axial(Vector2i(3, 4))], [HexMath.odd_r_to_axial(Vector2i(8, 5))])
	assert_eq(view.reachable_layer.get_used_cells().size(), 1)
	assert_eq(view.attackable_layer.get_used_cells().size(), 1)

	# Full master Vietnam map (171x247) load check
	view.load_world_map(wm)
	assert_eq(view.get_map_size(), Vector2i(171, 247))
	assert_not_null(view.ground_painter.texture, "Continuous ground painter texture must be built")
	assert_eq(view.ground_painter.texture.get_size(), Vector2(171 * 2 + 2, 247 + 2))
	var gmat: ShaderMaterial = view.ground_painter.material as ShaderMaterial
	assert_not_null(gmat, "Ground painter must have ShaderMaterial")
	if gmat != null:
		assert_not_null(gmat.get_shader_parameter(&"relief_tex"), "Ground painter must bind relief_tex for DEM Hillshade")
	assert_false(view.grid_layer.visible, "Hex grid should stay hidden by default on painted ground")
	var chunk_count: int = view.prop_layer.get_child_count()
	assert_gt(chunk_count, 0, "Master map must batch props into chunked MeshInstance2D nodes")
	assert_lt(chunk_count, 64, "Chunked ArrayMesh batches must stay below 64 draw chunks")
	var mountain_cell_count: int = 0
	for b: int in wm.terrain_cells:
		if b == BattleMapState.TerrainType.HILLS or b == BattleMapState.TerrainType.HIGH_MOUNTAIN:
			mountain_cell_count += 1
	assert_lt(view.prop_layer.get_relief_prop_count(), mountain_cell_count, "Region composer must leave valleys/plateaus/slopes open instead of 1 prop per hex")
	var first_mi: MeshInstance2D = view.prop_layer.get_child(0) as MeshInstance2D
	assert_not_null(first_mi, "Large map prop child must be MeshInstance2D")
	if first_mi != null:
		assert_not_null(first_mi.texture, "Chunked MeshInstance2D must bind padded atlas texture")
		assert_null(first_mi.material, "Chunked MeshInstance2D must not require custom shader")
		assert_eq(first_mi.texture_repeat, CanvasItem.TEXTURE_REPEAT_DISABLED, "Padded atlas must disable texture repeat")
		var am: ArrayMesh = first_mi.mesh as ArrayMesh
		assert_not_null(am, "Chunk mesh must be ArrayMesh")
		if am != null:
			assert_gt(am.get_surface_count(), 0)
			var surf: Array = am.surface_get_arrays(0)
			var cols_arr: PackedColorArray = surf[Mesh.ARRAY_COLOR] as PackedColorArray
			assert_gt(cols_arr.size(), 0, "ArrayMesh must include per-vertex ARRAY_COLOR tinting")

	# Verify PROP_KINDS uses only clean Biome 1 & 2 olive/moss assets (no desert/ash/snow/stone)
	var forbidden_tokens: PackedStringArray = [
		"karst_range", "karst_peak", "karst_outcrop", "mountain_lush",
		"escarpment_2", "escarpment_3", "plateau_stone", "forest_tropical",
		"forest_belt_pine", "forest_belt_tropical", "forest_3", "grove_2", "grove_pine", "tuft_tropical"
	]
	for kind_var: Variant in MapPropLayer.PROP_KINDS.keys():
		var info: Dictionary = MapPropLayer.PROP_KINDS[kind_var] as Dictionary
		for f_var: Variant in (info["files"] as Array):
			var fname: String = str(f_var)
			for bad: String in forbidden_tokens:
				assert_false(fname.contains(bad), "Forbidden desert/ash/snow prop found in PROP_KINDS: %s" % fname)

	# Verify MapTerrainComposer varies scales and keeps flip_h = false for directional NW lighting on relief
	var composed: Array[Dictionary] = MapTerrainComposer.compose_props(
		wm.cols, wm.rows, wm.terrain_cells, wm.water_class, wm.relief_class,
		wm.landform_class, wm.elevation_u8, wm.region_id, {},
		func(c: int, r: int) -> Vector2: return view.odd_r_to_pixel(Vector2i(c, r)),
		false
	)
	var first_relief_scale: float = -1.0
	var varied_relief_scale: bool = false
	var foliage_kinds: Dictionary = {}
	var first_foliage_scale: float = -1.0
	var varied_foliage_scale: bool = false
	for e: Dictionary in composed:
		if e.get("category", &"") == &"relief":
			assert_false(bool(e.get("flip_h", false)), "Relief props must never flip_h to preserve NW lighting")
			var sc: float = float(e.get("scale", 1.0))
			if first_relief_scale < 0.0:
				first_relief_scale = sc
			elif not is_equal_approx(first_relief_scale, sc):
				varied_relief_scale = true
		elif e.get("category", &"") == &"foliage":
			foliage_kinds[e.get("kind", &"")] = true
			var fsc: float = float(e.get("scale", 1.0))
			if first_foliage_scale < 0.0:
				first_foliage_scale = fsc
			elif not is_equal_approx(first_foliage_scale, fsc):
				varied_foliage_scale = true
	assert_true(varied_relief_scale, "Composed relief props must vary scale across instances")
	assert_ge((MapPropLayer.PROP_KINDS[&"forest_core"] as Dictionary)["files"].size(), 6, "forest_core must include >= 6 distinct canopy shapes")
	assert_ge(foliage_kinds.size(), 3, "Composed foliage must mix >= 3 distinct kinds (forest_core, grove, tuft, etc.)")
	assert_true(varied_foliage_scale, "Composed foliage props must vary scale across instances")

	# Verify PLATEAU_TOP and VALLEY_CORRIDOR stay clean of mountain/hill peaks
	var syn_t := PackedByteArray([2, 2, 0, 2])
	var syn_lf := PackedByteArray([WorldMapDef.Landform.PLATEAU_TOP, WorldMapDef.Landform.VALLEY_CORRIDOR, WorldMapDef.Landform.PLATEAU_TOP, WorldMapDef.Landform.VALLEY_CORRIDOR])
	var syn_empty := PackedByteArray([0, 0, 0, 0])
	var syn_props: Array[Dictionary] = MapTerrainComposer.compose_props(
		2, 2, syn_t, syn_empty, syn_empty, syn_lf, PackedByteArray([140, 80, 140, 80]), syn_empty, {},
		func(c: int, r: int) -> Vector2: return Vector2(c * 128.0, r * 111.0),
		false
	)
	assert_eq(syn_props.size(), 0, "PLATEAU_TOP and VALLEY_CORRIDOR must produce zero mountain peaks")

	root.remove_child(view)
	view.queue_free()
