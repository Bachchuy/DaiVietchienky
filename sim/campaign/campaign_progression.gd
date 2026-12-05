class_name CampaignProgression
extends RefCounted
## Pure-Sim sequential stage & chapter unlock rules for Chiến dịch Thời Trần (DEC-031).

const CHAPTER_ORDER: Array[StringName] = [&"tran_1258", &"tran_1285", &"tran_1288"]


static func get_chapter_progress(reg: DataRegistry, stars_map: Dictionary, campaign_id: StringName) -> Dictionary:
	if reg == null:
		return {"completed": 0, "total": 0}
	var stages: Array[StageDef] = reg.get_stages_by_campaign(campaign_id)
	var completed: int = 0
	for st: StageDef in stages:
		if st != null and int(stars_map.get(str(st.stage_id), 0)) >= 1:
			completed += 1
	return {"completed": completed, "total": stages.size()}


static func is_chapter_unlocked(reg: DataRegistry, stars_map: Dictionary, campaign_id: StringName) -> bool:
	if campaign_id == &"tutorial":
		return true
	if reg == null:
		return false
	if reg.get_stages_by_campaign(campaign_id).is_empty():
		return false
	var idx: int = CHAPTER_ORDER.find(campaign_id)
	if idx <= 0:
		return idx == 0
	var prev_cid: StringName = CHAPTER_ORDER[idx - 1]
	var prev_stages: Array[StageDef] = reg.get_stages_by_campaign(prev_cid)
	if prev_stages.is_empty():
		return false
	var last_stage: StageDef = prev_stages[prev_stages.size() - 1]
	if last_stage == null:
		return false
	return int(stars_map.get(str(last_stage.stage_id), 0)) >= 1


static func is_stage_unlocked(reg: DataRegistry, stars_map: Dictionary, stage: StageDef) -> bool:
	if stage == null:
		return false
	if stage.is_tutorial():
		return true
	if reg == null:
		return false
	if not is_chapter_unlocked(reg, stars_map, stage.campaign_id):
		return false
	var ch_stages: Array[StageDef] = reg.get_stages_by_campaign(stage.campaign_id)
	var pos: int = -1
	for i: int in range(ch_stages.size()):
		if ch_stages[i] != null and ch_stages[i].stage_id == stage.stage_id:
			pos = i
			break
	if pos < 0:
		return false
	if pos == 0:
		return true
	var prev_stage: StageDef = ch_stages[pos - 1]
	if prev_stage == null:
		return false
	return int(stars_map.get(str(prev_stage.stage_id), 0)) >= 1
