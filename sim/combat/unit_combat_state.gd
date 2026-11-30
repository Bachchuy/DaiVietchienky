class_name UnitCombatState
extends RefCounted
## Morale (4 tiers), TrappedLevel (0..3), and 7 CC status flags for a BattleUnit (GDD v4.0 §3.7).

enum MoraleLevel { CHAOS = 0, LOW = 1, NORMAL = 2, HIGH = 3 }

var morale: int = MoraleLevel.NORMAL
var passive_min_morale: int = MoraleLevel.CHAOS
var faction_morale_floor: int = MoraleLevel.CHAOS
var trapped_level: int = 0

## 7 standard CC & tactical state flags (GDD v4.0 §3.7.4).
var chaos_turns: int = 0
var attack_disabled_turns: int = 0
var march_disabled_turns: int = 0
var skill_disabled_turns: int = 0
var is_taunting: bool = false
var is_invisible: bool = false
var is_morale_locked: bool = false


func get_effective_morale() -> int:
	return clampi(maxi(morale, maxi(passive_min_morale, faction_morale_floor)), MoraleLevel.CHAOS, MoraleLevel.HIGH)


func is_chaos() -> bool:
	return get_effective_morale() == MoraleLevel.CHAOS


func can_march() -> bool:
	return not is_chaos() and march_disabled_turns <= 0


func can_attack() -> bool:
	return not is_chaos() and attack_disabled_turns <= 0


func can_cast_skill() -> bool:
	return not is_chaos() and skill_disabled_turns <= 0


func shift_morale(delta: int, min_floor: int = MoraleLevel.CHAOS) -> int:
	if delta == 0:
		return get_effective_morale()
	if delta < 0 and is_morale_locked:
		return get_effective_morale()
	var effective_floor: int = clampi(maxi(min_floor, maxi(passive_min_morale, faction_morale_floor)), MoraleLevel.CHAOS, MoraleLevel.HIGH)
	var before: int = get_effective_morale()
	morale = clampi(before + delta, effective_floor, MoraleLevel.HIGH)
	if get_effective_morale() == MoraleLevel.CHAOS:
		chaos_turns = maxi(chaos_turns, 1)
	elif before == MoraleLevel.CHAOS and get_effective_morale() > MoraleLevel.CHAOS:
		chaos_turns = 0
	return get_effective_morale()


func apply_chaos(turns: int = 1) -> bool:
	if is_morale_locked or passive_min_morale > MoraleLevel.CHAOS or faction_morale_floor > MoraleLevel.CHAOS:
		return false
	morale = MoraleLevel.CHAOS
	chaos_turns = maxi(chaos_turns, maxi(1, turns))
	return true


func tick_turn_end() -> void:
	attack_disabled_turns = maxi(0, attack_disabled_turns - 1)
	march_disabled_turns = maxi(0, march_disabled_turns - 1)
	skill_disabled_turns = maxi(0, skill_disabled_turns - 1)
	if morale == MoraleLevel.CHAOS:
		chaos_turns = maxi(0, chaos_turns - 1)
		if chaos_turns == 0 and trapped_level < 3:
			morale = MoraleLevel.LOW


func to_dict() -> Dictionary:
	return {
		"morale": morale,
		"passive_min_morale": passive_min_morale,
		"faction_morale_floor": faction_morale_floor,
		"trapped_level": trapped_level,
		"chaos_turns": chaos_turns,
		"attack_disabled_turns": attack_disabled_turns,
		"march_disabled_turns": march_disabled_turns,
		"skill_disabled_turns": skill_disabled_turns,
		"is_taunting": is_taunting,
		"is_invisible": is_invisible,
		"is_morale_locked": is_morale_locked,
	}


func from_dict(d: Dictionary) -> void:
	morale = int(d.get("morale", MoraleLevel.NORMAL))
	passive_min_morale = int(d.get("passive_min_morale", MoraleLevel.CHAOS))
	faction_morale_floor = int(d.get("faction_morale_floor", MoraleLevel.CHAOS))
	trapped_level = int(d.get("trapped_level", 0))
	chaos_turns = int(d.get("chaos_turns", 0))
	attack_disabled_turns = int(d.get("attack_disabled_turns", 0))
	march_disabled_turns = int(d.get("march_disabled_turns", 0))
	skill_disabled_turns = int(d.get("skill_disabled_turns", 0))
	is_taunting = bool(d.get("is_taunting", false))
	is_invisible = bool(d.get("is_invisible", false))
	is_morale_locked = bool(d.get("is_morale_locked", false))
