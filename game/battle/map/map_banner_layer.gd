class_name MapBannerLayer
extends CanvasLayer
## GC Rome-style faded dark gradient ribbon + circular faction medallion + outlined ivory title with AABB avoidance.

signal banner_clicked(id: StringName, stage_id: int, world_pos: Vector2)

const EMBLEM_DV_PATH := "res://assets_clean/emblems/dai_viet_emblem.png"
const EMBLEM_DN_PATH := "res://assets_clean/emblems/dai_nguyen_emblem.png"

const MEDALLION_SHADER := """shader_type canvas_item;
uniform vec4 rim_color = vec4(0.84, 0.87, 0.89, 1.0);
uniform vec4 tint_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	if (r > 0.5) discard;
	vec4 tex = texture(TEXTURE, UV) * tint_color;
	float rim = smoothstep(0.39, 0.43, r) * (1.0 - smoothstep(0.47, 0.50, r));
	float inner_edge = smoothstep(0.36, 0.40, r) * (1.0 - smoothstep(0.41, 0.43, r));
	vec3 col = mix(tex.rgb, vec3(0.10, 0.11, 0.12), inner_edge * 0.65);
	col = mix(col, rim_color.rgb, rim);
	COLOR = vec4(col, 1.0);
}
"""

var _container: Control
var _entries: Array[Dictionary] = []
var _current_lod: StringName = &"near"
var _last_xform := Transform2D.IDENTITY
var _ribbon_style: StyleBoxTexture
var _ribbon_hover_style: StyleBoxTexture
var _medallion_shader: Shader
var _tex_dv: Texture2D
var _tex_dn: Texture2D
var interactive: bool = true
var stage_only_interactive: bool = false


func _init() -> void:
	layer = 5
	_container = Control.new()
	_container.name = "BannerContainer"
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)

	_ribbon_style = _build_ribbon_style(0.74)
	_ribbon_hover_style = _build_ribbon_style(0.88)
	_medallion_shader = Shader.new()
	_medallion_shader.code = MEDALLION_SHADER
	if ResourceLoader.exists(EMBLEM_DV_PATH):
		_tex_dv = ResourceLoader.load(EMBLEM_DV_PATH) as Texture2D
	if ResourceLoader.exists(EMBLEM_DN_PATH):
		_tex_dn = ResourceLoader.load(EMBLEM_DN_PATH) as Texture2D


func _build_ribbon_style(peak_alpha: float) -> StyleBoxTexture:
	var w: int = 128
	var h: int = 28
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for x: int in range(w):
		var u: float = float(x) / float(w - 1)
		var env: float = pow(sin(PI * u), 0.7)
		for y: int in range(h):
			if y == 1 or y == h - 2:
				img.set_pixel(x, y, Color(0.84, 0.77, 0.56, env * 0.78))
			elif y == 0 or y == h - 1:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				img.set_pixel(x, y, Color(0.08, 0.08, 0.07, env * peak_alpha))
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = 34
	sb.texture_margin_right = 34
	sb.texture_margin_top = 4
	sb.texture_margin_bottom = 4
	sb.content_margin_left = 8
	sb.content_margin_right = 18
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


func clear_banners() -> void:
	for item: Dictionary in _entries:
		var node: Control = item.get("node") as Control
		if is_instance_valid(node):
			node.queue_free()
	_entries.clear()


func set_interactive(enabled: bool, only_stages: bool = false) -> void:
	interactive = enabled
	stage_only_interactive = only_stages
	for item: Dictionary in _entries:
		var node: PanelContainer = item.get("node") as PanelContainer
		if not is_instance_valid(node):
			continue
		var clickable: bool = _is_entry_clickable(int(item.get("stage_id", 0)))
		node.mouse_filter = Control.MOUSE_FILTER_STOP if clickable else Control.MOUSE_FILTER_IGNORE
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW


func _is_entry_clickable(stage_id: int) -> bool:
	return interactive and (not stage_only_interactive or stage_id > 0)


func set_banners(items: Array[Dictionary]) -> void:
	clear_banners()
	for raw: Dictionary in items:
		var panel := _create_banner_node(raw)
		_container.add_child(panel)
		_entries.append({
			"id": raw.get("id", &""),
			"stage_id": int(raw.get("stage_id", 0)),
			"tier": int(raw.get("tier", 2)),
			"world_pos": raw.get("world_pos", Vector2.ZERO) as Vector2,
			"node": panel,
		})
	update_layout(_current_lod, true)


