extends GdTestCase
## Unit tests for UnitView, FactionTint.gdshader, SpriteFrames/AnimationPlayer, Stack HP, and BattleUnitLayer.

const MAP_SCENE_PATH := "res://game/battle/map/battle_map.tscn"
const UNIT_VIEW_PATH := "res://game/battle/units/unit_view.tscn"
const FACTION_SHADER_PATH := "res://assets_clean/shaders/faction_tint.gdshader"


func after_each() -> void:
	cleanup_tracked_nodes()


func test_unit_view_shader_stacks_badges_and_strategic_token() -> void:
	var shader_res: Shader = ResourceLoader.load(FACTION_SHADER_PATH) as Shader
	assert_not_null(shader_res, "faction_tint.gdshader must load cleanly")

	var packed: PackedScene = ResourceLoader.load(UNIT_VIEW_PATH) as PackedScene
	assert_not_null(packed, "unit_view.tscn must load")
	var uv: UnitView = packed.instantiate() as UnitView
	assert_not_null(uv)
	track_node(uv)
	await pump_frames(1)

	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctx := BattleContext.new()
	ctx.init_from_stage(stage, reg, 1258)

	var u101: BattleUnit = ctx.get_unit(101)
	u101.combat_state.shift_morale(1) # HIGH
	u101.apply_damage(180)            # 3 stacks -> 2 stacks
	uv.sync_from_unit(u101, 1, Vector2(120.0, 240.0))

	assert_eq(uv.bound_unit_id, 101)
	assert_eq(uv.position, Vector2(120.0, 240.0))
	assert_not_null(uv.sprite.sprite_frames, "AnimatedSprite2D must load SpriteFrames")
	assert_true(uv.anim_player.has_animation_library(&"common"), "AnimationPlayer must load unit_common_anims")
	assert_true(uv.sprite.material is ShaderMaterial, "Unit sprite must use ShaderMaterial(faction_tint)")

	var mat: ShaderMaterial = uv.sprite.material as ShaderMaterial
	var p_col: Color = mat.get_shader_parameter("faction_color") as Color
	assert_approx(p_col.r, UnitView.get_faction_color(1, 1).r, 0.02, "Player faction tint must apply")
	assert_eq(mat.get_shader_parameter("acted_dim"), 0.0)
	assert_eq(uv.get_active_stack_segment_count(), 2, "Segmented HP bar must reflect 2 surviving stacks")
	assert_true(uv.level_badge.text.begins_with("*Lv"), "General unit must show star prefix and Lv")
	assert_true(uv.morale_icon.visible, "HIGH morale must show status icon")

	# Play common AnimationPlayer animation without error
	uv.play_unit_anim(&"attack")
	assert_true(uv.anim_player.is_playing(), "play_unit_anim(&'attack') must trigger common/attack_lunge")

	# Enemy unit + acted_dim + CHAOS badge
	var u201: BattleUnit = ctx.get_unit(201)
	u201.has_acted = true
	u201.combat_state.apply_chaos(1)
	uv.sync_from_unit(u201, 1)
	var e_col: Color = mat.get_shader_parameter("faction_color") as Color
	assert_approx(e_col.b, UnitView.get_faction_color(2, 1).b, 0.02, "Enemy faction tint must differ from player")
	assert_eq(mat.get_shader_parameter("acted_dim"), 1.0, "has_acted must enable acted_dim shader uniform")
	assert_true(uv.status_tag.text.contains("LOAN"), "CHAOS status tag must display")

	# StrategicZoom (<0.65) hides model and shows StrategicToken
	uv.set_strategic_mode(true)
	assert_false(uv.visual_pivot.visible)
	assert_true(uv.strategic_token.visible)


func test_unit_layer_syncs_with_battle_map_and_hides_fogged_enemies() -> void:
	var map_packed: PackedScene = ResourceLoader.load(MAP_SCENE_PATH) as PackedScene
	var map_view: BattleMapView = map_packed.instantiate() as BattleMapView
	track_node(map_view)

	var unit_layer := BattleUnitLayer.new()
	map_view.add_child(unit_layer)
	await pump_frames(1)

	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var stage: StageDef = reg.get_stage(10101)
	var ctx := BattleContext.new()
	ctx.init_from_stage(stage, reg, 1258)

	map_view.bind_battle_map(ctx.map_state, stage)
	unit_layer.sync_all_units(ctx, map_view, 1)

	# Player units 101..105 visible; enemy 207 at (10,5) is hidden by FogDisk at round 1
	var v101: UnitView = unit_layer.get_unit_view(101)
	var v207: UnitView = unit_layer.get_unit_view(207)
	assert_not_null(v101)
	assert_not_null(v207)
	assert_true(v101.visible, "Player unit 101 must be visible")
	assert_false(v207.visible, "Fogged enemy unit 207 must remain hidden in BattleUnitLayer")

	unit_layer.set_strategic_zoom(true)
	assert_true(v101.strategic_token.visible)
	assert_false(v101.visual_pivot.visible)
