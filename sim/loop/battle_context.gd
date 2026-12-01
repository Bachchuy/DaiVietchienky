class_name BattleContext
extends RefCounted
## Full deterministic match state shared across 7-phase loop, Commands, Replay, and Save/Load (GDD v4.0 §2.2 & §12.3).

var stage_def: StageDef = null
var registry: DataRegistry = null
var map_state: BattleMapState = BattleMapState.new()
var navigator: HexGridNavigator = HexGridNavigator.new()
var combat_rng: SeededRng = SeededRng.new()
var ai_rng: SeededRng = SeededRng.new()

var current_round: int = 1
var max_rounds: int = 10
var turn_order: Array[int] = []
var active_faction_index: int = 0
var is_battle_over: bool = false
var winner_faction_id: int = 0
var result_reason: String = ""
var achieved_stars: int = 0
var enable_economy: bool = false
var initial_player_total_hp: int = 0
var initial_enemy_unit_count: int = 0

var units_by_id: Dictionary = {}
var units_order: Array[int] = []
var factions: Dictionary = {}
var triggered_event_ids: Array[StringName] = []
var last_event_outputs: Array[Dictionary] = []
var command_history: Array[Dictionary] = []
var combat_log: Array[Dictionary] = []


func init_from_stage(p_stage: StageDef, p_reg: DataRegistry, seed_val: int = 1258) -> void:
	stage_def = p_stage
	registry = p_reg
	map_state = BattleMapState.new()
	navigator = HexGridNavigator.new()
	combat_rng = SeededRng.new(seed_val)
	ai_rng = SeededRng.new(seed_val ^ 0x5A5A1234)

	current_round = 1
	max_rounds = p_stage.max_rounds if p_stage != null else 10
	enable_economy = p_stage.enable_economy if p_stage != null else false
	is_battle_over = false
	winner_faction_id = 0
	result_reason = ""
	achieved_stars = 0
	initial_player_total_hp = 0
	initial_enemy_unit_count = 0

	turn_order.clear()
	active_faction_index = 0
	units_by_id.clear()
	units_order.clear()
	factions.clear()
	triggered_event_ids.clear()
	last_event_outputs.clear()
	command_history.clear()
	combat_log.clear()

	if p_stage == null:
		return

	map_state.init_from_stage(p_stage, p_reg)
	navigator.sync_graph(map_state)

	for sf: StageFactionDef in p_stage.factions:
		if sf == null:
			continue
		factions[sf.faction_id] = {
			"faction_id": sf.faction_id,
			"display_name": sf.display_name,
			"is_player": sf.is_player,
			"ai_archetype_id": sf.ai_archetype_id,
			"coin": sf.start_coin,
			"food": sf.start_food,
			"tech": sf.start_tech,
			"mana": sf.start_mana,
			"tech_levels": {"weapons": 0, "armor": 0, "logistics": 0},
			"tactic_cooldowns": {},
			"allies": [],
		}
		turn_order.append(sf.faction_id)

	var lv_tbl: UnitLevelTableDef = p_reg.unit_level_table if p_reg != null else null
	for pl: UnitPlacementDef in p_stage.placements:
		if pl == null:
			continue
		var troop: TroopDef = p_reg.get_troop(pl.troop_id) if p_reg != null else null
		if troop == null:
			continue
		var gen: GeneralDef = p_reg.get_general(pl.general_id) if (p_reg != null and pl.general_id > 0) else null
		var unit := BattleUnit.new()
		unit.setup(pl.unit_id, pl.faction_id, troop, HexMath.odd_r_to_axial(pl.hex_odd_r), pl.num_stacks, gen, lv_tbl, pl.facing_dir)
		if pl.initial_level > 1:
			unit.level = clampi(pl.initial_level, 1, 6)
			unit.recalculate_max_hp(lv_tbl)
			unit.cur_hp = unit.total_max_hp
		unit.combat_state.morale = clampi(pl.initial_morale, 0, 3)
		if pl.is_invisible:
			unit.combat_state.is_invisible = true
		register_unit(unit)
		if unit.faction_id == p_stage.player_faction_id:
			initial_player_total_hp += unit.total_max_hp
		elif not get_allied_factions(p_stage.player_faction_id).has(unit.faction_id):
			initial_enemy_unit_count += 1

	for fid: int in turn_order:
		map_state.recompute_fog(fid, get_allied_factions(fid))


func register_unit(unit: BattleUnit) -> void:
	if unit == null:
		return
	units_by_id[unit.unit_id] = unit
	if not units_order.has(unit.unit_id):
		units_order.append(unit.unit_id)
	map_state.register_unit(unit.to_map_presence())


