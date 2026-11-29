extends GdTestCase
## Bootstrap verification tests for P0-T1 (4-tier dirs, audio buses, InputMap, UI reachability).

const REQUIRED_DIRS: PackedStringArray = [
	"res://autoload",
	"res://data/defs",
	"res://data/stages",
	"res://sim/data",
	"res://sim/math",
	"res://sim/map",
	"res://sim/combat",
	"res://sim/loop",
	"res://sim/commands",
	"res://sim/ai",
	"res://sim/scenario",
	"res://sim/economy",
	"res://sim/save",
	"res://game/battle/map",
	"res://game/battle/units",
	"res://ui/common",
	"res://ui/battle_hud",
	"res://ui/campaign",
	"res://scenes",
	"res://tests",
]

const REQUIRED_ACTIONS: PackedStringArray = [
	"battle_cancel",
	"battle_confirm",
	"battle_end_turn",
	"battle_undo",
	"battle_wait",
	"battle_next_unit",
	"battle_fast_ai",
	"camera_pan_up",
	"camera_pan_down",
	"camera_pan_left",
	"camera_pan_right",
	"camera_zoom_in",
	"camera_zoom_out",
]


func test_four_tier_directories_exist() -> void:
	for dir_path: String in REQUIRED_DIRS:
		assert_true(DirAccess.dir_exists_absolute(dir_path), "Missing directory: %s" % dir_path)


func test_audio_bus_layout_and_hard_limiter() -> void:
	var layout_res: Resource = ResourceLoader.load("res://default_bus_layout.tres")
	assert_not_null(layout_res, "default_bus_layout.tres must load")
	assert_true(layout_res is AudioBusLayout, "default_bus_layout.tres must be AudioBusLayout")

	assert_eq(AudioServer.bus_count, 5, "AudioServer must define 5 buses")
	assert_eq(AudioServer.get_bus_name(0), "Master")

	var sub_buses: PackedStringArray = ["BGM", "SFX", "Voice", "UI"]
	for i: int in range(sub_buses.size()):
		var idx: int = i + 1
		assert_eq(AudioServer.get_bus_name(idx), sub_buses[i], "Bus %d name" % idx)
		assert_eq(AudioServer.get_bus_send(idx), &"Master", "Bus %s send target" % sub_buses[i])

	assert_ge(float(AudioServer.get_bus_effect_count(0)), 1.0, "Master must have HardLimiter effect")
	var fx: AudioEffect = AudioServer.get_bus_effect(0, 0)
	assert_true(fx is AudioEffectHardLimiter, "Master effect 0 must be AudioEffectHardLimiter")
	assert_true(AudioServer.is_bus_effect_enabled(0, 0), "Master HardLimiter must be enabled")
	if fx is AudioEffectHardLimiter:
		assert_approx((fx as AudioEffectHardLimiter).ceiling_db, -0.3, 0.01, "HardLimiter ceiling_db")


func test_input_map_actions_registered() -> void:
	for action_name: String in REQUIRED_ACTIONS:
		assert_true(InputMap.has_action(action_name), "Missing InputMap action: %s" % action_name)
		var events: Array[InputEvent] = InputMap.action_get_events(action_name)
		assert_ge(float(events.size()), 1.0, "Action %s must have >= 1 event" % action_name)


func test_ui_reachability_and_real_viewport_click() -> void:
	var root_box := Control.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	track_node(root_box)

	var panel := PanelContainer.new()
	panel.position = Vector2(40.0, 40.0)
	root_box.add_child(panel)

	var margin := MarginContainer.new()
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	margin.add_child(vbox)

	var ok_btn := Button.new()
	ok_btn.text = "End Turn"
	ok_btn.custom_minimum_size = Vector2(140.0, 44.0)
	vbox.add_child(ok_btn)

	var click_count: Array[int] = [0]
	ok_btn.pressed.connect(func() -> void:
		click_count[0] += 1
	)

	var clipped_host := Control.new()
	clipped_host.position = Vector2(400.0, 40.0)
	clipped_host.size = Vector2(40.0, 40.0)
	clipped_host.clip_contents = true
	root_box.add_child(clipped_host)

	var clipped_btn := Button.new()
	clipped_btn.text = "Clipped"
	clipped_btn.position = Vector2(10.0, 0.0)
	clipped_btn.size = Vector2(120.0, 40.0)
	clipped_host.add_child(clipped_btn)

	await pump_frames(2)

	assert_button_reachable(ok_btn, Vector2.ZERO, "ok_btn")
	assert_not_inside_scroll_container(ok_btn, "ok_btn")

	var clipped_check: Dictionary = check_button_reachable(clipped_btn, Vector2.ZERO, "clipped_btn")
	assert_false(bool(clipped_check.get("ok", true)), "Clipped button must fail reachability check")

	push_click_control(ok_btn)
	await pump_frames(2)
	assert_eq(click_count[0], 1, "Viewport.push_input click must trigger Button.pressed")
