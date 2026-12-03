class_name BattleMapView
extends Node2D
## Godot-native layered hex map view supporting both Master Vietnam WorldMapDef and cropped Stage tactical maps.

const PROP_DV := "res://assets_clean/daiviet/props/"
const FAC_PH := "res://assets_placeholder/gc_rome/facilities/"
const WORLD_HEX7_LANDMARKS: Array[StringName] = [&"thang_long", &"phu_xuan", &"gia_dinh"]
const FACILITY_SPRITE_SPECS: Dictionary = {
	&"City": {"path": FAC_PH + "city_tier_3.tres", "scale": 0.96, "offset": Vector2(0.0, -4.0)},
	&"Capital": {
		"path": PROP_DV + "dv_hue_citadel.png",
		"scale": 0.25,
		"offset": Vector2.ZERO,
		"linear_no_repeat": true,
	},
	&"Fort": {"path": FAC_PH + "city_tier_2.tres", "scale": 0.92, "offset": Vector2(0.0, -4.0)},
	&"Camp": {"path": FAC_PH + "camp_east_asian.tres", "scale": 0.96, "offset": Vector2(0.0, -4.0)},
	&"Camp_hostile": {"path": FAC_PH + "camp_nomad.tres", "scale": 0.96, "offset": Vector2(0.0, -4.0)},
	&"Dock": {"path": FAC_PH + "dock_ship_1.tres", "scale": 0.92, "offset": Vector2(0.0, -4.0)},
}

@onready var ground_painter: MapGroundPainter = $GroundPainter
@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var water_layer: TileMapLayer = $WaterAndTideLayer
@onready var grid_layer: TileMapLayer = $GridHexLayer
@onready var vector_layers: MapVectorLayers = $VectorLayers
@onready var prop_layer: MapPropLayer = $PropLayer
@onready var reachable_layer: TileMapLayer = $ReachableAreaLayer
@onready var attackable_layer: TileMapLayer = $AttackableAreaLayer
@onready var skill_layer: TileMapLayer = $SkillAreaLayer
@onready var selection_layer: TileMapLayer = $SelectionAndAimLayer
@onready var building_layer: Node2D = $BuildingAndFortLayer
@onready var fog_layer: TileMapLayer = $FogOfWarLayer
@onready var fog_painter: MapFogPainter = $FogPainter
@onready var edge_clouds: MapEdgeClouds = $EdgeClouds
@onready var banner_layer: MapBannerLayer = $BannerLayer

var _cols: int = 0
var _rows: int = 0
var _terrain_grid: PackedByteArray = PackedByteArray()
var _water_grid: PackedByteArray = PackedByteArray()
var _relief_grid: PackedByteArray = PackedByteArray()
var _cover_grid: PackedByteArray = PackedByteArray()
var _region_grid: PackedByteArray = PackedByteArray()
var _elevation_grid: PackedByteArray = PackedByteArray()
var _landform_grid: PackedByteArray = PackedByteArray()
var _hover_axial: Vector2i = Vector2i(-999, -999)
var _selected_axial: Vector2i = Vector2i(-999, -999)
var _facility_names: Dictionary = {}
var _dock_cells: Dictionary = {}
var _show_grid: bool = false


func get_map_size() -> Vector2i:
	return Vector2i(_cols, _rows)

func get_tile_size() -> Vector2:
	if ground_layer != null and ground_layer.tile_set != null:
		return Vector2(ground_layer.tile_set.tile_size)
	return Vector2(128.0, 148.0)

func odd_r_to_pixel(odd_r: Vector2i) -> Vector2:
	return ground_layer.map_to_local(odd_r)

func axial_to_pixel(axial: Vector2i) -> Vector2:
	return odd_r_to_pixel(HexMath.axial_to_odd_r(axial))

func pixel_to_odd_r(world_pos: Vector2) -> Vector2i:
	var local_pos: Vector2 = ground_layer.to_local(world_pos)
	return ground_layer.local_to_map(local_pos)

func pixel_to_axial(world_pos: Vector2) -> Vector2i:
	return HexMath.odd_r_to_axial(pixel_to_odd_r(world_pos))

