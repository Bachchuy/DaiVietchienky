class_name StrategicArrowOverlay
extends Node2D
## EasyTech-styled Tactical Campaign Map Overlay:
## Tapered historical thrust arrows with shadow, dashed defensive perimeter, battle clash marker, and circular commander pins.

const PLAYER_ARROW_COLOR := Color(0.16, 0.54, 0.86, 0.94)
const PLAYER_BORDER_COLOR := Color(0.06, 0.22, 0.42, 0.92)
const ENEMY_ARROW_COLOR := Color(0.76, 0.16, 0.14, 0.94)
const ENEMY_BORDER_COLOR := Color(0.32, 0.05, 0.05, 0.92)
const CLASH_ICON_COLOR := Color(0.84, 0.20, 0.16, 0.96)
const DEFENSE_LINE_COLOR := Color(0.18, 0.48, 0.72, 0.86)


func rebuild_for_stage(stage: StageDef, map_view: BattleMapView, registry: DataRegistry) -> void:
	for ch: Node in get_children():
		ch.queue_free()
	if stage == null or map_view == null:
		return

	# 1. Historical Binh Le Nguyen 1258 Tactical Scheme (Stage 10101) vs Generic Fallback
	if stage.stage_id == 10101:
		_build_binh_le_nguyen_scheme(map_view)
	else:
		_build_generic_scheme(stage, map_view)

	# 2. Circular General Medallions offset above their starting hex so fort/camp art stays unobstructed
	var offset_slots: Dictionary = {}
	for pl: UnitPlacementDef in stage.placements:
		if pl == null or pl.general_id <= 0 or registry == null:
			continue
		var gen: GeneralDef = registry.get_general(pl.general_id)
		if gen == null:
			continue
		var slot_idx: int = int(offset_slots.get(pl.hex_odd_r, 0))
		offset_slots[pl.hex_odd_r] = slot_idx + 1
		var base_pos: Vector2 = map_view.odd_r_to_pixel(pl.hex_odd_r)
		var pin_offset := Vector2(float(slot_idx) * 44.0, -48.0)
		_add_commander_pin(base_pos + pin_offset, gen, pl.faction_id == stage.player_faction_id)


func _build_binh_le_nguyen_scheme(map_view: BattleMapView) -> void:
	# Dai Viet dashed defensive perimeter along South Bank of Song Ca Lo (3,6..11,6) protecting Fort Binh Le (7,10)
	var def_pts: Array[Vector2] = [
		map_view.odd_r_to_pixel(Vector2i(3, 6)) + Vector2(-40.0, -24.0),
		map_view.odd_r_to_pixel(Vector2i(7, 6)) + Vector2(0.0, -30.0),
		map_view.odd_r_to_pixel(Vector2i(11, 6)) + Vector2(40.0, -24.0),
		map_view.odd_r_to_pixel(Vector2i(11, 8)) + Vector2(24.0, 26.0),
		map_view.odd_r_to_pixel(Vector2i(7, 10)) + Vector2(0.0, 42.0),
		map_view.odd_r_to_pixel(Vector2i(3, 10)) + Vector2(-36.0, 32.0),
		map_view.odd_r_to_pixel(Vector2i(3, 8)) + Vector2(-42.0, 0.0),
	]
	_add_dashed_zone(def_pts, DEFENSE_LINE_COLOR)

	# Mongol 3-pronged North -> South river crossing from Bach Hac toward 3 bridges
	_add_tapered_arrow(
		map_view.odd_r_to_pixel(Vector2i(3, 1)) + Vector2(0.0, 12.0),
		map_view.odd_r_to_pixel(Vector2i(3, 5)) + Vector2(-4.0, -14.0),
		Vector2(-32.0, 0.0),
		ENEMY_ARROW_COLOR,
		ENEMY_BORDER_COLOR,
		9.0,
		19.0
	)
	_add_tapered_arrow(
		map_view.odd_r_to_pixel(Vector2i(7, 1)) + Vector2(0.0, 14.0),
		map_view.odd_r_to_pixel(Vector2i(7, 5)) + Vector2(0.0, -12.0),
		Vector2(0.0, 0.0),
		ENEMY_ARROW_COLOR,
		ENEMY_BORDER_COLOR,
		11.0,
		23.0
	)
	_add_tapered_arrow(
		map_view.odd_r_to_pixel(Vector2i(11, 1)) + Vector2(0.0, 12.0),
		map_view.odd_r_to_pixel(Vector2i(11, 5)) + Vector2(4.0, -14.0),
		Vector2(32.0, 0.0),
		ENEMY_ARROW_COLOR,
		ENEMY_BORDER_COLOR,
		9.0,
		19.0
	)
	# Dai Viet Round-4 forest ambush counter-stroke from Rung Dong (13,7) striking Mongol eastern wing
	_add_tapered_arrow(
		map_view.odd_r_to_pixel(Vector2i(13, 7)) + Vector2(-8.0, -10.0),
		map_view.odd_r_to_pixel(Vector2i(11, 4)) + Vector2(12.0, 12.0),
		Vector2(48.0, 0.0),
		PLAYER_ARROW_COLOR,
		PLAYER_BORDER_COLOR,
		9.0,
		20.0
	)

	# Historical main clash marker at central Song Ca Lo crossing (7,5)
	_add_clash_marker(map_view.odd_r_to_pixel(Vector2i(7, 5)))


