extends GdTestCase
## Dev pack checks against the B4 map bindings. Card icons have separate tests.

const ROOT := "res://assets_placeholder/gc_rome/"
const BUILDINGS := {
	&"City": ["city_tier_3", 0.96],
	&"Fort": ["city_tier_2", 0.92],
	&"Camp": ["camp_east_asian", 0.96],
	&"Camp_hostile": ["camp_nomad", 0.96],
	&"Dock": ["dock_ship_1", 0.92],
}
const GROUPS := {
	&"high_mountain": [1.00, ["mountain_range_1", "mountain_range_2", "hill_high_1", "mountain_peak_2"]],
	&"mountain_range": [0.94, ["mountain_range_1", "mountain_range_2", "hill_high_1", "mountain_peak_2"]],
	&"mountain": [0.88, ["hill_high_2", "mountain_cluster_2", "hill_high_1", "mountain_peak_2"]],
	&"karst_range": [0.96, ["mountain_range_2", "mountain_cluster_2", "hill_high_2"]],
	&"karst_peak": [0.90, ["mountain_cluster_2", "hill_high_2", "hill_bowl_green_1", "hill_bowl_1"]],
	&"escarpment": [0.96, ["escarpment_1", "hill_bowl_2", "hill_bowl_green_1"]],
	&"hill_bowl": [0.94, ["hill_med_1", "hill_med_2", "hill_med_green_1", "hill_med_green_2", "hill_bowl_1", "hill_bowl_green_1"]],
	&"hill": [0.92, ["hill_med_1", "hill_med_2", "hill_med_green_1", "hill_med_green_2"]],
	&"foothill": [0.90, ["foothill_1", "foothill_2", "foothill_3", "foothill_green_1", "foothill_green_2"]],
	&"forest_core": [1.00, ["forest_1", "forest_2", "forest_canopy_1", "forest_canopy_2", "forest_tall_1", "forest_tall_2", "forest_belt_1", "forest_belt_2"]],
	&"forest_belt": [0.98, ["forest_belt_1", "forest_belt_2", "forest_canopy_1", "forest_canopy_2"]],
	&"forest": [0.96, ["forest_1", "forest_2", "forest_canopy_1", "forest_canopy_2", "forest_tall_1", "forest_tall_2", "grove_1", "grove_green_1"]],
	&"grove": [0.92, ["grove_1", "grove_green_1", "grove_3", "grove_4", "grove_5", "grove_6"]],
	&"tuft": [0.88, ["tuft_1", "tuft_2", "tuft_3", "tuft_4", "tree_single_1", "tree_single_2", "tree_single_3"]],
	&"swamp": [0.94, ["swamp_1", "swamp_2", "swamp_3"]],
	&"reef": [0.92, ["reef_1", "reef_2", "reef_3", "reef_4"]],
}


func test_b4_map_art_and_variant_order() -> void:
	var art := MapVisuals.defaults()
	assert_eq(art.facilities.size(), BUILDINGS.size() + 1)
	var capital: Dictionary = art.facilities[&"Capital"]
	assert_eq(capital.path, "res://assets_clean/daiviet/props/dv_hue_citadel.png")
	assert_eq(capital.scale, 0.25)
	assert_eq(capital.offset, Vector2.ZERO)
	assert_true(capital.linear_no_repeat)
	for key: StringName in BUILDINGS:
		var spec: Dictionary = art.facilities[key]
		assert_eq(spec.path, ROOT + "facilities/%s.tres" % BUILDINGS[key][0], key)
		assert_eq(spec.scale, BUILDINGS[key][1], key)
		assert_eq(spec.offset, Vector2(0, -4), key)
		_check_sheet(spec.path, "facilities/facilities_atlas.webp", "uid://clptghvhkm7y2")
	assert_eq(art.prop_base_offset_y, 30.0)
	assert_eq(art.props.size(), GROUPS.size())
	for key: StringName in GROUPS:
		var group: Dictionary = art.props[key]
		var names: Array = GROUPS[key][1]
		assert_eq(group.scale, GROUPS[key][0], key)
		assert_eq(group.files.size(), names.size(), key)
		for i: int in range(names.size()):
			var path := ROOT + "terrain/%s.tres" % names[i]
			assert_eq(art.prop_path(key, i), path, key)
			assert_eq(art.prop_path(key, i - names.size()), path, key)
			_check_sheet(path, "terrain/terrain_atlas.webp", "uid://bb3epi08uiok8")


