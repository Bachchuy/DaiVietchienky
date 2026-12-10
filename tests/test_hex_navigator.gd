extends GdTestCase
## Unit tests for HexGridNavigator: AStar2D strategic paths, ZoC, Withdrawal, devoid_zoc, CoC, and ambush stop.


func _make_unit(id: int, faction: int, odd_r: Vector2i, troop: TroopDef, invisible: bool = false) -> BattleMapState.MapUnitPresence:
	var u := BattleMapState.MapUnitPresence.new()
	u.unit_id = id
	u.faction_id = faction
	u.hex = HexMath.odd_r_to_axial(odd_r)
	u.troop_def = troop
	u.is_invisible = invisible
	return u


func test_zoc_pins_movement_and_start_in_zoc_withdrawal() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var cav: TroopDef = reg.get_troop(40903)   # mp=9, ignore_zoc=false
	var ambush: TroopDef = reg.get_troop(40502) # ignore_zoc=true

	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)
	var u_player := _make_unit(1, 1, Vector2i(3, 2), cav)
	var u_enemy := _make_unit(2, 2, Vector2i(4, 2), cav)
	map.register_unit(u_player)
	map.register_unit(u_enemy)

	var nav := HexGridNavigator.new()
	nav.sync_graph(map)

	# u_player starts adjacent to u_enemy (inside ZoC of (4,2)) with 3 MP (cav on fond PLAINS = 1 MP/hex):
	# Stepping to (2,2) leaves all ZoCs -> allowed at normal cost 1, can continue to (0,2)!
	# Stepping to (3,3) stays in ZoC of (4,2) -> pinned immediately (stopped_by_zoc = true).
	var reach: Dictionary = nav.compute_reachable_hexes(map, u_player, 3)
	var costs: Dictionary = reach["costs"] as Dictionary
	var stopped: Dictionary = reach["stopped_by_zoc"] as Dictionary
	var h_escape: Vector2i = HexMath.odd_r_to_axial(Vector2i(0, 2))
	var h_slide_zoc: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 3))
	assert_true(costs.has(h_escape), "Start-in-ZoC Withdrawal reaches (0,2) via non-ZoC hexes")
	assert_true(bool(stopped.get(h_slide_zoc, false)), "Sliding into another ZoC hex must pin unit")
	assert_false(costs.has(HexMath.odd_r_to_axial(Vector2i(4, 3))), "Cannot continue past pinned ZoC hex")

	# Unit with ignore_zoc bypasses pinning
	var u_ign := _make_unit(3, 1, Vector2i(3, 3), ambush)
	map.register_unit(u_ign)
	var reach_ign: Dictionary = nav.compute_reachable_hexes(map, u_ign, 6)
	assert_true((reach_ign["costs"] as Dictionary).has(HexMath.odd_r_to_axial(Vector2i(5, 2))))


func test_devoid_zoc_neutralizes_enemy_zoc_for_allies() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var cav: TroopDef = reg.get_troop(40903)
	var elephant: TroopDef = reg.get_troop(40104) # devoid_zoc=true

	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)
	var u_player := _make_unit(1, 1, Vector2i(2, 2), cav)
	var u_elephant := _make_unit(2, 1, Vector2i(4, 3), elephant)
	var u_enemy := _make_unit(3, 2, Vector2i(4, 2), cav)
	map.register_unit(u_player)
	map.register_unit(u_elephant)
	map.register_unit(u_enemy)

	var nav := HexGridNavigator.new()
	nav.sync_graph(map)
	assert_true(nav.is_enemy_zoc_neutralized(map, u_enemy, 1), "Elephant devoid_zoc must neutralize enemy ZoC")
	var h_past: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 1))
	var reach: Dictionary = nav.compute_reachable_hexes(map, u_player, 8)
	assert_true((reach["costs"] as Dictionary).has(h_past), "Ally can march past enemy whose ZoC is neutralized")


