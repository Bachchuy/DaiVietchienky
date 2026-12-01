class_name BattleUnit
extends RefCounted
## Runtime unit state with Stack Shrink, 6-level EXP progression, and turn flags (GDD v4.0 §3.2 & §4.2).

const GENERAL_MAX_STACKS: int = 5
## Diminishing-returns HP scaling (% of single_max_hp) by stack count 0..5.
const STACK_HP_CUMULATIVE_PCT: Array[int] = [0, 100, 180, 250, 310, 360]

var unit_id: int = 0
var faction_id: int = 1
var troop_def: TroopDef = null
var general_def: GeneralDef = null
var hex: Vector2i = Vector2i.ZERO
var facing_dir: int = 1

var num_stacks: int = 3
var max_stacks: int = 3
var level: int = 1
var level_cap: int = 6
var exp: int = 0
var exp_mult: float = 1.0

var hp_scale: int = 100
var tech_hp: int = 0
var tech_attack: int = 0
var tech_defense: int = 0
var general_gear_defense: int = 0
var flat_attack: int = 0
var flat_defense: int = 0
var passive_atk_mult: float = 1.0
var passive_def_pct: int = 0
var tactic_atk_pct: int = 0
var tactic_def_pct: int = 0
var tactic_turns_remaining: int = 0

var single_max_hp: int = 100
var total_max_hp: int = 300
var cur_hp: int = 300
var current_mp: int = 0

var has_moved: bool = false
var has_acted: bool = false
var has_used_undo_this_turn: bool = false
var skill_cooldown_remaining: int = 0
var is_embarked: bool = false
var last_ai_behavior: StringName = &""

var combat_state: UnitCombatState = UnitCombatState.new()


static func pct_round(val: int, pct: int) -> int:
	var prod: int = val * pct
	var bias: int = 50 if prod >= 0 else -50
	return int((prod + bias) / 100)


func setup(
		p_unit_id: int,
		p_faction_id: int,
		p_troop: TroopDef,
		p_hex: Vector2i,
		p_stacks: int = 3,
		p_general: GeneralDef = null,
		level_table: UnitLevelTableDef = null,
		p_facing: int = 1
) -> void:
	unit_id = p_unit_id
	faction_id = p_faction_id
	troop_def = p_troop
	general_def = p_general
	hex = p_hex
	facing_dir = -1 if p_facing < 0 else 1
	var base_max: int = troop_def.max_stack if troop_def != null else 3
	max_stacks = maxi(base_max, GENERAL_MAX_STACKS) if general_def != null else base_max
	num_stacks = clampi(p_stacks, 1, max_stacks)
	level = 1
	exp = 0
	combat_state = UnitCombatState.new()
	if troop_def != null and troop_def.has_feature("ambush_forest"):
		combat_state.is_invisible = true
	recalculate_max_hp(level_table)
	cur_hp = total_max_hp


func is_alive() -> bool:
	return cur_hp > 0 and num_stacks > 0


static func get_stack_hp_pct(stacks: int) -> int:
	if stacks <= 0:
		return 0
	if stacks < STACK_HP_CUMULATIVE_PCT.size():
		return STACK_HP_CUMULATIVE_PCT[stacks]
	return STACK_HP_CUMULATIVE_PCT[5] + (stacks - 5) * 50


static func calc_total_max_hp(p_single_hp: int, stacks: int) -> int:
	if stacks <= 0:
		return 0
	return maxi(1, pct_round(maxi(1, p_single_hp), get_stack_hp_pct(stacks)))


func recalculate_max_hp(level_table: UnitLevelTableDef = null) -> void:
	var base_hp: int = troop_def.base_hp if troop_def != null else 100
	var add_hp: int = 0
	if level_table != null:
		var step: UnitLevelStepDef = level_table.get_step(level)
		if step != null:
			add_hp = step.add_hp
	var hp_0: int = pct_round(base_hp, hp_scale) + add_hp + tech_hp
	var gen_hp_pct: int = general_def.general_hp_pct if general_def != null else 0
	single_max_hp = maxi(1, hp_0 + pct_round(hp_0, gen_hp_pct))
	total_max_hp = calc_total_max_hp(single_max_hp, num_stacks) if num_stacks > 0 else 0


