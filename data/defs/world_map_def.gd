class_name WorldMapDef
extends Resource
## Master hex map resource (e.g. Vietnam 5 km odd-r grid) supporting tactical rectangular crops (EasyTech / vnciv pattern).

enum Landform {
	WATER = 0,
	ALLUVIAL_PLAIN = 1,
	WETLAND_MANGROVE = 2,
	BAMBOO_WOODLAND = 3,
	MIDLAND_BOWL_HILL = 4,
	VALLEY_CORRIDOR = 5,
	PLATEAU_TOP = 6,
	PLATEAU_ESCARPMENT = 7,
	KARST_LIMESTONE = 8,
	MOUNTAIN_SLOPE = 9,
	MOUNTAIN_RIDGE = 10,
}

@export_group("Identity")
@export var map_id: StringName = &"vietnam_5km"
@export var display_name: String = "Đại Việt"
@export var hex_radius_km: float = 5.0
@export var cols: int = 0
@export var rows: int = 0

@export_group("Grid Arrays")
@export var terrain_cells: PackedByteArray = PackedByteArray()
@export var water_class: PackedByteArray = PackedByteArray()
@export var relief_class: PackedByteArray = PackedByteArray()
@export var cover_class: PackedByteArray = PackedByteArray()
@export var region_id: PackedByteArray = PackedByteArray()
@export var elevation_u8: PackedByteArray = PackedByteArray()
@export var landform_class: PackedByteArray = PackedByteArray()

@export_group("Vector Features & Landmarks")
@export var rivers: Array[Dictionary] = []
@export var landmarks: Array[Dictionary] = []
@export var provinces: Array[Dictionary] = []


static func align_crop_origin(origin_odd_r: Vector2i) -> Vector2i:
	## Forces y to be even so odd-r row parity and neighbor offsets stay identical after cropping.
	return Vector2i(origin_odd_r.x, origin_odd_r.y & ~1)


func is_in_bounds(odd_r: Vector2i) -> bool:
	return odd_r.x >= 0 and odd_r.x < cols and odd_r.y >= 0 and odd_r.y < rows


func cell_index(odd_r: Vector2i) -> int:
	if not is_in_bounds(odd_r):
		return -1
	return odd_r.y * cols + odd_r.x


func _read_byte(arr: PackedByteArray, idx: int, fallback: int = 0) -> int:
	if idx < 0 or idx >= arr.size():
		return fallback
	return int(arr[idx])


func get_terrain(odd_r: Vector2i) -> int:
	return _read_byte(terrain_cells, cell_index(odd_r), 0)


func get_water(odd_r: Vector2i) -> int:
	return _read_byte(water_class, cell_index(odd_r), 0)


func get_relief(odd_r: Vector2i) -> int:
	return _read_byte(relief_class, cell_index(odd_r), 0)


func get_cover(odd_r: Vector2i) -> int:
	return _read_byte(cover_class, cell_index(odd_r), 0)


func get_region(odd_r: Vector2i) -> int:
	return _read_byte(region_id, cell_index(odd_r), 0)


func get_elevation_u8(odd_r: Vector2i) -> int:
	return _read_byte(elevation_u8, cell_index(odd_r), 0)


func get_landform(odd_r: Vector2i) -> int:
	return _read_byte(landform_class, cell_index(odd_r), 0)


func extract_crop(origin_odd_r: Vector2i, crop_w: int, crop_h: int) -> Dictionary:
	var aligned: Vector2i = align_crop_origin(origin_odd_r)
	var size: int = maxi(0, crop_w) * maxi(0, crop_h)
	var out_terrain := PackedByteArray()
	var out_water := PackedByteArray()
	var out_relief := PackedByteArray()
	var out_cover := PackedByteArray()
	var out_region := PackedByteArray()
	var out_elevation := PackedByteArray()
	var out_landform := PackedByteArray()
	out_terrain.resize(size)
	out_water.resize(size)
	out_relief.resize(size)
	out_cover.resize(size)
	out_region.resize(size)
	out_elevation.resize(size)
	out_landform.resize(size)

	for r: int in range(crop_h):
		for c: int in range(crop_w):
			var dst_idx: int = r * crop_w + c
			var src_cell := Vector2i(aligned.x + c, aligned.y + r)
			var src_idx: int = cell_index(src_cell)
			out_terrain[dst_idx] = _read_byte(terrain_cells, src_idx, 0)
			out_water[dst_idx] = _read_byte(water_class, src_idx, 0)
			out_relief[dst_idx] = _read_byte(relief_class, src_idx, 0)
			out_cover[dst_idx] = _read_byte(cover_class, src_idx, 0)
			out_region[dst_idx] = _read_byte(region_id, src_idx, 0)
			out_elevation[dst_idx] = _read_byte(elevation_u8, src_idx, 0)
			out_landform[dst_idx] = _read_byte(landform_class, src_idx, 0)

	var ox: float = HexMath.SQRT3 * float(aligned.x)
	var oy: float = 1.5 * float(aligned.y)
	var max_x: float = HexMath.SQRT3 * (float(crop_w) + 0.5)
	var max_y: float = 1.5 * float(crop_h)
	var margin: float = 2.0
	var out_rivers: Array[Dictionary] = []

	for rv: Dictionary in rivers:
		var pts: PackedVector2Array = rv.get("points", PackedVector2Array()) as PackedVector2Array
		if pts.size() < 2:
			continue
		var local_pts := PackedVector2Array()
		var any_inside: bool = false
		for p: Vector2 in pts:
			var lp := Vector2(p.x - ox, p.y - oy)
			local_pts.append(lp)
			if lp.x >= -margin and lp.x <= max_x + margin and lp.y >= -margin and lp.y <= max_y + margin:
				any_inside = true
		if any_inside:
			out_rivers.append({
				"name": str(rv.get("name", "")),
				"rank": int(rv.get("rank", 3)),
				"dis0": float(rv.get("dis0", 15.0)),
				"dis1": float(rv.get("dis1", 60.0)),
				"points": local_pts,
			})

	return {
		"origin": aligned,
		"cols": crop_w,
		"rows": crop_h,
		"terrain_cells": out_terrain,
		"water_class": out_water,
		"relief_class": out_relief,
		"cover_class": out_cover,
		"region_id": out_region,
		"elevation_u8": out_elevation,
		"landform_class": out_landform,
		"rivers": out_rivers,
	}
