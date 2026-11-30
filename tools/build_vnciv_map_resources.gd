extends SceneTree
## Builds native Godot TileSets and vietnam_master_map.res from generated PNGs and _build_vnciv_map_manifest.json.

const MANIFEST_PATH := "res://tools/_build_vnciv_map_manifest.json"
const TERRAIN_PNG := "res://assets_clean/daiviet/map/terrain_hex_atlas.png"
const OVERLAY_PNG := "res://assets_clean/daiviet/map/hex_overlays_atlas.png"
const TERRAIN_TS_OUT := "res://assets_clean/daiviet/map/daiviet_terrain_tileset.tres"
const OVERLAY_TS_OUT := "res://assets_clean/daiviet/map/daiviet_overlay_tileset.tres"
const MASTER_MAP_OUT := "res://data/maps/vietnam_master_map.res"
const STAGE_10101_PATH := "res://data/stages/10101_binh_le_nguyen/stage_10101.tres"

const TILE_SIZE := Vector2i(128, 148)

const ROW_METADATA: Array[Dictionary] = [
	{"terrain_type": 0, "visual_kind": "plains", "is_water": false},
	{"terrain_type": 1, "visual_kind": "forest", "is_water": false},
	{"terrain_type": 2, "visual_kind": "hills", "is_water": false},
	{"terrain_type": 3, "visual_kind": "swamp", "is_water": false},
	{"terrain_type": 4, "visual_kind": "shallow_river", "is_water": true},
	{"terrain_type": 5, "visual_kind": "deep_water", "is_water": true},
	{"terrain_type": 6, "visual_kind": "fort", "is_water": false},
	{"terrain_type": 7, "visual_kind": "road_port", "is_water": false},
	{"terrain_type": 8, "visual_kind": "staked_water", "is_water": true},
	{"terrain_type": 0, "visual_kind": "paddy_red", "is_water": false},
	{"terrain_type": 2, "visual_kind": "mountain", "is_water": false},
	{"terrain_type": 5, "visual_kind": "coastal_water", "is_water": true},
	{"terrain_type": 0, "visual_kind": "foreign_land", "is_water": false},
	{"terrain_type": 9, "visual_kind": "high_mountain", "is_water": false},
]


func _initialize() -> void:
	var code: int = _run()
	quit(code)


func _run() -> int:
	if not _build_terrain_tileset():
		return 1
	if not _build_overlay_tileset():
		return 1
	if not _build_master_world_map():
		return 1
	if not _update_stage_10101():
		return 1
	print("BUILD_VNCIV_MAP_RESOURCES_OK")
	return 0


func _make_hex_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_HEXAGON
	ts.tile_layout = TileSet.TILE_LAYOUT_STACKED
	ts.tile_offset_axis = TileSet.TILE_OFFSET_AXIS_HORIZONTAL
	ts.tile_size = TILE_SIZE
	return ts


func _build_terrain_tileset() -> bool:
	var tex: Texture2D = ResourceLoader.load(TERRAIN_PNG) as Texture2D
	if tex == null:
		push_error("Cannot load %s" % TERRAIN_PNG)
		return false
	var ts: TileSet = _make_hex_tileset()
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "terrain_type")
	ts.set_custom_data_layer_type(0, TYPE_INT)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "visual_kind")
	ts.set_custom_data_layer_type(1, TYPE_STRING)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(2, "is_water")
	ts.set_custom_data_layer_type(2, TYPE_BOOL)

	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = TILE_SIZE
	ts.add_source(src, 0)

	for row: int in range(ROW_METADATA.size()):
		var meta: Dictionary = ROW_METADATA[row]
		for col: int in range(4):
			var coord := Vector2i(col, row)
			src.create_tile(coord)
			var td: TileData = src.get_tile_data(coord, 0)
			if td != null:
				td.set_custom_data("terrain_type", int(meta["terrain_type"]))
				td.set_custom_data("visual_kind", str(meta["visual_kind"]))
				td.set_custom_data("is_water", bool(meta["is_water"]))

	return ResourceSaver.save(ts, TERRAIN_TS_OUT) == OK


func _build_overlay_tileset() -> bool:
	var tex: Texture2D = ResourceLoader.load(OVERLAY_PNG) as Texture2D
	if tex == null:
		push_error("Cannot load %s" % OVERLAY_PNG)
		return false
	var ts: TileSet = _make_hex_tileset()
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = TILE_SIZE
	ts.add_source(src, 0)
	for col: int in range(7):
		src.create_tile(Vector2i(col, 0))
	return ResourceSaver.save(ts, OVERLAY_TS_OUT) == OK


