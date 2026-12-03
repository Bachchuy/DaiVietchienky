class_name BattleMapState
extends RefCounted
## Pure tactical hex map state, unified military/civilian facilities, and 3-state FogDisk (GDD v4.0 §5.2-5.5).

enum TerrainType { PLAINS = 0, FOREST = 1, HILLS = 2, SWAMP = 3, SHALLOW_RIVER = 4, DEEP_WATER = 5, FORT = 6, ROAD_PORT = 7, STAKED_WATER = 8, HIGH_MOUNTAIN = 9 }
enum FogState { UNEXPLORED = 0, SHROUDED = 1, VISIBLE = 2 }

const IMPASSABLE: int = -1
const TERRAIN_REDUCTION_PCT: Dictionary = {
	TerrainType.FOREST: 20, TerrainType.HILLS: 15, TerrainType.SWAMP: -10,
	TerrainType.FORT: 25, TerrainType.STAKED_WATER: -15,
}
const CAV_MOVE_COSTS: Dictionary = {
	TerrainType.PLAINS: 2, TerrainType.FOREST: 4, TerrainType.HILLS: 5, TerrainType.SWAMP: 6,
	TerrainType.SHALLOW_RIVER: 5, TerrainType.FORT: 3, TerrainType.ROAD_PORT: 1,
}
const INF_MOVE_COSTS: Dictionary = {
	TerrainType.PLAINS: 2, TerrainType.FOREST: 3, TerrainType.HILLS: 4, TerrainType.SWAMP: 4,
	TerrainType.SHALLOW_RIVER: 4, TerrainType.FORT: 2, TerrainType.ROAD_PORT: 1,
}

class FacilityInstance extends RefCounted:
	var facility_instance_id: StringName = &""
	var facility_type: StringName = &""
	var display_name: String = ""
	var owner_faction_id: int = 0
	var hex: Vector2i = Vector2i.ZERO
	var footprint_radius: int = 0
	var max_hp: int = 0
	var building_hp: int = 0
	var defense: int = 0
	var facility_red_pct: int = 0
	var army_recovery: int = 0
	var city_recovery: int = 0
	var vision_range: int = 2
	var is_military: bool = false
	var capturable_by_land: bool = true
	var capturable_by_naval: bool = false
	var is_objective: bool = false
	var city_level: int = 1
	var turns_unrobbed: int = 1
	var just_captured_by_faction: int = 0
	var building_slots: Array[Dictionary] = [{"lvl": 0, "s0": false, "s1": false}, {"lvl": 0, "s0": false, "s1": false}, {"lvl": 0, "s0": false, "s1": false}, {"lvl": 0, "s0": false, "s1": false}, {"lvl": 0, "s0": false, "s1": false}]

	func has_active_wall() -> bool:
		return is_military and max_hp > 0 and building_hp > 0

	func get_footprint_hexes() -> Array[Vector2i]:
		return [hex] if footprint_radius <= 0 else HexMath.collect_hex_disk(hex, footprint_radius)

	func is_center_hex(h: Vector2i) -> bool:
		return h == hex

	func is_damaged() -> bool:
		return max_hp > 0 and building_hp < max_hp

	func apply_building_damage(dmg: int) -> int:
		if max_hp <= 0 or dmg <= 0:
			return 0
		var before: int = building_hp
		building_hp = maxi(0, building_hp - dmg)
		return before - building_hp

	func recover_building_hp() -> int:
		if not is_military or max_hp <= 0 or city_recovery <= 0:
			return 0
		var before: int = building_hp
		building_hp = mini(max_hp, building_hp + city_recovery)
		return building_hp - before

class MapUnitPresence extends RefCounted:
	var unit_id: int = 0
	var faction_id: int = 0
	var hex: Vector2i = Vector2i.ZERO
	var troop_def: TroopDef = null
	var general_fond_terrain: int = -1
	var is_alive: bool = true
	var is_chaos: bool = false
	var is_invisible: bool = false
	var is_embarked: bool = false
	var revealed_for_factions: Array[int] = []

