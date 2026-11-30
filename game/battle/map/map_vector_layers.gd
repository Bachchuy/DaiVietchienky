class_name MapVectorLayers
extends Node2D
## Godot-native vector layers for GC Rome-style concentric coastal contours, discharge-tapered rivers, and borders.

var _shores_root: Node2D
var _rivers_root: Node2D
var _river_banks: Node2D
var _river_waters: Node2D
var _river_glints: Node2D
var _crossings_root: Node2D
var _borders_root: Node2D

var _show_shores: bool = true
var _show_rivers: bool = true
var _show_borders: bool = true
var _current_lod: StringName = &"near"


func _init() -> void:
	_shores_root = Node2D.new()
	_shores_root.name = "ShorelinesRoot"
	_shores_root.z_index = 1
	add_child(_shores_root)

	_rivers_root = Node2D.new()
	_rivers_root.name = "RiversRoot"
	_rivers_root.z_index = 2
	add_child(_rivers_root)

	# Separate global sub-layers so water cores always merge seamlessly over all dark bank outlines at confluences
	_river_banks = Node2D.new()
	_river_banks.name = "RiverBanks"
	_river_banks.z_index = 0
	_rivers_root.add_child(_river_banks)

	_river_waters = Node2D.new()
	_river_waters.name = "RiverWaters"
	_river_waters.z_index = 1
	_rivers_root.add_child(_river_waters)

	_river_glints = Node2D.new()
	_river_glints.name = "RiverGlints"
	_river_glints.z_index = 2
	_rivers_root.add_child(_river_glints)

	_borders_root = Node2D.new()
	_borders_root.name = "BordersRoot"
	_borders_root.z_index = 4
	add_child(_borders_root)

	_crossings_root = Node2D.new()
	_crossings_root.name = "CrossingsRoot"
	_crossings_root.z_index = 5
	add_child(_crossings_root)


func clear_all() -> void:
	_clear_children(_shores_root)
	_clear_children(_river_banks)
	_clear_children(_river_waters)
	_clear_children(_river_glints)
	_clear_children(_crossings_root)
	_clear_children(_borders_root)


func _clear_children(parent: Node) -> void:
	for ch: Node in parent.get_children():
		parent.remove_child(ch)
		ch.queue_free()


func set_shores_visible(v: bool) -> void:
	_show_shores = v
	_shores_root.visible = v


func set_rivers_visible(v: bool) -> void:
	_show_rivers = v
	_rivers_root.visible = v


func set_borders_visible(v: bool) -> void:
	_show_borders = v
	_borders_root.visible = v


func set_lod(lod_tier: StringName) -> void:
	_current_lod = lod_tier
	_river_glints.visible = lod_tier != &"far"


func rebuild_shorelines(chains: Array[Dictionary]) -> void:
	_clear_children(_shores_root)
	for ch: Dictionary in chains:
		var pts: PackedVector2Array = ch["points"] as PackedVector2Array
		var is_closed: bool = bool(ch["closed"])
		if pts.size() < 2:
			continue
		var outer := Line2D.new()
		outer.points = pts
		outer.closed = is_closed
		outer.width = 22.0
		outer.default_color = Color(0.40, 0.55, 0.54, 0.22)
		outer.joint_mode = Line2D.LINE_JOINT_ROUND
		outer.begin_cap_mode = Line2D.LINE_CAP_ROUND
		outer.end_cap_mode = Line2D.LINE_CAP_ROUND
		_shores_root.add_child(outer)

		var ripple := Line2D.new()
		ripple.points = pts
		ripple.closed = is_closed
		ripple.width = 11.5
		ripple.default_color = Color(0.68, 0.78, 0.75, 0.28)
		ripple.joint_mode = Line2D.LINE_JOINT_ROUND
		ripple.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ripple.end_cap_mode = Line2D.LINE_CAP_ROUND
		_shores_root.add_child(ripple)

		var sand := Line2D.new()
		sand.points = pts
		sand.closed = is_closed
		sand.width = 4.2
		sand.default_color = Color(0.76, 0.73, 0.57, 0.55)
		sand.joint_mode = Line2D.LINE_JOINT_ROUND
		sand.begin_cap_mode = Line2D.LINE_CAP_ROUND
		sand.end_cap_mode = Line2D.LINE_CAP_ROUND
		_shores_root.add_child(sand)

		var ink := Line2D.new()
		ink.points = pts
		ink.closed = is_closed
		ink.width = 1.4
		ink.default_color = Color(0.16, 0.22, 0.20, 0.58)
		ink.joint_mode = Line2D.LINE_JOINT_ROUND
		ink.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ink.end_cap_mode = Line2D.LINE_CAP_ROUND
		_shores_root.add_child(ink)
	_shores_root.visible = _show_shores