func is_in_bounds_odd_r(odd_r: Vector2i) -> bool:
	return odd_r.x >= 0 and odd_r.x < _cols and odd_r.y >= 0 and odd_r.y < _rows


func get_map_world_rect() -> Rect2:
	if _cols <= 0 or _rows <= 0:
		return Rect2(0, 0, 1024, 1024)
	var ts: Vector2 = get_tile_size()
	var tl: Vector2 = odd_r_to_pixel(Vector2i(0, 0)) - Vector2(ts.x * 0.5, ts.y * 0.5)
	var br: Vector2 = odd_r_to_pixel(Vector2i(_cols - 1, _rows - 1)) + Vector2(ts.x, ts.y * 0.5)
	return Rect2(tl, br - tl)


func _clear_all_layers() -> void:
	ground_layer.clear()
	water_layer.clear()
	grid_layer.clear()
	prop_layer.clear_props()
	reachable_layer.clear()
	attackable_layer.clear()
	skill_layer.clear()
	selection_layer.clear()
	fog_layer.clear()
	fog_painter.clear_fog()
	edge_clouds.clear_clouds()
	vector_layers.clear_all()
	banner_layer.clear_banners()
	_facility_names.clear()
	_dock_cells.clear()
	for ch: Node in building_layer.get_children():
		ch.queue_free()


func _hash_variant(col: int, row: int) -> int:
	var h: int = (col * 374761393 + row * 668265263) & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177
	return posmod(h ^ (h >> 16), 4)


func _choose_visual_row(terrain: int, water_cls: int, relief_cls: int, cover_cls: int) -> int:
	match terrain:
		BattleMapState.TerrainType.PLAINS:
			return 9 if cover_cls == 7 else 0
		BattleMapState.TerrainType.FOREST:
			return 1
		BattleMapState.TerrainType.HILLS:
			return 10 if relief_cls >= 2 else 2
		BattleMapState.TerrainType.SWAMP:
			return 3
		BattleMapState.TerrainType.SHALLOW_RIVER:
			return 4
		BattleMapState.TerrainType.DEEP_WATER:
			return 11 if water_cls == 2 else 5
		BattleMapState.TerrainType.FORT:
			return 6
		BattleMapState.TerrainType.ROAD_PORT:
			return 7
		BattleMapState.TerrainType.STAKED_WATER:
			return 8
		BattleMapState.TerrainType.HIGH_MOUNTAIN:
			return 13
		_:
			return 0


func _is_water_cell(t: int) -> bool:
	return BattleMapState.is_water_terrain(t)

func _is_cell_visual_water(c: int, r: int, t: int) -> bool:
	return _is_water_cell(t) or _dock_cells.has(Vector2i(c, r))

func _paint_terrain_cells() -> void:
	var visual_rows := PackedByteArray()
	visual_rows.resize(_cols * _rows)
	for r: int in range(_rows):
		for c: int in range(_cols):
			var idx: int = r * _cols + c
			var t: int = int(_terrain_grid[idx])
			var row_tile: int = 4 if _dock_cells.has(Vector2i(c, r)) else _choose_visual_row(t, int(_water_grid[idx]) if idx < _water_grid.size() else 0, int(_relief_grid[idx]) if idx < _relief_grid.size() else 0, int(_cover_grid[idx]) if idx < _cover_grid.size() else 0)
			visual_rows[idx] = row_tile
			if t == BattleMapState.TerrainType.STAKED_WATER:
				water_layer.set_cell(Vector2i(c, r), 0, Vector2i(_hash_variant(c, r), 8))
	ground_painter.build(
		_cols, _rows, visual_rows, get_tile_size(), odd_r_to_pixel(Vector2i.ZERO),
		_elevation_grid, _landform_grid, _region_grid
	)

