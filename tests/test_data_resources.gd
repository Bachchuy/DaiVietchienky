extends GdTestCase
## Verification tests for P1-T1 Custom Resources (.tres), balance tables, and Stage 10101.


func test_registry_loads_all_collections() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg, "res://data/registry.tres must load as DataRegistry")
	if reg == null:
		return
	assert_eq(reg.troops.size(), 12, "troops count")
	assert_true(reg.generals.size() >= 11, "generals count")
	assert_eq(reg.facilities.size(), 11, "facilities count")
	assert_eq(reg.tactics.size(), 1, "tactics count")
	assert_true(reg.codex_entries.size() >= 7, "codex_entries count")
	assert_eq(reg.ai_archetypes.size(), 4, "ai_archetypes count")
	assert_true(reg.stages.size() >= 7, "stages count")
	assert_eq(reg.get_stages_by_campaign(&"tran_1258").size(), 4, "tran_1258 Chapter 1 stages count")
	assert_eq(reg.get_stages_by_campaign(&"tutorial").size(), 3, "tutorial stages count")
	assert_not_null(reg.strength_table, "strength_table")
	assert_not_null(reg.morale_table, "morale_table")
	assert_not_null(reg.unit_level_table, "unit_level_table")


func test_troop_and_general_v4_schema_and_assets() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	if reg == null:
		return

	var spear: TroopDef = reg.get_troop(40101)
	assert_not_null(spear, "Troop 40101 must exist")
	if spear != null:
		assert_eq(spear.base_hp, 160, "40101 base_hp")
		assert_eq(spear.min_attack, 30, "40101 min_attack")
		assert_eq(spear.max_attack, 40, "40101 max_attack")
		assert_eq(spear.base_def, 12, "40101 base_def")
		assert_eq(spear.counter_percent, 75, "40101 counter_percent")

	for tr: TroopDef in reg.troops:
		assert_true(tr.min_attack <= tr.max_attack, "min_attack <= max_attack for %d" % tr.troop_id)
		assert_eq(tr.counter_percent, 75, "default counter_percent for %d" % tr.troop_id)
		assert_ge(float(tr.vision_range), 2.0, "vision_range >= 2 for %d" % tr.troop_id)
		# The full pack test checks the exact three resources on UnitVisuals.
		assert_null(tr.sprite_frames, "%d frames belong to UnitVisuals" % tr.troop_id)
		assert_null(tr.attack_sound, "%d attack belongs to UnitVisuals" % tr.troop_id)
		assert_null(tr.move_sound, "%d move belongs to UnitVisuals" % tr.troop_id)

	for gen: GeneralDef in reg.generals:
		assert_gt(gen.get_branch_mult(TroopDef.CommandBranch.SIEGE), 0.0, "siege_mult > 0 for %d" % gen.general_id)
		assert_null(gen.portrait, "General %d must load without a portrait" % gen.general_id)

	for entry: CodexEntryDef in reg.codex_entries:
		assert_null(entry.portrait, "Codex %s must load without a portrait" % entry.entry_id)

	var tqk: GeneralDef = reg.get_general(1002)
	assert_not_null(tqk, "General 1002 Tran Quang Khai must exist in registry")
	if tqk != null:
		assert_eq(tqk.code, &"tran_quang_khai", "1002 code")


func test_unified_facilities_military_and_civilian() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	if reg == null:
		return

	var expected_mil: Dictionary = {
		&"Capital": [500, 26, 15, 22, 30, 3],
		&"City": [300, 22, 10, 18, 25, 3],
		&"Fort": [220, 25, 15, 14, 20, 3],
		&"Camp": [150, 12, 5, 10, 10, 2],
		&"Dock": [160, 14, 5, 10, 10, 2],
	}
	for ftype: StringName in expected_mil.keys():
		var f: FacilityDef = reg.get_facility(ftype)
		assert_not_null(f, "Missing military facility %s" % str(ftype))
		if f != null:
			var vals: Array = expected_mil[ftype]
			assert_true(f.is_military, "%s must be military" % str(ftype))
			assert_eq(f.max_hp, int(vals[0]), "%s max_hp" % str(ftype))
			assert_eq(f.defense, int(vals[1]), "%s defense" % str(ftype))
			assert_eq(f.facility_red_pct, int(vals[2]), "%s red_pct" % str(ftype))
			assert_eq(f.army_recovery, int(vals[3]), "%s army_recovery" % str(ftype))
			assert_eq(f.city_recovery, int(vals[4]), "%s city_recovery" % str(ftype))
			assert_eq(f.vision_range, int(vals[5]), "%s vision_range" % str(ftype))
			assert_eq(f.hex_footprint_radius, 1 if ftype == &"Capital" else 0, "%s footprint radius" % str(ftype))
			assert_null(f.icon_texture, "%s must load independently of its icon" % ftype)

	for civ_type: StringName in [&"Farm", &"Market", &"Mine", &"Temple", &"Granary", &"Academy"]:
		var civ: FacilityDef = reg.get_facility(civ_type)
		assert_not_null(civ, "Missing civilian facility %s" % str(civ_type))
		if civ != null:
			assert_false(civ.is_military)
			assert_eq(civ.max_hp, 0, "%s civilian max_hp must be 0" % str(civ_type))
			assert_null(civ.icon_texture, "%s must load independently of its icon" % civ_type)

	var tactic := reg.get_tactic(10001)
	assert_not_null(tactic, "Missing tactic 10001")
	if tactic != null:
		assert_null(tactic.icon_texture)
		assert_null(tactic.cast_sound)


