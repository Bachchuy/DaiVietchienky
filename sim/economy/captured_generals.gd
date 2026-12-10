class_name CapturedGenerals
extends RefCounted
## Pure-Sim progression helper for "Hàng tướng" (what_if): defeating enemy generals unlocks recruitment at +1 cost tier.

const PROFILE_KEY := "defeated_enemy_general_ids"


static func get_defeated_ids(profile: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if profile == null:
		return out
	var raw: Variant = profile.get(PROFILE_KEY, [])
	if raw is Array:
		for item: Variant in (raw as Array):
			var gid: int = int(item)
			if gid > 0 and not out.has(gid):
				out.append(gid)
	return out


static func record_battle_defeats(profile: Dictionary, ctx: BattleContext) -> Dictionary:
	var out: Dictionary = profile.duplicate(true) if profile != null else {}
	var ids: Array[int] = get_defeated_ids(out)
	if ctx == null or ctx.stage_def == null:
		out[PROFILE_KEY] = ids
		return out
	var player_fid: int = ctx.stage_def.player_faction_id
	var allies: Array[int] = ctx.get_allied_factions(player_fid)
	for uid: int in ctx.units_order:
		var u: BattleUnit = ctx.units_by_id.get(uid, null) as BattleUnit
		if u == null or u.is_alive():
			continue
		if u.faction_id == player_fid or allies.has(u.faction_id):
			continue
		if u.general_def != null and u.general_def.general_id > 0:
			if not ids.has(u.general_def.general_id):
				ids.append(u.general_def.general_id)
	out[PROFILE_KEY] = ids
	return out


static func is_enemy_general(g: GeneralDef, player_fid: int = 1) -> bool:
	return g != null and g.faction_id != player_fid


static func is_enemy_general_recruitable(profile: Dictionary, g: GeneralDef, player_fid: int = 1) -> bool:
	return is_enemy_general(g, player_fid) and get_defeated_ids(profile).has(g.general_id)


static func get_recruit_cost(g: GeneralDef) -> Dictionary:
	var rarity: String = g.rarity if g != null else "green"
	match rarity:
		"red":
			return {"gold": 1800, "medals": 160}
		"orange":
			return {"gold": 1500, "medals": 120}
		"purple":
			return {"gold": 1200, "medals": 80}
		"blue":
			return {"gold": 900, "medals": 40}
		_:
			return {"gold": 650, "medals": 0}
