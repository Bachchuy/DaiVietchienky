class_name MapTerrainComposer
extends RefCounted
## Region-aware terrain prop composer: separates plateaus, valleys, karst belts, midland hills,
## mountain ridges, and impassable high mountains instead of placing 1 sprite per hex.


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


const EVEN_DELTAS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const ODD_DELTAS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1)]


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


static func _entry(
		kind: StringName,
		variant: int,
		pos: Vector2,
		scale_mul: float,
		layer: int,
		tint: Color,
		category: StringName
) -> Dictionary:
	return {
		"kind": kind,
		"variant": variant,
		"pos": pos,
		"scale": scale_mul,
		"layer": layer,
		"flip_h": false,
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

	var inhibited := PackedByteArray()
	inhibited.resize(total)
	var forest_covered := PackedByteArray()
	forest_covered.resize(total)

	# Keep facilities & southern neighbors of landmarks free from tall overlapping peaks
	for cell_var: Variant in skip_cells.keys():
		var cell: Vector2i = cell_var as Vector2i
		for d_cell: Vector2i in [cell, Vector2i(cell.x, cell.y + 1)]:
			if d_cell.x >= 0 and d_cell.x < cols and d_cell.y >= 0 and d_cell.y < rows:
				inhibited[d_cell.y * cols + d_cell.x] = 1

	# Pass 1: Ridge cores, High Mountains & Karst ranges (multi-hex bridging + spatial inhibition)
	for r: int in range(rows):
		for c: int in range(cols):
			var idx: int = r * cols + c
			if skip_cells.has(Vector2i(c, r)) or inhibited[idx] != 0:
				continue
			var t: int = _byte_at(terrain_grid, idx, 0)
			var lf: int = _byte_at(landform_grid, idx, 0)
			if t != BattleMapState.TerrainType.HIGH_MOUNTAIN and lf != WorldMapDef.Landform.MOUNTAIN_RIDGE and lf != WorldMapDef.Landform.KARST_LIMESTONE:
				continue
			if t == BattleMapState.TerrainType.PLAINS or t == BattleMapState.TerrainType.FOREST:
				continue

			var h: int = _hash(c, r, 101)
			var reg: int = _byte_at(region_grid, idx, 0)
			var elev: float = float(_byte_at(elevation_grid, idx, 140)) / 255.0
			var tint := Color(0.86, 0.87, 0.83, 1.0) if reg == 1 else Color(0.95 + 0.07 * elev, 0.96, 0.93 + 0.05 * elev, 1.0)
			var pos: Vector2 = center_fn.call(c, r) as Vector2
			var nbs: Array[Vector2i] = _neighbors(c, r, cols, rows)

			if is_tactical_stage:
				if t == BattleMapState.TerrainType.HIGH_MOUNTAIN:
					var kind_t: StringName = &"karst_peak" if lf == WorldMapDef.Landform.KARST_LIMESTONE else &"high_mountain"
					entries.append(_entry(kind_t, h, pos + Vector2((_hash01(c, r, 3) - 0.5) * 10.0, -4.0), 1.02 + _hash01(c, r, 5) * 0.14, 2, tint, &"relief"))
				else:
					var kind_h: StringName = &"karst_peak" if lf == WorldMapDef.Landform.KARST_LIMESTONE else &"hill"
					entries.append(_entry(kind_h, h, pos + Vector2((_hash01(c, r, 7) - 0.5) * 14.0, -18.0), 0.74 + _hash01(c, r, 9) * 0.12, 1, tint, &"relief"))
				continue

			var ridge_nb := Vector2i(-1, -1)
			for nb: Vector2i in nbs:
				if nb.y < r or (nb.y == r and nb.x <= c):
					continue
				var nidx: int = nb.y * cols + nb.x
				var nt: int = _byte_at(terrain_grid, nidx, 0)
				var nlf: int = _byte_at(landform_grid, nidx, 0)
				if inhibited[nidx] == 0 and (nt == BattleMapState.TerrainType.HIGH_MOUNTAIN or nlf == WorldMapDef.Landform.MOUNTAIN_RIDGE or nlf == WorldMapDef.Landform.KARST_LIMESTONE):
					ridge_nb = nb
					break

			var is_karst: bool = (lf == WorldMapDef.Landform.KARST_LIMESTONE)
			if ridge_nb.x >= 0:
				var nb_pos: Vector2 = center_fn.call(ridge_nb.x, ridge_nb.y) as Vector2
				var bridge_pos: Vector2 = pos.lerp(nb_pos, 0.44) + Vector2((_hash01(c, r, 11) - 0.5) * 14.0, (_hash01(c, r, 13) - 0.5) * 8.0)
				var kind_r: StringName = &"karst_range" if is_karst else (&"high_mountain" if t == BattleMapState.TerrainType.HIGH_MOUNTAIN else &"mountain_range")
				var sc_r: float = (1.00 if t == BattleMapState.TerrainType.HIGH_MOUNTAIN else 0.90) + _hash01(c, r, 17) * 0.22
				entries.append(_entry(kind_r, h, bridge_pos, sc_r, 2, tint, &"relief"))
				inhibited[ridge_nb.y * cols + ridge_nb.x] = 1
				# Inhibit an extra neighbor to guarantee natural passes/valleys between ridges
				for nb2: Vector2i in nbs:
					if nb2 != ridge_nb and (nb2.y > r or nb2.x > c) and (_hash(nb2.x, nb2.y, 19) % 2 == 0):
						inhibited[nb2.y * cols + nb2.x] = 1
			else:
				if t != BattleMapState.TerrainType.HIGH_MOUNTAIN and (h % 10) >= 6:
					if (h % 3) == 0:
						entries.append(_entry(&"foothill", h, pos + Vector2((_hash01(c, r, 21) - 0.5) * 20.0, 6.0), 0.85, 0, tint, &"relief"))
					continue
				var kind_s: StringName = &"karst_peak" if is_karst else (&"high_mountain" if t == BattleMapState.TerrainType.HIGH_MOUNTAIN else &"mountain")
				var sc_s: float = (0.98 if t == BattleMapState.TerrainType.HIGH_MOUNTAIN else 0.84) + _hash01(c, r, 23) * 0.20
				entries.append(_entry(kind_s, h, pos + Vector2((_hash01(c, r, 29) - 0.5) * 18.0, (_hash01(c, r, 31) - 0.5) * 10.0), sc_s, 2, tint, &"relief"))

			if is_karst and (h % 3) == 0:
				entries.append(_entry(&"tuft", h + 1, pos + Vector2(18.0, 10.0), 0.76, 1, tint, &"foliage"))

	# Pass 2: Plateaus, Escarpments, Midland Hills, Forests, Swamps & Coastal Karst Reefs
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
			var tint := Color(0.87, 0.88, 0.84, 1.0) if reg == 1 else Color.WHITE
			var pos: Vector2 = center_fn.call(c, r) as Vector2
			var jpos: Vector2 = pos + Vector2((_hash01(c, r, 37) - 0.5) * 26.0, (_hash01(c, r, 41) - 0.5) * 16.0)

			if t == BattleMapState.TerrainType.DEEP_WATER:
				if w_cls == 2:
					var near_karst: bool = false
					for nb: Vector2i in _neighbors(c, r, cols, rows):
						if _byte_at(landform_grid, nb.y * cols + nb.x, 0) == WorldMapDef.Landform.KARST_LIMESTONE:
							near_karst = true
							break
					var chance: float = 0.14 if near_karst else 0.045
					if _hash01(c, r, 43) < chance:
						entries.append(_entry(&"reef", h, jpos, 0.80 + _hash01(c, r, 47) * 0.30, 0, Color.WHITE, &"water"))
				continue

			if t == BattleMapState.TerrainType.SWAMP:
				entries.append(_entry(&"swamp", h, jpos, 0.84 + _hash01(c, r, 53) * 0.24, 0, tint, &"swamp"))
				continue

			if t == BattleMapState.TerrainType.FOREST:
				if lf == WorldMapDef.Landform.PLATEAU_TOP and (h % 10) >= 4:
					continue
				if lf == WorldMapDef.Landform.VALLEY_CORRIDOR and (h % 10) >= 6:
					continue
				if not is_tactical_stage and forest_covered[idx] == 0:
					var nbs_f: Array[Vector2i] = _neighbors(c, r, cols, rows)
					var f_count: int = 0
					for nb: Vector2i in nbs_f:
						if _byte_at(terrain_grid, nb.y * cols + nb.x, 0) == BattleMapState.TerrainType.FOREST:
							f_count += 1
					if f_count >= 3 and (h % 4) != 0:
						var belt_kind: StringName = &"forest_belt_pine" if (lf == WorldMapDef.Landform.PLATEAU_TOP or lf == WorldMapDef.Landform.MOUNTAIN_SLOPE) else &"forest_belt"
						entries.append(_entry(belt_kind, h, jpos, 0.88 + _hash01(c, r, 59) * 0.22, 1, tint, &"foliage"))
						var marked: int = 0
						for nb: Vector2i in nbs_f:
							var nidx: int = nb.y * cols + nb.x
							if _byte_at(terrain_grid, nidx, 0) == BattleMapState.TerrainType.FOREST:
								forest_covered[nidx] = 1
								marked += 1
								if marked >= 2:
									break
						continue
				if forest_covered[idx] != 0:
					continue
				var fkind: StringName = &"grove" if (lf == WorldMapDef.Landform.PLATEAU_TOP or (h % 3) == 0) else &"forest"
				var fpos: Vector2 = pos + Vector2((_hash01(c, r, 61) - 0.5) * 18.0, -14.0) if is_tactical_stage else jpos
				var fsc: float = (0.76 + _hash01(c, r, 67) * 0.14) if is_tactical_stage else (0.82 + _hash01(c, r, 67) * 0.26)
				entries.append(_entry(fkind, h, fpos, fsc, 1, tint, &"foliage"))
				continue

			if t == BattleMapState.TerrainType.PLAINS and lf == WorldMapDef.Landform.PLATEAU_TOP:
				if (h % 9) == 0:
					entries.append(_entry(&"plateau_stone", h, jpos, 0.72 + _hash01(c, r, 71) * 0.20, 0, tint, &"relief"))
				elif (h % 7) == 0:
					entries.append(_entry(&"tuft", h, jpos, 0.74 + _hash01(c, r, 73) * 0.18, 1, tint, &"foliage"))
				continue

			if t != BattleMapState.TerrainType.HILLS or inhibited[idx] != 0:
				continue
			if lf == WorldMapDef.Landform.MOUNTAIN_RIDGE or lf == WorldMapDef.Landform.KARST_LIMESTONE:
				continue

			if is_tactical_stage:
				var th_pos: Vector2 = pos + Vector2((_hash01(c, r, 79) - 0.5) * 16.0, -18.0)
				entries.append(_entry(&"hill_bowl", h, th_pos, 0.74 + _hash01(c, r, 83) * 0.14, 1, tint, &"relief"))
				continue

			if lf == WorldMapDef.Landform.PLATEAU_TOP:
				if (h % 4) == 0:
					entries.append(_entry(&"plateau_stone", h, jpos, 0.78 + _hash01(c, r, 89) * 0.18, 0, tint, &"relief"))
			elif lf == WorldMapDef.Landform.PLATEAU_ESCARPMENT:
				if (h % 10) < 7:
					entries.append(_entry(&"escarpment", h, pos + Vector2((_hash01(c, r, 97) - 0.5) * 16.0, 6.0), 0.90 + _hash01(c, r, 101) * 0.18, 1, tint, &"relief"))
					inhibited[idx] = 1
			elif lf == WorldMapDef.Landform.MOUNTAIN_SLOPE:
				if (h % 10) < 4:
					entries.append(_entry(&"hill_bowl" if (h % 2) == 0 else &"foothill", h, jpos, 0.82 + _hash01(c, r, 103) * 0.20, 1, tint, &"relief"))
			elif lf == WorldMapDef.Landform.MIDLAND_BOWL_HILL or rel >= 1:
				if (h % 10) < 5:
					var mkind: StringName = &"hill_bowl" if (h % 3) != 0 else &"foothill"
					entries.append(_entry(mkind, h, jpos, 0.78 + _hash01(c, r, 107) * 0.24, 1, tint, &"relief"))
					if (h % 5) == 0:
						entries.append(_entry(&"tuft", h + 3, jpos + Vector2(20.0, 8.0), 0.68, 1, tint, &"foliage"))

	return entries