func _build_generic_scheme(stage: StageDef, map_view: BattleMapView) -> void:
	for fac: StageFacilityDef in stage.facilities:
		if fac != null and fac.owner_faction_id == stage.player_faction_id:
			var c: Vector2 = map_view.odd_r_to_pixel(fac.hex_odd_r)
			var pts: Array[Vector2] = []
			for i: int in range(8):
				var ang: float = TAU * float(i) / 8.0
				pts.append(c + Vector2(cos(ang) * 76.0, sin(ang) * 58.0))
			_add_dashed_zone(pts, DEFENSE_LINE_COLOR)


func _add_dashed_zone(ctrl_pts: Array[Vector2], col: Color) -> void:
	if ctrl_pts.size() < 3:
		return
	var ring_pts: Array[Vector2] = []
	var n: int = ctrl_pts.size()
	for i: int in range(n):
		var a: Vector2 = ctrl_pts[i]
		var b: Vector2 = ctrl_pts[(i + 1) % n]
		for s: int in range(5):
			ring_pts.append(a.lerp(b, float(s) / 5.0))

	# Draw clean dashed segments along closed perimeter
	var total: int = ring_pts.size()
	for i: int in range(0, total, 2):
		var dash := Line2D.new()
		dash.points = PackedVector2Array([ring_pts[i], ring_pts[(i + 1) % total]])
		dash.width = 5.0
		dash.default_color = col
		dash.begin_cap_mode = Line2D.LINE_CAP_ROUND
		dash.end_cap_mode = Line2D.LINE_CAP_ROUND
		dash.z_index = 38
		add_child(dash)