func test_coc_doubles_cost_and_astar_strategic_detour() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var fort_def: FacilityDef = reg.get_facility(&"Fort")

	var map := BattleMapState.new()
	map.init_empty(7, 5, BattleMapState.TerrainType.PLAINS, false)
	var fort := BattleMapState.FacilityInstance.new()
	fort.facility_instance_id = &"f_coc"
	fort.facility_type = &"Fort"
	fort.owner_faction_id = 2
	fort.hex = HexMath.odd_r_to_axial(Vector2i(3, 2))
	fort.max_hp = fort_def.max_hp
	fort.building_hp = fort_def.max_hp
	fort.is_military = true
	map.add_facility(fort)

	# Block middle column with DEEP_WATER at (2,0), (2,1), (2,2), (2,3) to test AStar2D detour around (2,4)
	for r: int in range(4):
		map.set_terrain(HexMath.odd_r_to_axial(Vector2i(2, r)), BattleMapState.TerrainType.DEEP_WATER)

	var u_p := _make_unit(1, 1, Vector2i(1, 2), inf)
	map.register_unit(u_p)

	var nav := HexGridNavigator.new()
	nav.sync_graph(map)

	var h_coc: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 1))
	assert_true(nav.is_in_enemy_coc(map, h_coc, u_p), "Adjacent to enemy Fort must be in CoC")
	assert_eq(map.get_terrain_move_cost(h_coc, u_p), 2)

	var reach_under_coc: Dictionary = nav.compute_reachable_hexes(map, u_p, 4)
	# (2,4) is outside water; strategic AStar2D from (1,2) to (4,2) must go around water at row 4
	var path: Array[Vector2i] = nav.find_strategic_path(map, u_p, HexMath.odd_r_to_axial(Vector2i(4, 2)))
	assert_gt(float(path.size()), 3.0, "AStar2D must find valid detour path around water barrier")
	for step_hex: Vector2i in path:
		assert_ne(map.get_terrain(step_hex), BattleMapState.TerrainType.DEEP_WATER)

	# Verify CoC 2x step cost on direct step into (3,1) when at (3,0)
	map.move_unit(1, HexMath.odd_r_to_axial(Vector2i(3, 0)))
	var reach_coc_step: Dictionary = nav.compute_reachable_hexes(map, u_p, 3)
	assert_false((reach_coc_step["costs"] as Dictionary).has(h_coc), "Plains 2 * 2 CoC = 4 > 3 MP")
	var reach_coc_ok: Dictionary = nav.compute_reachable_hexes(map, u_p, 4)
	assert_eq(int((reach_coc_ok["costs"] as Dictionary).get(h_coc, -1)), 4, "Plains under CoC costs 4 MP")


func test_hidden_ambush_interception_stops_march_and_locks_undo() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var cav: TroopDef = reg.get_troop(40903)

	var map := BattleMapState.new()
	map.init_empty(8, 5, BattleMapState.TerrainType.PLAINS, true)
	# Funnel path through forest hex (4,2) with DEEP_WATER flanking column 4
	for r: int in [0, 1, 3, 4]:
		map.set_terrain(HexMath.odd_r_to_axial(Vector2i(4, r)), BattleMapState.TerrainType.DEEP_WATER)
	var h_forest: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 2))
	map.set_terrain(h_forest, BattleMapState.TerrainType.FOREST)

	var scout := _make_unit(1, 1, Vector2i(1, 2), cav)
	var ambusher := _make_unit(2, 2, Vector2i(4, 2), cav, true)
	map.register_unit(scout)
	map.register_unit(ambusher)
	map.recompute_fog(1)

	assert_false(map.is_unit_visible_to(ambusher, 1), "Ambusher starts hidden in fog/forest")

	var nav := HexGridNavigator.new()
	nav.sync_graph(map)
	var planned: Array[Vector2i] = nav.find_tactical_path(map, scout, HexMath.odd_r_to_axial(Vector2i(5, 2)), 9)
	assert_gt(float(planned.size()), 3.0, "Planner treats hidden enemy tile as passable")

	var res: Dictionary = nav.resolve_march_path(map, scout, planned, 9)
	assert_true(bool(res["ambushed"]), "Must trigger hidden ambush interception")
	assert_eq(int(res["ambusher_unit_id"]), 2)
	assert_eq(res["final_hex"], HexMath.odd_r_to_axial(Vector2i(3, 2)), "Must stop on hex before hidden enemy")
	assert_eq(int(res["remaining_mp"]), 0, "Ambush zeroes remaining MP")
	assert_true(bool(res["undo_locked"]), "Ambush locks 1-step Undo")

	map.move_unit(1, res["final_hex"] as Vector2i)
	map.recompute_fog(1)
	assert_true(map.is_unit_visible_to(ambusher, 1), "Ambusher is revealed after interception")