func test_balance_tables_cover_full_domains() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	if reg == null:
		return

	assert_eq(reg.strength_table.lookup_rate(1), 65)
	assert_eq(reg.strength_table.lookup_rate(50), 90)
	assert_eq(reg.strength_table.lookup_rate(100), 100)
	assert_eq(reg.strength_table.lookup_rate(200), 130)
	assert_eq(reg.strength_table.lookup_rate(300), 155)
	assert_eq(reg.strength_table.lookup_rate(400), 175)
	assert_eq(reg.strength_table.lookup_rate(500), 192)
	var prev_r: int = 0
	for pct: int in [1, 25, 50, 75, 101, 125, 150, 175, 201, 225, 250, 275, 301, 325, 350, 375, 401, 425, 450, 475, 500]:
		var rate: int = reg.strength_table.lookup_rate(pct)
		assert_ge(rate, prev_r, "StrengthTable 1..500 must be monotonic")
		prev_r = rate
	assert_lt(prev_r, 200, "5-stack StrengthTable must scale moderately (< 200%)")

	assert_eq(reg.morale_table.get_level(0).attack_rate, 65)
	assert_eq(reg.morale_table.get_level(1).attack_rate, 85)
	assert_eq(reg.morale_table.get_level(2).attack_rate, 100)
	assert_eq(reg.morale_table.get_level(3).attack_rate, 115)

	assert_eq(reg.unit_level_table.get_need_exp(2, TroopDef.CommandBranch.INFANTRY), 45)
	assert_eq(reg.unit_level_table.get_need_exp(2, TroopDef.CommandBranch.CAVALRY), 50)
	assert_eq(reg.unit_level_table.get_need_exp(6, TroopDef.CommandBranch.NAVAL), 325)
	assert_eq(reg.unit_level_table.get_need_exp(6, TroopDef.CommandBranch.SIEGE), 350)


func test_stage_10101_land_campaign_and_ambush_event() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	if reg == null:
		return
	var stage: StageDef = reg.get_stage(10101)
	assert_not_null(stage, "Stage 10101 must exist")
	if stage == null:
		return

	assert_eq(stage.campaign_id, &"tran_1258", "Stage 10101 belongs to Chapter 1 tran_1258")
	assert_true(stage.enable_fog, "Stage 10101 must enable fog")
	assert_true(stage.enable_economy, "Stage 10101 enables battlefield economy & facility recruitment")
	assert_gt(stage.map_width, 0)
	assert_gt(stage.map_height, 0)
	assert_gt(stage.placements.size(), 0)
	for ov: TerrainOverrideDef in stage.terrain_overrides:
		assert_ne(ov.terrain_type, 8, "Binh Le Nguyen stage must not contain STAKED_WATER")

	for fac: StageFactionDef in stage.factions:
		if not fac.is_player:
			assert_not_null(reg.get_ai_archetype(fac.ai_archetype_id), "Missing AI archetype %s" % str(fac.ai_archetype_id))

	for sf: StageFacilityDef in stage.facilities:
		assert_not_null(reg.get_facility(sf.facility_type), "Missing facility_type %s" % str(sf.facility_type))

	for pl: UnitPlacementDef in stage.placements:
		var tr: TroopDef = reg.get_troop(pl.troop_id)
		assert_not_null(tr, "Missing troop %d" % pl.troop_id)
		assert_ne(pl.general_id, 1009, "Le Phu Tran (1009) must NOT start on Round 1 map — arrives at Round 4 ambush")
		if pl.general_id > 0:
			assert_not_null(reg.get_general(pl.general_id), "Missing general %d" % pl.general_id)

	var found_ambush: bool = false
	for evt: ScenarioEventDef in stage.scripted_events:
		if evt.event_id == &"evt_10101_forest_ambush":
			found_ambush = true
			assert_eq(evt.trigger_round, 4)
			for act: Dictionary in evt.actions:
				if str(act.get("type", "")) == "SpawnReinforcements":
					assert_not_null(reg.get_troop(int(act.get("troop_id", 0))), "Reinforcement troop 40502 must exist")
	assert_true(found_ambush, "evt_10101_forest_ambush must exist")
