extends GdTestCase
## Verification tests for P6-T1 Chapter 1 (tran_1258): stages 10102-10104, capture_facility victory, CampaignScreen pins & Codex.


func after_each() -> void:
	cleanup_tracked_nodes()


func test_chapter1_stages_registered_and_valid() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg, "DataRegistry must load")
	if reg == null:
		return

	var ch1: Array[StageDef] = reg.get_stages_by_campaign(&"tran_1258")
	assert_eq(ch1.size(), 4, "Chapter 1 tran_1258 must have 4 stages")

	var expected_ids: Array[int] = [10101, 10102, 10103, 10104]
	for idx: int in range(expected_ids.size()):
		var sid: int = expected_ids[idx]
		var st: StageDef = ch1[idx] if idx < ch1.size() else null
		assert_not_null(st, "Stage %d must exist in tran_1258" % sid)
		if st == null:
			continue
		assert_eq(st.stage_id, sid, "Stage order mismatch at index %d" % idx)
		assert_eq(st.stage_order, idx + 1, "stage_order for %d" % sid)
		assert_eq(st.crop_origin_odd_r.y & 1, 0, "crop_origin_odd_r.y must be even for %d" % sid)

		var seen_uid: Dictionary = {}
		var seen_hex: Dictionary = {}
		var map_state := BattleMapState.new()
		map_state.init_from_stage(st, reg)

		for fac: StageFacilityDef in st.facilities:
			var f_ax: Vector2i = HexMath.odd_r_to_axial(fac.hex_odd_r)
			var ft: int = map_state.get_terrain(f_ax)
			assert_true(ft != BattleMapState.TerrainType.HIGH_MOUNTAIN and ft != BattleMapState.TerrainType.DEEP_WATER,
				"Facility %s on %d must be passable terrain" % [fac.facility_instance_id, sid])

		for pl: UnitPlacementDef in st.placements:
			assert_false(seen_uid.has(pl.unit_id), "Duplicate unit_id %d in %d" % [pl.unit_id, sid])
			seen_uid[pl.unit_id] = true
			assert_false(seen_hex.has(pl.hex_odd_r), "Duplicate placement hex %s in %d" % [str(pl.hex_odd_r), sid])
			seen_hex[pl.hex_odd_r] = true
			assert_not_null(reg.get_troop(pl.troop_id), "Valid troop_id %d in %d" % [pl.troop_id, sid])
			if pl.general_id > 0:
				assert_not_null(reg.get_general(pl.general_id), "Valid general_id %d in %d" % [pl.general_id, sid])
			var p_ax: Vector2i = HexMath.odd_r_to_axial(pl.hex_odd_r)
			var pt: int = map_state.get_terrain(p_ax)
			assert_true(pt != BattleMapState.TerrainType.HIGH_MOUNTAIN and pt != BattleMapState.TerrainType.DEEP_WATER,
				"Placement unit %d on %d must have passable terrain" % [pl.unit_id, sid])


func test_chapter1_new_stages_sim_boot_and_events() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	if reg == null:
		return

	var cases: Array[Dictionary] = [
		{"stage_id": 10102, "event_id": &"evt_10102_burn_bridge", "trigger_round": 3},
		{"stage_id": 10103, "event_id": &"evt_10103_night_raid", "trigger_round": 2},
		{"stage_id": 10104, "event_id": &"evt_10104_ha_bong_ambush", "trigger_round": 3},
	]
	for item: Dictionary in cases:
		var sid: int = int(item["stage_id"])
		var evt_id: StringName = item["event_id"] as StringName
		var trg_round: int = int(item["trigger_round"])
		var stage: StageDef = reg.get_stage(sid)
		assert_not_null(stage, "Stage %d must load" % sid)
		if stage == null:
			continue

		var ctrl := BattleGameController.new()
		ctrl.start_battle(stage, reg, 1258 + sid)
		assert_gt(ctrl.ctx.units_order.size(), 0, "Controller must boot stage %d" % sid)
		assert_false(ctrl.ctx.is_battle_over, "Stage %d should not start over" % sid)

		var steps_needed: int = maxi(1, trg_round - 1)
		for _r: int in range(steps_needed):
			assert_true(bool(ctrl.submit_command(BattleCommands.EndTurnCommand.new(1))["ok"]), "F1 end turn on %d" % sid)
			if ctrl.ctx.is_battle_over:
				break
			assert_true(bool(ctrl.submit_command(BattleCommands.EndTurnCommand.new(2))["ok"]), "F2 end turn on %d" % sid)
			if ctrl.ctx.is_battle_over:
				break

		assert_eq(ctrl.ctx.current_round, trg_round, "Stage %d reached round %d" % [sid, trg_round])
		assert_true(ctrl.ctx.triggered_event_ids.has(evt_id), "Stage %d triggered %s" % [sid, evt_id])
		if sid == 10104:
			var u108: BattleUnit = ctrl.ctx.get_unit(108)
			assert_true(u108 != null and u108.is_alive(), "Stage 10104 Ha Bong ambush reinforcement u108 must spawn")