func _add_tapered_arrow(
		from_pt: Vector2,
		to_pt: Vector2,
		ctrl_offset: Vector2,
		fill_col: Color,
		border_col: Color,
		tail_half_w: float = 8.0,
		head_half_w: float = 18.0
) -> void:
	var mid: Vector2 = (from_pt + to_pt) * 0.5 + ctrl_offset
	var steps: int = 20
	var spine: Array[Vector2] = []
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var omt: float = 1.0 - t
		spine.append(omt * omt * from_pt + 2.0 * omt * t * mid + t * t * to_pt)

	# Build tapered ribbon polygon + flared arrowhead (EasyTech style)
	var left_edge := PackedVector2Array()
	var right_edge := PackedVector2Array()
	var shaft_end: int = steps - 3
	for i: int in range(shaft_end + 1):
		var p: Vector2 = spine[i]
		var p_next: Vector2 = spine[mini(steps, i + 1)]
		var p_prev: Vector2 = spine[maxi(0, i - 1)]
		var tangent: Vector2 = (p_next - p_prev).normalized()
		var nrm := Vector2(-tangent.y, tangent.x)
		var u: float = float(i) / float(maxi(1, shaft_end))
		var half_w: float = lerpf(tail_half_w * 0.45, tail_half_w, u)
		left_edge.append(p + nrm * half_w)
		right_edge.append(p - nrm * half_w)

	var tip: Vector2 = spine[steps]
	var neck: Vector2 = spine[shaft_end]
	var tip_dir: Vector2 = (tip - neck).normalized()
	var tip_perp := Vector2(-tip_dir.y, tip_dir.x)

	var poly := PackedVector2Array()
	for pt: Vector2 in left_edge:
		poly.append(pt)
	poly.append(neck + tip_perp * head_half_w)
	poly.append(tip + tip_dir * 6.0)
	poly.append(neck - tip_perp * head_half_w)
	for j: int in range(right_edge.size() - 1, -1, -1):
		poly.append(right_edge[j])

	var shadow := Polygon2D.new()
	var sh_poly := PackedVector2Array()
	for pt: Vector2 in poly:
		sh_poly.append(pt + Vector2(2.0, 4.0))
	shadow.polygon = sh_poly
	shadow.color = Color(0.04, 0.04, 0.05, 0.42)
	shadow.z_index = 39
	add_child(shadow)

	var body := Polygon2D.new()
	body.polygon = poly
	body.color = fill_col
	body.z_index = 40
	add_child(body)

	var outline := Line2D.new()
	var ol_pts := PackedVector2Array(poly)
	ol_pts.append(poly[0])
	outline.points = ol_pts
	outline.width = 2.0
	outline.default_color = border_col
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	outline.z_index = 41
	add_child(outline)


func _add_clash_marker(pos: Vector2) -> void:
	var badge := Control.new()
	badge.position = pos - Vector2(18.0, 18.0)
	badge.size = Vector2(36.0, 36.0)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.z_index = 44
	add_child(badge)

	var disc := Panel.new()
	disc.size = Vector2(36.0, 36.0)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = CLASH_ICON_COLOR
	sb.border_color = Color(0.98, 0.88, 0.48, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	disc.add_theme_stylebox_override("panel", sb)
	badge.add_child(disc)

	var icon_rect := TextureRect.new()
	icon_rect.position = Vector2(7.0, 7.0)
	icon_rect.size = Vector2(22.0, 22.0)
	icon_rect.texture = UiIcons.get_icon(&"sword")
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(icon_rect)


func _add_commander_pin(world_pos: Vector2, gen: GeneralDef, is_player: bool) -> void:
	var pin := Control.new()
	pin.position = world_pos - Vector2(24.0, 24.0)
	pin.size = Vector2(48.0, 56.0)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.z_index = 45
	add_child(pin)

	var pointer := Polygon2D.new()
	pointer.polygon = PackedVector2Array([Vector2(17.0, 44.0), Vector2(31.0, 44.0), Vector2(24.0, 55.0)])
	pointer.color = Color(0.95, 0.78, 0.28, 1.0) if is_player else Color(0.84, 0.24, 0.22, 1.0)
	pin.add_child(pointer)

	var clip_panel := Panel.new()
	clip_panel.size = Vector2(48.0, 48.0)
	clip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.12, 0.10, 0.08, 0.96)
	fill_sb.set_corner_radius_all(24)
	clip_panel.add_theme_stylebox_override("panel", fill_sb)
	pin.add_child(clip_panel)

	if Portraits.defaults().general(gen.general_id) != null:
		var pic := TextureRect.new()
		pic.texture = Portraits.defaults().general(gen.general_id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.size = Vector2(48.0, 48.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_panel.add_child(pic)

	var rim := Panel.new()
	rim.size = Vector2(48.0, 48.0)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rim_sb := StyleBoxFlat.new()
	rim_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	rim_sb.border_color = Color(0.96, 0.80, 0.28, 1.0) if is_player else Color(0.86, 0.24, 0.22, 1.0)
	rim_sb.set_border_width_all(3)
	rim_sb.set_corner_radius_all(24)
	rim.add_theme_stylebox_override("panel", rim_sb)
	pin.add_child(rim)
