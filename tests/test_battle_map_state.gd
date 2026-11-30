extends GdTestCase
## Unit tests for BattleMapState: Stage 10101 loading, terrain/fond costs, facilities, FogDisk, no physical LOS block.


func _make_presence(
		id: int,
		faction: int,
		odd_r: Vector2i,
		troop: TroopDef,
		gen_fond: int = -1,
		invisible: bool = false
) -> BattleMapState.MapUnitPresence:
	var p := BattleMapState.MapUnitPresence.new()
	p.unit_id = id
	p.faction_id = faction
	p.hex = HexMath.odd_r_to_axial(odd_r)
	p.troop_def = troop
	p.general_fond_terrain = gen_fond
	p.is_invisible = invisible
	return p


func test_init_from_stage_10101_and_facilities() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	if reg == null:
		return
	var stage: StageDef = reg.get_stage(10101)
	assert_not_null(stage)
	if stage == null:
		return

	var map := BattleMapState.new()
	map.init_from_stage(stage, reg)
	assert_gt(map.width, 0)
	assert_gt(map.height, 0)
	assert_true(map.enable_fog)
	assert_eq(map.get_all_hexes().size(), map.width * map.height)

	var fort: BattleMapState.FacilityInstance = map.get_facility_by_id(&"fort_binh_le")
	assert_not_null(fort)
	if fort != null:
		assert_eq(fort.owner_faction_id, 1)
		assert_eq(fort.building_hp, 220)
		assert_true(fort.has_active_wall())
		fort.apply_building_damage(250)
		assert_eq(fort.building_hp, 0)
		assert_false(fort.has_active_wall())
		assert_eq(fort.recover_building_hp(), 20)
		assert_true(fort.has_active_wall())
		assert_true(map.capture_facility(fort.hex, 2))
		assert_eq(fort.owner_faction_id, 2)

	assert_ge(float(map.get_named_area(&"area_rung_binh_le").size()), 4.0)


func test_nine_terrains_and_fond_terrain_move_cost() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var infantry: TroopDef = reg.get_troop(40101) # fond FOREST(1)
	var cavalry: TroopDef = reg.get_troop(40903)  # fond PLAINS(0)
	var naval: TroopDef = reg.get_troop(40201)    # fond DEEP_WATER(5)

	var map := BattleMapState.new()
	map.init_empty(6, 6, BattleMapState.TerrainType.PLAINS, false)
	var u_inf := _make_presence(1, 1, Vector2i(0, 0), infantry)
	var u_cav := _make_presence(2, 1, Vector2i(1, 0), cavalry)
	var u_nav := _make_presence(3, 1, Vector2i(2, 0), naval)

	var h_forest: Vector2i = HexMath.odd_r_to_axial(Vector2i(1, 1))
	var h_water: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 1))
	var h_stakes: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 1))
	var h_road: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 1))
	var h_high_mtn: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 1))
	map.set_terrain(h_forest, BattleMapState.TerrainType.FOREST)
	map.set_terrain(h_water, BattleMapState.TerrainType.DEEP_WATER)
	map.set_terrain(h_stakes, BattleMapState.TerrainType.STAKED_WATER)
	map.set_terrain(h_road, BattleMapState.TerrainType.ROAD_PORT)
	map.set_terrain(h_high_mtn, BattleMapState.TerrainType.HIGH_MOUNTAIN)

	# Infantry fond=FOREST reduces FOREST cost 3 -> 2; ROAD_PORT stays min 1 even if fond
	assert_eq(map.get_terrain_move_cost(h_forest, u_inf), 2, "Infantry fond forest 3->2")
	assert_eq(map.get_terrain_move_cost(h_road, u_inf), 1, "Road port floor 1")
	assert_eq(map.get_terrain_move_cost(h_water, u_inf), BattleMapState.IMPASSABLE)
	assert_eq(map.get_terrain_move_cost(h_high_mtn, u_inf), BattleMapState.IMPASSABLE, "Infantry cannot enter HIGH_MOUNTAIN")
	assert_eq(map.get_terrain_move_cost(h_high_mtn, u_cav), BattleMapState.IMPASSABLE, "Cavalry cannot enter HIGH_MOUNTAIN")
	assert_eq(map.get_terrain_move_cost(h_high_mtn, u_nav), BattleMapState.IMPASSABLE, "Naval cannot enter HIGH_MOUNTAIN")
	var u_mtn_fond := _make_presence(4, 1, Vector2i(0, 0), infantry, BattleMapState.TerrainType.HIGH_MOUNTAIN)
	assert_eq(map.get_terrain_move_cost(h_high_mtn, u_mtn_fond), BattleMapState.IMPASSABLE, "fond_terrain never bypasses HIGH_MOUNTAIN")
	assert_eq(map.get_terrain_move_cost(h_forest, u_cav), 4)
	assert_eq(map.get_terrain_move_cost(h_water, u_nav), 1, "Naval fond DEEP_WATER 2->1")
	assert_eq(map.get_terrain_move_cost(h_stakes, u_nav, [1]), 2, "Friendly stakes 2 MP")
	assert_eq(map.get_terrain_move_cost(h_stakes, u_nav, []), 4, "Enemy stakes 4 MP")

	assert_eq(BattleMapState.get_terrain_reduction_pct(BattleMapState.TerrainType.FORT), 25)
	assert_eq(BattleMapState.get_terrain_reduction_pct(BattleMapState.TerrainType.SWAMP), -10)


