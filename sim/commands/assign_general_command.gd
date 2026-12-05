class_name AssignGeneralCommand
extends BattleCommand
## Pure-Sim command attaching an owned available GeneralDef to a leaderless alive friendly unit without spending its turn.

var unit_id: int = 0
var general_id: int = 0
var allowed_general_ids: Array[int] = []


func _init(
		p_actor_faction_id: int = 1,
		p_unit_id: int = 0,
		p_general_id: int = 0,
		p_allowed_general_ids: Array[int] = []
) -> void:
	command_type = &"assign_general"
	actor_faction_id = p_actor_faction_id
	unit_id = p_unit_id
	general_id = p_general_id
	allowed_general_ids = p_allowed_general_ids.duplicate()


static func get_deployed_general_ids(ctx: BattleContext, faction_id: int) -> Array[int]:
	var out: Array[int] = []
	if ctx == null:
		return out
	for u: BattleUnit in ctx.get_faction_units(faction_id, false):
		if u != null and u.general_def != null and not out.has(u.general_def.general_id):
			out.append(u.general_def.general_id)
	return out


static func is_general_present_on_other_faction(ctx: BattleContext, actor_fid: int, gid: int) -> bool:
	if ctx == null or gid <= 0:
		return false
	for uid: int in ctx.units_order:
		var u: BattleUnit = ctx.units_by_id.get(uid, null) as BattleUnit
		if u != null and u.faction_id != actor_fid and u.general_def != null and u.general_def.general_id == gid:
			return true
	return false


func validate(ctx: BattleContext) -> Dictionary:
	if ctx == null:
		return {"ok": false, "reason": "Thiếu ngữ cảnh trận đấu."}
	if ctx.is_battle_over:
		return {"ok": false, "reason": "Trận đấu đã kết thúc."}
	if ctx.get_active_faction_id() != actor_faction_id:
		return {"ok": false, "reason": "Chưa tới lượt phe của bạn."}
	var u: BattleUnit = ctx.get_unit(unit_id)
	if u == null or not u.is_alive():
		return {"ok": false, "reason": "Đơn vị không tồn tại hoặc đã bị tiêu diệt."}
	if u.faction_id != actor_faction_id:
		return {"ok": false, "reason": "Chỉ có thể chỉ định tướng cho quân của mình."}
	if u.general_def != null:
		return {"ok": false, "reason": "Đơn vị này đã có tướng chỉ huy."}
	if ctx.registry == null:
		return {"ok": false, "reason": "Thiếu kho dữ liệu Danh tướng."}
	var gen: GeneralDef = ctx.registry.get_general(general_id)
	if gen == null:
		return {"ok": false, "reason": "Danh tướng không hợp lệ cho phe hiện tại."}
	if is_general_present_on_other_faction(ctx, actor_faction_id, general_id):
		return {"ok": false, "reason": "Danh tướng này đang ở phe địch trong trận."}
	if gen.faction_id != actor_faction_id:
		if not allowed_general_ids.has(general_id):
			return {"ok": false, "reason": "Hàng tướng này chưa được chiêu mộ."}
	elif not allowed_general_ids.is_empty() and not allowed_general_ids.has(general_id):
		return {"ok": false, "reason": "Danh tướng này chưa được chiêu mộ."}
	if get_deployed_general_ids(ctx, actor_faction_id).has(general_id):
		return {"ok": false, "reason": "Danh tướng này đã xuất chinh trên chiến trường."}
	return {"ok": true, "reason": ""}


func execute(ctx: BattleContext) -> Dictionary:
	var check: Dictionary = validate(ctx)
	if not bool(check.get("ok", false)):
		return check
	var u: BattleUnit = ctx.get_unit(unit_id)
	var gen: GeneralDef = ctx.registry.get_general(general_id)
	var old_max_hp: int = maxi(1, u.total_max_hp)
	var old_cur_hp: int = u.cur_hp

	u.general_def = gen
	u.max_stacks = maxi(u.max_stacks, BattleUnit.GENERAL_MAX_STACKS)
	var lv_tbl: UnitLevelTableDef = ctx.registry.unit_level_table if ctx.registry != null else null
	u.recalculate_max_hp(lv_tbl)
	u.cur_hp = clampi(roundi(float(old_cur_hp) * float(u.total_max_hp) / float(old_max_hp)), 1, u.total_max_hp)
	ctx.sync_unit_presence(u)
	return {
		"ok": true,
		"unit_id": u.unit_id,
		"general_id": gen.general_id,
		"general_name": gen.display_name,
		"hex": u.hex,
		"total_max_hp": u.total_max_hp,
		"cur_hp": u.cur_hp,
	}


func to_dict() -> Dictionary:
	return {
		"type": str(command_type),
		"faction_id": actor_faction_id,
		"unit_id": unit_id,
		"general_id": general_id,
	}