var width: int = 0
var height: int = 0
var enable_fog: bool = false
var _all_hexes: Array[Vector2i] = []
var _terrains: Dictionary = {}
var _facilities_by_hex: Dictionary = {}
var _facilities_by_id: Dictionary = {}
var _facilities_list: Array[FacilityInstance] = []
var _units_by_id: Dictionary = {}
var _units_by_hex: Dictionary = {}
var _named_areas: Dictionary = {}
var _fog_visible: Dictionary = {}
var _fog_explored: Dictionary = {}

func init_empty(p_width: int, p_height: int, default_terrain: int = TerrainType.PLAINS, p_enable_fog: bool = false) -> void:
	width = p_width
	height = p_height
	enable_fog = p_enable_fog
	_all_hexes.clear(); _terrains.clear(); _facilities_by_hex.clear(); _facilities_by_id.clear(); _facilities_list.clear()
	_units_by_id.clear(); _units_by_hex.clear(); _named_areas.clear(); _fog_visible.clear(); _fog_explored.clear()
	for row: int in range(height):
		for col: int in range(width):
			var axial: Vector2i = HexMath.odd_r_to_axial(Vector2i(col, row))
			_all_hexes.append(axial)
			_terrains[axial] = default_terrain

func init_from_stage(stage: StageDef, registry: DataRegistry) -> void:
	init_empty(stage.map_width, stage.map_height, stage.default_terrain, stage.enable_fog)
	if stage.use_master_map_base and not stage.master_map_path.is_empty() and ResourceLoader.exists(stage.master_map_path):
		var master_map: WorldMapDef = ResourceLoader.load(stage.master_map_path) as WorldMapDef
		if master_map != null:
			var crop: Dictionary = master_map.extract_crop(stage.crop_origin_odd_r, stage.map_width, stage.map_height)
			var crop_terrains: PackedByteArray = crop.get("terrain_cells", PackedByteArray()) as PackedByteArray
			for r: int in range(stage.map_height):
				for c: int in range(stage.map_width):
					var idx: int = r * stage.map_width + c
					if idx < crop_terrains.size():
						set_terrain(HexMath.odd_r_to_axial(Vector2i(c, r)), int(crop_terrains[idx]))
	for ov: TerrainOverrideDef in stage.terrain_overrides:
		if ov != null:
			set_terrain(HexMath.odd_r_to_axial(ov.hex_odd_r), ov.terrain_type)
	for sf: StageFacilityDef in stage.facilities:
		if sf == null:
			continue
		var fac_def: FacilityDef = registry.get_facility(sf.facility_type) if registry != null else null
		var inst := FacilityInstance.new()
		inst.facility_instance_id = sf.facility_instance_id
		inst.facility_type = sf.facility_type
		inst.owner_faction_id = sf.owner_faction_id
		inst.hex = HexMath.odd_r_to_axial(sf.hex_odd_r)
		inst.footprint_radius = sf.hex_footprint_radius if sf.hex_footprint_radius >= 0 else (fac_def.hex_footprint_radius if fac_def != null else 0)
		inst.is_objective = sf.is_objective
		if fac_def != null:
			inst.display_name = sf.display_name if not sf.display_name.is_empty() else fac_def.display_name
			inst.max_hp = fac_def.max_hp; inst.defense = fac_def.defense
			inst.facility_red_pct = fac_def.facility_red_pct; inst.army_recovery = fac_def.army_recovery
			inst.city_recovery = fac_def.city_recovery; inst.vision_range = fac_def.vision_range
			inst.is_military = fac_def.is_military; inst.capturable_by_land = fac_def.capturable_by_land
			inst.capturable_by_naval = fac_def.capturable_by_naval
		else:
			inst.display_name = sf.display_name
		inst.building_hp = sf.initial_hp if sf.initial_hp >= 0 else inst.max_hp
		add_facility(inst)

	for area: NamedAreaDef in stage.named_areas:
		if area == null:
			continue
		var axial_cells: Array[Vector2i] = []
		for odd_cell: Vector2i in area.cells_odd_r:
			var ax: Vector2i = HexMath.odd_r_to_axial(odd_cell)
			if is_valid_hex(ax):
				axial_cells.append(ax)
		_named_areas[area.area_id] = axial_cells