func sync_unit_presence(unit: BattleUnit) -> void:
	if unit == null:
		return
	var p: BattleMapState.MapUnitPresence = map_state.get_unit(unit.unit_id)
	if not unit.is_alive():
		if p != null:
			map_state.remove_unit(unit.unit_id)
		return
	if p == null:
		map_state.register_unit(unit.to_map_presence())
		return
	var old_hex: Vector2i = p.hex
	unit.sync_to_presence(p)
	if old_hex != unit.hex:
		p.hex = old_hex
		map_state.move_unit(unit.unit_id, unit.hex)


func sync_all_presences() -> void:
	for uid: int in units_order:
		sync_unit_presence(units_by_id[uid] as BattleUnit)


func get_active_faction_id() -> int:
	if turn_order.is_empty():
		return 1
	return turn_order[clampi(active_faction_index, 0, turn_order.size() - 1)]


func get_unit(unit_id: int) -> BattleUnit:
	return units_by_id.get(unit_id, null) as BattleUnit


func get_next_unit_id() -> int:
	var max_id: int = 999
	for uid: int in units_order:
		if uid > max_id:
			max_id = uid
	return max_id + 1


func get_unit_at(hex: Vector2i) -> BattleUnit:
	for uid: int in units_order:
		var u: BattleUnit = units_by_id[uid] as BattleUnit
		if u != null and u.is_alive() and u.hex == hex:
			return u
	return null


func get_all_units() -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for uid: int in units_order:
		out.append(units_by_id[uid] as BattleUnit)
	return out


func get_faction_units(faction_id: int, alive_only: bool = true) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for uid: int in units_order:
		var u: BattleUnit = units_by_id[uid] as BattleUnit
		if u != null and u.faction_id == faction_id and (not alive_only or u.is_alive()):
			out.append(u)
	return out


func get_allied_factions(faction_id: int) -> Array[int]:
	var out: Array[int] = []
	var f_data: Dictionary = factions.get(faction_id, {}) as Dictionary
	for item: Variant in (f_data.get("allies", []) as Array):
		out.append(int(item))
	return out


func is_faction_starving(faction_id: int) -> bool:
	if not enable_economy:
		return false
	var f_data: Dictionary = factions.get(faction_id, {}) as Dictionary
	return int(f_data.get("food", 0)) < 0


func compute_state_fingerprint() -> String:
	var parts: PackedStringArray = [
		"r=%d" % current_round,
		"f=%d" % get_active_faction_id(),
		"over=%s:%d:%s" % [str(is_battle_over), winner_faction_id, result_reason],
		"crng=%s" % combat_rng.get_state_str(),
		"arng=%s" % ai_rng.get_state_str(),
	]
	var sorted_uids: Array[int] = units_order.duplicate()
	sorted_uids.sort()
	for uid: int in sorted_uids:
		var u: BattleUnit = units_by_id[uid] as BattleUnit
		parts.append("u%d=%d,%d:%d/%d/%d:s%d:l%de%d:m%d:mp%d:mv%d:ac%d" % [
			uid, u.hex.x, u.hex.y, u.cur_hp, u.total_max_hp, u.single_max_hp,
			u.num_stacks, u.level, u.exp, u.combat_state.get_effective_morale(),
			u.current_mp, int(u.has_moved), int(u.has_acted),
		])
	var facs: Array[BattleMapState.FacilityInstance] = map_state.get_all_facilities()
	facs.sort_custom(func(a: BattleMapState.FacilityInstance, b: BattleMapState.FacilityInstance) -> bool:
		return str(a.facility_instance_id) < str(b.facility_instance_id)
	)
	for fac: BattleMapState.FacilityInstance in facs:
		parts.append("fac:%s=%d:%d:L%d:u%d" % [str(fac.facility_instance_id), fac.owner_faction_id, fac.building_hp, fac.city_level, fac.turns_unrobbed])
	if enable_economy:
		var sorted_fids: Array = factions.keys()
		sorted_fids.sort()
		for fid_v: Variant in sorted_fids:
			var fd: Dictionary = factions[fid_v] as Dictionary
			var tl: Dictionary = fd.get("tech_levels", {}) as Dictionary
			parts.append("eco%d=%d:%d:%d:%d:t%d/%d/%d" % [
				int(fid_v), int(fd.get("coin", 0)), int(fd.get("food", 0)), int(fd.get("tech", 0)), int(fd.get("mana", 0)),
				int(tl.get("weapons", 0)), int(tl.get("armor", 0)), int(tl.get("logistics", 0)),
			])
	return "|".join(parts)