func test_high_mountain_ridge_forces_pass_detour_and_blocks_goal() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var map := BattleMapState.new()
	map.init_empty(7, 5, BattleMapState.TerrainType.PLAINS, false)
	for r: int in [0, 1, 3, 4]:
		map.set_terrain(HexMath.odd_r_to_axial(Vector2i(3, r)), BattleMapState.TerrainType.HIGH_MOUNTAIN)

	var u := _make_unit(1, 1, Vector2i(1, 2), inf)
	map.register_unit(u)
	var nav := HexGridNavigator.new()
	nav.sync_graph(map)

	var pass_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 2))
	var blocked_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 1))
	var reach: Dictionary = nav.compute_reachable_hexes(map, u, 10)
	assert_false((reach["costs"] as Dictionary).has(blocked_hex), "HIGH_MOUNTAIN must not be reachable")
	assert_true((reach["costs"] as Dictionary).has(pass_hex), "Mountain pass hex must remain reachable")

	var path: Array[Vector2i] = nav.find_strategic_path(map, u, HexMath.odd_r_to_axial(Vector2i(5, 2)))
	assert_true(path.has(pass_hex), "Strategic path must funnel through mountain pass")
	for step_hex: Vector2i in path:
		assert_ne(map.get_terrain(step_hex), BattleMapState.TerrainType.HIGH_MOUNTAIN)

	var bad_path: Array[Vector2i] = nav.find_strategic_path(map, u, blocked_hex)
	assert_eq(bad_path.size(), 0, "Empty HIGH_MOUNTAIN goal must yield empty strategic path")


func test_ambush_backtrack_skips_ally_strategic_impassable_and_double_march_blocked() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var map := BattleMapState.new()
	map.init_empty(8, 3, BattleMapState.TerrainType.PLAINS, true)
	map.set_terrain(HexMath.odd_r_to_axial(Vector2i(3, 1)), BattleMapState.TerrainType.SHALLOW_RIVER)
	map.set_terrain(HexMath.odd_r_to_axial(Vector2i(5, 1)), BattleMapState.TerrainType.HIGH_MOUNTAIN)
	var nav := HexGridNavigator.new()
	nav.sync_graph(map)

	var mover := _make_unit(1, 1, Vector2i(1, 1), inf)
	var ally := _make_unit(2, 1, Vector2i(2, 1), inf)
	var ally_river := _make_unit(3, 1, Vector2i(3, 1), inf)
	var mtn_unit := _make_unit(4, 2, Vector2i(5, 1), inf)
	map.register_unit(mover)
	map.register_unit(ally)
	map.register_unit(ally_river)
	map.register_unit(mtn_unit)
	map.recompute_fog(1)

	var planned: Array[Vector2i] = [mover.hex, ally.hex, ally_river.hex]
	var res: Dictionary = nav.resolve_march_path(map, mover, planned, 8)
	assert_eq(res["final_hex"] as Vector2i, mover.hex, "GPL-08: Stop-hex backtrack must skip all ally-occupied hexes")

	var mtn_path: Array[Vector2i] = nav.find_strategic_path(map, mover, mtn_unit.hex)
	assert_eq(mtn_path.size(), 0, "GPL-05: Strategic path must never target an IMPASSABLE hex")

	var ctrl := BattleGameController.new()
	ctrl.start_battle(reg.get_stage(10101), reg, 88)
	var u105: BattleUnit = ctrl.ctx.get_unit(105)
	var first_dest: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 4))
	ctrl.ctx.map_state.set_terrain(first_dest, BattleMapState.TerrainType.PLAINS)
	var r1: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, first_dest))
	if bool(r1.get("ok", false)) and u105.current_mp > 0:
		var r2: Dictionary = ctrl.submit_command(BattleCommands.MarchCommand.new(1, 105, u105.hex + Vector2i(1, 0)))
		assert_false(bool(r2.get("ok", false)), "Second MarchCommand in same turn must be rejected when has_moved")