func _build_master_world_map() -> bool:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("Missing manifest %s" % MANIFEST_PATH)
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not (parsed is Dictionary):
		push_error("Invalid manifest JSON")
		return false
	var d: Dictionary = parsed as Dictionary

	var wm := WorldMapDef.new()
	wm.map_id = StringName(str(d.get("map_id", "vietnam_5km")))
	wm.display_name = str(d.get("display_name", "Đại Việt"))
	wm.hex_radius_km = float(d.get("hex_radius_km", 5.0))
	wm.cols = int(d.get("cols", 0))
	wm.rows = int(d.get("rows", 0))
	wm.terrain_cells = _to_packed_bytes(d.get("terrain_cells", []))
	wm.water_class = _to_packed_bytes(d.get("water_class", []))
	wm.relief_class = _to_packed_bytes(d.get("relief_class", []))
	wm.cover_class = _to_packed_bytes(d.get("cover_class", []))
	wm.region_id = _to_packed_bytes(d.get("region_id", []))
	wm.elevation_u8 = _to_packed_bytes(d.get("elevation_u8", []))
	wm.landform_class = _to_packed_bytes(d.get("landform_class", []))

	var rv_list: Array[Dictionary] = []
	for raw_rv: Variant in d.get("rivers", []):
		var rdict: Dictionary = raw_rv as Dictionary
		var flat: Array = rdict.get("points", []) as Array
		var pts := PackedVector2Array()
		pts.resize(flat.size() / 2)
		for i: int in range(pts.size()):
			pts[i] = Vector2(float(flat[i * 2]), float(flat[i * 2 + 1]))
		rv_list.append({
			"name": str(rdict.get("name", "")),
			"rank": int(rdict.get("rank", 3)),
			"dis0": float(rdict.get("dis0", 15.0)),
			"dis1": float(rdict.get("dis1", 60.0)),
			"points": pts,
		})
	wm.rivers = rv_list

	var lm_list: Array[Dictionary] = []
	for raw_lm: Variant in d.get("landmarks", []):
		var ldict: Dictionary = raw_lm as Dictionary
		var xy: Array = ldict.get("odd_r", [0, 0]) as Array
		lm_list.append({
			"id": StringName(str(ldict.get("id", ""))),
			"name": str(ldict.get("name", "")),
			"odd_r": Vector2i(int(xy[0]), int(xy[1])),
			"tier": int(ldict.get("tier", 2)),
			"stage_id": int(ldict.get("stage_id", 0)),
		})
	wm.landmarks = lm_list

	var prov_list: Array[Dictionary] = []
	for raw_p: Variant in d.get("provinces", []):
		var pdict: Dictionary = raw_p as Dictionary
		var xy: Array = pdict.get("label_odd_r", [0, 0]) as Array
		prov_list.append({
			"id": int(pdict.get("id", 0)),
			"name": str(pdict.get("name", "")),
			"abbr": str(pdict.get("abbr", "")),
			"label_odd_r": Vector2i(int(xy[0]), int(xy[1])),
		})
	wm.provinces = prov_list

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/maps"))
	return ResourceSaver.save(wm, MASTER_MAP_OUT) == OK


func _to_packed_bytes(arr: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(arr.size())
	for i: int in range(arr.size()):
		out[i] = int(arr[i])
	return out


func _update_stage_10101() -> bool:
	var stage: StageDef = ResourceLoader.load(STAGE_10101_PATH) as StageDef
	if stage == null:
		push_error("Cannot load %s" % STAGE_10101_PATH)
		return false
	stage.use_master_map_base = true
	stage.master_map_path = MASTER_MAP_OUT
	stage.crop_origin_odd_r = Vector2i(39, 30)
	if ResourceSaver.save(stage, STAGE_10101_PATH) != OK:
		return false

	var reg: DataRegistry = ResourceLoader.load("res://data/registry.tres") as DataRegistry
	if reg != null:
		var reg_stage: StageDef = reg.get_stage(10101)
		if reg_stage != null:
			reg_stage.use_master_map_base = true
			reg_stage.master_map_path = MASTER_MAP_OUT
			reg_stage.crop_origin_odd_r = Vector2i(39, 30)
		return ResourceSaver.save(reg, "res://data/registry.tres") == OK
	return true
