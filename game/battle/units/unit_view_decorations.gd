class_name UnitViewDecorations
extends RefCounted
## Builders for UnitView ready ring and circular general portrait pin decorations.


static func build_ready_ring(owner_node: Node2D) -> Dictionary:
	var ring := Node2D.new()
	ring.name = "ReadyRing"
	ring.position = Vector2(0.0, 14.0)
	ring.scale = Vector2(1.0, 0.48)
	ring.z_index = -1
	ring.visible = false
	owner_node.add_child(ring)
	owner_node.move_child(ring, 0)

	var spin := Node2D.new()
	spin.name = "Spin"
	ring.add_child(spin)

	var inner := Line2D.new()
	inner.width = 1.6
	inner.default_color = Color(1.0, 0.90, 0.45, 0.38)
	inner.closed = true
	var inner_pts := PackedVector2Array()
	for s: int in range(32):
		var ang: float = TAU * float(s) / 32.0
		inner_pts.append(Vector2(cos(ang), sin(ang)) * 27.0)
	inner.points = inner_pts
	spin.add_child(inner)

	for q: int in range(4):
		var arc := Line2D.new()
		arc.width = 3.8
		arc.default_color = Color(1.0, 0.85, 0.22, 0.94)
		arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
		arc.end_cap_mode = Line2D.LINE_CAP_ROUND
		var pts := PackedVector2Array()
		for i: int in range(9):
			var ang: float = float(q) * (PI * 0.5) + deg_to_rad(14.0 + float(i) * 7.75)
			pts.append(Vector2(cos(ang), sin(ang)) * 33.0)
		arc.points = pts
		spin.add_child(arc)

	return {"ring": ring, "spin": spin}


static func build_general_portrait_pin(world_hud: Node2D) -> Dictionary:
	var pin := Control.new()
	pin.name = "GeneralPortraitPin"
	pin.position = Vector2(-26.0, -133.0)
	pin.size = Vector2(52.0, 62.0)
	pin.pivot_offset = Vector2(26.0, 61.0)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.visible = false
	world_hud.add_child(pin)

	var pointer := Polygon2D.new()
	pointer.polygon = PackedVector2Array([Vector2(19.0, 49.0), Vector2(33.0, 49.0), Vector2(26.0, 61.0)])
	pointer.color = Color(0.95, 0.78, 0.26, 1.0)
	pin.add_child(pointer)

	var clip_panel := Panel.new()
	clip_panel.size = Vector2(52.0, 52.0)
	clip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip_panel.add_theme_stylebox_override("panel", circle_style(Color(0.14, 0.10, 0.08, 0.96), Color.TRANSPARENT, 0))
	pin.add_child(clip_panel)

	var rect := TextureRect.new()
	rect.position = Vector2(-22.0, -5.0)
	rect.size = Vector2(96.0, 96.0)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_panel.add_child(rect)

	var rim := Panel.new()
	rim.size = Vector2(52.0, 52.0)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.add_theme_stylebox_override("panel", circle_style(Color.TRANSPARENT, Color(0.96, 0.80, 0.28, 1.0), 3))
	pin.add_child(rim)

	return {"pin": pin, "rect": rect}


static func circle_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(26)
	return sb