func test_fog_disk_hills_stealth_and_no_physical_los_block() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var archer: TroopDef = reg.get_troop(40102)   # vis=2, range 2..2
	var infantry: TroopDef = reg.get_troop(40101) # vis=2

	var map := BattleMapState.new()
	map.init_empty(10, 8, BattleMapState.TerrainType.PLAINS, true)
	var h_hill: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 3))
	var h_mid_forest: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 3))
	var h_target_forest: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 3))
	map.set_terrain(h_hill, BattleMapState.TerrainType.HILLS)
	map.set_terrain(h_mid_forest, BattleMapState.TerrainType.FOREST)
	map.set_terrain(h_target_forest, BattleMapState.TerrainType.FOREST)

	var p_archer := _make_presence(10, 1, Vector2i(2, 3), archer)
	var e_plain := _make_presence(20, 2, Vector2i(4, 2), infantry, -1, false)
	var e_stealth := _make_presence(21, 2, Vector2i(4, 3), infantry, -1, true)
	var e_far := _make_presence(22, 2, Vector2i(8, 3), infantry, -1, false)
	map.register_unit(p_archer)
	map.register_unit(e_plain)
	map.register_unit(e_stealth)
	map.register_unit(e_far)

	map.recompute_fog(1)
	assert_eq(map.compute_unit_vision_range(p_archer), 3, "HILLS grants +1 vision")
	assert_eq(map.get_fog_state(1, HexMath.odd_r_to_axial(Vector2i(5, 3))), BattleMapState.FogState.VISIBLE)
	assert_eq(map.get_fog_state(1, e_far.hex), BattleMapState.FogState.UNEXPLORED)

	# Stealth unit in FOREST inside VISIBLE radius remains hidden until dist==1
	assert_false(map.is_unit_visible_to(e_stealth, 1), "Stealth enemy in forest hidden at dist 2")
	assert_true(map.is_unit_visible_to(e_plain, 1), "Non-stealth enemy visible in disk")
	assert_false(map.is_unit_visible_to(e_far, 1), "Enemy beyond fog hidden")

	# No physical LOS block over intervening FOREST/HILLS
	e_plain.hex = HexMath.odd_r_to_axial(Vector2i(4, 3)) # move visible target behind mid_forest
	map.set_terrain(e_plain.hex, BattleMapState.TerrainType.PLAINS)
	assert_true(map.can_target_in_range(p_archer, e_plain), "Ranged shot allowed across FOREST (no LOS block)")

	# Shrouded after moving away
	var h_old_vis: Vector2i = HexMath.odd_r_to_axial(Vector2i(0, 3))
	assert_eq(map.get_fog_state(1, h_old_vis), BattleMapState.FogState.VISIBLE)
	map.move_unit(10, HexMath.odd_r_to_axial(Vector2i(6, 3)))
	map.recompute_fog(1)
	assert_eq(map.get_fog_state(1, h_old_vis), BattleMapState.FogState.SHROUDED)
