extends Node2D
## F5 interactive map preview switching between Stage 10101 Tactical Crop and Full Vietnam Master Map (171x247).

const MASTER_MAP_PATH := "res://data/maps/vietnam_master_map.res"
const REGISTRY_PATH := "res://data/registry.tres"

@onready var map_view: BattleMapView = $BattleMap
@onready var camera: BattleCameraController = $BattleCamera
@onready var btn_stage: Button = $PreviewHud/TopBar/Row/BtnStage10101
@onready var btn_world: Button = $PreviewHud/TopBar/Row/BtnMasterVietnam
@onready var chk_fog: CheckButton = $PreviewHud/TopBar/Row/ChkFog
@onready var chk_rivers: CheckButton = $PreviewHud/TopBar/Row/ChkRivers
@onready var chk_borders: CheckButton = $PreviewHud/TopBar/Row/ChkBorders
@onready var chk_grid: CheckButton = $PreviewHud/TopBar/Row/ChkGrid
@onready var chk_highlights: CheckButton = $PreviewHud/TopBar/Row/ChkHighlights
@onready var btn_fit: Button = $PreviewHud/TopBar/Row/BtnFit
@onready var lbl_status: Label = $PreviewHud/BottomBar/StatusLabel

var _registry: DataRegistry
var _world_map: WorldMapDef
var _stage_10101: StageDef
var _map_state: BattleMapState
var _mode: StringName = &"stage"


func _ready() -> void:
	_registry = ResourceLoader.load(REGISTRY_PATH) as DataRegistry
	_world_map = ResourceLoader.load(MASTER_MAP_PATH) as WorldMapDef
	if _registry != null:
		_stage_10101 = _registry.get_stage(10101)

	camera.lod_changed.connect(func(_tier: StringName, z: float) -> void:
		map_view.update_lod(z)
		_refresh_status(Vector2i(-1, -1))
	)
	map_view.banner_layer.banner_clicked.connect(_on_banner_clicked)

	btn_stage.pressed.connect(_show_stage_10101)
	btn_world.pressed.connect(_show_master_vietnam)
	btn_fit.pressed.connect(func() -> void: camera.fit_to_rect(map_view.get_map_world_rect(), 56.0))
	chk_fog.toggled.connect(_on_toggle_fog)
	chk_rivers.toggled.connect(func(on: bool) -> void:
		map_view.vector_layers.set_rivers_visible(on)
		map_view.vector_layers.set_shores_visible(on)
	)
	chk_borders.toggled.connect(func(on: bool) -> void:
		map_view.vector_layers.set_borders_visible(on)
	)
	chk_grid.toggled.connect(func(on: bool) -> void:
		map_view.set_grid_visible(on)
	)
	chk_highlights.toggled.connect(_on_toggle_highlights)

	_show_stage_10101()


func _show_stage_10101() -> void:
	if _stage_10101 == null or _registry == null:
		return
	_mode = &"stage"
	_map_state = BattleMapState.new()
	_map_state.init_from_stage(_stage_10101, _registry)
	for pl: UnitPlacementDef in _stage_10101.placements:
		if pl != null:
			var pres := BattleMapState.MapUnitPresence.new()
			pres.unit_id = pl.unit_id
			pres.faction_id = pl.faction_id
			pres.hex = HexMath.odd_r_to_axial(pl.hex_odd_r)
			pres.troop_def = _registry.get_troop(pl.troop_id)
			_map_state.register_unit(pres)
	_map_state.recompute_fog(_stage_10101.player_faction_id)
	map_view.bind_battle_map(_map_state, _stage_10101, _world_map)
	_on_toggle_fog(chk_fog.button_pressed)
	_on_toggle_highlights(chk_highlights.button_pressed)
	camera.fit_to_rect(map_view.get_map_world_rect(), 64.0)
	map_view.update_lod(camera.zoom.x)
	_refresh_status(Vector2i(-1, -1))


func _show_master_vietnam() -> void:
	if _world_map == null:
		return
	_mode = &"world"
	_map_state = null
	map_view.load_world_map(_world_map)
	map_view.set_highlights([], [])
	camera.fit_to_rect(map_view.get_map_world_rect(), 32.0)
	map_view.update_lod(camera.zoom.x)
	_refresh_status(Vector2i(-1, -1))


func _on_toggle_fog(on: bool) -> void:
	if _mode != &"stage" or _map_state == null:
		map_view.set_fog_visible(false)
		return
	if on:
		map_view.refresh_fog(_map_state, _stage_10101.player_faction_id)
	else:
		map_view.set_fog_visible(false)


func _on_toggle_highlights(on: bool) -> void:
	if _mode != &"stage" or not on:
		map_view.set_highlights([], [])
		return
	var origin: Vector2i = HexMath.odd_r_to_axial(Vector2i(3, 4))
	var reach: Array[Vector2i] = []
	for h: Vector2i in HexMath.collect_hex_disk(origin, 2):
		if _map_state != null and _map_state.is_valid_hex(h):
			reach.append(h)
	var atk: Array[Vector2i] = [HexMath.odd_r_to_axial(Vector2i(8, 5)), HexMath.odd_r_to_axial(Vector2i(8, 3))]
	map_view.set_highlights(reach, atk, [], origin)


func _on_banner_clicked(_id: StringName, stage_id: int, world_pos: Vector2) -> void:
	if _mode == &"world" and stage_id == 10101:
		_show_stage_10101()
	else:
		camera.set_world_bounds(map_view.get_map_world_rect())
		camera.focus_world_position(world_pos, maxf(camera.zoom.x, 0.85))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var world_pos: Vector2 = get_global_mouse_position()
		var odd_r: Vector2i = map_view.pixel_to_odd_r(world_pos)
		if map_view.is_in_bounds_odd_r(odd_r):
			map_view.set_hover_hex(HexMath.odd_r_to_axial(odd_r))
			_refresh_status(odd_r)
		else:
			map_view.set_hover_hex(Vector2i(-999, -999))


func _refresh_status(odd_r: Vector2i) -> void:
	var mode_txt: String = "Trận 10101: Bình Lệ Nguyên (12×10 cắt từ Bản đồ lớn)" if _mode == &"stage" else "Đại bản đồ Việt Nam (171×247)"
	var lod_txt: String = str(camera.get_lod_tier())
	if odd_r.x >= 0 and map_view.is_in_bounds_odd_r(odd_r):
		var info: Dictionary = map_view.get_cell_summary(odd_r)
		var fac_txt: String = " | Công trình: %s" % str(info.get("facility", "")) if not str(info.get("facility", "")).is_empty() else ""
		lbl_status.text = "%s | LOD: %s (zoom %.2f) | Ô odd-r (%d,%d) axial (%d,%d): %s%s" % [
			mode_txt, lod_txt, camera.zoom.x, odd_r.x, odd_r.y,
			int((info["axial"] as Vector2i).x), int((info["axial"] as Vector2i).y),
			str(info.get("terrain_name", "")), fac_txt,
		]
	else:
		lbl_status.text = "%s | LOD: %s (zoom %.2f) | Kéo chuột trái/phải/giữa hoặc WASD để di chuyển, cuộn chuột để zoom" % [
			mode_txt, lod_txt, camera.zoom.x,
		]
