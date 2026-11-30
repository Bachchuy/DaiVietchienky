class_name MapTerrainComposer
extends RefCounted
## Region-aware terrain composer: builds continuous overlapping mountain massifs along ridges & karst belts,
## keeps plateaus & valleys clean for negative space, and clusters midland hills & woodland belts.

const EVEN_DELTAS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const ODD_DELTAS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1)]


static func get_terrain_label(terrain_id: int, landform_id: int = 0) -> String:
	match terrain_id:
		BattleMapState.TerrainType.HIGH_MOUNTAIN:
			return "Núi đá vôi hiểm trở" if landform_id == WorldMapDef.Landform.KARST_LIMESTONE else "Núi cao hiểm trở"
		BattleMapState.TerrainType.HILLS:
			match landform_id:
				WorldMapDef.Landform.PLATEAU_TOP: return "Cao nguyên"
				WorldMapDef.Landform.PLATEAU_ESCARPMENT: return "Sườn cao nguyên"
				WorldMapDef.Landform.KARST_LIMESTONE: return "Núi đá vôi"
				WorldMapDef.Landform.MIDLAND_BOWL_HILL: return "Đồi trung du"
				WorldMapDef.Landform.MOUNTAIN_RIDGE: return "Sống núi"
				WorldMapDef.Landform.MOUNTAIN_SLOPE: return "Sườn núi"
				_: return "Đồi núi"
		BattleMapState.TerrainType.PLAINS:
			if landform_id == WorldMapDef.Landform.PLATEAU_TOP:
				return "Mặt cao nguyên"
			if landform_id == WorldMapDef.Landform.VALLEY_CORRIDOR:
				return "Thung lũng"
			return "Đồng bằng"
		BattleMapState.TerrainType.FOREST:
			if landform_id == WorldMapDef.Landform.PLATEAU_TOP:
				return "Rừng cao nguyên"
			if landform_id == WorldMapDef.Landform.VALLEY_CORRIDOR:
				return "Rừng thung lũng"
			return "Rừng rậm"
		BattleMapState.TerrainType.SWAMP: return "Đầm lầy"
		BattleMapState.TerrainType.SHALLOW_RIVER: return "Sông cạn"
		BattleMapState.TerrainType.DEEP_WATER: return "Biển sâu"
		BattleMapState.TerrainType.FORT: return "Thành trì"
		BattleMapState.TerrainType.ROAD_PORT: return "Đường / Bến"
		BattleMapState.TerrainType.STAKED_WATER: return "Bãi cọc"
		_: return "Không rõ"


static func _hash(col: int, row: int, salt: int) -> int:
	var h: int = (col * 374761393 + row * 668265263 + salt * 2246822519) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return (h ^ (h >> 16)) & 0x7fffffff


static func _hash01(col: int, row: int, salt: int) -> float:
	return float(_hash(col, row, salt)) / 2147483647.0


static func _vnoise(x: float, y: float, salt: int) -> float:
	var ix: int = int(floor(x))
	var iy: int = int(floor(y))
	var fx: float = x - float(ix)
	var fy: float = y - float(iy)
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uy: float = fy * fy * (3.0 - 2.0 * fy)
	var a: float = _hash01(ix, iy, salt)
	var b: float = _hash01(ix + 1, iy, salt)
	var c: float = _hash01(ix, iy + 1, salt)
	var d: float = _hash01(ix + 1, iy + 1, salt)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)


static func _cluster_noise(c: int, r: int, salt: int) -> float:
	return _vnoise(float(c) * 0.24, float(r) * 0.24, salt) * 0.72 + _vnoise(float(c) * 0.52, float(r) * 0.52, salt + 37) * 0.28


static func _neighbors(c: int, r: int, cols: int, rows: int) -> Array[Vector2i]:
	var deltas: Array[Vector2i] = ODD_DELTAS if (r & 1) == 1 else EVEN_DELTAS
	var out: Array[Vector2i] = []
	for d: Vector2i in deltas:
		var nc: int = c + d.x
		var nr: int = r + d.y
		if nc >= 0 and nc < cols and nr >= 0 and nr < rows:
			out.append(Vector2i(nc, nr))
	return out


static func _byte_at(arr: PackedByteArray, idx: int, fallback: int = 0) -> int:
	return int(arr[idx]) if idx >= 0 and idx < arr.size() else fallback


