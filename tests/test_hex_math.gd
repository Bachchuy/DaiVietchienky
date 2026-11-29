extends GdTestCase
## Unit tests for HexMath coordinate conversions, disks, rings, and pixel round-trips.


func test_odd_r_axial_round_trip_including_negatives() -> void:
	for row: int in range(-4, 12):
		for col: int in range(-4, 14):
			var odd := Vector2i(col, row)
			var ax: Vector2i = HexMath.odd_r_to_axial(odd)
			assert_eq(HexMath.axial_to_odd_r(ax), odd, "Round-trip failed for odd_r %s" % str(odd))


func test_directions_distances_and_opposites() -> void:
	var origin := Vector2i(2, 3)
	for dir_idx: int in range(6):
		var nb: Vector2i = origin + HexMath.DIRECTIONS[dir_idx]
		assert_eq(HexMath.hex_distance(origin, nb), 1, "Neighbor distance must be 1")
		assert_eq(HexMath.direction_between(origin, nb), dir_idx, "direction_between match")
		var opp_dir: int = HexMath.opposite_direction(dir_idx)
		assert_eq(HexMath.DIRECTIONS[dir_idx] + HexMath.DIRECTIONS[opp_dir], Vector2i.ZERO, "180 deg opposite sum == 0")

	assert_eq(HexMath.direction_between(origin, origin + Vector2i(2, 0)), -1)
	assert_eq(HexMath.hex_distance(Vector2i(0, 0), Vector2i(3, -1)), 3)


func test_hex_disk_and_ring_sizes() -> void:
	var c := Vector2i(3, 4)
	assert_eq(HexMath.collect_hex_disk(c, 0).size(), 1)
	assert_eq(HexMath.collect_hex_disk(c, 1).size(), 7)
	assert_eq(HexMath.collect_hex_disk(c, 2).size(), 19)
	assert_eq(HexMath.collect_hex_disk(c, 3).size(), 37)

	var ring1: Array[Vector2i] = HexMath.collect_hex_ring(c, 1)
	assert_eq(ring1.size(), 6)
	for h: Vector2i in ring1:
		assert_eq(HexMath.hex_distance(c, h), 1)

	var ring2: Array[Vector2i] = HexMath.collect_hex_ring(c, 2)
	assert_eq(ring2.size(), 12)
	for h: Vector2i in ring2:
		assert_eq(HexMath.hex_distance(c, h), 2)


func test_pixel_round_trip_and_bounds() -> void:
	for q: int in range(-2, 6):
		for r: int in range(-2, 6):
			var ax := Vector2i(q, r)
			var px: Vector2 = HexMath.axial_to_pixel(ax, 48.0)
			assert_eq(HexMath.pixel_to_axial(px, 48.0), ax, "Pixel round-trip for %s" % str(ax))
			assert_eq(HexMath.pixel_to_axial(px + Vector2(8.0, -7.0), 48.0), ax, "Offset within same hex")

	assert_true(HexMath.is_in_bounds_odd_r(Vector2i(0, 0), 12, 10))
	assert_true(HexMath.is_in_bounds_odd_r(Vector2i(11, 9), 12, 10))
	assert_false(HexMath.is_in_bounds_odd_r(Vector2i(12, 9), 12, 10))
	assert_false(HexMath.is_in_bounds_odd_r(Vector2i(-1, 0), 12, 10))
