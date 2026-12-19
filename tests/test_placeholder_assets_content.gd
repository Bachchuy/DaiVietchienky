extends GdTestCase
## Check the complete dev pack independently from registry and save compatibility.

const ROOT := "res://assets_placeholder/gc_rome/"
const CAPITAL := "res://assets_clean/daiviet/props/dv_hue_citadel.png"
const FACILITY_ICONS := {
	&"Academy": ["facility_academy", Rect2(424, 290, 79, 60)],
	&"Camp": ["camp_east_asian", Rect2(4, 147, 169, 139)],
	&"City": ["city_tier_1", Rect2(4, 4, 168, 139)],
	&"Dock": ["dock_ship_1", Rect2(691, 147, 109, 64)],
	&"Farm": ["facility_farm", Rect2(4, 290, 218, 154)],
	&"Fort": ["fort_tier_1", Rect2(307, 147, 124, 59)],
	&"Granary": ["facility_farm", Rect2(4, 290, 218, 154)],
	&"Market": ["facility_market", Rect2(226, 290, 82, 53)],
	&"Mine": ["facility_mine", Rect2(312, 290, 108, 94)],
	&"Temple": ["facility_academy", Rect2(424, 290, 79, 60)],
}


func test_facility_and_tactic_media_match_original_bindings() -> void:
	var icons := ContentIcons.defaults()
	var reg := load("res://data/registry.tres") as DataRegistry
	assert_not_null(icons)
	assert_not_null(reg)
	if icons == null or reg == null:
		return
	assert_eq(icons.facilities.size(), reg.facilities.size())
	assert_eq(icons.tactics.size(), reg.tactics.size())
	assert_eq(icons.facilities.get(&"Capital"), CAPITAL)
	_check_resource(icons.facility(&"Capital"), CAPITAL, "Capital", "uid://dnsgi3ax3ovme")
	for key: StringName in FACILITY_ICONS:
		var expected: Array = FACILITY_ICONS[key]
		var path := ROOT + "facilities/%s.tres" % expected[0]
		assert_eq(icons.facilities.get(key), path, key)
		var icon := icons.facility(key) as AtlasTexture
		_check_resource(icon, path, key)
		if icon != null:
			assert_eq(icon.region, expected[1], key)
			_check_resource(icon.atlas, ROOT + "facilities/facilities_atlas.webp", key, "uid://clptghvhkm7y2")
	var card := icons.tactic(10001) as AtlasTexture
	assert_eq(icons.tactics.get(10001), ROOT + "ui/tactic_01.tres")
	_check_resource(card, ROOT + "ui/tactic_01.tres", "10001")
	if card != null:
		assert_eq(card.region, Rect2(1, 1, 188, 264))
		_check_resource(card.atlas, ROOT + "ui/tactic_cards_atlas.webp", "10001", "uid://skfuhhci8x3c")
	var audio := track_node(BattleAudioManager.new(), false) as BattleAudioManager
	assert_eq(audio.tactic_sounds.size(), reg.tactics.size())
	assert_eq(audio.tactic_sounds.get(10001), ROOT + "audio/sfx_horn.wav")
	_check_resource(audio.tactic_sound(10001), ROOT + "audio/sfx_horn.wav", "10001", "uid://d1vpt8qvlelpl")


func _check_resource(res: Resource, path: String, key: String, uid: String = "") -> void:
	assert_not_null(res, "%s missing %s" % [key, path])
	if res != null:
		assert_eq(res.resource_path, path, key)
		assert_true(AssetIpAuditor._exists_case_sensitive(path), path)
		if not uid.is_empty():
			assert_eq(ResourceLoader.get_resource_uid(path), ResourceUID.text_to_id(uid), key)


func test_swap_and_missing_media_are_local_to_their_keys() -> void:
	var original := ContentIcons.defaults()
	var trial := ContentIcons.new()
	trial.facilities = original.facilities.duplicate()
	trial.tactics = original.tactics.duplicate()
	trial.facilities[&"Farm"] = original.facilities[&"City"]
	assert_eq(trial.facility(&"Farm"), original.facility(&"City"))
	assert_eq(trial.facility(&"Granary"), original.facility(&"Farm"))
	assert_ne(trial.facility(&"Farm"), original.facility(&"Farm"))
	trial.facilities[&"Farm"] = original.facilities[&"Farm"]
	assert_eq(trial.facility(&"Farm"), original.facility(&"Farm"))
	trial.tactics[10001] = original.facilities[&"Fort"]
	assert_eq(trial.tactic(10001), original.facility(&"Fort"))
	assert_ne(trial.tactic(10001), original.tactic(10001))
	trial.tactics[10001] = "res://missing_card.tres"
	assert_null(trial.tactic(10001))
	assert_not_null(original.tactic(10001))
	assert_null(trial.facility(&"Unknown"))
	assert_null(trial.tactic(-1))
	var audio := track_node(BattleAudioManager.new(), false) as BattleAudioManager
	var horn := audio.tactic_sound(10001)
	audio.tactic_sounds[10001] = BattleAudioManager.SFX_OCCUPY_PATH
	assert_eq(audio.tactic_sound(10001), audio._resolve_sfx_stream(&"occupy"))
	assert_eq(audio._resolve_sfx_stream(&"cast_skill"), horn)
	assert_null(audio.tactic_sound(-1))


func test_map_camp_appearance_still_depends_on_ownership() -> void:
	var map := BattleMapState.new()
	map.init_empty(7, 7, BattleMapState.TerrainType.PLAINS, false)
	var camp := BattleMapState.FacilityInstance.new()
	camp.facility_instance_id = &"camp"
	camp.facility_type = &"Camp"
	camp.hex = HexMath.odd_r_to_axial(Vector2i(3, 3))
	camp.owner_faction_id = 1
	camp.max_hp = 150
	camp.building_hp = 75
	map.add_facility(camp)
	var scene := load("res://game/battle/map/battle_map.tscn") as PackedScene
	var view := track_node(scene.instantiate()) as BattleMapView
	view.bind_battle_map(map)
	var icon := ContentIcons.defaults().facility(&"Camp")
	for owner: int in [1, 2, 1]:
		camp.owner_faction_id = owner
		view.refresh_facilities(map)
		await pump_frames(2)
		assert_eq(view.building_layer.get_child_count(), 1)
		if view.building_layer.get_child_count() != 1:
			continue
		var sprite := view.building_layer.get_child(0) as Sprite2D
		var slug := "camp_east_asian" if owner == 1 else "camp_nomad"
		assert_eq(sprite.texture.resource_path, ROOT + "facilities/%s.tres" % slug)
		assert_eq(ContentIcons.defaults().facility(&"Camp"), icon)
		assert_eq(camp.owner_faction_id, owner)
		assert_eq(camp.building_hp, 75)