func _rebuild_vectors(rivers: Array[Dictionary], include_borders: bool, river_scale: float) -> void:
	var ts: Vector2 = get_tile_size()
	var center_fn := func(c: int, r: int) -> Vector2: return odd_r_to_pixel(Vector2i(c, r))
	var is_water_fn := func(c: int, r: int) -> bool:
		return _is_cell_visual_water(c, r, int(_terrain_grid[r * _cols + c]))
	vector_layers.rebuild_shorelines(HexGeometryBuilder.build_chaikin_shorelines(_cols, _rows, is_water_fn, center_fn, ts, 2))
	vector_layers.rebuild_crossings([])
	vector_layers.rebuild_rivers(HexGeometryBuilder.transform_rivers(rivers, ts, odd_r_to_pixel(Vector2i.ZERO)), river_scale)
	if include_borders and _region_grid.size() == _cols * _rows:
		vector_layers.rebuild_borders(HexGeometryBuilder.build_territory_borders(_cols, _rows, func(c: int, r: int) -> int: return int(_region_grid[r * _cols + c]), center_fn, ts, 1))
	else:
		vector_layers.rebuild_borders([])


func _rebuild_props(skip_cells: Dictionary, is_tactical_stage: bool) -> void:
	var center_fn := func(c: int, r: int) -> Vector2:
		return odd_r_to_pixel(Vector2i(c, r))
	var entries: Array[Dictionary] = MapTerrainComposer.compose_props(
		_cols, _rows, _terrain_grid, _water_grid, _relief_grid,
		_landform_grid, _elevation_grid, _region_grid,
		skip_cells, center_fn, is_tactical_stage
	)
	prop_layer.rebuild(entries)


func _paint_grid() -> void:
	for r: int in range(_rows):
		for c: int in range(_cols):
			grid_layer.set_cell(Vector2i(c, r), 0, Vector2i(6, 0))
	grid_layer.visible = _show_grid


func set_grid_visible(v: bool) -> void:
	_show_grid = v
	grid_layer.visible = v


func load_world_map(world_map: WorldMapDef) -> void:
	if world_map == null:
		return
	_clear_all_layers()
	_cols = world_map.cols
	_rows = world_map.rows
	_terrain_grid = world_map.terrain_cells
	_water_grid = world_map.water_class
	_relief_grid = world_map.relief_class
	_cover_grid = world_map.cover_class
	_region_grid = world_map.region_id
	_elevation_grid = world_map.elevation_u8
	_landform_grid = world_map.landform_class
	_paint_terrain_cells()
	_rebuild_vectors(world_map.rivers, true, 0.75)
	var lm_skip: Dictionary = {}
	var hex7_cells: Array[Vector2i] = []
	for lm: Dictionary in world_map.landmarks:
		var lm_cell: Vector2i = lm.get("odd_r", Vector2i(-1, -1)) as Vector2i
		if not is_in_bounds_odd_r(lm_cell):
			continue
		lm_skip[lm_cell] = true
		var lm_id := StringName(str(lm.get("id", "")))
		var rad: int = int(lm.get("hex_footprint_radius", 1 if WORLD_HEX7_LANDMARKS.has(lm_id) else 0))
		if rad > 0:
			hex7_cells.append(lm_cell)
			for fh: Vector2i in HexMath.collect_hex_disk(HexMath.odd_r_to_axial(lm_cell), rad):
				var fcell: Vector2i = HexMath.axial_to_odd_r(fh)
				if is_in_bounds_odd_r(fcell):
					lm_skip[fcell] = true
	_rebuild_props(lm_skip, false)
	_paint_grid()
	edge_clouds.build(get_map_world_rect(), 220.0)
	for hcell: Vector2i in hex7_cells:
		_spawn_facility_sprite(&"Capital", odd_r_to_pixel(hcell), false)

	var banners: Array[Dictionary] = []
	for lm: Dictionary in world_map.landmarks:
		var odd_r: Vector2i = lm.get("odd_r", Vector2i.ZERO) as Vector2i
		if not is_in_bounds_odd_r(odd_r):
			continue
		var st_id: int = int(lm.get("stage_id", 0))
		banners.append({
			"id": lm.get("id", &""),
			"text": str(lm.get("name", "")),
			"world_pos": odd_r_to_pixel(odd_r),
			"tier": int(lm.get("tier", 2)),
			"stage_id": st_id,
			"faction_id": 1 if st_id > 0 else 0,
		})
	banner_layer.set_banners(banners)


