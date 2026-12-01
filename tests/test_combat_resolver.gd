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
	var inf: TroopDef = reg.get_troop(40101) # base_hp = 160, 3 stacks = 250% -> 400
	var u: BattleUnit = _make_unit(1, 1, inf, Vector2i(1, 1), 3, null, reg)
	assert_eq(u.single_max_hp, 160)
	assert_eq(u.total_max_hp, 400)

	# Lose >1 stack (400 -> 280 HP <= cap(2)=288): num_stacks shrinks 3 -> 2, total_max_hp locks to 288
	var hit1: Dictionary = u.apply_damage(120)
	assert_false(bool(hit1["killed"]))
	assert_eq(int(hit1["stacks_lost"]), 1)
	assert_eq(u.num_stacks, 2)
	assert_eq(u.total_max_hp, 288)

	# Natural recovery / heal cannot exceed narrowed total_max_hp (288)
	u.apply_army_recovery(50)
	assert_eq(u.cur_hp, 288, "Army recovery must cap at narrowed total_max_hp")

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
	assert_eq(atk_range.x, 47, "GDD §3.8 eff_min_atk == 47")
	assert_eq(atk_range.y, 62, "GDD §3.8 eff_max_atk == 62")

	var rng := SeededRng.new(42)
	var res_a: Dictionary = CombatResolver.resolve_attack(
		atk, def_plain, def_plain.hex, map, [atk, def_plain], reg, rng,
		{"forced_atk_roll": 55, "forced_crit": false, "forced_counter_roll": 55}
	)
	assert_eq(int(res_a["damage_to_defender"]), 58, "GDD §3.8 Scenario A FinalDamage == 58")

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
		{"forced_atk_roll": 55, "forced_crit": false, "forced_counter_roll": 50}
	)
	assert_eq(int(res_b["damage_to_defender"]), 30, "GDD §3.8 Scenario B FinalDamage == 30")
	assert_eq(int(res_b["building_damage"]), 16, "GDD §3.8 Scenario B BuildingDamage == 16")
	assert_eq(camp.building_hp, 134, "Camp HP reduced 150 -> 134")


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
		s_unit, null, fort.hex, map, [s_unit], reg, rng, {"forced_atk_roll": 60, "forced_crit": false}
	)
	assert_eq(int(empty_hit["attacker_exp"]), CombatResolver.EXP_VS_EMPTY_BUILDING)
	assert_gt(int(empty_hit["building_damage"]), 0)

	# Destroy Fort wall completely, then verify garrison loses 55% wall shield
	fort.building_hp = 0
	var inf_atk: BattleUnit = _make_unit(11, 1, inf, Vector2i(4, 2), 3, null, reg)
	var def_ruin: BattleUnit = _make_unit(12, 2, inf, Vector2i(5, 2), 3, null, reg)
	var ruin_hit: Dictionary = CombatResolver.resolve_attack(
		inf_atk, def_ruin, fort.hex, map, [inf_atk, def_ruin], reg, rng,
		{"forced_atk_roll": 55, "forced_crit": false, "forced_counter_roll": 50}
	)
	assert_eq(int(ruin_hit["damage_to_defender"]), 58, "Broken Fort (0 HP) gives no 55% wall protection")