func test_land_unit_must_stage_at_shore_before_embarking() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var cav: TroopDef = reg.get_troop(40903)   # mp=9, LAND
	var naval: TroopDef = reg.get_troop(40201) # mp=8, NAVAL

	var map := BattleMapState.new()
	map.init_empty(6, 4, BattleMapState.TerrainType.PLAINS, false)
	var river_near: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 1))
	var river_mid: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 2))
	var river_far: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 3))
	map.set_terrain(river_near, BattleMapState.TerrainType.SHALLOW_RIVER)
	map.set_terrain(river_mid, BattleMapState.TerrainType.SHALLOW_RIVER)
	map.set_terrain(river_far, BattleMapState.TerrainType.SHALLOW_RIVER)

	var inland_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(1, 1))
	var shore_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 1))
	assert_eq(HexMath.hex_distance(shore_hex, river_near), 1)
	assert_true(HexMath.hex_distance(shore_hex, river_far) >= 2)

	var cav_u := _make_unit(1, 1, Vector2i(1, 1), cav)
	map.register_unit(cav_u)
	var nav := HexGridNavigator.new()
	nav.sync_graph(map)

	# 1. Starting inland: can reach shore (2,1), CANNOT enter water (3,1) in same turn
	var reach_inland: Dictionary = nav.compute_reachable_hexes(map, cav_u, 9)
	var costs_inland: Dictionary = reach_inland["costs"] as Dictionary
	assert_true(costs_inland.has(shore_hex), "Inland unit must reach shore hex")
	assert_false(costs_inland.has(river_near), "Inland unit must NOT embark into water without staging at shore")

	var march_res: Dictionary = nav.resolve_march_path(map, cav_u, [inland_hex, shore_hex, river_near], 9)
	assert_eq(march_res["final_hex"] as Vector2i, shore_hex, "Defensive march resolution must stop at shore before water")

	# 2. Starting on shore (2,1): CAN embark into adjacent river_near, CANNOT walk shore first to river_far
	map.move_unit(1, shore_hex)
	var reach_shore: Dictionary = nav.compute_reachable_hexes(map, cav_u, 9)
	var costs_shore: Dictionary = reach_shore["costs"] as Dictionary
	var stopped_shore: Dictionary = reach_shore["stopped_by_zoc"] as Dictionary
	assert_true(costs_shore.has(river_near), "Unit staged on shore must be able to embark into adjacent water")
	assert_true(bool(stopped_shore.get(river_near, false)), "Embarking must still stop movement on water hex")
	assert_false(costs_shore.has(river_far), "Cannot walk along shore and embark into non-adjacent water in same turn")

	# 3. Embarked unit disembarkation: must stage on water hex adjacent to shore, and stops on landed shore
	var west_river: Vector2i = river_near # (3,1)
	var east_river: Vector2i = HexMath.odd_r_to_axial(Vector2i(4, 1))
	var east_shore: Vector2i = HexMath.odd_r_to_axial(Vector2i(5, 1))
	map.set_terrain(east_river, BattleMapState.TerrainType.SHALLOW_RIVER)
	map.set_terrain(east_shore, BattleMapState.TerrainType.PLAINS)

	cav_u.is_embarked = true
	map.move_unit(1, west_river)
	var reach_emb: Dictionary = nav.compute_reachable_hexes(map, cav_u, 9)
	var costs_emb: Dictionary = reach_emb["costs"] as Dictionary
	var stopped_emb: Dictionary = reach_emb["stopped_by_zoc"] as Dictionary
	assert_true(costs_emb.has(shore_hex), "Embarked unit staged next to west shore can disembark onto (2,1)")
	assert_true(bool(stopped_emb.get(shore_hex, false)), "Disembarking must stop immediately on landed shore hex")
	assert_false(costs_emb.has(inland_hex), "Cannot disembark and continue inland in the same turn")
	assert_true(costs_emb.has(east_river), "Embarked unit can sail across 2-hex-wide river to (4,1)")
	assert_false(costs_emb.has(east_shore), "Embarked unit must NOT sail across river and land on far shore (5,1) in same turn")

	var sail_land_res: Dictionary = nav.resolve_march_path(map, cav_u, [west_river, east_river, east_shore], 9)
	assert_eq(sail_land_res["final_hex"] as Vector2i, east_river, "Defensive march must stop on water before non-adjacent shore")

	map.move_unit(1, east_river)
	var reach_far: Dictionary = nav.compute_reachable_hexes(map, cav_u, 9)
	assert_true((reach_far["costs"] as Dictionary).has(east_shore), "Embarked unit staged next to far shore (4,1) can land on (5,1)")
	assert_true(bool((reach_far["stopped_by_zoc"] as Dictionary).get(east_shore, false)), "Landing on far shore stops movement")

	# 4. NAVAL unit moves freely across water hexes
	var nav_u := _make_unit(2, 1, Vector2i(3, 1), naval)
	map.register_unit(nav_u)
	var reach_naval: Dictionary = nav.compute_reachable_hexes(map, nav_u, 8)
	assert_true((reach_naval["costs"] as Dictionary).has(river_far), "NAVAL unit movement across water must remain unaffected")
