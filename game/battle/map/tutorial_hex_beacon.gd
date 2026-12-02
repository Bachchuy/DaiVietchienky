class_name TutorialHexBeacon
extends Node2D
## High-visibility pulsing hex ring, downward pointer arrow, optional path arrow, and label for Chapter 0 tutorial.

var _active: bool = false
var _pulse_t: float = 0.0
var _radius: float = 44.0
var _has_dest: bool = false
var _dest_local: Vector2 = Vector2.ZERO
var _label_text: String = ""


func _ready() -> void:
	z_index = 41
	visible = false
	set_process(false)


func show_at_world_pos(world_pos: Vector2, label_text: String = "", dest_world_pos: Vector2 = Vector2.INF, radius: float = 44.0) -> void:
	position = world_pos
	_radius = radius
	_label_text = label_text.strip_edges()
	_has_dest = dest_world_pos.is_finite() and dest_world_pos.distance_to(world_pos) > 8.0
	_dest_local = (dest_world_pos - world_pos) if _has_dest else Vector2.ZERO
	_active = true
	_pulse_t = 0.0
	visible = true
	set_process(true)
	queue_redraw()


func hide_beacon() -> void:
	_active = false
	_has_dest = false
	_label_text = ""
	visible = false
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		return
	if AudioService != null and AudioService.reduce_flashing:
		return
	_pulse_t += delta * 3.6
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var wave: float = 0.0 if (AudioService != null and AudioService.reduce_flashing) else sin(_pulse_t)
	var r: float = _radius + wave * 4.5
	var alpha: float = 0.85 + wave * 0.14
	var gold := Color(1.0, 0.90, 0.24, alpha)
	var outline := Color(0.14, 0.08, 0.02, 0.92)

	_draw_hex_ring(Vector2.ZERO, r + 2.0, outline, 7.0)
	_draw_hex_ring(Vector2.ZERO, r, gold, 4.0)

	if _has_dest:
		var dir: Vector2 = _dest_local.normalized()
		var start_pt: Vector2 = dir * (r * 0.55)
		var end_pt: Vector2 = _dest_local - dir * (r * 0.55)
		if start_pt.distance_to(end_pt) > 12.0:
			draw_dashed_line(start_pt, end_pt, outline, 7.0, 12.0, true)
			draw_dashed_line(start_pt, end_pt, Color(1.0, 0.92, 0.35, 0.95), 4.0, 12.0, true)
			var perp := Vector2(-dir.y, dir.x)
			var head := PackedVector2Array([
				end_pt + dir * 8.0,
				end_pt - dir * 12.0 + perp * 11.0,
				end_pt - dir * 12.0 - perp * 11.0,
			])
			draw_colored_polygon(head, gold)
		_draw_hex_ring(_dest_local, _radius * 0.82, Color(0.45, 0.96, 1.0, 0.90), 3.5)

	var bob: float = -4.0 * wave
	var tip := Vector2(0.0, -r - 12.0 + bob)
	var arrow_pts := PackedVector2Array([
		tip,
		tip + Vector2(-13.0, -18.0),
		tip + Vector2(-5.0, -18.0),
		tip + Vector2(-5.0, -30.0),
		tip + Vector2(5.0, -30.0),
		tip + Vector2(5.0, -18.0),
		tip + Vector2(13.0, -18.0),
	])
	draw_colored_polygon(arrow_pts, gold)
	var arrow_closed := PackedVector2Array(arrow_pts)
	arrow_closed.append(arrow_pts[0])
	draw_polyline(arrow_closed, outline, 2.5, true)

	if not _label_text.is_empty():
		var font: Font = ThemeDB.fallback_font
		var font_size: int = 14
		var sz: Vector2 = font.get_string_size(_label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var box_pos := Vector2(-sz.x * 0.5 - 10.0, tip.y - 36.0 - sz.y - 8.0)
		var box_rect := Rect2(box_pos, Vector2(sz.x + 20.0, sz.y + 8.0))
		draw_rect(box_rect, Color(0.18, 0.09, 0.05, 0.92), true)
		draw_rect(box_rect, gold, false, 2.0)
		draw_string(font, Vector2(box_pos.x + 10.0, box_pos.y + sz.y + 1.0), _label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.95, 0.72, 1.0))


func _draw_hex_ring(center: Vector2, rad: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i: int in range(7):
		var ang: float = deg_to_rad(60.0 * float(i) - 30.0)
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	draw_polyline(pts, color, width, true)
