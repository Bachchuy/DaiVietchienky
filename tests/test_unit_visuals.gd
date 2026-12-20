extends GdTestCase


func test_missing_naval_profile_uses_token_instead_of_default_infantry() -> void:
	var reg := load("res://data/registry.tres") as DataRegistry
	var ship := reg.get_troop(40202)
	var trial := UnitVisuals.defaults().duplicate(true) as UnitVisuals
	assert_not_null(trial.default_profile)
	for index in range(trial.profiles.size()):
		if trial.profiles[index].troop_id == ship.troop_id:
			trial.profiles.remove_at(index)
			break
	assert_null(trial.profile_for(ship))
	var scene := load("res://game/battle/units/unit_view.tscn") as PackedScene
	var view := scene.instantiate() as UnitView
	view.visuals = trial
	track_node(view)
	var unit := BattleUnit.new()
	unit.setup(103, 1, ship, Vector2i.ZERO, 3, null, reg.unit_level_table)
	view.sync_from_unit(unit)
	assert_null(view.sprite.sprite_frames)
	assert_null(trial.thumbnail_for(ship))
	assert_true(view.strategic_token.visible)
	assert_false(view.visual_pivot.visible)
	assert_not_null(UnitVisuals.defaults().profile_for(ship))


func test_missing_profile_clears_stale_body_and_still_allows_transport() -> void:
	var reg := load("res://data/registry.tres") as DataRegistry
	var crossbow := reg.get_troop(40102)
	var spear := reg.get_troop(40101)
	var full := UnitVisuals.defaults()
	var partial := UnitVisuals.new()
	partial.profiles.append(full.profile_for(crossbow))
	partial.embark_frames_path = full.embark_frames_path
	partial.common_animations_path = full.common_animations_path
	if expects_dev_pack():
		assert_not_null(partial.frames_for(crossbow))
		assert_not_null(partial.thumbnail_for(crossbow))
	else:
		assert_null(partial.frames_for(crossbow))
		assert_null(partial.thumbnail_for(crossbow))
	assert_eq(partial.attack_for(crossbow), full.attack_for(crossbow))
	assert_eq(partial.move_for(crossbow), full.move_for(crossbow))
	assert_null(partial.thumbnail_for(spear))
	assert_null(partial.attack_for(spear))
	assert_null(partial.move_for(spear))
	assert_null(partial.attack_for(null))
	assert_null(partial.move_for(null))

	var scene := load("res://game/battle/units/unit_view.tscn") as PackedScene
	var view := scene.instantiate() as UnitView
	view.visuals = partial
	track_node(view)
	var unit := BattleUnit.new()
	unit.setup(103, 1, crossbow, Vector2i.ZERO, 3, null, reg.unit_level_table)
	view.sync_from_unit(unit)
	assert_eq(view.sprite.sprite_frames, full.frames_for(crossbow))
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
	var boat := view.sprite.sprite_frames
	if expects_dev_pack():
		assert_not_null(boat, "Missing embark frames")
		if boat != null:
			assert_eq(boat.resource_path, full.embark_frames_path)
		assert_false(view.strategic_token.visible)
	else:
		assert_null(boat)
		assert_true(view.strategic_token.visible)
	unit.is_embarked = false
	view.sync_from_unit(unit)
	assert_true(view.strategic_token.visible)


func test_unit_profile_swap_is_local_to_one_troop_and_one_catalog() -> void:
	var reg := load("res://data/registry.tres") as DataRegistry
	var spear := reg.get_troop(40101)
	var neighbor := reg.get_troop(40102)
	var full := UnitVisuals.defaults()
	var original := full.profile_for(neighbor)
	var media := UnitVisualProfile.new()
	media.troop_id = spear.troop_id
	media.frames_path = original.frames_path
	media.attack_path = original.attack_path
	media.move_path = original.move_path
	var trial := UnitVisuals.new()
	trial.profiles.append(media)
	trial.profiles.append(original)
	assert_eq(trial.profile_for(spear), media)
	assert_ne(media.frames_path, full.profile_for(spear).frames_path)
	assert_eq(trial.frames_for(spear), full.frames_for(neighbor))
	assert_eq(trial.attack_for(spear), full.attack_for(neighbor))
	assert_eq(trial.move_for(spear), full.move_for(neighbor))
	assert_eq(trial.thumbnail_for(spear), trial.thumbnail_for(neighbor))
	assert_eq(trial.profile_for(neighbor), original)
	assert_eq(trial.frames_for(neighbor), full.frames_for(neighbor))
	assert_null(spear.sprite_frames)
	if expects_dev_pack():
		assert_ne(full.frames_for(spear), full.frames_for(neighbor))
	else:
		assert_null(full.frames_for(spear))
		assert_null(full.frames_for(neighbor))
	# Without a transport binding, keep the troop's own sprite.
	assert_eq(trial.frames_for(spear, true), full.frames_for(neighbor))
