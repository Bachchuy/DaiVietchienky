class_name StageBriefingScreen
extends Control
## EasyTech-styled Pre-Battle Briefing: Tactical Map + Curved Strategic Arrows + General Portrait + Narrative + Deploy.

signal back_requested()
signal deploy_battle_requested(stage_id: int)

const MASTER_MAP_PATH := "res://data/maps/vietnam_master_map.res"
const REGISTRY_PATH := "res://data/registry.tres"

@export var auto_load_stage: bool = true

@onready var map_view: BattleMapView = $MapLayer/BattleMap
@onready var arrow_overlay: StrategicArrowOverlay = $MapLayer/StrategicArrows
@onready var camera: BattleCameraController = $MapLayer/BriefingCamera
@onready var back_button: Button = $HudLayer/TopBanner/HBox/BackButton
@onready var stage_title_label: Label = $HudLayer/TopBanner/HBox/StageTitleLabel
@onready var year_label: Label = $HudLayer/YearLabel
@onready var portrait_rect: TextureRect = $HudLayer/BottomBar/PortraitHero
@onready var speaker_label: Label = $HudLayer/BottomBar/DialogueBox/Margin/VBox/SpeakerLabel
@onready var narrative_label: Label = $HudLayer/BottomBar/DialogueBox/Margin/VBox/Scroll/NarrativeLabel
@onready var objective_label: Label = $HudLayer/RewardBox/VBox/ObjectiveLabel
@onready var deploy_button: Button = $HudLayer/RewardBox/VBox/DeployButton

var stage_id: int = 10101
var _stage: StageDef = null
var _registry: DataRegistry = null


func _ready() -> void:
	if SceneRouter != null and SceneRouter.pending_stage_id > 0:
		stage_id = SceneRouter.pending_stage_id
	if back_button != null:
		UiIcons.set_button_icon(back_button, &"back", 16)
		UiMotion.bind_button_feedback(back_button)
		back_button.pressed.connect(_on_back_pressed)
	if deploy_button != null:
		UiIcons.set_button_icon(deploy_button, &"sword", 20)
		UiMotion.bind_button_feedback(deploy_button)
		deploy_button.pressed.connect(_on_deploy_pressed)
		_wire_shortcuts()
	if auto_load_stage:
		load_stage(stage_id)


func _wire_shortcuts() -> void:
	if deploy_button != null:
		var ev := InputEventAction.new()
		ev.action = &"battle_confirm"
		var sc := Shortcut.new()
		sc.events = [ev]
		deploy_button.shortcut = sc
	if back_button != null:
		var esc := InputEventAction.new()
		esc.action = &"battle_cancel"
		var sc_back := Shortcut.new()
		sc_back.events = [esc]
		back_button.shortcut = sc_back


func load_stage(target_stage_id: int = 10101, custom_reg: DataRegistry = null) -> bool:
	stage_id = target_stage_id
	_registry = custom_reg if custom_reg != null else (ResourceLoader.load(REGISTRY_PATH) as DataRegistry)
	if _registry == null:
		return false
	_stage = _registry.get_stage(stage_id)
	if _stage == null:
		return false

	_populate_ui_texts()
	_build_tactical_preview_map()
	return true


func _populate_ui_texts() -> void:
	if stage_title_label != null:
		stage_title_label.text = _stage.stage_name
	if year_label != null:
		year_label.text = "1258 AD" if _stage.campaign_id == &"tran_1258" else _stage.historical_era

	# Bind leading commander portrait + opening historical speech
	var lead_gen: GeneralDef = null
	var dlg_text: String = _stage.briefing_summary
	var speaker: String = "Vua Trần Thái Tông"
	if not _stage.dialogues.is_empty() and _stage.dialogues[0] != null:
		var first_dlg: DialogueLineDef = _stage.dialogues[0]
		speaker = first_dlg.speaker_name
		dlg_text = "%s\n\n%s" % [first_dlg.text, _stage.briefing_summary]
		if first_dlg.speaker_general_id > 0:
			lead_gen = _registry.get_general(first_dlg.speaker_general_id)
	if lead_gen == null:
		lead_gen = _registry.get_general(1008)

	if speaker_label != null:
		speaker_label.text = speaker
	if narrative_label != null:
		narrative_label.text = dlg_text
	if portrait_rect != null and lead_gen != null and Portraits.defaults().general(lead_gen.general_id) != null:
		portrait_rect.texture = Portraits.defaults().general(lead_gen.general_id)

	if objective_label != null:
		var cond_lines: PackedStringArray = ["Nhiệm vụ:"]
		for vc: StageConditionDef in _stage.victory_conditions:
			if vc != null:
				cond_lines.append("• " + vc.description)
		objective_label.text = "\n".join(cond_lines)


func _build_tactical_preview_map() -> void:
	if map_view == null:
		return
	var map_state := BattleMapState.new()
	map_state.init_from_stage(_stage, _registry)
	map_state.enable_fog = false
	var wm: WorldMapDef = ResourceLoader.load(MASTER_MAP_PATH) as WorldMapDef if ResourceLoader.exists(MASTER_MAP_PATH) else null
	map_view.bind_battle_map(map_state, _stage, wm)
	if arrow_overlay != null:
		arrow_overlay.rebuild_for_stage(_stage, map_view, _registry)
	if camera != null:
		camera.set_camera_locked(true)
		camera.fit_to_rect(map_view.get_map_world_rect(), 72.0, true)
		map_view.update_lod(camera.zoom.x)


func _on_deploy_pressed() -> void:
	AudioService.play_ui_click()
	deploy_battle_requested.emit(stage_id)
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		var seed_val: int = (90100 + _stage.stage_order) if (_stage != null and _stage.is_tutorial()) else 1258
		SceneRouter.go_to_battle(stage_id, false, seed_val, true)


func _on_back_pressed() -> void:
	AudioService.play_ui_cancel()
	back_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		var target_cid: StringName = _stage.campaign_id if _stage != null else &"tran_1258"
		SceneRouter.go_to_campaign(target_cid)
