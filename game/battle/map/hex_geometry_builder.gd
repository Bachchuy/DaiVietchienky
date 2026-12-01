class_name HexGeometryBuilder
extends RefCounted
## Pure geometry builder for Chaikin coastlines, province/faction borders, tapered rivers, and ridge bridges.

const EVEN_NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1),
]
const ODD_NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1),
	Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1),
]


static func get_neighbor_odd_r(col: int, row: int, dir_idx: int) -> Vector2i:
	var table: Array[Vector2i] = ODD_NEIGHBORS if (row & 1) == 1 else EVEN_NEIGHBORS
	var d: Vector2i = table[dir_idx]
	return Vector2i(col + d.x, row + d.y)


static func get_hex_corners(center: Vector2, tile_size: Vector2) -> PackedVector2Array:
	var hw: float = tile_size.x * 0.5
	var qh: float = tile_size.y * 0.25
	var hh: float = tile_size.y * 0.5
	return PackedVector2Array([
		center + Vector2(hw, -qh),
		center + Vector2(hw, qh),
		center + Vector2(0.0, hh),
		center + Vector2(-hw, qh),
		center + Vector2(-hw, -qh),
		center + Vector2(0.0, -hh),
	])


static func _pt_key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 4.0), roundi(p.y * 4.0))


static func chain_segments(segments: Array[Array]) -> Array[Dictionary]:
	## Connects undirected [a, b] segments into continuous polylines ({points, closed}).
	var adj: Dictionary = {}
	var pts_by_key: Dictionary = {}
	for seg: Array in segments:
		var a: Vector2 = seg[0] as Vector2
		var b: Vector2 = seg[1] as Vector2
		var ka: Vector2i = _pt_key(a)
		var kb: Vector2i = _pt_key(b)
		if ka == kb:
			continue
		pts_by_key[ka] = a
		pts_by_key[kb] = b
		if not adj.has(ka):
			adj[ka] = []
		if not adj.has(kb):
			adj[kb] = []
		(adj[ka] as Array).append(kb)
		(adj[kb] as Array).append(ka)

	var used: Dictionary = {}
	var chains: Array[Dictionary] = []

	var edge_id := func(u: Vector2i, v: Vector2i) -> String:
		if u.x < v.x or (u.x == v.x and u.y <= v.y):
			return "%d,%d|%d,%d" % [u.x, u.y, v.x, v.y]
		return "%d,%d|%d,%d" % [v.x, v.y, u.x, u.y]

	# Start from open endpoints (degree == 1) first, then closed loops
	for pass_open: int in [1, 0]:
		for start_key: Variant in adj.keys():
			var sk: Vector2i = start_key as Vector2i
			var deg: int = (adj[sk] as Array).size()
			if pass_open == 1 and deg != 1:
				continue
			for nb_var: Variant in (adj[sk] as Array):
				var nb: Vector2i = nb_var as Vector2i
				var eid: String = edge_id.call(sk, nb)
				if used.has(eid):
					continue
				used[eid] = true
				var chain_keys: Array[Vector2i] = [sk, nb]
				var cur: Vector2i = nb
				var prev: Vector2i = sk
				while true:
					var next_key: Vector2i = cur
					var found: bool = false
					for cand_var: Variant in (adj.get(cur, []) as Array):
						var cand: Vector2i = cand_var as Vector2i
						if cand == prev and (adj[cur] as Array).size() > 1:
							continue
						var ceid: String = edge_id.call(cur, cand)
						if not used.has(ceid):
							used[ceid] = true
							next_key = cand
							found = true
							break
					if not found:
						break
					chain_keys.append(next_key)
					prev = cur
					cur = next_key
					if cur == sk:
						break
				var is_closed: bool = chain_keys.size() >= 3 and chain_keys[0] == chain_keys[-1]
				if is_closed:
					chain_keys.pop_back()
				var out_pts := PackedVector2Array()
				for k: Vector2i in chain_keys:
					out_pts.append(pts_by_key[k] as Vector2)
				chains.append({"points": out_pts, "closed": is_closed})
	return chains


static func chaikin_smooth(pts: PackedVector2Array, closed: bool, iterations: int = 2) -> PackedVector2Array:
	var cur: PackedVector2Array = pts
	for _it: int in range(iterations):
		var n: int = cur.size()
		if n < 2:
			return cur
		var next_pts := PackedVector2Array()
		if closed:
			for i: int in range(n):
				var a: Vector2 = cur[i]
				var b: Vector2 = cur[(i + 1) % n]
				next_pts.append(a.lerp(b, 0.25))
				next_pts.append(a.lerp(b, 0.75))
		else:
			next_pts.append(cur[0])
			for i: int in range(n - 1):
				var a: Vector2 = cur[i]
				var b: Vector2 = cur[i + 1]
				next_pts.append(a.lerp(b, 0.25))
				next_pts.append(a.lerp(b, 0.75))
			next_pts.append(cur[n - 1])
		cur = next_pts
	return cur


