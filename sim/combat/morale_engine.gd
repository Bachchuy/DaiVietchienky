class_name MoraleEngine
extends RefCounted
## Pure static engine for Flanking, TrappedLevel (0..3), CommandAura, and Death/Decapitation morale shocks (GDD v4.0 §3.7 & §4.3).


static func _direction_toward(from_hex: Vector2i, to_hex: Vector2i) -> int:
	var direct: int = HexMath.direction_between(from_hex, to_hex)
	if direct >= 0:
		return direct
	var delta: Vector2 = HexMath.axial_to_pixel(to_hex, 48.0) - HexMath.axial_to_pixel(from_hex, 48.0)
	if delta.length_squared() <= 0.0001:
		return 0
	var norm: Vector2 = delta.normalized()
	var best_dir: int = 0
	var best_dot: float = -2.0
	for dir_idx: int in range(6):
		var dir_vec: Vector2 = HexMath.axial_to_pixel(HexMath.DIRECTIONS[dir_idx], 48.0).normalized()
		var dot_val: float = norm.dot(dir_vec)
		if dot_val > best_dot:
			best_dot = dot_val
			best_dir = dir_idx
	return best_dir


static func _is_same_side(faction_a: int, faction_b: int, allies_of_a: Array[int]) -> bool:
	return faction_a == faction_b or allies_of_a.has(faction_b)


static func is_flanking_attack(
		attacker: BattleUnit,
		defender: BattleUnit,
		all_units: Array[BattleUnit],
		attacker_allies: Array[int] = []
) -> bool:
	if attacker == null or defender == null or not attacker.is_alive() or not defender.is_alive():
		return false
	var atk_dir: int = _direction_toward(defender.hex, attacker.hex)
	for ally: BattleUnit in all_units:
		if ally == null or ally == attacker or not ally.is_alive() or ally.combat_state.is_chaos():
			continue
		if not _is_same_side(attacker.faction_id, ally.faction_id, attacker_allies):
			continue
		if HexMath.hex_distance(ally.hex, defender.hex) != 1:
			continue
		var ally_dir: int = HexMath.direction_between(defender.hex, ally.hex)
		if ally_dir < 0:
			continue
		var diff: int = posmod(ally_dir - atk_dir, 6)
		if diff == 2 or diff == 3 or diff == 4:
			return true
	return false


static func evaluate_trapped_level(
		unit: BattleUnit,
		map: BattleMapState,
		all_units: Array[BattleUnit],
		unit_allies: Array[int] = []
) -> int:
	if unit == null or not unit.is_alive():
		return 0
	var by_hex: Dictionary = {}
	for u: BattleUnit in all_units:
		if u != null and u.is_alive():
			by_hex[u.hex] = u

	var presence: BattleMapState.MapUnitPresence = unit.to_map_presence()
	var adj_enemies: int = 0
	var blocked_count: int = 0
	var enemy_dirs: Array[bool] = [false, false, false, false, false, false]

	for dir_idx: int in range(6):
		var nb: Vector2i = unit.hex + HexMath.DIRECTIONS[dir_idx]
		var occ: BattleUnit = by_hex.get(nb, null) as BattleUnit
		if occ != null and not _is_same_side(unit.faction_id, occ.faction_id, unit_allies):
			if not occ.combat_state.is_chaos():
				adj_enemies += 1
				enemy_dirs[dir_idx] = true
			blocked_count += 1
		elif map != null:
			if not map.is_valid_hex(nb) or map.get_terrain_move_cost(nb, presence) == BattleMapState.IMPASSABLE:
				blocked_count += 1

	if adj_enemies < 2 or blocked_count <= 1:
		return 0
	if blocked_count == 6:
		return 3

	var has_180_pincer: bool = false
	for d: int in range(3):
		if enemy_dirs[d] and enemy_dirs[HexMath.opposite_direction(d)]:
			has_180_pincer = true
			break
	if has_180_pincer or (adj_enemies >= 3 and blocked_count >= 4):
		return 2
	return 1


static func apply_trapped_effect(unit: BattleUnit, trapped_level: int, is_turn_end: bool = false) -> int:
	if unit == null or not unit.is_alive():
		return 0
	unit.combat_state.trapped_level = trapped_level
	if trapped_level >= 2:
		unit.combat_state.apply_chaos(1)
	elif trapped_level == 1 and is_turn_end:
		unit.combat_state.shift_morale(-1)
	return unit.combat_state.get_effective_morale()