func is_valid_hex(hex: Vector2i) -> bool:
	return _terrains.has(hex)

func get_all_hexes() -> Array[Vector2i]:
	return _all_hexes.duplicate()

func get_terrain(hex: Vector2i) -> int:
	return int(_terrains.get(hex, TerrainType.PLAINS))

func set_terrain(hex: Vector2i, terrain: int) -> void:
	if _terrains.has(hex):
		_terrains[hex] = terrain

static func is_water_terrain(t: int) -> bool: return t == TerrainType.SHALLOW_RIVER or t == TerrainType.DEEP_WATER or t == TerrainType.STAKED_WATER

static func get_terrain_reduction_pct(terrain: int, domain: int = TroopDef.Domain.LAND) -> int:
	return (0 if domain == TroopDef.Domain.NAVAL else -10) if terrain == TerrainType.SHALLOW_RIVER else int(TERRAIN_REDUCTION_PCT.get(terrain, 0))


static func get_base_move_cost(
		terrain: int,
		troop_def: TroopDef,
		is_embarked: bool = false,
		is_friendly_stakes: bool = false
) -> int:
	if troop_def == null:
		return IMPASSABLE
	if troop_def.domain == TroopDef.Domain.NAVAL:
		match terrain:
			TerrainType.SWAMP: return 4
			TerrainType.SHALLOW_RIVER: return 3 if troop_def.defense_mode >= TroopDef.DefenseMode.HEAVY else 2
			TerrainType.DEEP_WATER, TerrainType.ROAD_PORT: return 2
			TerrainType.STAKED_WATER: return 2 if is_friendly_stakes else 4
			_: return IMPASSABLE
	if is_embarked and (terrain == TerrainType.DEEP_WATER or terrain == TerrainType.SHALLOW_RIVER or terrain == TerrainType.STAKED_WATER or terrain == TerrainType.ROAD_PORT):
		if terrain == TerrainType.STAKED_WATER: return 2 if is_friendly_stakes else 4
		return 2 if terrain == TerrainType.ROAD_PORT else 3
	if troop_def.command_branch == TroopDef.CommandBranch.CAVALRY or troop_def.command_branch == TroopDef.CommandBranch.SIEGE:
		return int(CAV_MOVE_COSTS.get(terrain, IMPASSABLE))
	if terrain == TerrainType.SHALLOW_RIVER and troop_def.domain == TroopDef.Domain.AMPHIBIOUS:
		return 2
	return int(INF_MOVE_COSTS.get(terrain, IMPASSABLE))


func get_terrain_move_cost(hex: Vector2i, unit: MapUnitPresence, friendly_stakes_factions: Array[int] = []) -> int:
	if not is_valid_hex(hex) or unit == null or unit.troop_def == null:
		return IMPASSABLE
	var terrain: int = get_terrain(hex)
	var friendly_stakes: bool = friendly_stakes_factions.has(unit.faction_id)
	var cost: int = get_base_move_cost(terrain, unit.troop_def, unit.is_embarked, friendly_stakes)
	if cost == IMPASSABLE:
		return IMPASSABLE
	var has_fond: bool = (unit.troop_def.fond_terrain == terrain) or (unit.general_fond_terrain == terrain)
	if has_fond:
		return maxi(1, cost - 1)
	return cost


func add_facility(fac: FacilityInstance) -> void:
	if fac == null or not is_valid_hex(fac.hex):
		return
	if not _facilities_list.has(fac):
		_facilities_list.append(fac)
	for fh: Vector2i in fac.get_footprint_hexes():
		if is_valid_hex(fh):
			_facilities_by_hex[fh] = fac
	if not fac.facility_instance_id.is_empty():
		_facilities_by_id[fac.facility_instance_id] = fac