func test_unlimited_retaliation_ambush_forest_and_exp_level_up() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var ambush: TroopDef = reg.get_troop(40502) # ambush_forest

	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)
	map.set_terrain(HexMath.odd_r_to_axial(Vector2i(1, 2)), BattleMapState.TerrainType.FOREST)

	var a1: BattleUnit = _make_unit(1, 1, inf, Vector2i(2, 1), 3, null, reg)
	var a2: BattleUnit = _make_unit(2, 1, inf, Vector2i(3, 2), 3, null, reg)
	var def: BattleUnit = _make_unit(4, 2, inf, Vector2i(2, 2), 3, null, reg)
	var units: Array[BattleUnit] = [a1, a2, def]
	var rng := SeededRng.new(99)

	# Defender retaliates against BOTH a1 and a2 in the same round (no 1/round cap; 60-deg neighbors -> no flank CHAOS)
	var r1: Dictionary = CombatResolver.resolve_attack(a1, def, def.hex, map, units, reg, rng, {"forced_crit": false})
	var r2: Dictionary = CombatResolver.resolve_attack(a2, def, def.hex, map, units, reg, rng, {"forced_crit": false})
	assert_true(bool(r1["retaliated"]), "First attack triggers retaliation")
	assert_true(bool(r2["retaliated"]), "Second attack in same round still triggers retaliation")

	# ambush_forest from FOREST prevents retaliation and reveals unit
	var a_forest: BattleUnit = _make_unit(3, 1, ambush, Vector2i(1, 2), 3, null, reg)
	assert_true(a_forest.combat_state.is_invisible)
	var r3: Dictionary = CombatResolver.resolve_attack(a_forest, def, def.hex, map, [a1, a2, a_forest, def], reg, rng, {"forced_crit": false})
	assert_false(bool(r3["retaliated"]), "ambush_forest on FOREST blocks retaliation")
	assert_false(a_forest.combat_state.is_invisible, "Attacking reveals invisible unit")

	# Level up recalculates non-linear total_max_hp (+4 AddHP at 3 stacks 250% = +10 max_hp) and heals delta
	var lv_unit: BattleUnit = _make_unit(5, 1, inf, Vector2i(5, 5), 3, null, reg)
	lv_unit.apply_damage(10)
	var hp_before: int = lv_unit.cur_hp
	var max_before: int = lv_unit.total_max_hp
	var lv_res: Dictionary = lv_unit.gain_exp(45, reg.unit_level_table)
	assert_eq(int(lv_res["new_level"]), 2)
	assert_eq(lv_unit.total_max_hp, max_before + 10, "3 stacks (250%) * +4 AddHP = +10 max_hp")
	assert_eq(lv_unit.cur_hp, hp_before + 10, "Level up heals +delta_total_max_hp")


func test_retaliation_chaos_block_and_crossbow_range_rules() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var xbow: TroopDef = reg.get_troop(40102)
	assert_eq(xbow.min_range, 1, "Crossbow min_range must allow close 1-hex fire")
	assert_eq(xbow.max_range, 2)

	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)
	var rng := SeededRng.new(11)

	# 1. Main hit dropping defender LOW -> CHAOS must prevent retaliation
	var a_crit: BattleUnit = _make_unit(1, 1, inf, Vector2i(2, 2), 3, null, reg)
	var d_low: BattleUnit = _make_unit(2, 2, inf, Vector2i(3, 2), 3, null, reg)
	d_low.combat_state.shift_morale(-1) # LOW
	var r_chaos: Dictionary = CombatResolver.resolve_attack(
		a_crit, d_low, d_low.hex, map, [a_crit, d_low], reg, rng,
		{"forced_atk_roll": 50, "forced_crit": true}
	)
	assert_eq(d_low.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.CHAOS)
	assert_false(bool(r_chaos["retaliated"]), "Defender pushed into CHAOS by main hit must NOT retaliate")

	# 2. Crossbow 1 hex (110%) deals more damage than 2 hex (100%), and retaliates at BOTH 1 & 2 hex
	var xb_1: BattleUnit = _make_unit(3, 1, xbow, Vector2i(2, 4), 2, null, reg)
	var target_adj: BattleUnit = _make_unit(4, 2, inf, Vector2i(3, 4), 3, null, reg)
	var d1: Dictionary = CombatResolver.resolve_attack(
		xb_1, target_adj, target_adj.hex, map, [xb_1, target_adj], reg, rng,
		{"forced_atk_roll": 50, "forced_crit": false}
	)
	var xb_2: BattleUnit = _make_unit(5, 1, xbow, Vector2i(1, 4), 2, null, reg)
	var target_far: BattleUnit = _make_unit(6, 2, inf, Vector2i(3, 4), 3, null, reg)
	var d2: Dictionary = CombatResolver.resolve_attack(
		xb_2, target_far, target_far.hex, map, [xb_2, target_far], reg, rng,
		{"forced_atk_roll": 50, "forced_crit": false}
	)
	assert_gt(int(d1["damage_to_defender"]), int(d2["damage_to_defender"]), "Crossbow at 1 hex (110%) must out-damage 2 hex (100%)")

	var melee_atk: BattleUnit = _make_unit(7, 2, inf, Vector2i(3, 4), 2, null, reg)
	var r_xb1: Dictionary = CombatResolver.resolve_attack(melee_atk, xb_1, xb_1.hex, map, [melee_atk, xb_1], reg, rng, {"forced_crit": false})
	assert_true(bool(r_xb1["retaliated"]), "Crossbow must retaliate at 1 hex")
	var xb_enemy: BattleUnit = _make_unit(8, 2, xbow, Vector2i(4, 4), 2, null, reg)
	var r_xb2: Dictionary = CombatResolver.resolve_attack(xb_1, xb_enemy, xb_enemy.hex, map, [xb_1, xb_enemy], reg, rng, {"forced_crit": false})
	assert_true(bool(r_xb2["retaliated"]), "Crossbow must retaliate at 2 hex")


