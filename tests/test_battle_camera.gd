extends GdTestCase
## Tests for BattleCameraController bounds clamp, StrategicZoom (<0.65), 4-tier LOD, and Trauma^2 shake.


func test_camera_lod_tiers_and_strategic_zoom_signal() -> void:
	assert_eq(BattleCameraController.compute_lod_for_zoom(0.10), &"far")
	assert_eq(BattleCameraController.compute_lod_for_zoom(0.20), &"mid")
	assert_eq(BattleCameraController.compute_lod_for_zoom(0.45), &"near")
	assert_eq(BattleCameraController.compute_lod_for_zoom(0.90), &"close")

	var cam := BattleCameraController.new()
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	root.add_child(cam)

	var strategic_states: Array[bool] = []
	var lod_events: Array[StringName] = []
	cam.strategic_zoom_changed.connect(func(v: bool) -> void: strategic_states.append(v))
	cam.lod_changed.connect(func(tier: StringName, _z: float) -> void: lod_events.append(tier))

	cam.set_world_bounds(Rect2(0, 0, 2000, 1500))
	cam.focus_world_position(Vector2(5000, -500), 0.50)
	assert_true(cam.is_strategic_zoom(), "Zoom 0.50 must trigger StrategicZoom (<0.65)")
	assert_eq(cam.position, Vector2(2000, 0), "Position must clamp to world bounds")
	assert_eq(cam.get_lod_tier(), &"near")

	cam.set_zoom_immediate(1.00)
	assert_false(cam.is_strategic_zoom(), "Zoom 1.00 must exit StrategicZoom")
	assert_eq(cam.get_lod_tier(), &"close")
	assert_true(strategic_states.has(true) and strategic_states.has(false))
	assert_true(lod_events.has(&"close"))

	cam.add_trauma(0.8)
	assert_gt(cam.get_trauma(), 0.7)
	cam._process(1.0)
	assert_eq(cam.get_trauma(), 0.0, "Trauma should decay to 0 after sufficient delta")

	# Fit & lock viewport bounds prevents zooming out past the whole map or panning off-map
	cam.fit_to_rect(Rect2(0, 0, 1600, 1200), 32.0, true)
	var locked_min: float = cam.get_effective_min_zoom()
	cam.set_zoom_immediate(0.05)
	assert_true(is_equal_approx(cam.zoom.x, locked_min), "Locked camera must not zoom out past fit_to_rect minimum")
	cam.focus_world_position(Vector2(99999, -99999), 1.2)
	assert_lt(cam.position.x, 1600.0, "Locked viewport pan must clamp inside right map edge")
	assert_gt(cam.position.y, 0.0, "Locked viewport pan must clamp inside top map edge")

	# camera_locked blocks manual wheel zoom and mouse drag while AI/cutscene is running
	var pos_before_lock: Vector2 = cam.position
	var zoom_before_lock: float = cam.zoom.x
	cam.set_camera_locked(true)
	var wheel_ev := InputEventMouseButton.new()
	wheel_ev.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_ev.pressed = true
	wheel_ev.position = Vector2(200.0, 200.0)
	cam._unhandled_input(wheel_ev)
	cam._process(0.1)
	assert_true(is_equal_approx(cam.zoom.x, zoom_before_lock), "camera_locked must ignore manual zoom")
	assert_eq(cam.position, pos_before_lock, "camera_locked must keep position stable")

	root.remove_child(cam)
	cam.queue_free()