func _check_sheet(path: String, sheet: String, uid: String) -> void:
	var tex := MapVisuals.texture(path) as AtlasTexture
	assert_not_null(tex, path)
	if tex == null:
		return
	assert_eq(tex.resource_path, path)
	assert_not_null(tex.atlas, path)
	if tex.atlas != null:
		assert_eq(tex.atlas.resource_path, ROOT + sheet, path)
		assert_eq(ResourceLoader.get_resource_uid(ROOT + sheet), ResourceUID.text_to_id(uid), path)
		assert_true(tex.region.has_area() and Rect2(Vector2.ZERO, tex.atlas.get_size()).encloses(tex.region), path)


func test_swap_prop_variant_and_restore_packed_texture_on_same_layer() -> void:
	var layer := track_node(MapPropLayer.new()) as MapPropLayer
	var original := layer.visuals
	var trial := original.duplicate(true) as MapVisuals
	var first := original.prop_path(&"high_mountain", 0)
	var other := original.prop_path(&"forest", 0)
	trial.props[&"high_mountain"].files[0] = other
	assert_eq(original.prop_path(&"high_mountain", 0), first)
	assert_eq(trial.prop_path(&"mountain_range", 0), first)
	assert_eq(trial.prop_path(&"high_mountain", 1), original.prop_path(&"high_mountain", 1))
	var entries: Array[Dictionary] = [{"kind": &"high_mountain", "pos": Vector2.ZERO}]
	for art: MapVisuals in [original, trial, original]:
		layer.visuals = art
		layer.rebuild(entries)
		assert_eq(layer.get_prop_count(), 1)
		if layer.get_child_count() != 1:
			return
		var sprite := layer.get_child(0) as Sprite2D
		var atlas := sprite.texture as AtlasTexture
		var expected := other if art == trial else first
		assert_eq(atlas.region, layer._packed_entries[expected].pixel_rect)
		assert_eq(atlas.region.size, MapVisuals.texture(expected).get_size())
		assert_eq(sprite.position, Vector2(0, 30))
		assert_eq(sprite.scale, Vector2.ONE)


func test_swap_city_does_not_change_card_fort_or_broken_state() -> void:
	var scene := load("res://game/battle/map/battle_map.tscn") as PackedScene
	var view := track_node(scene.instantiate()) as BattleMapView
	var original := view.visuals
	var trial := original.duplicate(true) as MapVisuals
	var card := ContentIcons.defaults().facility(&"City")
	var city: String = original.facilities[&"City"].path
	var fort: String = original.facilities[&"Fort"].path
	trial.facilities[&"City"].path = fort
	for art: MapVisuals in [trial, original]:
		view.visuals = art
		view._spawn_facility_sprite(&"City", Vector2(100, 80), true)
		var sprite := view.building_layer.get_child(-1) as Sprite2D
		assert_eq(sprite.texture.resource_path, fort if art == trial else city)
		assert_eq(sprite.position, Vector2(100, 76))
		assert_eq(sprite.scale, Vector2(0.96, 0.96))
		assert_eq(sprite.modulate, Color(0.55, 0.5, 0.48))
		assert_eq(art.facilities[&"Fort"].path, fort)
		assert_eq(ContentIcons.defaults().facility(&"City"), card)


func test_missing_or_wrong_type_never_becomes_a_prop() -> void:
	var trial := MapVisuals.new()
	trial.props[&"forest"] = {"files": []}
	assert_eq(trial.prop_path(&"forest", -1), "")
	assert_eq(trial.prop_path(&"unknown", 0), "")
	assert_null(MapVisuals.texture(""))
	assert_null(MapVisuals.texture("res://missing_prop.tres"))
	assert_null(MapVisuals.texture(ROOT + "audio/sfx_horn.wav"))