static func _width_from_discharge(q: float, base_width_scale: float) -> float:
	return clampf(1.25 + 0.11 * pow(maxf(q, 5.0), 0.42), 1.5, 6.2) * base_width_scale


func rebuild_rivers(rivers: Array[Dictionary], base_width_scale: float = 1.0) -> void:
	_clear_children(_river_banks)
	_clear_children(_river_waters)
	_clear_children(_river_glints)

	for rv: Dictionary in rivers:
		var raw_pts: PackedVector2Array = rv.get("points", PackedVector2Array()) as PackedVector2Array
		if raw_pts.size() < 2:
			continue
		var pts: PackedVector2Array = HexGeometryBuilder.chaikin_smooth(raw_pts, false, 2)
		var dis0: float = float(rv.get("dis0", 15.0))
		var dis1: float = maxf(dis0, float(rv.get("dis1", 60.0)))
		var w0: float = _width_from_discharge(dis0, base_width_scale)
		var w1: float = _width_from_discharge(dis1, base_width_scale)
		var max_w: float = maxf(w0, w1)

		var taper := Curve.new()
		taper.add_point(Vector2(0.0, clampf(w0 / max_w, 0.2, 1.0)))
		taper.add_point(Vector2(1.0, clampf(w1 / max_w, 0.2, 1.0)))

		var bank := Line2D.new()
		bank.points = pts
		bank.width = max_w + 2.2
		bank.width_curve = taper
		bank.default_color = Color(0.15, 0.21, 0.16, 0.65)
		bank.joint_mode = Line2D.LINE_JOINT_ROUND
		bank.begin_cap_mode = Line2D.LINE_CAP_ROUND
		bank.end_cap_mode = Line2D.LINE_CAP_ROUND
		_river_banks.add_child(bank)

		var water := Line2D.new()
		water.points = pts
		water.width = max_w
		water.width_curve = taper
		water.default_color = Color(0.52, 0.69, 0.72, 0.96)
		water.joint_mode = Line2D.LINE_JOINT_ROUND
		water.begin_cap_mode = Line2D.LINE_CAP_ROUND
		water.end_cap_mode = Line2D.LINE_CAP_ROUND
		_river_waters.add_child(water)

		var glint := Line2D.new()
		glint.points = pts
		glint.width = maxf(1.0, max_w * 0.36)
		glint.width_curve = taper
		glint.default_color = Color(0.76, 0.88, 0.90, 0.50)
		glint.joint_mode = Line2D.LINE_JOINT_ROUND
		glint.begin_cap_mode = Line2D.LINE_CAP_ROUND
		glint.end_cap_mode = Line2D.LINE_CAP_ROUND
		_river_glints.add_child(glint)

	_river_glints.visible = _current_lod != &"far"
	_rivers_root.visible = _show_rivers


func rebuild_borders(chains: Array[Dictionary]) -> void:
	_clear_children(_borders_root)
	for ch: Dictionary in chains:
		var pts: PackedVector2Array = ch["points"] as PackedVector2Array
		var is_closed: bool = bool(ch["closed"])
		if pts.size() < 2:
			continue
		var glow := Line2D.new()
		glow.points = pts
		glow.closed = is_closed
		glow.width = 7.5
		glow.default_color = Color(0.86, 0.72, 0.42, 0.20)
		glow.joint_mode = Line2D.LINE_JOINT_ROUND
		_borders_root.add_child(glow)

		var line := Line2D.new()
		line.points = pts
		line.closed = is_closed
		line.width = 1.8
		line.default_color = Color(0.24, 0.20, 0.14, 0.56)
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		_borders_root.add_child(line)
	_borders_root.visible = _show_borders


func rebuild_crossings(positions: Array[Vector2]) -> void:
	_clear_children(_crossings_root)
	for pos: Vector2 in positions:
		var bridge := Node2D.new()
		bridge.position = pos
		var deck := Polygon2D.new()
		deck.polygon = PackedVector2Array([Vector2(-24.0, -48.0), Vector2(24.0, -48.0), Vector2(24.0, 48.0), Vector2(-24.0, 48.0)])
		deck.color = Color(0.58, 0.42, 0.24, 0.96)
		bridge.add_child(deck)
		for side_x: float in [-24.0, 24.0]:
			var rail := Line2D.new()
			rail.points = PackedVector2Array([Vector2(side_x, -48.0), Vector2(side_x, 48.0)])
			rail.width = 4.0
			rail.default_color = Color(0.28, 0.18, 0.09, 1.0)
			bridge.add_child(rail)
		for y_off: float in [-34.0, -18.0, 0.0, 18.0, 34.0]:
			var plank := Line2D.new()
			plank.points = PackedVector2Array([Vector2(-21.0, y_off), Vector2(21.0, y_off)])
			plank.width = 2.0
			plank.default_color = Color(0.36, 0.24, 0.12, 0.72)
			bridge.add_child(plank)
		_crossings_root.add_child(bridge)
