class_name BattleCameraController
extends Camera2D
## Smooth pan/zoom Camera2D with viewport-locked bounds, StrategicZoom (<0.65), 4-tier LOD, and Trauma^2 shake.

signal strategic_zoom_changed(is_strategic: bool)
signal lod_changed(lod_tier: StringName, zoom_value: float)
signal right_click_cancelled()

const STRATEGIC_ZOOM_THRESHOLD: float = 0.65
const HEX_PIXEL_RADIUS: float = 74.0
const DRAG_THRESHOLD_PX: float = 6.0

@export var min_zoom: float = 0.08
@export var max_zoom: float = 1.45
@export var zoom_step: float = 1.15
@export var pan_speed_px: float = 680.0
@export var zoom_smoothing: float = 14.0
@export var trauma_decay: float = 1.8
@export var max_shake_offset: float = 18.0
@export var clamp_viewport_to_bounds: bool = false
@export var edge_margin_px: float = 56.0
@export var camera_locked: bool = false

var _target_zoom: float = 1.0
var _fit_min_zoom: float = -1.0
var _world_bounds: Rect2 = Rect2(0, 0, 2048, 2048)
var _has_bounds: bool = false
var _is_dragging: bool = false
var _drag_button: int = -1
var _drag_moved: bool = false
var _drag_accum_px: float = 0.0
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _focus_tween: Tween = null
var _is_strategic: bool = false
var _current_lod: StringName = &"near"
var _trauma: float = 0.0
var _shake_phase: float = 0.0
var _base_position: Vector2 = Vector2.ZERO
var _drag_start_pos: Vector2 = Vector2.ZERO
var _last_drag_event: InputEvent = null
var _last_left_drag_frame: int = -1


func _ready() -> void:
	enabled = true
	_target_zoom = clampf(zoom.x, _get_min_zoom(), max_zoom)
	_base_position = position
	_sync_zoom_signals(_target_zoom)


func _get_min_zoom() -> float:
	if clamp_viewport_to_bounds and _fit_min_zoom > 0.0:
		return _fit_min_zoom
	return min_zoom


func _get_viewport_size() -> Vector2:
	var vp: Viewport = get_viewport()
	if vp != null:
		var sz: Vector2 = vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1280.0, 720.0)


func set_world_bounds(bounds: Rect2) -> void:
	_world_bounds = bounds
	_has_bounds = bounds.size.x > 0.0 and bounds.size.y > 0.0
	_clamp_base_position()


func fit_to_rect(bounds: Rect2, padding: float = 48.0, lock_bounds: bool = true) -> void:
	_world_bounds = bounds
	_has_bounds = bounds.size.x > 0.0 and bounds.size.y > 0.0
	if not _has_bounds:
		return
	clamp_viewport_to_bounds = lock_bounds
	var vp_size: Vector2 = _get_viewport_size()
	var avail_w: float = maxf(64.0, vp_size.x - padding * 2.0)
	var avail_h: float = maxf(64.0, vp_size.y - padding * 2.0)
	var z: float = minf(avail_w / bounds.size.x, avail_h / bounds.size.y)
	_fit_min_zoom = clampf(z, 0.025, max_zoom) if lock_bounds else -1.0
	_target_zoom = clampf(z, _get_min_zoom(), max_zoom)
	zoom = Vector2(_target_zoom, _target_zoom)
	_base_position = bounds.get_center()
	_clamp_base_position()
	position = _base_position
	_sync_zoom_signals(_target_zoom)


func set_zoom_immediate(z: float) -> void:
	_target_zoom = clampf(z, _get_min_zoom(), max_zoom)
	zoom = Vector2(_target_zoom, _target_zoom)
	_clamp_base_position()
	position = _base_position
	_sync_zoom_signals(_target_zoom)


func focus_world_position(world_pos: Vector2, target_zoom: float = -1.0, instant: bool = true) -> void:
	_cancel_focus_tween()
	if target_zoom > 0.0:
		_target_zoom = clampf(target_zoom, _get_min_zoom(), max_zoom)
		if instant:
			zoom = Vector2(_target_zoom, _target_zoom)
	var target: Vector2 = _get_clamped_position(world_pos)
	if instant or not is_inside_tree():
		_base_position = target
		position = _base_position
	else:
		_focus_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_focus_tween.tween_property(self, "_base_position", target, 0.24)
	_sync_zoom_signals(zoom.x)


func is_dragging() -> bool:
	return _is_dragging


func was_left_drag_just_finished() -> bool:
	return _last_left_drag_frame == Engine.get_process_frames()


func _cancel_focus_tween() -> void:
	if _focus_tween != null and _focus_tween.is_valid():
		_focus_tween.kill()
	_focus_tween = null