func test_river_embarked_vs_warship_and_five_stack_scaling() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var boat: TroopDef = reg.get_troop(40201)
	assert_eq(boat.min_range, 1)
	assert_eq(boat.max_range, 1, "Medieval warboat keeps 1-hex range")

	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)
	var h_river1: Vector2i = HexMath.odd_r_to_axial(Vector2i(2, 2))
	var h_river2: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 2))
	map.set_terrain(h_river1, BattleMapState.TerrainType.SHALLOW_RIVER)
	map.set_terrain(h_river2, BattleMapState.TerrainType.SHALLOW_RIVER)
	var rng := SeededRng.new(77)

	# 1. Embarked transport attacks shore at 50% ATK (even weaker than normal) & gets no Flank
	var emb_atk: BattleUnit = _make_unit(1, 1, inf, Vector2i(2, 2), 3, null, reg)
	emb_atk.is_embarked = true
	var shore_def: BattleUnit = _make_unit(2, 2, inf, Vector2i(2, 3), 3, null, reg)
	var ally_flank: BattleUnit = _make_unit(3, 1, inf, Vector2i(2, 4), 2, null, reg)
	var emb_range: Vector2i = CombatResolver.calc_effective_attack_range(emb_atk, map, reg)
	var land_atk: BattleUnit = _make_unit(4, 1, inf, Vector2i(1, 3), 3, null, reg)
	var land_range: Vector2i = CombatResolver.calc_effective_attack_range(land_atk, map, reg)
	assert_lt(emb_range.y, int(land_range.y * 0.6), "Embarked unit attack must drop to ~50% on river")
	var r_emb: Dictionary = CombatResolver.resolve_attack(emb_atk, shore_def, shore_def.hex, map, [emb_atk, shore_def, ally_flank], reg, rng, {"forced_crit": false})
	assert_false(bool(r_emb["is_flank"]), "Embarked transport must not gain Flank bonus")

	# 2. Shore attacking embarked transport gets x1.30 vs Warship on same river (melee vs warship x0.75)
	var d_vs_emb: Dictionary = CombatResolver.resolve_attack(land_atk, emb_atk, emb_atk.hex, map, [land_atk, emb_atk], reg, rng, {"forced_atk_roll": 55, "forced_crit": false})
	var ship_def: BattleUnit = _make_unit(5, 2, boat, Vector2i(3, 2), 3, null, reg)
	var d_vs_ship: Dictionary = CombatResolver.resolve_attack(land_atk, ship_def, ship_def.hex, map, [land_atk, ship_def], reg, rng, {"forced_atk_roll": 55, "forced_crit": false})
	assert_gt(int(d_vs_emb["damage_to_defender"]), int(d_vs_ship["damage_to_defender"]) * 1.5, "Shore hits fragile transport much harder than armored warship")

	# 3. Warship attacking transport deals x1.35 vs attacking shore x0.85
	var ship_atk1: BattleUnit = _make_unit(6, 1, boat, Vector2i(3, 2), 2, null, reg)
	var ship_atk2: BattleUnit = _make_unit(9, 1, boat, Vector2i(3, 2), 2, null, reg)
	var emb_enemy: BattleUnit = _make_unit(7, 2, inf, Vector2i(2, 2), 3, null, reg)
	emb_enemy.is_embarked = true
	var s_vs_t: Dictionary = CombatResolver.resolve_attack(ship_atk1, emb_enemy, emb_enemy.hex, map, [ship_atk1, emb_enemy], reg, rng, {"forced_atk_roll": 50, "forced_crit": false})
	var shore_enemy: BattleUnit = _make_unit(8, 2, inf, Vector2i(3, 3), 3, null, reg)
	var s_vs_l: Dictionary = CombatResolver.resolve_attack(ship_atk2, shore_enemy, shore_enemy.hex, map, [ship_atk2, shore_enemy], reg, rng, {"forced_atk_roll": 50, "forced_crit": false})
	assert_gt(int(s_vs_t["damage_to_defender"]), int(s_vs_l["damage_to_defender"]), "Warship shreds transport boats harder than shore infantry")

	# 4. 1..5 stack scaling: HP uses diminishing curve (3.60x at 5 stacks), eff_pct hits 500, ATK & DEF scale moderately
	var gen: GeneralDef = reg.get_general(1008)
	var u1: BattleUnit = _make_unit(10, 1, inf, Vector2i(0, 0), 1, gen, reg)
	var u5: BattleUnit = _make_unit(11, 1, inf, Vector2i(0, 1), 5, gen, reg)
	assert_eq(u5.total_max_hp, BattleUnit.calc_total_max_hp(u1.single_max_hp, 5), "5-stack unit follows diminishing HP curve (360%)")
	assert_lt(u5.total_max_hp, u1.total_max_hp * 4, "5-stack HP must scale non-linearly (< 4x of 1-stack)")
	assert_eq(u5.get_eff_pct(), 500, "Full 5-stack unit must evaluate to 500% eff_pct")
	var atk1: Vector2i = CombatResolver.calc_effective_attack_range(u1, map, reg)
	var atk5: Vector2i = CombatResolver.calc_effective_attack_range(u5, map, reg)
	assert_gt(atk5.y, atk1.y)
	assert_lt(atk5.y, atk1.y * 2, "5-stack attack scales moderately (< 2x of 1-stack)")
	assert_gt(CombatResolver.calc_effective_defense(u5, map, reg), CombatResolver.calc_effective_defense(u1, map, reg), "5-stack gains moderate defense bonus (+20%)")