func test_capture_facility_victory_on_10103_and_10104() -> void:
	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	assert_not_null(reg)
	if reg == null:
		return

	var targets: Array[Dictionary] = [
		{"stage_id": 10103, "facility_id": &"camp_dong_bo_dau"},
		{"stage_id": 10104, "facility_id": &"fort_quy_hoa"},
	]
	for item: Dictionary in targets:
		var sid: int = int(item["stage_id"])
		var fac_id: StringName = item["facility_id"] as StringName
		var stage: StageDef = reg.get_stage(sid)
		var ctrl := BattleGameController.new()
		ctrl.start_battle(stage, reg, 1258)

		var fac: BattleMapState.FacilityInstance = ctrl.ctx.map_state.get_facility_by_id(fac_id)
		assert_not_null(fac, "Objective facility %s must exist on %d" % [fac_id, sid])
		if fac == null:
			continue
		fac.owner_faction_id = 1
		var res: Dictionary = ScenarioVictoryEvaluator.evaluate(ctrl.ctx)
		assert_true(bool(res.get("is_over", false)), "Capturing %s must win stage %d" % [fac_id, sid])
		assert_eq(int(res.get("winner_faction_id", 0)), 1)
		assert_eq(str(res.get("reason", "")), "capture_facility")
		assert_ge(int(res.get("stars", 0)), 1)


func test_campaign_screen_chapter1_pins_and_codex() -> void:
	var camp: CampaignScreen = (ResourceLoader.load("res://ui/campaign/campaign_screen.tscn") as PackedScene).instantiate() as CampaignScreen
	camp.auto_load_world_map = false
	track_node(camp)
	await pump_frames(2)

	assert_eq(camp.campaign_stage_buttons.size(), 4, "CampaignScreen must build 4 Chapter 1 pins")
	for sid: int in [10101, 10102, 10103, 10104]:
		var btn: Button = camp.campaign_stage_buttons.get(sid, null) as Button
		assert_not_null(btn, "Pin button for stage %d must exist" % sid)
		if btn != null:
			assert_false(btn.disabled, "Stage %d pin must be enabled" % sid)
			assert_button_reachable(btn, Vector2.ZERO, "Campaign.Stage.%d" % sid)

	var selected_ids: Array[int] = []
	camp.stage_selected.connect(func(sid: int) -> void: selected_ids.append(sid))
	push_click_control(camp.campaign_stage_buttons[10102] as Button)
	await pump_frames(2)
	assert_eq(selected_ids, [10102], "Clicking stage 10102 pin must emit stage_selected(10102)")

	assert_false(camp.archive_button.disabled, "Archive (Su Sach) button must be enabled")
	assert_button_reachable(camp.archive_button, Vector2.ZERO, "Campaign.ArchiveButton")
	push_click_control(camp.archive_button)
	await pump_frames(2)
	assert_true(camp.info_modal.visible, "Clicking ArchiveButton must open Codex info_modal")
	assert_true(camp.info_modal.body_label.text.contains("Phòng Tuyến Phù Lỗ 1258"), "Codex modal must list new Chapter 1 entries")