func bind_battle_map(map_state: BattleMapState, stage: StageDef = null, master_map: WorldMapDef = null) -> void:
	if map_state == null:
		return
	_clear_all_layers()
	_cols = map_state.width
	_rows = map_state.height
	var total: int = _cols * _rows
	_terrain_grid = PackedByteArray()
	_terrain_grid.resize(total)
	_water_grid = PackedByteArray()
	_relief_grid = PackedByteArray()
	_cover_grid = PackedByteArray()
	_region_grid = PackedByteArray()
	_elevation_grid = PackedByteArray()
	_landform_grid = PackedByteArray()

	if stage != null and stage.use_master_map_base:
		var wm: WorldMapDef = master_map
		if wm == null and not stage.master_map_path.is_empty() and ResourceLoader.exists(stage.master_map_path):
			wm = ResourceLoader.load(stage.master_map_path) as WorldMapDef
		if wm != null:
			var crop: Dictionary = wm.extract_crop(stage.crop_origin_odd_r, _cols, _rows)
			_water_grid = crop.get("water_class", PackedByteArray()) as PackedByteArray
			_relief_grid = crop.get("relief_class", PackedByteArray()) as PackedByteArray
			_cover_grid = crop.get("cover_class", PackedByteArray()) as PackedByteArray
			_region_grid = crop.get("region_id", PackedByteArray()) as PackedByteArray
			_elevation_grid = crop.get("elevation_u8", PackedByteArray()) as PackedByteArray
			_landform_grid = crop.get("landform_class", PackedByteArray()) as PackedByteArray

	for r: int in range(_rows):
		for c: int in range(_cols):
			var ax: Vector2i = HexMath.odd_r_to_axial(Vector2i(c, r))
			_terrain_grid[r * _cols + c] = map_state.get_terrain(ax)

	var fac_cells: Dictionary = {}
	for fac: BattleMapState.FacilityInstance in map_state.get_all_facilities():
		for fh: Vector2i in fac.get_footprint_hexes():
			var odd_f: Vector2i = HexMath.axial_to_odd_r(fh)
			if is_in_bounds_odd_r(odd_f):
				fac_cells[odd_f] = true
		if fac.facility_type == &"Dock":
			_dock_cells[HexMath.axial_to_odd_r(fac.hex)] = true

	_paint_terrain_cells()
	# Tactical stages represent rivers via SHALLOW_RIVER hexes + Chaikin shorelines, not macro world-map splines.
	_rebuild_vectors([], false, 1.35)
	_rebuild_props(fac_cells, true)
	_paint_grid()
	edge_clouds.build(get_map_world_rect(), 68.0, 36.0)
	refresh_facilities(map_state)
	refresh_fog(map_state, stage.player_faction_id if stage != null else 1)


func _spawn_facility_sprite(spec_key: StringName, pos: Vector2, is_broken: bool) -> void:
	var spec: Dictionary = FACILITY_SPRITE_SPECS.get(spec_key, FACILITY_SPRITE_SPECS[&"Camp"]) as Dictionary
	var tex_path: String = str(spec.get("path", ""))
	var tex: Texture2D = ResourceLoader.load(tex_path) as Texture2D if not tex_path.is_empty() and ResourceLoader.exists(tex_path) else null
	if tex == null:
		return
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = true
	if bool(spec.get("linear_no_repeat", false)):
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	var sc: float = float(spec.get("scale", 0.92))
	sp.scale = Vector2(sc, sc)
	sp.position = pos + (spec.get("offset", Vector2(0.0, -4.0)) as Vector2)
	if is_broken:
		sp.modulate = Color(0.55, 0.5, 0.48)  # broken walls
	building_layer.add_child(sp)