func _reset_drag_state() -> void:
	_is_dragging = false
	_drag_button = -1
	_drag_moved = false
	_drag_accum_px = 0.0
	_drag_start_pos = Vector2.ZERO
	_last_drag_event = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_drag_state()
		_touches.clear()
		_prev_pinch_dist = 0.0


func get_effective_min_zoom() -> float:
	return _get_min_zoom()


func get_lod_tier() -> StringName:
	return _current_lod


func is_strategic_zoom() -> bool:
	return _is_strategic


func set_camera_locked(locked: bool) -> void:
	camera_locked = locked
	if camera_locked:
		_cancel_focus_tween()
		_reset_drag_state()
		_touches.clear()
		_prev_pinch_dist = 0.0


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + maxf(0.0, amount), 0.0, 1.0)


func get_trauma() -> float:
	return _trauma


static func compute_lod_for_zoom(zoom_val: float) -> StringName:
	var r_px: float = HEX_PIXEL_RADIUS * zoom_val
	if r_px < 10.0:
		return &"far"
	if r_px < 22.0:
		return &"mid"
	if r_px < 44.0:
		return &"near"
	return &"close"


func _input(event: InputEvent) -> void:
	if camera_locked or not _is_dragging:
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION or not _touches.is_empty():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if not mb.pressed and mb.button_index == _drag_button:
			_finish_mouse_drag(get_viewport())
	elif event is InputEventMouseMotion:
		_process_drag_motion(event as InputEventMouseMotion, get_viewport())


func _unhandled_input(event: InputEvent) -> void:
	if camera_locked:
		return
	var vp: Viewport = get_viewport()
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_cancel_focus_tween()
			_zoom_at_cursor(_target_zoom * zoom_step, mb.position)
			if vp != null:
				vp.set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_cancel_focus_tween()
			_zoom_at_cursor(_target_zoom / zoom_step, mb.position)
			if vp != null:
				vp.set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.device == InputEvent.DEVICE_ID_EMULATION or not _touches.is_empty():
				return
			if mb.pressed:
				if not _is_dragging:
					_is_dragging = true
					_drag_button = mb.button_index
					_drag_moved = false
					_drag_accum_px = 0.0
					_drag_start_pos = mb.position
					_last_drag_event = null
					if mb.button_index == MOUSE_BUTTON_LEFT:
						_last_left_drag_frame = -1
				if vp != null and mb.button_index != MOUSE_BUTTON_LEFT:
					vp.set_input_as_handled()
			elif _is_dragging and mb.button_index == _drag_button:
				_finish_mouse_drag(vp)
	elif event is InputEventMouseMotion and _is_dragging:
		if event == _last_drag_event or event.device == InputEvent.DEVICE_ID_EMULATION or not _touches.is_empty():
			return
		_process_drag_motion(event as InputEventMouseMotion, vp)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_reset_drag_state()
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() == 2:
			var pts: Array = _touches.values()
			_prev_pinch_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
		else:
			_prev_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() >= 2:
			var pts2: Array = _touches.values()
			var p0: Vector2 = pts2[0] as Vector2
			var p1: Vector2 = pts2[1] as Vector2
			var dist: float = p0.distance_to(p1)
			if _prev_pinch_dist > 10.0 and dist > 10.0:
				_cancel_focus_tween()
				_zoom_at_cursor(_target_zoom * (dist / _prev_pinch_dist), (p0 + p1) * 0.5)
			_prev_pinch_dist = dist
			if vp != null:
				vp.set_input_as_handled()
		elif _touches.size() == 1 and sd.relative.length() >= 1.5:
			_cancel_focus_tween()
			_base_position -= sd.relative / maxf(zoom.x, 0.01)
			_clamp_base_position()
			if vp != null:
				vp.set_input_as_handled()


func _process_drag_motion(mm: InputEventMouseMotion, vp: Viewport) -> void:
	_last_drag_event = mm
	_drag_accum_px += mm.relative.length()
	var past_threshold: bool = (_drag_button == MOUSE_BUTTON_MIDDLE) or (_drag_accum_px >= DRAG_THRESHOLD_PX) or (mm.position.distance_to(_drag_start_pos) >= DRAG_THRESHOLD_PX)
	if past_threshold:
		_cancel_focus_tween()
		_drag_moved = true
		_base_position -= mm.relative / maxf(zoom.x, 0.01)
		_clamp_base_position()
		if vp != null:
			vp.set_input_as_handled()


func _finish_mouse_drag(vp: Viewport) -> void:
	var btn: int = _drag_button
	var moved: bool = _drag_moved
	_reset_drag_state()
	if btn == MOUSE_BUTTON_RIGHT:
		if not moved:
			right_click_cancelled.emit()
		if vp != null:
			vp.set_input_as_handled()
	elif btn == MOUSE_BUTTON_MIDDLE:
		if vp != null:
			vp.set_input_as_handled()
	elif btn == MOUSE_BUTTON_LEFT and moved:
		_last_left_drag_frame = Engine.get_process_frames()
		if vp != null:
			vp.set_input_as_handled()