func get_facility_at(hex: Vector2i) -> FacilityInstance:
	return _facilities_by_hex.get(hex, null) as FacilityInstance


func get_facility_by_id(id: StringName) -> FacilityInstance:
	return _facilities_by_id.get(id, null) as FacilityInstance


func get_all_facilities() -> Array[FacilityInstance]:
	return _facilities_list.duplicate()


func can_capture_facility(fac: FacilityInstance, unit: MapUnitPresence, at_hex: Vector2i = Vector2i(-99999, -99999)) -> bool:
	if fac == null or unit == null or unit.troop_def == null or not unit.is_alive:
		return false
	if at_hex.x > -90000 and at_hex != fac.hex:
		return false
	if fac.owner_faction_id == unit.faction_id:
		return false
	if unit.troop_def.domain == TroopDef.Domain.NAVAL:
		return fac.capturable_by_naval
	return fac.capturable_by_land or (fac.facility_type == &"Dock")


func capture_facility(hex: Vector2i, new_owner_faction_id: int) -> bool:
	var fac: FacilityInstance = get_facility_at(hex)
	if fac == null or hex != fac.hex:
		return false
	if fac.owner_faction_id != new_owner_faction_id and fac.turns_unrobbed > 0:
		fac.just_captured_by_faction = new_owner_faction_id
	fac.owner_faction_id = new_owner_faction_id
	return true

func get_named_area(area_id: StringName) -> Array[Vector2i]:
	var raw: Variant = _named_areas.get(area_id, [])
	var out: Array[Vector2i] = []
	for h: Variant in (raw as Array):
		out.append(h as Vector2i)
	return out

func register_unit(unit: MapUnitPresence) -> void:
	if unit == null or not is_valid_hex(unit.hex):
		return
	_units_by_id[unit.unit_id] = unit
	if unit.is_alive:
		_units_by_hex[unit.hex] = unit

func move_unit(unit_id: int, new_hex: Vector2i) -> void:
	var unit: MapUnitPresence = get_unit(unit_id)
	if unit == null or not is_valid_hex(new_hex):
		return
	if _units_by_hex.get(unit.hex, null) == unit:
		_units_by_hex.erase(unit.hex)
	unit.hex = new_hex
	if unit.is_alive:
		_units_by_hex[new_hex] = unit

func remove_unit(unit_id: int) -> void:
	var unit: MapUnitPresence = get_unit(unit_id)
	if unit == null:
		return
	unit.is_alive = false
	if _units_by_hex.get(unit.hex, null) == unit:
		_units_by_hex.erase(unit.hex)
	_units_by_id.erase(unit_id)

func get_unit(unit_id: int) -> MapUnitPresence:
	return _units_by_id.get(unit_id, null) as MapUnitPresence

func get_unit_at(hex: Vector2i) -> MapUnitPresence:
	return _units_by_hex.get(hex, null) as MapUnitPresence

func get_all_units() -> Array[MapUnitPresence]:
	var out: Array[MapUnitPresence] = []
	for u: Variant in _units_by_id.values():
		out.append(u as MapUnitPresence)
	return out

func compute_unit_vision_range(unit: MapUnitPresence) -> int:
	if unit == null or unit.troop_def == null:
		return 2
	var bonus: int = 1 if get_terrain(unit.hex) == TerrainType.HILLS else 0
	return unit.troop_def.vision_range + bonus

func _reveal_disk(center: Vector2i, radius: int, vis: Dictionary, exp_map: Dictionary) -> void:
	for h: Vector2i in HexMath.collect_hex_disk(center, radius):
		if is_valid_hex(h):
			vis[h] = true
			exp_map[h] = true

