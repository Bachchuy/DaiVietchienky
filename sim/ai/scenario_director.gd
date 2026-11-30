class_name ScenarioDirector
extends RefCounted
## Translates StageDef victory/defeat objectives and leader protection targets for AI evaluation (GDD v4.0 §6.2).

var faction_id: int = 2
var objective_hexes: Array[Vector2i] = []
var priority_enemy_general_ids: Array[int] = []
var friendly_leader_unit: BattleUnit = null
var _view: AIVisibleMapView = null


static func build(ctx: BattleContext, view: AIVisibleMapView) -> ScenarioDirector:
	var dir := ScenarioDirector.new()
	dir._view = view
	if ctx == null or view == null:
		return dir
	dir.faction_id = view.faction_id

	var player_fid: int = ctx.stage_def.player_faction_id if ctx.stage_def != null else 1
	var is_player_side: bool = (view.faction_id == player_fid) or ctx.get_allied_factions(player_fid).has(view.faction_id)
	var protect_general_ids: Array[int] = []

	if ctx.stage_def != null:
		for v_cond: StageConditionDef in ctx.stage_def.victory_conditions:
			if v_cond == null:
				continue
			if v_cond.condition_type == &"defeat_general_and_hold":
				var gid: int = int(v_cond.target_id)
				if gid > 0:
					if is_player_side:
						dir.priority_enemy_general_ids.append(gid)
					else:
						protect_general_ids.append(gid)

		for d_cond: StageConditionDef in ctx.stage_def.defeat_conditions:
			if d_cond == null:
				continue
			if d_cond.condition_type == &"general_defeated":
				var gid: int = int(d_cond.target_id)
				if gid > 0:
					if is_player_side:
						protect_general_ids.append(gid)
					else:
						dir.priority_enemy_general_ids.append(gid)

	# Strategic facility targets: prioritize objective facilities belonging to enemies (or threatened friendly objectives).
	for fac: BattleMapState.FacilityInstance in view.facilities:
		if fac.is_objective:
			if is_player_side:
				dir.objective_hexes.append(fac.hex)
			elif view.is_enemy_faction(fac.owner_faction_id):
				dir.objective_hexes.append(fac.hex)
	if dir.objective_hexes.is_empty():
		for fac: BattleMapState.FacilityInstance in view.facilities:
			if view.is_enemy_faction(fac.owner_faction_id):
				dir.objective_hexes.append(fac.hex)

	# Locate friendly leader unit to defend / protect flanks around.
	for u: BattleUnit in view.friendly_units:
		if u.general_def == null:
			continue
		if protect_general_ids.has(u.general_def.general_id):
			dir.friendly_leader_unit = u
			break
		if dir.friendly_leader_unit == null:
			dir.friendly_leader_unit = u

	return dir


func is_objective_hex(hex: Vector2i) -> bool:
	return objective_hexes.has(hex)


func get_nearest_objective_hex(from_hex: Vector2i) -> Vector2i:
	if objective_hexes.is_empty():
		return from_hex
	var best_hex: Vector2i = objective_hexes[0]
	var best_dist: int = HexMath.hex_distance(from_hex, best_hex)
	for h: Vector2i in objective_hexes:
		var d: int = HexMath.hex_distance(from_hex, h)
		if d < best_dist:
			best_dist = d
			best_hex = h
	return best_hex


func is_priority_enemy_general(u: BattleUnit) -> bool:
	if u == null or u.general_def == null:
		return false
	return priority_enemy_general_ids.has(u.general_def.general_id)


func get_nearest_friendly_recovery_facility(from_hex: Vector2i) -> BattleMapState.FacilityInstance:
	if _view == null:
		return null
	var best_fac: BattleMapState.FacilityInstance = null
	var best_dist: int = 999999
	for fac: BattleMapState.FacilityInstance in _view.facilities:
		if not _view.is_enemy_faction(fac.owner_faction_id) and fac.owner_faction_id != 0 and fac.army_recovery > 0:
			var d: int = HexMath.hex_distance(from_hex, fac.hex)
			if d < best_dist:
				best_dist = d
				best_fac = fac
	return best_fac
