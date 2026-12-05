class_name CampaignStagePins
extends RefCounted
## Builds, styles, and positions CampaignScreen stage medallion pins with anti-overlap separation.


static func rebuild_pins(
		screen: CampaignScreen,
		reg: DataRegistry,
		campaign_id: StringName,
		stars_map: Dictionary,
		unlock_all: bool,
		open_cb: Callable
) -> Dictionary:
	var pins: Dictionary = {}
	if screen == null or screen.stage_pin_anchor == null:
		return pins
	for ch: Node in screen.stage_pin_anchor.get_children():
		if ch is Button:
			(ch as Button).visible = false
	if reg == null or campaign_id == &"tutorial":
		return pins

	var ch_stages: Array[StageDef] = reg.get_stages_by_campaign(campaign_id)
	for idx: int in range(ch_stages.size()):
		var st: StageDef = ch_stages[idx]
		if st == null:
			continue
		var btn: Button = _get_or_create_pin_button(screen, idx)
		var unlocked: bool = unlock_all or CampaignProgression.is_stage_unlocked(reg, stars_map, st)
		var earned: int = clampi(int(stars_map.get(str(st.stage_id), 0)), 0, 3)
		btn.visible = true
		btn.disabled = not unlocked
		btn.custom_minimum_size = Vector2(244, 54)
		btn.size = Vector2(maxf(btn.size.x, 256.0), 54.0)
		if unlocked:
			btn.theme_type_variation = &"ButtonStageOpen"
			btn.text = "%02d · %s · %d/3 sao" % [st.stage_order, st.stage_name, earned]
			UiIcons.set_button_icon(btn, &"sword", 18)
		else:
			btn.theme_type_variation = &"ButtonStageLocked"
			btn.text = "%02d · %s · Khóa" % [st.stage_order, st.stage_name]
			UiIcons.set_button_icon(btn, &"lock", 16)
		_bind_pin_press(btn, st.stage_id, open_cb)
		pins[st.stage_id] = btn
	return pins


static func sync_positions(
		screen: CampaignScreen,
		reg: DataRegistry,
		campaign_id: StringName,
		pins: Dictionary
) -> void:
	if screen == null or reg == null or pins.is_empty():
		return
	var vp_rect: Rect2 = screen.get_viewport_rect()
	var vp_w: float = vp_rect.size.x if vp_rect.size.x > 0.0 else 1280.0
	var vp_h: float = vp_rect.size.y if vp_rect.size.y > 0.0 else 720.0
	var placed_rects: Array[Rect2] = []
	var ch_stages: Array[StageDef] = reg.get_stages_by_campaign(campaign_id)

	for idx: int in range(ch_stages.size()):
		var st: StageDef = ch_stages[idx]
		if st == null:
			continue
		var btn: Button = pins.get(st.stage_id, null) as Button
		if btn == null or not btn.visible:
			continue
		var bw: float = maxf(btn.size.x, 256.0)
		var bh: float = maxf(btn.size.y, 54.0)
		var target_pos: Vector2
		if screen.auto_load_world_map and screen.map_view != null and screen.camera != null:
			var center_cell: Vector2i = st.crop_origin_odd_r + Vector2i(st.map_width / 2, st.map_height / 2)
			var screen_pt: Vector2 = screen.world_to_screen(screen.map_view.odd_r_to_pixel(center_cell))
			target_pos = Vector2(screen_pt.x - bw * 0.5, screen_pt.y - bh * 0.5)
		else:
			target_pos = Vector2(180.0 + float(idx % 2) * 290.0, 96.0 + float(idx) * 76.0)
		target_pos.x = clampf(target_pos.x, 48.0, vp_w - 360.0 - bw)
		target_pos.y = clampf(target_pos.y, 24.0, vp_h - 140.0 - bh)
		for _step: int in range(6):
			var candidate := Rect2(target_pos, Vector2(bw + 12.0, bh + 10.0))
			var overlapped: bool = false
			for other: Rect2 in placed_rects:
				if candidate.intersects(other):
					overlapped = true
					break
			if not overlapped:
				break
			target_pos.y = clampf(target_pos.y + bh + 12.0, 24.0, vp_h - 140.0 - bh)
		btn.position = target_pos
		placed_rects.append(Rect2(target_pos, Vector2(bw + 12.0, bh + 10.0)))


static func _get_or_create_pin_button(screen: CampaignScreen, idx: int) -> Button:
	if idx == 0 and screen.stage_01_button != null:
		return screen.stage_01_button
	if idx == 1 and screen.stage_02_button != null:
		return screen.stage_02_button
	var node_name: String = "Stage%02dButton" % (idx + 1)
	var existing: Button = screen.stage_pin_anchor.get_node_or_null(node_name) as Button
	if existing != null:
		return existing
	var btn := Button.new()
	btn.name = node_name
	screen.stage_pin_anchor.add_child(btn)
	UiMotion.bind_button_feedback(btn)
	return btn


static func _bind_pin_press(btn: Button, sid: int, open_cb: Callable) -> void:
	if btn.has_meta(&"stage_callable"):
		var prev_cb: Variant = btn.get_meta(&"stage_callable")
		if prev_cb is Callable and btn.pressed.is_connected(prev_cb as Callable):
			btn.pressed.disconnect(prev_cb as Callable)
	var cb := func() -> void: open_cb.call(sid)
	btn.set_meta(&"stage_callable", cb)
	btn.pressed.connect(cb)