func recompute_fog(faction_id: int, allied_factions: Array[int] = []) -> Array[Vector2i]:
	var prev_vis: Dictionary = _fog_visible.get(faction_id, {}) as Dictionary
	var new_vis: Dictionary = {}
	var exp_map: Dictionary = _fog_explored.get(faction_id, {}) as Dictionary
	var newly_visible: Array[Vector2i] = []

	for u: MapUnitPresence in get_all_units():
		if u.is_alive and (u.faction_id == faction_id or allied_factions.has(u.faction_id)):
			_reveal_disk(u.hex, compute_unit_vision_range(u), new_vis, exp_map)

	for fac: FacilityInstance in get_all_facilities():
		if fac.owner_faction_id == faction_id or allied_factions.has(fac.owner_faction_id):
			for fh: Vector2i in fac.get_footprint_hexes():
				if is_valid_hex(fh):
					_reveal_disk(fh, fac.vision_range, new_vis, exp_map)

	for h_var: Variant in new_vis.keys():
		var h: Vector2i = h_var as Vector2i
		if not prev_vis.has(h):
			newly_visible.append(h)

	_fog_visible[faction_id] = new_vis
	_fog_explored[faction_id] = exp_map
	return newly_visible


func get_fog_state(faction_id: int, hex: Vector2i) -> int:
	if not enable_fog:
		return FogState.VISIBLE
	var vis: Dictionary = _fog_visible.get(faction_id, {}) as Dictionary
	if vis.has(hex):
		return FogState.VISIBLE
	var exp_map: Dictionary = _fog_explored.get(faction_id, {}) as Dictionary
	if exp_map.has(hex):
		return FogState.SHROUDED
	return FogState.UNEXPLORED


func reveal_unit_to_faction(unit_id: int, faction_id: int) -> void:
	var u: MapUnitPresence = get_unit(unit_id)
	if u != null and not u.revealed_for_factions.has(faction_id):
		u.revealed_for_factions.append(faction_id)


func is_unit_visible_to(target: MapUnitPresence, viewer_faction_id: int, allied_factions: Array[int] = []) -> bool:
	if target == null or not target.is_alive:
		return false
	if target.faction_id == viewer_faction_id or allied_factions.has(target.faction_id):
		return true
	if enable_fog and get_fog_state(viewer_faction_id, target.hex) != FogState.VISIBLE:
		return false
	var terrain: int = get_terrain(target.hex)
	if target.is_invisible and (terrain == TerrainType.FOREST or terrain == TerrainType.SWAMP):
		if target.revealed_for_factions.has(viewer_faction_id):
			return true
		for u: MapUnitPresence in get_all_units():
			if not u.is_alive:
				continue
			if u.faction_id == viewer_faction_id or allied_factions.has(u.faction_id):
				if HexMath.hex_distance(u.hex, target.hex) <= 1:
					return true
		return false
	return true


func can_target_in_range(attacker: MapUnitPresence, target: MapUnitPresence, allied_factions: Array[int] = []) -> bool:
	## GDD v4.0 §5.5.3: No physical LOS blocking by hills/forests; valid if in [min_range, max_range] & visible.
	if attacker == null or target == null or attacker.troop_def == null or not attacker.is_alive or not target.is_alive:
		return false
	if not is_unit_visible_to(target, attacker.faction_id, allied_factions):
		return false
	var dist: int = HexMath.hex_distance(attacker.hex, target.hex)
	return dist >= attacker.troop_def.min_range and dist <= attacker.troop_def.max_range


func _export_fog_dict(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for fid: Variant in src.keys():
		var cells: Array[Vector2i] = []
		for h: Variant in (src[fid] as Dictionary).keys():
			cells.append(h as Vector2i)
		out[fid] = cells
	return out


func _import_fog_dict(src: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for fid: Variant in src.keys():
		var m: Dictionary = {}
		for h: Variant in (src[fid] as Array):
			m[h as Vector2i] = true
		out[int(fid)] = m
	return out


func export_fog_state() -> Dictionary:
	return {"visible": _export_fog_dict(_fog_visible), "explored": _export_fog_dict(_fog_explored)}


func import_fog_state(data: Dictionary) -> void:
	_fog_visible = _import_fog_dict(data.get("visible", {}) as Dictionary)
	_fog_explored = _import_fog_dict(data.get("explored", {}) as Dictionary)
