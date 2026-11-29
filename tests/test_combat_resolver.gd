extends GdTestCase
## Unit tests for SeededRng, BattleUnit (Stack Shrink, EXP), and CombatResolver (GDD v4.0 §3.1-3.8).


func _make_unit(id: int, faction: int, troop: TroopDef, odd_r: Vector2i, stacks: int = 3, gen: GeneralDef = null, reg: DataRegistry = null) -> BattleUnit:
	var u := BattleUnit.new()
	var lv_tbl: UnitLevelTableDef = reg.unit_level_table if reg != null else null
	u.setup(id, faction, troop, HexMath.odd_r_to_axial(odd_r), stacks, gen, lv_tbl)
	return u


func test_seeded_rng_determinism_and_state_restore() -> void:
	var rng_a := SeededRng.new(125801)
	var rng_b := SeededRng.new(125801)
	for _i: int in range(10):
		assert_eq(rng_a.randi_range(66, 88), rng_b.randi_range(66, 88), "Same seed must produce identical sequence")

	var saved_state: String = rng_a.get_state_str()
	var expected_next: Array[int] = []
	for _i: int in range(5):
		expected_next.append(rng_a.randi_range(1, 100))

	var rng_restored := SeededRng.new(999)
	rng_restored.set_state_str(saved_state)
	for i: int in range(5):
		assert_eq(rng_restored.randi_range(1, 100), expected_next[i], "Restored RNG state must replay identically")


func test_pct_round_stack_shrink_and_heal_cap() -> void:
	assert_eq(BattleUnit.pct_round(160, 100), 160)
	assert_eq(BattleUnit.pct_round(12, -25), -3)
	assert_eq(BattleUnit.pct_round(15, 10), 2)
	assert_eq(BattleUnit.pct_round(-15, 10), -2)

	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101) # base_hp = 160, 3 stacks = 480
	var u: BattleUnit = _make_unit(1, 1, inf, Vector2i(1, 1), 3, null, reg)
	assert_eq(u.single_max_hp, 160)
	assert_eq(u.total_max_hp, 480)

	# Lose >1 stack (480 -> 300 HP): num_stacks shrinks 3 -> 2, total_max_hp locks to 320
	var hit1: Dictionary = u.apply_damage(180)
	assert_false(bool(hit1["killed"]))
	assert_eq(int(hit1["stacks_lost"]), 1)
	assert_eq(u.num_stacks, 2)
	assert_eq(u.total_max_hp, 320)

	# Natural recovery / heal cannot exceed narrowed total_max_hp (320)
	u.apply_army_recovery(50)
	assert_eq(u.cur_hp, 320, "Army recovery must cap at narrowed total_max_hp")

	# Killing blow sets cur_hp=0 and num_stacks=0
	var hit2: Dictionary = u.apply_damage(500)
	assert_true(bool(hit2["killed"]))
	assert_eq(u.cur_hp, 0)
	assert_eq(u.num_stacks, 0)


func test_gdd_section_3_8_hand_worked_examples() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var spear: TroopDef = reg.get_troop(40101) # 30..40, def 12, Melee 1, Medium 2
	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)

	var atk: BattleUnit = _make_unit(1, 1, spear, Vector2i(2, 2), 3, null, reg)
	var def_plain: BattleUnit = _make_unit(2, 2, spear, Vector2i(3, 2), 3, null, reg)
	var atk_range: Vector2i = CombatResolver.calc_effective_attack_range(atk, map, reg)
	assert_eq(atk_range.x, 66, "GDD §3.8 eff_min_atk == 66")
	assert_eq(atk_range.y, 88, "GDD §3.8 eff_max_atk == 88")

	var rng := SeededRng.new(42)
	var res_a: Dictionary = CombatResolver.resolve_attack(
		atk, def_plain, def_plain.hex, map, [atk, def_plain], reg, rng,
		{"forced_atk_roll": 77, "forced_crit": false, "forced_counter_roll": 77}
	)
	assert_eq(int(res_a["damage_to_defender"]), 82, "GDD §3.8 Scenario A FinalDamage == 82")

	# Scenario B: defender garrisoned in Camp (building_hp=150, building_def=12, red=5%)
	var camp_def: FacilityDef = reg.get_facility(&"Camp")
	var camp := BattleMapState.FacilityInstance.new()
	camp.facility_instance_id = &"test_camp"
	camp.facility_type = &"Camp"
	camp.owner_faction_id = 2
	camp.hex = HexMath.odd_r_to_axial(Vector2i(5, 2))
	camp.max_hp = camp_def.max_hp
	camp.building_hp = 150
	camp.defense = 12
	camp.facility_red_pct = 5
	camp.is_military = true
	map.add_facility(camp)

	var atk_b: BattleUnit = _make_unit(3, 1, spear, Vector2i(4, 2), 3, null, reg)
	var def_camp: BattleUnit = _make_unit(4, 2, spear, Vector2i(5, 2), 3, null, reg)
	var res_b: Dictionary = CombatResolver.resolve_attack(
		atk_b, def_camp, def_camp.hex, map, [atk_b, def_camp], reg, rng,
		{"forced_atk_roll": 77, "forced_crit": false, "forced_counter_roll": 70}
	)
	assert_eq(int(res_b["damage_to_defender"]), 43, "GDD §3.8 Scenario B FinalDamage == 43")
	assert_eq(int(res_b["building_damage"]), 23, "GDD §3.8 Scenario B BuildingDamage == 23")
	assert_eq(camp.building_hp, 127, "Camp HP reduced 150 -> 127")