func refresh_facilities(map_state: BattleMapState) -> void:
	for ch: Node in building_layer.get_children():
		ch.queue_free()
	_facility_names.clear()
	if map_state == null:
		return
	var banners: Array[Dictionary] = []
	for fac: BattleMapState.FacilityInstance in map_state.get_all_facilities():
		var odd_r: Vector2i = HexMath.axial_to_odd_r(fac.hex)
		var pos: Vector2 = odd_r_to_pixel(odd_r)
		for fh: Vector2i in fac.get_footprint_hexes():
			var fcell: Vector2i = HexMath.axial_to_odd_r(fh)
			if is_in_bounds_odd_r(fcell):
				_facility_names[fcell] = fac.display_name
		var spec_key: StringName = &"Camp_hostile" if (fac.facility_type == &"Camp" and fac.owner_faction_id != 1) else fac.facility_type
		_spawn_facility_sprite(spec_key, pos, fac.max_hp > 0 and fac.building_hp <= 0)
		banners.append({
			"id": fac.facility_instance_id,
			"text": fac.display_name,
			"world_pos": pos,
			"tier": 1 if (fac.is_objective or fac.footprint_radius > 0) else 2,
			"stage_id": 0,
			"faction_id": fac.owner_faction_id,
		})
	banner_layer.set_banners(banners)


func refresh_fog(map_state: BattleMapState, viewer_faction_id: int) -> void:
	fog_layer.clear()
	if map_state == null or not map_state.enable_fog:
		fog_painter.clear_fog()
		return
	var states := PackedByteArray()
	states.resize(_cols * _rows)
	for r: int in range(_rows):
		for c: int in range(_cols):
			var st: int = map_state.get_fog_state(viewer_faction_id, HexMath.odd_r_to_axial(Vector2i(c, r)))
			states[r * _cols + c] = st
	fog_painter.build(_cols, _rows, states, get_tile_size(), odd_r_to_pixel(Vector2i.ZERO))


func set_fog_visible(v: bool) -> void:
	fog_painter.visible = v and fog_painter.texture != null


func set_highlights(
		reachable: Array[Vector2i],
		attackable: Array[Vector2i],
		skill_area: Array[Vector2i] = [],
		selected: Vector2i = Vector2i(-999, -999)
) -> void:
	reachable_layer.clear()
	attackable_layer.clear()
	skill_layer.clear()
	for h: Vector2i in reachable:
		reachable_layer.set_cell(HexMath.axial_to_odd_r(h), 0, Vector2i(2, 0))
	for h: Vector2i in attackable:
		attackable_layer.set_cell(HexMath.axial_to_odd_r(h), 0, Vector2i(3, 0))
	for h: Vector2i in skill_area:
		skill_layer.set_cell(HexMath.axial_to_odd_r(h), 0, Vector2i(4, 0))
	_selected_axial = selected
	_redraw_selection_layer()


func set_hover_hex(axial: Vector2i) -> void:
	if axial == _hover_axial:
		return
	_hover_axial = axial
	_redraw_selection_layer()


func _redraw_selection_layer() -> void:
	selection_layer.clear()
	if _selected_axial.x > -900:
		var sel_cell: Vector2i = HexMath.axial_to_odd_r(_selected_axial)
		if is_in_bounds_odd_r(sel_cell):
			selection_layer.set_cell(sel_cell, 0, Vector2i(5, 0))
	if _hover_axial.x > -900:
		var hov_cell: Vector2i = HexMath.axial_to_odd_r(_hover_axial)
		if is_in_bounds_odd_r(hov_cell):
			selection_layer.set_cell(hov_cell, 0, Vector2i(5, 0))


func update_lod(zoom_value: float) -> void:
	var tier: StringName = BattleCameraController.compute_lod_for_zoom(zoom_value)
	vector_layers.set_lod(tier)
	grid_layer.visible = _show_grid and (tier == &"near" or tier == &"close")
	prop_layer.visible = tier != &"far"
	banner_layer.update_layout(tier, false)


func get_cell_summary(odd_r: Vector2i) -> Dictionary:
	if not is_in_bounds_odd_r(odd_r):
		return {}
	var idx: int = odd_r.y * _cols + odd_r.x
	var t: int = int(_terrain_grid[idx])
	var lf: int = int(_landform_grid[idx]) if idx < _landform_grid.size() else 0
	return {
		"odd_r": odd_r, "axial": HexMath.odd_r_to_axial(odd_r),
		"terrain_id": t, "landform_id": lf,
		"terrain_name": MapTerrainComposer.get_terrain_label(t, lf),
		"facility": str(_facility_names.get(odd_r, "")),
	}