static func get_best_aura_bonuses(
		unit: BattleUnit,
		all_units: Array[BattleUnit],
		unit_allies: Array[int] = []
) -> Dictionary:
	var deepen_pct: int = 0
	var resist_pct: int = 0
	var prevents_shock: bool = false
	if unit == null or not unit.is_alive():
		return {"deepen_pct": 0, "resist_pct": 0, "prevents_ally_death_shock": false}

	for ally: BattleUnit in all_units:
		if ally == null or not ally.is_alive() or ally.general_def == null or ally.combat_state.is_chaos():
			continue
		if not _is_same_side(unit.faction_id, ally.faction_id, unit_allies):
			continue
		if HexMath.hex_distance(unit.hex, ally.hex) <= ally.general_def.aura_radius_hex:
			deepen_pct = maxi(deepen_pct, ally.general_def.aura_deepen_pct)
			resist_pct = maxi(resist_pct, ally.general_def.aura_resist_pct)
			prevents_shock = prevents_shock or ally.general_def.aura_prevents_ally_death_shock

	return {
		"deepen_pct": deepen_pct,
		"resist_pct": resist_pct,
		"prevents_ally_death_shock": prevents_shock,
	}


static func on_unit_killed(
		killer: BattleUnit,
		victim: BattleUnit,
		all_units: Array[BattleUnit],
		killer_allies: Array[int] = [],
		victim_allies: Array[int] = []
) -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	if victim == null:
		return changes

	if killer != null and killer.is_alive():
		var new_m: int = killer.combat_state.shift_morale(1)
		changes.append({"unit_id": killer.unit_id, "reason": "kill", "morale": new_m})

	var victim_has_general: bool = victim.general_def != null
	var gen_shock_radius: int = (3 if victim.general_def.is_commander_in_chief else 2) if victim_has_general else 0

	for u: BattleUnit in all_units:
		if u == null or u == victim or not u.is_alive():
			continue
		var dist: int = HexMath.hex_distance(u.hex, victim.hex)
		if _is_same_side(victim.faction_id, u.faction_id, victim_allies):
			if dist <= 1:
				var aura: Dictionary = get_best_aura_bonuses(u, all_units, victim_allies)
				if not bool(aura.get("prevents_ally_death_shock", false)):
					var m1: int = u.combat_state.shift_morale(-1)
					changes.append({"unit_id": u.unit_id, "reason": "neighbor_dead", "morale": m1})
			if victim_has_general and dist <= gen_shock_radius:
				var m2: int = u.combat_state.shift_morale(-1)
				changes.append({"unit_id": u.unit_id, "reason": "general_defeated_shock", "morale": m2})
		elif victim_has_general and killer != null and u != killer:
			if _is_same_side(killer.faction_id, u.faction_id, killer_allies) and dist <= 2:
				var m3: int = u.combat_state.shift_morale(1)
				changes.append({"unit_id": u.unit_id, "reason": "enemy_general_slain", "morale": m3})

	return changes


## Re-evaluates TrappedLevel on enemy units adjacent to a unit's origin or destination hex after marching.
static func update_adjacent_enemy_trapped(
		mover: BattleUnit,
		from_hex: Vector2i,
		final_hex: Vector2i,
		map: BattleMapState,
		all_units: Array[BattleUnit],
		mover_allies: Array[int],
		allies_fn: Callable = Callable()
) -> Dictionary:
	var updated_units: Array[BattleUnit] = []
	var newly_chaos_hexes: Array[Vector2i] = []
	if mover == null or not mover.is_alive():
		return {"updated_units": updated_units, "chaos_hexes": newly_chaos_hexes}

	for eu: BattleUnit in all_units:
		if eu == null or not eu.is_alive() or _is_same_side(mover.faction_id, eu.faction_id, mover_allies):
			continue
		if HexMath.hex_distance(eu.hex, from_hex) != 1 and HexMath.hex_distance(eu.hex, final_hex) != 1:
			continue
		var was_chaos: bool = eu.combat_state.is_chaos()
		var eu_allies: Array[int] = (allies_fn.call(eu.faction_id) as Array[int]) if allies_fn.is_valid() else ([] as Array[int])
		var tl: int = evaluate_trapped_level(eu, map, all_units, eu_allies)
		apply_trapped_effect(eu, tl, false)
		updated_units.append(eu)
		if not was_chaos and eu.combat_state.is_chaos():
			newly_chaos_hexes.append(eu.hex)

	return {"updated_units": updated_units, "chaos_hexes": newly_chaos_hexes}
