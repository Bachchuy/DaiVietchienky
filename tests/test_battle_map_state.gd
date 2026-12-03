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


func test_capital_7_hex_footprint_combat_and_capture() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var cap_def: FacilityDef = reg.get_facility(&"Capital")
	assert_not_null(cap_def)

	var ctx := BattleContext.new()
	ctx.registry = reg
	ctx.turn_order = [1, 2]
	ctx.factions = {1: {"display_name": "Đại Việt"}, 2: {"display_name": "Địch"}}
	ctx.map_state.init_empty(9, 9, BattleMapState.TerrainType.PLAINS, false)

	var center: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 4))
	var fac := BattleMapState.FacilityInstance.new()
	fac.facility_instance_id = &"thang_long"
	fac.facility_type = &"Capital"
	fac.display_name = "Thành Thăng Long"
	fac.owner_faction_id = 2
	fac.hex = center
	fac.footprint_radius = cap_def.hex_footprint_radius
	fac.max_hp = cap_def.max_hp
	fac.building_hp = cap_def.max_hp
	fac.defense = cap_def.defense
	fac.facility_red_pct = cap_def.facility_red_pct
	fac.is_military = true
	ctx.map_state.add_facility(fac)

	assert_eq(ctx.map_state.get_all_facilities().size(), 1, "7-hex Capital must appear once in get_all_facilities()")
	var footprint: Array[Vector2i] = fac.get_footprint_hexes()
	assert_eq(footprint.size(), 7, "Capital footprint must cover 7 hexes")
	for fh: Vector2i in footprint:
		assert_eq(ctx.map_state.get_facility_at(fh), fac, "Every footprint hex maps to the shared Capital")

	# Spawn attacker outside the 7-hex ring, adjacent to an outer hex
	var outer_hex: Vector2i = center + Vector2i(-1, 0)
	var atk_start: Vector2i = outer_hex + Vector2i(-1, 0)
	var u := BattleUnit.new()
	u.setup(101, 1, reg.get_troop(40101), atk_start, 3, null, reg.unit_level_table)
	ctx.register_unit(u)

	# Attacking empty outer hex damages shared Capital building_hp
	var atk_outer := BattleCommands.AttackCommand.new(1, 101, outer_hex, {"forced_atk_roll": 35, "forced_crit": false})
	var res_atk: Dictionary = atk_outer.execute(ctx)
	assert_true(bool(res_atk.get("ok", false)), "Must allow attacking empty outer hex of hostile Capital")
	assert_gt(int(res_atk.get("building_damage", 0)), 0, "Attacking outer hex damages shared Capital HP")
	assert_lt(fac.building_hp, fac.max_hp)

	# Next turn: march onto outer hex -> does NOT capture the Capital
	u.begin_turn(reg.morale_table)
	var march_outer := BattleCommands.MarchCommand.new(1, 101, outer_hex)
	var res_m1: Dictionary = march_outer.execute(ctx)
	assert_true(bool(res_m1.get("ok", false)))
	assert_false(bool(res_m1.get("captured_facility", false)), "Stepping on outer hex must NOT capture Capital")
	assert_eq(fac.owner_faction_id, 2, "Capital remains enemy-owned after outer hex step")

	# Friendly defender counter-case: attacking an enemy standing on YOUR outer hex must NOT damage your own wall
	fac.owner_faction_id = 1
	var hp_before_friendly_defense: int = fac.building_hp
	u.faction_id = 2
	ctx.sync_unit_presence(u) # enemy invader standing on faction 1's outer hex
	var home_guard := BattleUnit.new()
	home_guard.setup(102, 1, reg.get_troop(40101), center, 3, null, reg.unit_level_table)
	ctx.register_unit(home_guard)
	var clear_invader := BattleCommands.AttackCommand.new(1, 102, outer_hex, {"forced_atk_roll": 35, "forced_crit": false})
	var res_clear: Dictionary = clear_invader.execute(ctx)
	assert_true(bool(res_clear.get("ok", false)))
	assert_eq(int(res_clear.get("building_damage", 0)), 0, "Attacking invader on own outer hex must not damage own wall")
	assert_eq(fac.building_hp, hp_before_friendly_defense)

	# Restoring hostile Capital & marching onto CENTER hex captures the entire 7-hex Capital
	ctx.map_state.remove_unit(102)
	u.faction_id = 1
	ctx.sync_unit_presence(u)
	fac.owner_faction_id = 2
	u.begin_turn(reg.morale_table)
	var march_center := BattleCommands.MarchCommand.new(1, 101, center)
	var res_m2: Dictionary = march_center.execute(ctx)
	assert_true(bool(res_m2.get("ok", false)))
	assert_true(bool(res_m2.get("captured_facility", false)), "Stepping on center hex must capture Capital")
	assert_eq(fac.owner_faction_id, 1)
	assert_eq(ctx.map_state.get_facility_at(outer_hex).owner_faction_id, 1, "All 7 hexes share captured ownership")
