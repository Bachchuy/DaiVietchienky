class_name VeteranCorps
extends RefCounted
## Persistent Campaign Veteran Corps carrying unit EXP & levels across P3+ stages with optional Legion Level Cap (GDD v4.0 §7.2).

const DEFAULT_LEGION_LEVEL_CAP: int = 4


static func get_roster_key(unit: BattleUnit) -> String:
	if unit == null:
		return ""
	if unit.general_def != null and unit.general_def.general_id > 0:
		return "gen_%d" % unit.general_def.general_id
	return "unit_%d" % unit.unit_id


static func get_stage_level_cap(stage: StageDef, override_cap: int = 0) -> int:
	if override_cap > 0:
		return clampi(override_cap, 1, 6)
	if stage != null and stage.ai_difficulty == "challenge":
		return DEFAULT_LEGION_LEVEL_CAP
	return 6


static func record_stage_victory(profile: Dictionary, ctx: BattleContext) -> Dictionary:
	var out: Dictionary = profile.duplicate(true) if profile != null else {}
	if not out.has("version"):
		out["version"] = BattleSaveManager.SAVE_VERSION
	if ctx == null or ctx.stage_def == null:
		return out
	var player_fid: int = ctx.stage_def.player_faction_id
	var campaign_key: String = str(ctx.stage_def.campaign_id) if not ctx.stage_def.campaign_id.is_empty() else "default"
	var all_corps: Dictionary = (out.get("veteran_corps", {}) as Dictionary).duplicate(true)
	var camp_corps: Dictionary = (all_corps.get(campaign_key, {}) as Dictionary).duplicate(true)

	for u: BattleUnit in ctx.get_faction_units(player_fid, true):
		var key: String = get_roster_key(u)
		if key.is_empty():
			continue
		var prev: Dictionary = camp_corps.get(key, {}) as Dictionary
		var best_exp: int = maxi(int(prev.get("exp", 0)), u.exp)
		var best_lvl: int = clampi(maxi(int(prev.get("level", 1)), u.level), 1, 6)
		camp_corps[key] = {
			"roster_key": key,
			"troop_id": u.troop_def.troop_id if u.troop_def != null else 0,
			"general_id": u.general_def.general_id if u.general_def != null else 0,
			"display_name": u.general_def.display_name if u.general_def != null else (u.troop_def.display_name if u.troop_def != null else key),
			"exp": best_exp,
			"level": best_lvl,
			"battles_survived": int(prev.get("battles_survived", 0)) + 1,
		}

	all_corps[campaign_key] = camp_corps
	out["veteran_corps"] = all_corps
	return out


static func get_campaign_veterans(profile: Dictionary, campaign_id: StringName) -> Dictionary:
	if profile == null:
		return {}
	var key: String = str(campaign_id) if not campaign_id.is_empty() else "default"
	var all_corps: Dictionary = profile.get("veteran_corps", {}) as Dictionary
	return (all_corps.get(key, {}) as Dictionary).duplicate(true)


static func apply_to_context(profile: Dictionary, ctx: BattleContext, level_cap_override: int = 0) -> int:
	if ctx == null or ctx.stage_def == null:
		return 0
	var cap: int = get_stage_level_cap(ctx.stage_def, level_cap_override)
	var player_fid: int = ctx.stage_def.player_faction_id
	var camp_corps: Dictionary = get_campaign_veterans(profile, ctx.stage_def.campaign_id)
	var lv_tbl: UnitLevelTableDef = ctx.registry.unit_level_table if ctx.registry != null else null
	var applied: int = 0

	for u: BattleUnit in ctx.get_faction_units(player_fid, true):
		u.level_cap = cap
		var key: String = get_roster_key(u)
		if not camp_corps.has(key):
			continue
		var entry: Dictionary = camp_corps[key] as Dictionary
		var saved_exp: int = maxi(0, int(entry.get("exp", 0)))
		var saved_lvl: int = clampi(int(entry.get("level", 1)), 1, cap)
		u.exp = maxi(u.exp, saved_exp)
		u.level = clampi(maxi(u.level, saved_lvl), 1, cap)
		if lv_tbl != null and u.troop_def != null:
			while u.level < cap:
				var need: int = lv_tbl.get_need_exp(u.level + 1, u.troop_def.command_branch)
				if need <= 0 or u.exp < need:
					break
				u.level += 1
		u.recalculate_max_hp(lv_tbl)
		u.cur_hp = u.total_max_hp
		ctx.sync_unit_presence(u)
		applied += 1
	return applied
