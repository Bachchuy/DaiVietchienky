class_name HexMath
extends RefCounted
## Pure static math for Pointy-Topped Axial (q, r) and Odd-r Offset (col, row) hex grids (GDD v4.0 §5.1).

const SQRT3: float = 1.7320508075688772

## Clockwise 6 neighbor offsets in Pointy-Topped Axial space.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1),
]


static func odd_r_to_axial(odd_r: Vector2i) -> Vector2i:
	var q: int = odd_r.x - ((odd_r.y - (odd_r.y & 1)) >> 1)
	return Vector2i(q, odd_r.y)


static func axial_to_odd_r(axial: Vector2i) -> Vector2i:
	var col: int = axial.x + ((axial.y - (axial.y & 1)) >> 1)
	return Vector2i(col, axial.y)


static func hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = absi(a.x - b.x)
	var ds: int = absi((a.x + a.y) - (b.x + b.y))
	var dr: int = absi(a.y - b.y)
	return (dq + ds + dr) >> 1


static func opposite_direction(dir_idx: int) -> int:
	return posmod(dir_idx + 3, 6)


static func direction_between(from_hex: Vector2i, to_hex: Vector2i) -> int:
	var delta: Vector2i = to_hex - from_hex
	for idx: int in range(DIRECTIONS.size()):
		if DIRECTIONS[idx] == delta:
			return idx
	return -1


static func get_neighbors(axial: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dir: Vector2i in DIRECTIONS:
		out.append(axial + dir)
	return out


static func collect_hex_disk(center: Vector2i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if radius < 0:
		return out
	for r: int in range(-radius, radius + 1):
		var q_min: int = maxi(-radius, -radius - r)
		var q_max: int = mini(radius, radius - r)
		for q: int in range(q_min, q_max + 1):
			out.append(center + Vector2i(q, r))
	return out


static func collect_hex_ring(center: Vector2i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if radius < 0:
		return out
	if radius == 0:
		out.append(center)
		return out
	var cursor: Vector2i = center + DIRECTIONS[4] * radius
	for side: int in range(6):
		for _step: int in range(radius):
			out.append(cursor)
			cursor += DIRECTIONS[side]
	return out


static func axial_to_pixel(axial: Vector2i, hex_size: float = 48.0) -> Vector2:
	var x: float = hex_size * SQRT3 * (float(axial.x) + float(axial.y) * 0.5)
	var y: float = hex_size * 1.5 * float(axial.y)
	return Vector2(x, y)


static func pixel_to_axial(pixel: Vector2, hex_size: float = 48.0) -> Vector2i:
	if is_zero_approx(hex_size):
		return Vector2i.ZERO
	var qf: float = (SQRT3 / 3.0 * pixel.x - (1.0 / 3.0) * pixel.y) / hex_size
	var rf: float = ((2.0 / 3.0) * pixel.y) / hex_size
	return _cube_round(qf, rf)


static func _cube_round(qf: float, rf: float) -> Vector2i:
	var sf: float = -qf - rf
	var q: float = roundf(qf)
	var r: float = roundf(rf)
	var s: float = roundf(sf)

	var q_diff: float = absf(q - qf)
	var r_diff: float = absf(r - rf)
	var s_diff: float = absf(s - sf)

	if q_diff > r_diff and q_diff > s_diff:
		q = -r - s
	elif r_diff > s_diff:
		r = -q - s
	return Vector2i(int(q), int(r))


static func is_in_bounds_odd_r(odd_r: Vector2i, width: int, height: int) -> bool:
	return odd_r.x >= 0 and odd_r.x < width and odd_r.y >= 0 and odd_r.y < height


static func is_in_bounds_axial(axial: Vector2i, width: int, height: int) -> bool:
	return is_in_bounds_odd_r(axial_to_odd_r(axial), width, height)