func test_negative_terrain_penalty_increases_damage() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var map := BattleMapState.new()
	map.init_empty(6, 5, BattleMapState.TerrainType.PLAINS, false)
	var swamp_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 2))
	var plains_hex: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 3))
	map.set_terrain(swamp_hex, BattleMapState.TerrainType.SWAMP)
	var rng := SeededRng.new(42)

	var atk1: BattleUnit = _make_unit(1, 1, inf, Vector2i(2, 2), 3, null, reg)
	var def_swamp: BattleUnit = _make_unit(2, 2, inf, Vector2i(3, 2), 3, null, reg)
	var atk2: BattleUnit = _make_unit(3, 1, inf, Vector2i(2, 3), 3, null, reg)
	var def_plains: BattleUnit = _make_unit(4, 2, inf, Vector2i(3, 3), 3, null, reg)
	var r_swamp: Dictionary = CombatResolver.resolve_attack(atk1, def_swamp, swamp_hex, map, [atk1, def_swamp], reg, rng, {"forced_atk_roll": 60, "forced_crit": false})
	var r_plains: Dictionary = CombatResolver.resolve_attack(atk2, def_plains, plains_hex, map, [atk2, def_plains], reg, rng, {"forced_atk_roll": 60, "forced_crit": false})
	assert_gt(int(r_swamp["damage_to_defender"]), int(r_plains["damage_to_defender"]), "GPL-01: Negative terrain penalty (SWAMP -10%) must amplify damage")
