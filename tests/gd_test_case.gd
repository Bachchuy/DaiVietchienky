class_name GdTestCase
extends RefCounted
## Base class for headless GDScript tests in Đại Việt Chiến Kỳ.
## Provides typed assertions, automatic Node cleanup, and real UI reachability/input checks.

var _scene_tree: SceneTree = null
var _failures: Array[String] = []
var _tracked_nodes: Array[Node] = []


func setup_context(tree: SceneTree) -> void:
	_scene_tree = tree


func before_each() -> void:
	pass


func after_each() -> void:
	cleanup_tracked_nodes()


func reset_failures() -> void:
	_failures.clear()


func get_failures() -> Array[String]:
	return _failures.duplicate()


func has_failures() -> bool:
	return not _failures.is_empty()


func expects_dev_pack() -> bool:
	# Only a checkout without the entire pack may exercise the no-media path.
	return "--assets" in OS.get_cmdline_user_args() or DirAccess.dir_exists_absolute("res://assets_placeholder/gc_rome")


func track_node(node: Node, attach_to_root: bool = true) -> Node:
	if node == null:
		return null
	if attach_to_root and _scene_tree != null and not node.is_inside_tree():
		_scene_tree.root.add_child(node)
	if not _tracked_nodes.has(node):
		_tracked_nodes.append(node)
	return node


func cleanup_tracked_nodes() -> void:
	for i: int in range(_tracked_nodes.size() - 1, -1, -1):
		var node: Node = _tracked_nodes[i]
		if is_instance_valid(node):
			var parent: Node = node.get_parent()
			if parent != null:
				parent.remove_child(node)
			node.free()
	_tracked_nodes.clear()


func pump_frames(count: int = 2) -> void:
	if _scene_tree == null:
		return
	for _i: int in range(count):
		await _scene_tree.process_frame


func fail(msg: String) -> void:
	_failures.append(msg)


func assert_true(cond: bool, msg: String = "Expected condition to be true") -> void:
	if not cond:
		fail(msg)