static func build_chaikin_shorelines(
		cols: int,
		rows: int,
		is_water_fn: Callable,
		center_fn: Callable,
		tile_size: Vector2,
		iterations: int = 2
) -> Array[Dictionary]:
	var segments: Array[Array] = []
	for r: int in range(rows):
		for c: int in range(cols):
			if bool(is_water_fn.call(c, r)):
				continue
			var center: Vector2 = center_fn.call(c, r) as Vector2
			var corners: PackedVector2Array = get_hex_corners(center, tile_size)
			for d: int in range(6):
				var nb: Vector2i = get_neighbor_odd_r(c, r, d)
				if nb.x < 0 or nb.x >= cols or nb.y < 0 or nb.y >= rows:
					continue
				if bool(is_water_fn.call(nb.x, nb.y)):
					segments.append([corners[d], corners[(d + 1) % 6]])

	var chains: Array[Dictionary] = chain_segments(segments)
	var smoothed: Array[Dictionary] = []
	for ch: Dictionary in chains:
		var pts: PackedVector2Array = ch["points"] as PackedVector2Array
		var is_closed: bool = bool(ch["closed"])
		smoothed.append({
			"points": chaikin_smooth(pts, is_closed, iterations),
			"closed": is_closed,
		})
	return smoothed


static func build_territory_borders(
		cols: int,
		rows: int,
		region_fn: Callable,
		center_fn: Callable,
		tile_size: Vector2,
		iterations: int = 1
) -> Array[Dictionary]:
	var segments: Array[Array] = []
	for r: int in range(rows):
		for c: int in range(cols):
			var reg: int = int(region_fn.call(c, r))
			if reg <= 1:
				continue
			var center: Vector2 = center_fn.call(c, r) as Vector2
			var corners: PackedVector2Array = get_hex_corners(center, tile_size)
			for d: int in range(6):
				var nb: Vector2i = get_neighbor_odd_r(c, r, d)
				var nb_reg: int = 0
				if nb.x >= 0 and nb.x < cols and nb.y >= 0 and nb.y < rows:
					nb_reg = int(region_fn.call(nb.x, nb.y))
				if nb_reg != reg and (nb_reg <= 1 or d < 3):
					segments.append([corners[d], corners[(d + 1) % 6]])

	var chains: Array[Dictionary] = chain_segments(segments)
	var out: Array[Dictionary] = []
	for ch: Dictionary in chains:
		var pts: PackedVector2Array = ch["points"] as PackedVector2Array
		var is_closed: bool = bool(ch["closed"])
		out.append({
			"points": chaikin_smooth(pts, is_closed, iterations),
			"closed": is_closed,
		})
	return out


static func transform_rivers(
		rivers: Array[Dictionary],
		tile_size: Vector2,
		origin_px: Vector2
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sx: float = tile_size.x / HexMath.SQRT3
	var sy: float = tile_size.y * 0.5
	for rv: Dictionary in rivers:
		var raw_pts: PackedVector2Array = rv.get("points", PackedVector2Array()) as PackedVector2Array
		if raw_pts.size() < 2:
			continue
		var px_pts := PackedVector2Array()
		px_pts.resize(raw_pts.size())
		for i: int in range(raw_pts.size()):
			var p: Vector2 = raw_pts[i]
			px_pts[i] = Vector2(origin_px.x + p.x * sx, origin_px.y + p.y * sy)
		out.append({
			"name": str(rv.get("name", "")),
			"rank": int(rv.get("rank", 3)),
			"dis0": float(rv.get("dis0", 15.0)),
			"dis1": float(rv.get("dis1", 60.0)),
			"points": px_pts,
		})
	return out


static func build_ridge_bridges(
		cols: int,
		rows: int,
		is_hill_fn: Callable,
		center_fn: Callable
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: int in range(rows):
		for c: int in range(cols):
			if not bool(is_hill_fn.call(c, r)):
				continue
			var ca: Vector2 = center_fn.call(c, r) as Vector2
			for d: int in range(3):
				var nb: Vector2i = get_neighbor_odd_r(c, r, d)
				if nb.x < 0 or nb.x >= cols or nb.y < 0 or nb.y >= rows:
					continue
				if bool(is_hill_fn.call(nb.x, nb.y)):
					var cb: Vector2 = center_fn.call(nb.x, nb.y) as Vector2
					var mid: Vector2 = (ca + cb) * 0.5
					var angle: float = (cb - ca).angle()
					out.append({
						"pos": mid,
						"angle": angle,
						"variant": posmod(c * 73856093 ^ r * 19349663 ^ d * 83492791, 4),
					})
	return out