func _zoom_at_cursor(new_zoom: float, screen_pos: Vector2) -> void:
	_cancel_focus_tween()
	var clamped: float = clampf(new_zoom, _get_min_zoom(), max_zoom)
	if is_equal_approx(clamped, _target_zoom):
		return
	var vp: Viewport = get_viewport()
	if vp != null:
		var vp_center: Vector2 = vp.get_visible_rect().size * 0.5
		var offset_screen: Vector2 = screen_pos - vp_center
		var world_before: Vector2 = _base_position + offset_screen / maxf(_target_zoom, 0.01)
		_target_zoom = clamped
		_base_position = world_before - offset_screen / maxf(_target_zoom, 0.01)
	else:
		_target_zoom = clamped
	_clamp_base_position()


func _process(delta: float) -> void:
	if not camera_locked:
		var pan := Vector2.ZERO
		if InputMap.has_action(&"camera_pan_left") and Input.is_action_pressed(&"camera_pan_left"):
			pan.x -= 1.0
		if InputMap.has_action(&"camera_pan_right") and Input.is_action_pressed(&"camera_pan_right"):
			pan.x += 1.0
		if InputMap.has_action(&"camera_pan_up") and Input.is_action_pressed(&"camera_pan_up"):
			pan.y -= 1.0
		if InputMap.has_action(&"camera_pan_down") and Input.is_action_pressed(&"camera_pan_down"):
			pan.y += 1.0
		if pan != Vector2.ZERO:
			_cancel_focus_tween()
			_base_position += pan.normalized() * (pan_speed_px / maxf(zoom.x, 0.05)) * delta
			_clamp_base_position()

		if InputMap.has_action(&"camera_zoom_in") and Input.is_action_just_pressed(&"camera_zoom_in"):
			_target_zoom = clampf(_target_zoom * zoom_step, _get_min_zoom(), max_zoom)
		if InputMap.has_action(&"camera_zoom_out") and Input.is_action_just_pressed(&"camera_zoom_out"):
			_target_zoom = clampf(_target_zoom / zoom_step, _get_min_zoom(), max_zoom)

	var cur_z: float = lerpf(zoom.x, _target_zoom, clampf(zoom_smoothing * delta, 0.0, 1.0))
	if absf(cur_z - _target_zoom) < 0.0005:
		cur_z = _target_zoom
	cur_z = clampf(cur_z, _get_min_zoom(), max_zoom)
	if not is_equal_approx(cur_z, zoom.x):
		zoom = Vector2(cur_z, cur_z)
		_clamp_base_position()
	_sync_zoom_signals(cur_z)

	var shake_offset := Vector2.ZERO
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - trauma_decay * delta)
		_shake_phase += delta * 42.0
		var mag: float = (_trauma * _trauma) * max_shake_offset / maxf(zoom.x, 0.2)
		shake_offset = Vector2(sin(_shake_phase * 1.7), cos(_shake_phase * 2.3)) * mag
	position = _base_position + shake_offset


func _clamp_base_position() -> void:
	_base_position = _get_clamped_position(_base_position)


func _get_clamped_position(raw_pos: Vector2) -> Vector2:
	if not _has_bounds:
		return raw_pos
	var clamped: Vector2 = raw_pos
	if not clamp_viewport_to_bounds:
		clamped.x = clampf(clamped.x, _world_bounds.position.x, _world_bounds.end.x)
		clamped.y = clampf(clamped.y, _world_bounds.position.y, _world_bounds.end.y)
		return clamped
	var z: float = maxf(minf(zoom.x, _target_zoom), 0.02)
	var half_vp: Vector2 = (_get_viewport_size() * 0.5) / z
	var padded: Rect2 = _world_bounds.grow(edge_margin_px)
	if padded.size.x <= half_vp.x * 2.0:
		clamped.x = padded.get_center().x
	else:
		clamped.x = clampf(clamped.x, padded.position.x + half_vp.x, padded.end.x - half_vp.x)
	if padded.size.y <= half_vp.y * 2.0:
		clamped.y = padded.get_center().y
	else:
		clamped.y = clampf(clamped.y, padded.position.y + half_vp.y, padded.end.y - half_vp.y)
	return clamped


func _sync_zoom_signals(z: float) -> void:
	var next_strategic: bool = z < STRATEGIC_ZOOM_THRESHOLD
	if next_strategic != _is_strategic:
		_is_strategic = next_strategic
		strategic_zoom_changed.emit(_is_strategic)
	var next_lod: StringName = compute_lod_for_zoom(z)
	if next_lod != _current_lod:
		_current_lod = next_lod
		lod_changed.emit(_current_lod, z)
