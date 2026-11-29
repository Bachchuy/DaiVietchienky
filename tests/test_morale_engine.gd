extends GdTestCase
## Unit tests for MoraleEngine: 4-tier MoraleTable, Flank 120/180, TrappedLevel 0..3, CommandAura, and Death/General shocks.


func _make_unit(id: int, faction: int, troop: TroopDef, odd_r: Vector2i, gen: GeneralDef = null, reg: DataRegistry = null) -> BattleUnit:
	var u := BattleUnit.new()
	u.setup(id, faction, troop, HexMath.odd_r_to_axial(odd_r), 3, gen, reg.unit_level_table if reg != null else null)
	return u


func test_morale_table_effective_floor_and_chaos_recovery() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var u: BattleUnit = _make_unit(1, 1, inf, Vector2i(2, 2), null, reg)

	assert_eq(u.calc_turn_mobility(reg.morale_table), 6, "NORMAL MP == 6")
	u.combat_state.shift_morale(-1)
	assert_eq(u.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.LOW)
	assert_eq(u.calc_turn_mobility(reg.morale_table), 5, "LOW MP == 5 (-1)")

	assert_true(u.combat_state.apply_chaos(1))
	assert_true(u.combat_state.is_chaos())
	assert_eq(u.calc_turn_mobility(reg.morale_table), 0, "CHAOS locks mobility to 0")
	assert_false(u.combat_state.can_attack())

	u.combat_state.tick_turn_end()
	assert_eq(u.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.LOW, "Recovers CHAOS -> LOW when trapped_level < 3")

	# Faction / passive morale floor overrides raw morale
	u.combat_state.faction_morale_floor = UnitCombatState.MoraleLevel.NORMAL
	assert_false(u.combat_state.apply_chaos(1), "Floor > CHAOS blocks CHAOS")
	assert_eq(u.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.NORMAL)


func test_flank_120_180_and_trapped_levels_0_to_3() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var map := BattleMapState.new()
	map.init_empty(8, 6, BattleMapState.TerrainType.PLAINS, false)

	var target: BattleUnit = _make_unit(10, 2, inf, Vector2i(3, 2), null, reg) # axial (2,2)
	# Attack from West (1,2) [axial (1,2)], ally at East (4,2) [axial (3,2)] -> 180 deg pincer!
	var a_west: BattleUnit = _make_unit(1, 1, inf, Vector2i(2, 2), null, reg)
	var a_east: BattleUnit = _make_unit(2, 1, inf, Vector2i(4, 2), null, reg)
	var units: Array[BattleUnit] = [target, a_west, a_east]

	assert_true(MoraleEngine.is_flanking_attack(a_west, target, units), "180 deg opposite ally triggers Flank")
	assert_eq(MoraleEngine.evaluate_trapped_level(target, map, units), 2, "180 deg pincer triggers TrappedLevel 2")
	MoraleEngine.apply_trapped_effect(target, 2, false)
	assert_true(target.combat_state.is_chaos(), "TrappedLevel 2 inflicts CHAOS immediately")

	# TrappedLevel 1: 2 adjacent non-180 enemies with 2 blocked dirs
	var t1: BattleUnit = _make_unit(11, 2, inf, Vector2i(3, 4), null, reg)
	var e1: BattleUnit = _make_unit(3, 1, inf, Vector2i(2, 4), null, reg) # dir 3
	var e2: BattleUnit = _make_unit(4, 1, inf, Vector2i(3, 3), null, reg) # dir 4 (60 deg, not 180)
	var lv1: int = MoraleEngine.evaluate_trapped_level(t1, map, [t1, e1, e2])
	assert_eq(lv1, 1, "2 non-opposite enemies -> TrappedLevel 1")
	MoraleEngine.apply_trapped_effect(t1, lv1, true)
	assert_eq(t1.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.LOW, "Turn-end TrappedLevel 1 drops morale -1")

	# TrappedLevel 3: all 6 directions blocked -> stays CHAOS across tick_turn_end
	var t3: BattleUnit = _make_unit(12, 2, inf, Vector2i(5, 3), null, reg)
	var ring: Array[BattleUnit] = [t3]
	for idx: int in range(6):
		var nb_odd: Vector2i = HexMath.axial_to_odd_r(t3.hex + HexMath.DIRECTIONS[idx])
		ring.append(_make_unit(20 + idx, 1, inf, nb_odd, null, reg))
	assert_eq(MoraleEngine.evaluate_trapped_level(t3, map, ring), 3, "6/6 blocked -> TrappedLevel 3")
	MoraleEngine.apply_trapped_effect(t3, 3, true)
	t3.combat_state.tick_turn_end()
	assert_true(t3.combat_state.is_chaos(), "TrappedLevel 3 keeps unit in CHAOS even after turn end")


func test_decapitation_shock_neighbor_death_and_aura_protection() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var inf: TroopDef = reg.get_troop(40101)
	var cav: TroopDef = reg.get_troop(40903)
	var king_tran: GeneralDef = reg.get_general(1008) # aura_prevents_ally_death_shock = true, radius 2
	var general_enemy: GeneralDef = reg.get_general(9004) # is_commander_in_chief = true (3 hex shock)

	# Victim has Commander-in-Chief general at (4,2); allies at dist 1 and dist 3 suffer Decapitation Shock
	var killer: BattleUnit = _make_unit(1, 1, inf, Vector2i(3, 2), king_tran, reg)
	var killer_ally: BattleUnit = _make_unit(2, 1, inf, Vector2i(5, 2), null, reg)
	var victim: BattleUnit = _make_unit(10, 2, cav, Vector2i(4, 2), general_enemy, reg)
	var v_adj: BattleUnit = _make_unit(11, 2, inf, Vector2i(4, 3), null, reg)   # dist 1: -1 neighbor -1 general = CHAOS
	var v_far: BattleUnit = _make_unit(12, 2, inf, Vector2i(7, 2), null, reg)   # dist 3: -1 general shock = LOW
	var units: Array[BattleUnit] = [killer, killer_ally, victim, v_adj, v_far]

	var aura: Dictionary = MoraleEngine.get_best_aura_bonuses(killer_ally, units)
	assert_true(bool(aura["prevents_ally_death_shock"]), "Ally within radius 2 inherits commander aura protection")

	victim.cur_hp = 0
	victim.num_stacks = 0
	MoraleEngine.on_unit_killed(killer, victim, units)

	assert_eq(killer.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.HIGH, "Killer gains +1 morale")
	assert_eq(killer_ally.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.HIGH, "Ally within 2 hex of slain general gains +1")
	assert_eq(v_adj.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.CHAOS, "Adjacent enemy suffers neighbor + general shock -> CHAOS")
	assert_eq(v_far.combat_state.get_effective_morale(), UnitCombatState.MoraleLevel.LOW, "Commander-in-chief shock reaches 3 hexes")