func _create_banner_node(raw: Dictionary) -> PanelContainer:
	var stage_id: int = int(raw.get("stage_id", 0))
	var clickable: bool = _is_entry_clickable(stage_id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _ribbon_style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP if clickable else Control.MOUSE_FILTER_IGNORE
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(row)

	var faction_id: int = int(raw.get("faction_id", 0))
	var icon_tex: Texture2D = _tex_dn if faction_id == 2 else _tex_dv
	if icon_tex != null:
		var badge := TextureRect.new()
		badge.texture = icon_tex
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var sz_px: float = 24.0 if int(raw.get("tier", 2)) == 1 else 20.0
		badge.custom_minimum_size = Vector2(sz_px, sz_px)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = _medallion_shader
		if faction_id == 2:
			mat.set_shader_parameter(&"rim_color", Color(0.88, 0.42, 0.34))
		elif faction_id == 1:
			mat.set_shader_parameter(&"rim_color", Color(0.84, 0.88, 0.90))
		else:
			mat.set_shader_parameter(&"rim_color", Color(0.76, 0.72, 0.56))
			mat.set_shader_parameter(&"tint_color", Color(0.80, 0.80, 0.75))
		badge.material = mat
		row.add_child(badge)

	var lbl := Label.new()
	lbl.text = str(raw.get("text", ""))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.04, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_font_size_override("font_size", 15 if int(raw.get("tier", 2)) == 1 else 13)
	row.add_child(lbl)

	var bid: StringName = StringName(str(raw.get("id", "")))
	var wpos: Vector2 = raw.get("world_pos", Vector2.ZERO) as Vector2
	var press_state := {"down": false, "pos": Vector2.ZERO}
	panel.mouse_entered.connect(func() -> void:
		if _is_entry_clickable(stage_id):
			panel.add_theme_stylebox_override("panel", _ribbon_hover_style)
	)
	panel.mouse_exited.connect(func() -> void:
		panel.add_theme_stylebox_override("panel", _ribbon_style)
	)
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if not _is_entry_clickable(stage_id):
			return
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					press_state["down"] = true
					press_state["pos"] = mb.position
				elif bool(press_state["down"]):
					press_state["down"] = false
					if mb.position.distance_to(press_state["pos"] as Vector2) <= 6.0:
						banner_clicked.emit(bid, stage_id, wpos)
	)
	return panel


func _process(_delta: float) -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var xf: Transform2D = vp.get_canvas_transform()
	if not xf.is_equal_approx(_last_xform):
		_last_xform = xf
		update_layout(_current_lod, false)


func update_layout(lod_tier: StringName, force: bool = false) -> void:
	if not force and lod_tier == _current_lod and _entries.is_empty():
		return
	_current_lod = lod_tier
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var xf: Transform2D = vp.get_canvas_transform()
	_last_xform = xf
	var vp_rect := Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	var max_tier: int = 1 if lod_tier == &"far" else (2 if lod_tier == &"mid" else 3)

	var placed: Array[Rect2] = []
	for item: Dictionary in _entries:
		var node: Control = item["node"] as Control
		if not is_instance_valid(node):
			continue
		var tier: int = int(item["tier"])
		if tier > max_tier:
			node.visible = false
			continue
		var screen_pos: Vector2 = xf * (item["world_pos"] as Vector2)
		var sz: Vector2 = node.get_combined_minimum_size()
		# Place cleanly across the lower-front of the city/fort like GC Rome's "Carthago Nova"
		var pos := Vector2(roundf(screen_pos.x - sz.x * 0.5), roundf(screen_pos.y + 20.0))
		var rect := Rect2(pos, sz)
		if not vp_rect.grow(80.0).intersects(rect):
			node.visible = false
			continue
		var padded := rect.grow(4.0)
		var overlaps: bool = false
		for p: Rect2 in placed:
			if p.intersects(padded):
				overlaps = true
				break
		if overlaps:
			node.visible = false
			continue
		placed.append(padded)
		node.position = pos
		node.size = sz
		node.visible = true
