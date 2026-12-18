extends GdTestCase


func test_legacy_troop_keeps_its_media_and_missing_profile_clears_stale_body() -> void:
	var reg := load("res://data/registry.tres") as DataRegistry
	var legacy := reg.get_troop(40102)
	var spear := reg.get_troop(40101)
	var empty := UnitVisuals.new()
	assert_eq(empty.frames_for(legacy), legacy.sprite_frames)
	assert_eq(empty.attack_for(legacy), legacy.attack_sound)
	assert_eq(empty.move_for(legacy), legacy.move_sound)
	assert_not_null(empty.thumbnail_for(legacy))
	assert_null(empty.thumbnail_for(spear))

	var scene := load("res://game/battle/units/unit_view.tscn") as PackedScene
	var view := track_node(scene.instantiate()) as UnitView
	view.visuals = empty
	var unit := BattleUnit.new()
	unit.setup(103, 1, legacy, Vector2i.ZERO, 3, null, reg.unit_level_table)
	view.sync_from_unit(unit)
	assert_eq(view.sprite.sprite_frames, legacy.sprite_frames)
	unit.setup(103, 1, spear, Vector2i.ZERO, 3, null, reg.unit_level_table)
	view.sync_from_unit(unit)
	assert_null(view.sprite.sprite_frames)
	assert_false(view.visual_pivot.visible)
	assert_true(view.strategic_token.visible)
	assert_false(view.is_strategic_mode)
	assert_true(view.level_badge.visible)
	view.set_strategic_mode(true)
	view.set_strategic_mode(false)
	assert_true(view.strategic_token.visible)
	unit.is_embarked = true
	view.sync_from_unit(unit)
	assert_eq(view.sprite.sprite_frames.resource_path, UnitView.EMBARK_BOAT_FRAMES_PATH)
	assert_false(view.strategic_token.visible)
	unit.is_embarked = false
	view.sync_from_unit(unit)
	assert_true(view.strategic_token.visible)


func test_unit_profile_swap_is_local_to_one_troop_and_one_catalog() -> void:
	var reg := load("res://data/registry.tres") as DataRegistry
	var spear := reg.get_troop(40101)
	var neighbor := reg.get_troop(40102)
	var media := UnitVisualProfile.new()
	media.troop_id = spear.troop_id
	media.frames_path = neighbor.sprite_frames.resource_path
	media.attack_path = neighbor.attack_sound.resource_path
	media.move_path = neighbor.move_sound.resource_path
	var trial := UnitVisuals.new()
	trial.profiles.append(media)
	assert_eq(trial.frames_for(spear), neighbor.sprite_frames)
	assert_eq(trial.attack_for(spear), neighbor.attack_sound)
	assert_eq(trial.move_for(spear), neighbor.move_sound)
	assert_eq(trial.thumbnail_for(spear), trial.thumbnail_for(neighbor))
	assert_null(trial.profile_for(neighbor))
	assert_eq(trial.frames_for(neighbor), neighbor.sprite_frames)
	assert_null(spear.sprite_frames)
	assert_ne(UnitVisuals.defaults().frames_for(spear), neighbor.sprite_frames)
