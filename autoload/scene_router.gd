extends Node
## Global SceneRouter Autoload managing transitions across MainMenu, Campaign, StageBriefing, and Battle.

const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const CAMPAIGN_SCENE := "res://ui/campaign/campaign_screen.tscn"
const COURT_SCENE := "res://ui/court/court_screen.tscn"
const GENERALS_SCENE := "res://ui/court/generals_screen.tscn"
const BRIEFING_SCENE := "res://ui/campaign/stage_briefing_screen.tscn"
const BATTLE_SCENE := "res://game/battle/battle.tscn"

var pending_stage_id: int = 10101
var pending_campaign_id: StringName = &"tran_1258"
var pending_load_save: bool = false
var pending_seed: int = 1258
var skip_battle_briefing_modal: bool = false
var generals_return_target: StringName = &"court"


func go_to_main_menu() -> void:
	pending_load_save = false
	skip_battle_briefing_modal = false
	_change_scene(MAIN_MENU_SCENE)


func go_to_campaign(campaign_id: StringName = &"") -> void:
	if not campaign_id.is_empty():
		pending_campaign_id = campaign_id
	else:
		pending_campaign_id = &"tran_1258"
	_change_scene(CAMPAIGN_SCENE)


func go_to_court() -> void:
	_change_scene(COURT_SCENE)


func go_to_generals(return_to: StringName = &"court") -> void:
	generals_return_target = return_to
	_change_scene(GENERALS_SCENE)


func return_from_generals() -> void:
	if generals_return_target == &"campaign":
		go_to_campaign(pending_campaign_id)
	else:
		go_to_court()


func get_next_stage_in_campaign(stage_id: int, reg: DataRegistry = null) -> int:
	var r: DataRegistry = reg if reg != null else (ResourceLoader.load("res://data/registry.tres") as DataRegistry)
	if r == null:
		return 0
	var cur: StageDef = r.get_stage(stage_id)
	if cur == null:
		return 0
	var list: Array[StageDef] = r.get_stages_by_campaign(cur.campaign_id)
	for i: int in range(list.size()):
		if list[i] != null and list[i].stage_id == stage_id and i + 1 < list.size():
			return list[i + 1].stage_id
	return 0


func go_to_stage_briefing(stage_id: int = 10101) -> void:
	pending_stage_id = stage_id
	_change_scene(BRIEFING_SCENE)


func go_to_battle(stage_id: int = 10101, load_save: bool = false, seed_val: int = 1258, skip_briefing: bool = false) -> void:
	pending_stage_id = stage_id
	pending_load_save = load_save
	pending_seed = seed_val
	skip_battle_briefing_modal = skip_briefing
	_change_scene(BATTLE_SCENE)


func _change_scene(path: String) -> void:
	var tree: SceneTree = get_tree()
	if tree != null and ResourceLoader.exists(path):
		tree.change_scene_to_file(path)
