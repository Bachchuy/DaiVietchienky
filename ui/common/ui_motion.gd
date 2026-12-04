class_name UiMotion
extends RefCounted
## Subtle, non-blocking Godot 4.7 UI motion helpers (Tween fade/slide + offset_transform press).

static var _active_tweens: Dictionary = {}


static func _kill_existing(target: Node) -> void:
	var id: int = target.get_instance_id()
	if _active_tweens.has(id):
		var old: Tween = _active_tweens[id] as Tween
		if old != null and old.is_valid():
			old.kill()
		_active_tweens.erase(id)


static func animate_modal_open(modal_root: Control, panel: Control = null) -> void:
	if modal_root == null:
		return
	var target: Control = panel if panel != null else modal_root
	if DisplayServer.get_name() == "headless" or not modal_root.is_inside_tree():
		modal_root.modulate.a = 1.0
		target.offset_transform_position = Vector2.ZERO
		target.offset_transform_scale = Vector2.ONE
		return
	_kill_existing(modal_root)
	modal_root.modulate.a = 0.0
	target.offset_transform_enabled = true
	target.offset_transform_position = Vector2(0.0, 14.0)
	target.offset_transform_scale = Vector2(0.97, 0.97)
	var tw: Tween = modal_root.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(modal_root, "modulate:a", 1.0, 0.14)
	tw.tween_property(target, "offset_transform_position", Vector2.ZERO, 0.16)
	tw.tween_property(target, "offset_transform_scale", Vector2.ONE, 0.16)
	_active_tweens[modal_root.get_instance_id()] = tw


static func animate_card_pop(card: Control) -> void:
	if card == null:
		return
	if DisplayServer.get_name() == "headless" or not card.is_inside_tree():
		card.modulate.a = 1.0
		card.offset_transform_position = Vector2.ZERO
		return
	_kill_existing(card)
	card.modulate.a = 0.0
	card.offset_transform_enabled = true
	card.offset_transform_position = Vector2(-10.0, 6.0)
	var tw: Tween = card.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.12)
	tw.tween_property(card, "offset_transform_position", Vector2.ZERO, 0.14)
	_active_tweens[card.get_instance_id()] = tw


static func bind_button_feedback(btn: Button) -> void:
	if btn == null or btn.has_meta(&"_ui_motion_bound"):
		return
	btn.set_meta(&"_ui_motion_bound", true)
	btn.offset_transform_enabled = true
	btn.button_down.connect(func() -> void:
		if not btn.disabled:
			btn.offset_transform_scale = Vector2(0.96, 0.96)
	)
	btn.button_up.connect(func() -> void:
		btn.offset_transform_scale = Vector2.ONE
	)
	btn.mouse_exited.connect(func() -> void:
		btn.offset_transform_scale = Vector2.ONE
	)
