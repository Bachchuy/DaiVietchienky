extends GdTestCase
## B5a reference crops for the current pack only. HUD keys are simulation terrain IDs.

const SHEET := "res://assets_clean/daiviet/map/terrain_hex_atlas.png"
const ROWS := {
	BattleMapState.TerrainType.PLAINS: 0,
	BattleMapState.TerrainType.FOREST: 1,
	BattleMapState.TerrainType.HILLS: 2,
	BattleMapState.TerrainType.SWAMP: 3,
	BattleMapState.TerrainType.SHALLOW_RIVER: 4,
	BattleMapState.TerrainType.DEEP_WATER: 5,
	BattleMapState.TerrainType.FORT: 6,
	BattleMapState.TerrainType.ROAD_PORT: 7,
	BattleMapState.TerrainType.STAKED_WATER: 8,
	BattleMapState.TerrainType.HIGH_MOUNTAIN: 13,
}


func test_hud_regions_match_b5a_by_terrain_type() -> void:
	var catalog := TerrainCatalog.defaults()
	assert_not_null(catalog)
	if catalog == null:
		return
	assert_eq(catalog.previews.size(), ROWS.size())
	assert_eq(BattleMapState.TerrainType.size(), ROWS.size())
	assert_true(AssetIpAuditor._exists_case_sensitive(SHEET))
	assert_eq(ResourceLoader.get_resource_uid(SHEET), ResourceUID.text_to_id("uid://db6ctucdpiuw7"))
	for id: int in ROWS:
		var tile := TerrainCatalog.get_terrain_tile_texture(id) as AtlasTexture
		assert_not_null(tile, "Missing terrain preview %d" % id)
		if tile == null:
			continue
		assert_eq(tile.atlas.resource_path, SHEET)
		assert_eq(tile.region, Rect2(0, ROWS[id] * 148, 128, 148), "Terrain %d" % id)
		assert_eq(tile.margin, Rect2())
		assert_false(tile.filter_clip)
		assert_eq(UnitInspectorPanel.get_terrain_tile_texture(id), tile)
	assert_null(TerrainCatalog.get_terrain_tile_texture(-1))
	assert_eq(TerrainCatalog.get_terrain_tile_texture(999), catalog.preview(BattleMapState.TerrainType.PLAINS))


func test_swap_and_invalid_crop_stay_local_to_one_key() -> void:
	var original := TerrainCatalog.defaults()
	if original == null:
		fail("Missing HUD terrain catalog")
		return
	var trial := TerrainCatalog.new()
	trial.previews = original.previews.duplicate()
	var forest := BattleMapState.TerrainType.FOREST
	var hill := BattleMapState.TerrainType.HILLS
	var alternate := UiIcons.get_icon(&"city") as AtlasTexture
	assert_not_null(alternate)
	if alternate == null:
		return
	trial.previews[forest] = alternate
	assert_eq(trial.preview(forest), alternate)
	assert_ne(alternate.get_size(), original.preview(forest).get_size())
	assert_eq(trial.preview(hill), original.preview(hill))
	trial.previews[forest] = alternate.atlas
	assert_eq(trial.preview(forest), alternate.atlas)
	var invalid := AtlasTexture.new()
	invalid.atlas = alternate.atlas
	trial.previews[forest] = invalid
	assert_null(trial.preview(forest))
	invalid.region = Rect2(alternate.atlas.get_size(), Vector2.ONE)
	assert_null(trial.preview(forest))
	trial.previews.erase(forest)
	assert_null(trial.preview(forest))
	trial.previews[forest] = original.preview(forest)
	assert_eq(trial.preview(forest), TerrainCatalog.get_terrain_tile_texture(forest))


func test_card_and_inspector_clear_and_restore_the_same_preview() -> void:
	var card_scene := load("res://ui/battle_hud/terrain_info_card.tscn") as PackedScene
	var panel_scene := load("res://ui/battle_hud/unit_inspector.tscn") as PackedScene
	var card := track_node(card_scene.instantiate()) as TerrainInfoCard
	var panel := track_node(panel_scene.instantiate()) as UnitInspectorPanel
	var ctx := BattleContext.new()
	for id: int in [BattleMapState.TerrainType.FOREST, BattleMapState.TerrainType.HIGH_MOUNTAIN]:
		for explored: bool in [true, false, true]:
			var info := {"valid": true, "explored": explored, "terrain": id}
			card.show_hex_info(info, ctx)
			panel.set_inspected_data(info, ctx)
			var expected := TerrainCatalog.get_terrain_tile_texture(id) if explored else null
			assert_eq(card.tile_icon_rect.texture, expected)
			assert_eq(panel.portrait_rect.texture, expected)
			assert_eq(card.tile_icon_rect.visible, explored)
			assert_eq(panel.portrait_rect.visible, explored)
			assert_eq(card.title_label.text, panel.title_label.text)
			assert_eq(card.move_label.text, panel.hp_label.text)
			assert_eq(card.defense_label.text, panel.level_label.text)