static func _is_ridge_cell(t: int, lf: int) -> bool:
	if t == BattleMapState.TerrainType.PLAINS or t == BattleMapState.TerrainType.FOREST:
		return false
	return t == BattleMapState.TerrainType.HIGH_MOUNTAIN or lf == WorldMapDef.Landform.MOUNTAIN_RIDGE or lf == WorldMapDef.Landform.KARST_LIMESTONE


static func _entry(
		kind: StringName,
		variant: int,
		pos: Vector2,
		scale_mul: float,
		layer: int,
		tint: Color,
		category: StringName,
		flip_h: bool = false
) -> Dictionary:
	return {
		"kind": kind,
		"variant": variant,
		"pos": pos,
		"scale": scale_mul,
		"layer": layer,
		"flip_h": flip_h,
		"tint": tint,
		"category": category,
	}


static func compose_props(
		cols: int,
		rows: int,
		terrain_grid: PackedByteArray,
		water_grid: PackedByteArray,
		relief_grid: PackedByteArray,
		landform_grid: PackedByteArray,
		elevation_grid: PackedByteArray,
		region_grid: PackedByteArray,
		skip_cells: Dictionary,
		center_fn: Callable,
		is_tactical_stage: bool
) -> Array[Dictionary]:
	var total: int = cols * rows
	var entries: Array[Dictionary] = []
	if total <= 0:
		return entries

	var landmark_guard := PackedByteArray()
	landmark_guard.resize(total)
	for cell_var: Variant in skip_cells.keys():
		var cell: Vector2i = cell_var as Vector2i
		for d_cell: Vector2i in [cell, Vector2i(cell.x, cell.y + 1)]:
			if d_cell.x >= 0 and d_cell.x < cols and d_cell.y >= 0 and d_cell.y < rows:
				landmark_guard[d_cell.y * cols + d_cell.x] = 1

	# Pass 1: Continuous overlapping mountain massifs (HIGH_MOUNTAIN, MOUNTAIN_RIDGE, KARST_LIMESTONE)
	for r: int in range(rows):
		for c: int in range(cols):
			var idx: int = r * cols + c
			if skip_cells.has(Vector2i(c, r)) or landmark_guard[idx] != 0:
				continue
			var t: int = _byte_at(terrain_grid, idx, 0)
			var lf: int = _byte_at(landform_grid, idx, 0)
			if not _is_ridge_cell(t, lf):
				continue

			var h: int = _hash(c, r, 101)
			var reg: int = _byte_at(region_grid, idx, 0)
			var elev: float = float(_byte_at(elevation_grid, idx, 140)) / 255.0
			var is_karst: bool = (lf == WorldMapDef.Landform.KARST_LIMESTONE)
			var tint := Color(0.95 + 0.08 * elev, 0.96 + 0.07 * elev, 0.92 + 0.05 * elev, 1.0)
			if is_karst:
				tint = Color(0.84, 0.92, 0.87, 1.0)
			if reg == 1:
				tint = tint.lerp(Color(0.90, 0.91, 0.86, 1.0), 0.55)
			var pos: Vector2 = center_fn.call(c, r) as Vector2

			if is_tactical_stage:
				if t == BattleMapState.TerrainType.HIGH_MOUNTAIN:
					var kind_t: StringName = &"karst_peak" if is_karst else &"high_mountain"
					entries.append(_entry(kind_t, h, pos + Vector2((_hash01(c, r, 3) - 0.5) * 10.0, -4.0), 1.08 + _hash01(c, r, 5) * 0.14, 2, tint, &"relief"))
				else:
					var kind_h: StringName = &"karst_peak" if is_karst else &"hill_bowl"
					entries.append(_entry(kind_h, h, pos + Vector2((_hash01(c, r, 7) - 0.5) * 14.0, -18.0), 0.76 + _hash01(c, r, 9) * 0.12, 1, tint, &"relief"))
				continue

			var jpos: Vector2 = pos + Vector2((_hash01(c, r, 11) - 0.5) * 48.0, (_hash01(c, r, 13) - 0.5) * 32.0)
			var place_main: bool = (t == BattleMapState.TerrainType.HIGH_MOUNTAIN) or ((h % 10) < 8)
			if place_main:
				var main_kind: StringName = &"karst_peak" if is_karst else (&"high_mountain" if t == BattleMapState.TerrainType.HIGH_MOUNTAIN else &"mountain")
				var main_sc: float = (
					1.15 + _hash01(c, r, 17) * 0.27 if t == BattleMapState.TerrainType.HIGH_MOUNTAIN
					else (0.96 + _hash01(c, r, 17) * 0.28 if is_karst else 0.95 + _hash01(c, r, 17) * 0.25)
				)
				entries.append(_entry(main_kind, h, jpos, main_sc, 2, tint, &"relief"))

			var nbs: Array[Vector2i] = _neighbors(c, r, cols, rows)
			var bridged: bool = false
			var has_south_open: bool = false
			for nb: Vector2i in nbs:
				var nidx: int = nb.y * cols + nb.x
				var nt: int = _byte_at(terrain_grid, nidx, 0)
				var nlf: int = _byte_at(landform_grid, nidx, 0)
				if not bridged and (nb.y > r or (nb.y == r and nb.x > c)) and landmark_guard[nidx] == 0 and _is_ridge_cell(nt, nlf):
					if (h % 10) < 5:
						var nb_pos: Vector2 = center_fn.call(nb.x, nb.y) as Vector2
						var bpos: Vector2 = pos.lerp(nb_pos, 0.48) + Vector2((_hash01(c, r, 19) - 0.5) * 16.0, (_hash01(c, r, 23) - 0.5) * 10.0)
						var bkind: StringName = &"karst_range" if is_karst else &"mountain_range"
						entries.append(_entry(bkind, h + 1, bpos, 0.90 + _hash01(c, r, 29) * 0.24, 2, tint, &"relief"))
						bridged = true
				elif nb.y > r and not _is_ridge_cell(nt, nlf) and nt != BattleMapState.TerrainType.DEEP_WATER:
					has_south_open = true

			if has_south_open and (h % 3) == 0:
				var apron_pos: Vector2 = pos + Vector2((_hash01(c, r, 31) - 0.5) * 28.0, 24.0 + _hash01(c, r, 37) * 10.0)
				entries.append(_entry(&"foothill" if (h % 2) == 0 else &"hill_bowl", h + 2, apron_pos, 0.86 + _hash01(c, r, 41) * 0.16, 1, tint, &"relief"))
				if is_karst or (h % 6) == 0:
					entries.append(_entry(&"grove", h + 3, apron_pos + Vector2((_hash01(c, r, 43) - 0.5) * 18.0, 4.0), 0.78, 1, tint, &"foliage", (h & 1) == 1))

	# Pass 2: Escarpments, clustered midland hills, overlapping forest belts, swamps & reefs
	for r: int in range(rows):
		for c: int in range(cols):
			var cell := Vector2i(c, r)
			if skip_cells.has(cell):
				continue
			var idx: int = r * cols + c
			var t: int = _byte_at(terrain_grid, idx, 0)
			var lf: int = _byte_at(landform_grid, idx, 0)
			var rel: int = _byte_at(relief_grid, idx, 0)
			var w_cls: int = _byte_at(water_grid, idx, 0)
			var reg: int = _byte_at(region_grid, idx, 0)
			var h: int = _hash(c, r, 211)
			var tint := Color(0.90, 0.91, 0.86, 1.0) if reg == 1 else Color.WHITE
			var pos: Vector2 = center_fn.call(c, r) as Vector2
			var jpos: Vector2 = pos + Vector2((_hash01(c, r, 47) - 0.5) * 32.0, (_hash01(c, r, 53) - 0.5) * 20.0)

			if t == BattleMapState.TerrainType.DEEP_WATER:
				if w_cls == 2:
					var near_karst: bool = false
					for nb: Vector2i in _neighbors(c, r, cols, rows):
						if _byte_at(landform_grid, nb.y * cols + nb.x, 0) == WorldMapDef.Landform.KARST_LIMESTONE:
							near_karst = true
							break
					if _hash01(c, r, 59) < (0.14 if near_karst else 0.04):
						entries.append(_entry(&"reef", h, jpos, 0.80 + _hash01(c, r, 61) * 0.28, 0, Color.WHITE, &"water", (h & 1) == 1))
				continue

			if t == BattleMapState.TerrainType.SWAMP:
				entries.append(_entry(&"swamp", h, jpos, 0.84 + _hash01(c, r, 67) * 0.22, 0, tint, &"swamp", (h & 1) == 1))
				continue

			if t == BattleMapState.TerrainType.FOREST:
				if is_tactical_stage:
					var fpos: Vector2 = pos + Vector2((_hash01(c, r, 73) - 0.5) * 18.0, -14.0)
					var fsc: float = 0.76 + _hash01(c, r, 79) * 0.16
					entries.append(_entry(&"forest" if (h % 3) != 0 else &"grove", h, fpos, fsc, 1, tint, &"foliage", (h & 1) == 1))
					continue

				var cl_f: float = _cluster_noise(c, r, 307)
				var shade: float = _cluster_noise(c, r, 521)
				var ftint := Color(0.90 + 0.16 * shade, 0.94 + 0.12 * shade, 0.86 + 0.12 * shade, 1.0)
				if reg == 1:
					ftint = ftint.lerp(tint, 0.50)

				var clearing_th: float = 0.50 if lf == WorldMapDef.Landform.PLATEAU_TOP else (0.45 if lf == WorldMapDef.Landform.VALLEY_CORRIDOR else 0.34)
				if cl_f < clearing_th:
					if (h % 10) < 3:
						var tpos: Vector2 = pos + Vector2((_hash01(c, r, 71) - 0.5) * 44.0, (_hash01(c, r, 73) - 0.5) * 28.0)
						entries.append(_entry(&"tuft", h, tpos, 0.72 + _hash01(c, r, 79) * 0.24, 1, ftint, &"foliage", (h & 1) == 1))
					continue

				if cl_f < 0.56:
					var mpos: Vector2 = pos + Vector2((_hash01(c, r, 83) - 0.5) * 88.0, (_hash01(c, r, 89) - 0.5) * 60.0)
					var mkind: StringName = &"grove" if (h % 2) == 0 else &"forest"
					entries.append(_entry(mkind, h, mpos, 0.80 + _hash01(c, r, 91) * 0.32, 1, ftint, &"foliage", (h & 1) == 1))
					continue

				var cpos: Vector2 = pos + Vector2((_hash01(c, r, 97) - 0.5) * 92.0, (_hash01(c, r, 101) - 0.5) * 64.0)
				entries.append(_entry(&"forest_core", h, cpos, 0.90 + _hash01(c, r, 103) * 0.34, 1, ftint, &"foliage", (h & 1) == 1))

				var f_count: int = 0
				for nb: Vector2i in _neighbors(c, r, cols, rows):
					if _byte_at(terrain_grid, nb.y * cols + nb.x, 0) == BattleMapState.TerrainType.FOREST:
						f_count += 1
				if f_count >= 3 and (h % 5) < 3:
					var sx: float = 34.0 + _hash01(c, r, 109) * 22.0
					if ((h >> 2) & 1) == 1:
						sx = -sx
					var sy: float = 20.0 + _hash01(c, r, 113) * 12.0
					if ((h >> 3) & 1) == 1:
						sy = -sy
					var skind: StringName = &"grove" if ((h >> 1) & 1) == 0 else &"tuft"
					var stint: Color = ftint * Color(0.95, 0.98, 0.92, 1.0)
					entries.append(_entry(skind, h + 5, cpos + Vector2(sx, sy), 0.76 + _hash01(c, r, 127) * 0.32, 1, stint, &"foliage", ((h >> 4) & 1) == 1))
				continue

			if t != BattleMapState.TerrainType.HILLS:
				continue
			if lf == WorldMapDef.Landform.MOUNTAIN_RIDGE or lf == WorldMapDef.Landform.KARST_LIMESTONE or lf == WorldMapDef.Landform.PLATEAU_TOP or lf == WorldMapDef.Landform.VALLEY_CORRIDOR:
				continue

			if is_tactical_stage:
				var th_pos: Vector2 = pos + Vector2((_hash01(c, r, 83) - 0.5) * 16.0, -18.0)
				entries.append(_entry(&"hill_bowl", h, th_pos, 0.76 + _hash01(c, r, 89) * 0.12, 1, tint, &"relief"))
				continue

			if lf == WorldMapDef.Landform.PLATEAU_ESCARPMENT:
				if (h % 10) < 7:
					entries.append(_entry(&"escarpment", h, pos + Vector2((_hash01(c, r, 97) - 0.5) * 20.0, 6.0), 0.92 + _hash01(c, r, 101) * 0.18, 1, tint, &"relief"))
			elif lf == WorldMapDef.Landform.MOUNTAIN_SLOPE:
				if _cluster_noise(c, r, 431) > 0.62:
					entries.append(_entry(&"foothill", h, jpos, 0.80 + _hash01(c, r, 103) * 0.18, 1, tint, &"relief"))
			elif lf == WorldMapDef.Landform.MIDLAND_BOWL_HILL or rel >= 1:
				if _cluster_noise(c, r, 409) > 0.62:
					var mkind: StringName = &"hill" if (h % 3) != 0 else &"foothill"
					entries.append(_entry(mkind, h, jpos, 0.82 + _hash01(c, r, 107) * 0.22, 1, tint, &"relief"))

	return entries