func apply_damage(dmg: int) -> Dictionary:
	if dmg <= 0 or not is_alive():
		return {"damage_taken": 0, "stacks_lost": 0, "killed": false}
	var old_hp: int = cur_hp
	var old_stacks: int = num_stacks
	cur_hp = maxi(0, cur_hp - dmg)
	var taken: int = old_hp - cur_hp
	if cur_hp == 0:
		num_stacks = 0
		total_max_hp = 0
		return {"damage_taken": taken, "stacks_lost": old_stacks, "killed": true}

	var new_stacks: int = old_stacks
	for s: int in range(1, old_stacks + 1):
		if cur_hp <= calc_total_max_hp(single_max_hp, s):
			new_stacks = s
			break
	if new_stacks < old_stacks:
		num_stacks = new_stacks
		total_max_hp = calc_total_max_hp(single_max_hp, num_stacks)
	return {"damage_taken": taken, "stacks_lost": old_stacks - num_stacks, "killed": false}


func add_stack() -> int:
	if not is_alive() or num_stacks >= max_stacks:
		return 0
	var old_total: int = total_max_hp
	num_stacks = mini(max_stacks, num_stacks + 1)
	total_max_hp = calc_total_max_hp(single_max_hp, num_stacks)
	var gained: int = maxi(1, total_max_hp - old_total)
	cur_hp = mini(total_max_hp, cur_hp + gained)
	return gained


func heal_hp(amount: int) -> int:
	if not is_alive() or amount <= 0:
		return 0
	var before: int = cur_hp
	cur_hp = mini(total_max_hp, cur_hp + amount)
	return cur_hp - before


func apply_army_recovery(army_recovery_pct: int) -> int:
	if not is_alive() or army_recovery_pct <= 0:
		return 0
	var gain: int = int((total_max_hp * army_recovery_pct) / (maxi(1, num_stacks) * 100))
	return heal_hp(gain)


func get_eff_pct() -> int:
	if not is_alive():
		return 0
	if troop_def != null and troop_def.has_feature("ignore_hp_decay"):
		return clampi(num_stacks * 100, 1, 500)
	var prev_cap: int = calc_total_max_hp(single_max_hp, num_stacks - 1)
	var curr_cap: int = calc_total_max_hp(single_max_hp, num_stacks)
	var top_pct: int = clampi(int(((cur_hp - prev_cap) * 100) / maxi(1, curr_cap - prev_cap)), 0, 100)
	return clampi((num_stacks - 1) * 100 + top_pct, 1, 500)


func gain_exp(raw_exp: int, level_table: UnitLevelTableDef) -> Dictionary:
	if not is_alive() or raw_exp <= 0:
		return {"exp_gained": 0, "levels_gained": 0, "new_level": level}
	var gained: int = int(exp_mult * float(raw_exp) + 0.5)
	exp += gained
	var old_level: int = level
	var cap: int = clampi(level_cap, 1, 6)
	if level_table != null and troop_def != null:
		while level < cap:
			var need: int = level_table.get_need_exp(level + 1, troop_def.command_branch)
			if need <= 0 or exp < need:
				break
			var old_total: int = total_max_hp
			level += 1
			recalculate_max_hp(level_table)
			cur_hp = mini(total_max_hp, cur_hp + maxi(0, total_max_hp - old_total))
	return {"exp_gained": gained, "levels_gained": level - old_level, "new_level": level}


func tick_tactic_turn() -> void:
	if tactic_turns_remaining > 0:
		tactic_turns_remaining -= 1
		if tactic_turns_remaining <= 0:
			tactic_atk_pct = 0
			tactic_def_pct = 0


func calc_turn_mobility(morale_table: MoraleTableDef) -> int:
	if not is_alive() or not combat_state.can_march() or troop_def == null:
		return 0
	var mp_mod: int = 0
	if morale_table != null:
		var m_def: MoraleLevelDef = morale_table.get_level(combat_state.get_effective_morale())
		if m_def != null:
			mp_mod = m_def.mp_mod
	return maxi(1, troop_def.mobility + mp_mod)


func begin_turn(morale_table: MoraleTableDef) -> void:
	has_moved = false
	has_acted = false
	has_used_undo_this_turn = false
	skill_cooldown_remaining = maxi(0, skill_cooldown_remaining - 1)
	current_mp = calc_turn_mobility(morale_table)


func to_map_presence() -> BattleMapState.MapUnitPresence:
	var p := BattleMapState.MapUnitPresence.new()
	sync_to_presence(p)
	return p


func sync_to_presence(p: BattleMapState.MapUnitPresence) -> void:
	p.unit_id = unit_id
	p.faction_id = faction_id
	p.hex = hex
	p.troop_def = troop_def
	p.general_fond_terrain = general_def.fond_terrain if general_def != null else -1
	p.is_alive = is_alive()
	p.is_chaos = combat_state.is_chaos()
	p.is_invisible = combat_state.is_invisible
	p.is_embarked = is_embarked
