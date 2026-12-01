class_name CampaignScreen
extends Control
## EasyTech-styled Campaign World Map: Vietnam Master Map + Stage Medallions + Right Chapter Sidebar.

signal back_to_menu_requested()
signal stage_selected(stage_id: int)

const MASTER_MAP_PATH := "res://data/maps/vietnam_master_map.res"
const REGISTRY_PATH := "res://data/registry.tres"

@export var auto_load_world_map: bool = true

@onready var map_view: BattleMapView = $MapLayer/BattleMap
@onready var camera: BattleCameraController = $MapLayer/CampaignCamera
@onready var back_button: Button = $HudLayer/TopBanner/HBox/BackButton
@onready var title_label: Label = $HudLayer/TopBanner/HBox/TitleLabel
@onready var stage_01_button: Button = $HudLayer/StagePinAnchor/Stage01Button
@onready var stage_02_button: Button = $HudLayer/StagePinAnchor/Stage02Button
@onready var chapter_list: VBoxContainer = $HudLayer/ChapterSidebar/Scroll/ChapterVBox
@onready var chapter_01_button: Button = $HudLayer/ChapterSidebar/Scroll/ChapterVBox/Chapter01Button
@onready var generals_button: Button = $HudLayer/BottomActions/GeneralsButton
@onready var info_modal: ModalFrame = $HudLayer/InfoModal

var _registry: DataRegistry = null
var _world_map: WorldMapDef = null


func _ready() -> void:
	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)
	if stage_01_button != null:
		stage_01_button.pressed.connect(func() -> void: _open_stage(10101))
	if chapter_01_button != null:
		chapter_01_button.pressed.connect(func() -> void: _open_stage(10101))
	if generals_button != null:
		generals_button.pressed.connect(_on_generals_pressed)
	if info_modal != null:
		info_modal.confirmed.connect(func() -> void: info_modal.close_modal())
		info_modal.cancelled.connect(func() -> void: info_modal.close_modal())

	_load_master_map_and_bind()


func _load_master_map_and_bind() -> void:
	if ResourceLoader.exists(REGISTRY_PATH):
		_registry = ResourceLoader.load(REGISTRY_PATH) as DataRegistry
	if not auto_load_world_map:
		return
	if ResourceLoader.exists(MASTER_MAP_PATH) and map_view != null:
		_world_map = ResourceLoader.load(MASTER_MAP_PATH) as WorldMapDef
		if _world_map != null:
			map_view.load_world_map(_world_map)
			if map_view.banner_layer != null:
				map_view.banner_layer.banner_clicked.connect(_on_banner_clicked)
			if camera != null:
				var rect: Rect2 = map_view.get_map_world_rect()
				camera.set_world_bounds(rect)
				var stage: StageDef = _registry.get_stage(10101) if _registry != null else null
				var focus_cell: Vector2i = (stage.crop_origin_odd_r + Vector2i(6, 5)) if stage != null else Vector2i(80, 50)
				camera.focus_world_position(map_view.odd_r_to_pixel(focus_cell), 0.72)
				map_view.update_lod(camera.zoom.x)
	_sync_stage_pin_positions()


func _process(_delta: float) -> void:
	if auto_load_world_map and map_view != null and camera != null and camera.visible:
		_sync_stage_pin_positions()


func _sync_stage_pin_positions() -> void:
	if map_view == null or camera == null or _registry == null:
		return
	var stage: StageDef = _registry.get_stage(10101)
	if stage == null or stage_01_button == null:
		return
	var world_pt: Vector2 = map_view.odd_r_to_pixel(stage.crop_origin_odd_r + Vector2i(5, 5))
	var screen_pt: Vector2 = _world_to_screen(world_pt)
	var vp_rect: Rect2 = get_viewport_rect()
	if vp_rect.size.x > 0.0 and vp_rect.size.y > 0.0:
		stage_01_button.position = Vector2(
			clampf(screen_pt.x - stage_01_button.size.x * 0.5, 48.0, vp_rect.size.x - 360.0),
			clampf(screen_pt.y - stage_01_button.size.y * 0.5, 76.0, vp_rect.size.y - 160.0)
		)
		if stage_02_button != null:
			stage_02_button.position = stage_01_button.position + Vector2(120.0, 88.0)


func _world_to_screen(world_pos: Vector2) -> Vector2:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size == Vector2.ZERO:
		vp_size = Vector2(1280.0, 720.0)
	return (world_pos - camera.position) * camera.zoom + vp_size * 0.5


func _on_banner_clicked(_banner_id: StringName, stage_id: int, _world_pos: Vector2 = Vector2.ZERO) -> void:
	if stage_id > 0:
		_open_stage(stage_id)


func _open_stage(stage_id: int) -> void:
	AudioService.play_ui_click()
	stage_selected.emit(stage_id)
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_stage_briefing(stage_id)


func _on_generals_pressed() -> void:
	AudioService.play_ui_click()
	if info_modal == null:
		return
	var lines: PackedStringArray = ["Danh tướng tham chiến Chiến dịch 1258:", ""]
	if _registry != null:
		for g: GeneralDef in _registry.generals:
			if g != null:
				lines.append("• %s — Chỉ huy %d | Kỹ năng: %s" % [g.display_name, g.command_stat, str(g.unique_skill_id)])
	var prof: Dictionary = BattleSaveManager.new().load_player_profile()
	var vets: Dictionary = VeteranCorps.get_campaign_veterans(prof, &"tran_1258")
	if not vets.is_empty():
		lines.append("")
		lines.append("Quân đoàn Cựu binh (Veteran Corps):")
		for v_key: Variant in vets.keys():
			var vd: Dictionary = vets[v_key] as Dictionary
			lines.append("• %s — Cấp %d (%d EXP)" % [str(vd.get("display_name", v_key)), int(vd.get("level", 1)), int(vd.get("exp", 0))])
	info_modal.open_modal("TƯỚNG LĨNH ĐẠI VIỆT", "\n".join(lines), "ĐÓNG", "")


func _on_back_pressed() -> void:
	AudioService.play_ui_cancel()
	back_to_menu_requested.emit()
	if SceneRouter != null and is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.go_to_main_menu()