func assert_false(cond: bool, msg: String = "Expected condition to be false") -> void:
	if cond:
		fail(msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual != expected:
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%sexpected <%s> but got <%s>" % [prefix, str(expected), str(actual)])


func assert_ne(actual: Variant, unexpected: Variant, msg: String = "") -> void:
	if actual == unexpected:
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%sexpected value different from <%s>" % [prefix, str(unexpected)])


func assert_gt(actual: float, threshold: float, msg: String = "") -> void:
	if not (actual > threshold):
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%sexpected %s > %s" % [prefix, str(actual), str(threshold)])


func assert_ge(actual: float, threshold: float, msg: String = "") -> void:
	if not (actual >= threshold):
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%sexpected %s >= %s" % [prefix, str(actual), str(threshold)])


func assert_lt(actual: float, threshold: float, msg: String = "") -> void:
	if not (actual < threshold):
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%sexpected %s < %s" % [prefix, str(actual), str(threshold)])


func assert_approx(actual: float, expected: float, eps: float = 0.001, msg: String = "") -> void:
	if absf(actual - expected) > eps:
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%sexpected ~%s (+/- %s) but got %s" % [prefix, str(expected), str(eps), str(actual)])


func assert_not_null(val: Variant, msg: String = "Expected non-null value") -> void:
	if val == null:
		fail(msg)


func assert_null(val: Variant, msg: String = "") -> void:
	if val != null:
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%sexpected null but got <%s>" % [prefix, str(val)])


func assert_has(container: Variant, key: Variant, msg: String = "") -> void:
	var found: bool = false
	if container is Dictionary:
		found = (container as Dictionary).has(key)
	elif container is Array:
		found = (container as Array).has(key)
	elif container is PackedStringArray:
		found = (container as PackedStringArray).has(str(key))
	if not found:
		var prefix: String = (msg + ": ") if not msg.is_empty() else ""
		fail("%smissing expected entry <%s>" % [prefix, str(key)])


func check_button_reachable(ctrl: Control, vp_size: Vector2 = Vector2.ZERO, label: String = "") -> Dictionary:
	var tag: String = label if not label.is_empty() else (ctrl.name if ctrl != null else "<null>")
	if ctrl == null or not is_instance_valid(ctrl):
		return {"ok": false, "reason": "%s: control is null or invalid" % tag, "rect": Rect2()}
	if not ctrl.is_inside_tree():
		return {"ok": false, "reason": "%s: control is not inside SceneTree" % tag, "rect": Rect2()}
	if not ctrl.is_visible_in_tree():
		return {"ok": false, "reason": "%s: control is not visible in tree" % tag, "rect": Rect2()}
	if ctrl is BaseButton and (ctrl as BaseButton).disabled:
		return {"ok": false, "reason": "%s: BaseButton is disabled" % tag, "rect": ctrl.get_global_rect()}

	var rect: Rect2 = ctrl.get_global_rect()
	if rect.size.x < 20.0 or rect.size.y < 20.0:
		return {"ok": false, "reason": "%s: rect too small (%s < 20x20)" % [tag, str(rect.size)], "rect": rect}

	var effective_vp: Vector2 = vp_size
	if effective_vp == Vector2.ZERO:
		effective_vp = ctrl.get_viewport_rect().size
	var vp_rect := Rect2(Vector2.ZERO, effective_vp)
	if not vp_rect.encloses(rect):
		return {"ok": false, "reason": "%s: rect %s outside viewport %s" % [tag, str(rect), str(vp_rect)], "rect": rect}

	var parent: Node = ctrl.get_parent()
	while parent != null:
		if parent is Control:
			var parent_ctrl := parent as Control
			if parent_ctrl.clip_contents:
				var clip_rect: Rect2 = parent_ctrl.get_global_rect()
				if not clip_rect.encloses(rect):
					return {
						"ok": false,
						"reason": "%s: clipped by ancestor '%s' %s (ctrl %s)" % [tag, parent_ctrl.name, str(clip_rect), str(rect)],
						"rect": rect,
					}
		parent = parent.get_parent()

	return {"ok": true, "reason": "", "rect": rect}


func assert_button_reachable(ctrl: Control, vp_size: Vector2 = Vector2.ZERO, label: String = "") -> void:
	var result: Dictionary = check_button_reachable(ctrl, vp_size, label)
	if not bool(result.get("ok", false)):
		fail(str(result.get("reason", "Button unreachable")))


func assert_not_inside_scroll_container(ctrl: Control, label: String = "") -> void:
	var tag: String = label if not label.is_empty() else (ctrl.name if ctrl != null else "<null>")
	if ctrl == null:
		fail("%s: control is null" % tag)
		return
	var parent: Node = ctrl.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			fail("%s: primary control must not sit inside ScrollContainer '%s'" % [tag, parent.name])
			return
		parent = parent.get_parent()


func push_click_control(ctrl: Control, mouse_button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		fail("push_click_control: target control must be valid and in tree")
		return
	if _scene_tree == null:
		fail("push_click_control: missing SceneTree context")
		return
	var vp: Viewport = ctrl.get_viewport()
	if vp == null:
		vp = _scene_tree.root
	var center_local: Vector2 = ctrl.get_global_rect().get_center()
	var center_vp: Vector2 = vp.get_final_transform() * center_local

	var motion_ev := InputEventMouseMotion.new()
	motion_ev.position = center_vp
	motion_ev.global_position = center_vp
	vp.push_input(motion_ev)

	var mask: MouseButtonMask = MOUSE_BUTTON_MASK_LEFT if mouse_button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	var press_ev := InputEventMouseButton.new()
	press_ev.button_index = mouse_button
	press_ev.button_mask = mask
	press_ev.pressed = true
	press_ev.position = center_vp
	press_ev.global_position = center_vp

	var release_ev := InputEventMouseButton.new()
	release_ev.button_index = mouse_button
	release_ev.button_mask = 0 as MouseButtonMask
	release_ev.pressed = false
	release_ev.position = center_vp
	release_ev.global_position = center_vp

	vp.push_input(press_ev)
	vp.push_input(release_ev)