func test_damage_matrix_garrison_collapse_and_empty_building_attack() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_eq(CombatResolver.get_damage_rate(TroopDef.AttackMode.SIEGE_ARTILLERY, TroopDef.DefenseMode.FORT), 150)
	assert_eq(CombatResolver.get_damage_rate(TroopDef.AttackMode.ARCHERY, TroopDef.DefenseMode.FORT), 35)
	assert_eq(CombatResolver.get_damage_rate(TroopDef.AttackMode.CAVALRY_CHARGE, TroopDef.DefenseMode.LIGHT), 135)

	var siege: TroopDef = reg.get_troop(40601)
	var inf: TroopDef = reg.get_troop(40101)
	var fort_def: FacilityDef = reg.get_facility(&"Fort")
	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)

	var fort := BattleMapState.FacilityInstance.new()
	fort.facility_instance_id = &"f1"
	fort.facility_type = &"Fort"
	fort.owner_faction_id = 2
	fort.hex = HexMath.odd_r_to_axial(Vector2i(5, 2))
	fort.max_hp = fort_def.max_hp
	fort.building_hp = 50
	fort.defense = fort_def.defense
	fort.facility_red_pct = fort_def.facility_red_pct
	fort.is_military = true
	map.add_facility(fort)

	# Attack empty military Fort -> deals BuildingDamage & awards +10 EXP
	var s_unit: BattleUnit = _make_unit(10, 1, siege, Vector2i(3, 2), 3, null, reg)
	var rng := SeededRng.new(7)
	var empty_hit: Dictionary = CombatResolver.resolve_attack(
		s_unit, null, fort.hex, map, [s_unit], reg, rng, {"forced_atk_roll": 80, "forced_crit": false}
	)
	assert_eq(int(empty_hit["attacker_exp"]), CombatResolver.EXP_VS_EMPTY_BUILDING)
	assert_gt(int(empty_hit["building_damage"]), 0)

	# Destroy Fort wall completely, then verify garrison loses 55% wall shield
	fort.building_hp = 0
	var inf_atk: BattleUnit = _make_unit(11, 1, inf, Vector2i(4, 2), 3, null, reg)
	var def_ruin: BattleUnit = _make_unit(12, 2, inf, Vector2i(5, 2), 3, null, reg)
	var ruin_hit: Dictionary = CombatResolver.resolve_attack(
		inf_atk, def_ruin, fort.hex, map, [inf_atk, def_ruin], reg, rng,
		{"forced_atk_roll": 77, "forced_crit": false, "forced_counter_roll": 50}
	)
	assert_eq(int(ruin_hit["damage_to_defender"]), 82, "Broken Fort (0 HP) gives no 55% wall protection")


func test_unlimited_retaliation_ambush_forest_and_exp_level_up() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var ambush: TroopDef = reg.get_troop(40502) # ambush_forest

	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)
	map.set_terrain(HexMath.odd_r_to_axial(Vector2i(1, 2)), BattleMapState.TerrainType.FOREST)

	var a1: BattleUnit = _make_unit(1, 1, inf, Vector2i(2, 1), 3, null, reg)
	var a2: BattleUnit = _make_unit(2, 1, inf, Vector2i(2, 3), 3, null, reg)
	var a_forest: BattleUnit = _make_unit(3, 1, ambush, Vector2i(1, 2), 3, null, reg)
	var def: BattleUnit = _make_unit(4, 2, inf, Vector2i(2, 2), 3, null, reg)
	var units: Array[BattleUnit] = [a1, a2, a_forest, def]
	var rng := SeededRng.new(99)

	# Defender retaliates against BOTH a1 and a2 in the same round (no 1/round cap)
	var r1: Dictionary = CombatResolver.resolve_attack(a1, def, def.hex, map, units, reg, rng, {"forced_crit": false})
	var r2: Dictionary = CombatResolver.resolve_attack(a2, def, def.hex, map, units, reg, rng, {"forced_crit": false})
	assert_true(bool(r1["retaliated"]), "First attack triggers retaliation")
	assert_true(bool(r2["retaliated"]), "Second attack in same round still triggers retaliation")

	# ambush_forest from FOREST prevents retaliation and reveals unit
	assert_true(a_forest.combat_state.is_invisible)
	var r3: Dictionary = CombatResolver.resolve_attack(a_forest, def, def.hex, map, units, reg, rng, {"forced_crit": false})
	assert_false(bool(r3["retaliated"]), "ambush_forest on FOREST blocks retaliation")
	assert_false(a_forest.combat_state.is_invisible, "Attacking reveals invisible unit")

	# Level up adds delta AddHP * num_stacks to both total_max_hp and cur_hp
	var lv_unit: BattleUnit = _make_unit(5, 1, inf, Vector2i(5, 5), 3, null, reg)
	lv_unit.apply_damage(10)
	var hp_before: int = lv_unit.cur_hp
	var max_before: int = lv_unit.total_max_hp
	var lv_res: Dictionary = lv_unit.gain_exp(45, reg.unit_level_table)
	assert_eq(int(lv_res["new_level"]), 2)
	assert_eq(lv_unit.total_max_hp, max_before + 12, "3 stacks * +4 AddHP = +12 max_hp")
	assert_eq(lv_unit.cur_hp, hp_before + 12, "Level up heals +delta_add_hp * num_stacks")
