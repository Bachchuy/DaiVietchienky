extends SceneTree
## Headless GDScript test runner for Đại Việt Chiến Kỳ.
## Usage:
##   .\godot.cmd --headless --script res://tests/run_tests.gd
##   .\godot.cmd --headless --script res://tests/run_tests.gd -- --suite=bootstrap,combat
##   .\godot.cmd --headless --script res://tests/run_tests.gd -- --stress

const SUITE_ALIASES: Dictionary = {
	"placeholder_assets": ["placeholder_assets", "rome_assets"],
	"data_resources": ["data_resources", "data"],
	"hex": ["hex"],
	"map_state": ["map_state", "map"],
	"combat": ["combat"],
	"morale": ["morale"],
	"commands": ["commands"],
	"controller": ["controller", "loop"],
	"save": ["save"],
	"ai": ["ai"],
	"scenario": ["scenario"],
	"economy": ["economy"],
	"fsm": ["battle_ui_and_fx", "smoke"],
	"session": ["battle_ui_and_fx", "smoke"],
	"hud": ["battle_ui_and_fx", "smoke"],
	"smoke": ["smoke"],
	"camera": ["battle_ui_and_fx"],
	"juice": ["battle_ui_and_fx"],
	"map_view": ["battle_ui_and_fx", "battle_map_view"],
	"unit_view": ["battle_ui_and_fx"],
	"slice01": ["ai", "scenario", "smoke"],
	"tran_campaign": ["tran_campaign", "battle_ui_and_fx", "smoke"],
	"ui_design": ["ui_design_system"],
	"release_export": ["release_export", "asset_ip"],
}

var _suites_filter: Array[String] = []
var _include_stress: bool = false
var _include_assets: bool = false
var _sim_only: bool = false


func _initialize() -> void:
	_parse_args()
	_run_all.call_deferred()


func _parse_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for raw_arg: String in args:
		if raw_arg == "--stress":
			_include_stress = true
		elif raw_arg == "--assets":
			_include_assets = true
		elif raw_arg == "--sim":
			_sim_only = true
		elif raw_arg.begins_with("--suite="):
			var list_str: String = raw_arg.substr("--suite=".length()).strip_edges()
			for token: String in list_str.split(",", false):
				var clean: String = token.strip_edges().to_lower()
				if not clean.is_empty() and not _suites_filter.has(clean):
					_suites_filter.append(clean)


func _discover_test_files() -> Array[String]:
	var files: Array[String] = []
	var dir: DirAccess = DirAccess.open("res://tests")
	if dir == null:
		push_error("Cannot open res://tests directory")
		return files
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir() and entry.begins_with("test_") and entry.ends_with(".gd"):
			if _should_include_file(entry):
				files.append("res://tests/" + entry)
		entry = dir.get_next()
	dir.list_dir_end()
	files.sort()
	return files


func _should_include_file(filename: String) -> bool:
	var lower: String = filename.to_lower()
	var is_stress_file: bool = lower.contains("stress")
	var is_asset_heavy: bool = lower.contains("placeholder_assets") or lower.contains("release_export")
	if _suites_filter.is_empty():
		if is_stress_file and not _include_stress:
			return false
		if is_asset_heavy and not _include_assets:
			return false
		if _sim_only:
			var is_ui_heavy: bool = lower.contains("battle_ui") or lower.contains("battle_map_view") or lower.contains("smoke") or lower.contains("court") or lower.contains("tutorial") or lower.contains("ui_design")
			if is_ui_heavy:
				return false
		return true
	var stem: String = lower.trim_suffix(".gd")
	for token: String in _suites_filter:
		var keywords: Array = SUITE_ALIASES.get(token, [token])
		for kw: Variant in keywords:
			if stem.contains(str(kw)):
				return true
	return false


func _collect_test_methods(instance: Object) -> Array[String]:
	var methods: Array[String] = []
	for info: Dictionary in instance.get_method_list():
		var method_name: String = str(info.get("name", ""))
		if method_name.begins_with("test_"):
			methods.append(method_name)
	methods.sort()
	return methods


func _run_all() -> void:
	var files: Array[String] = _discover_test_files()
	if files.is_empty():
		print("FAIL: No matching test files found in res://tests/")
		quit(1)
		return

	var total_passed: int = 0
	var total_failed: int = 0
	var total_suites: int = files.size()

	for path: String in files:
		var script: Script = load(path) as Script
		if script == null or not script.can_instantiate():
			print("[FAIL] %s (could not load or instantiate script)" % path)
			total_failed += 1
			continue
		var instance: Variant = script.new()
		if not (instance is GdTestCase):
			print("[FAIL] %s (script must extend GdTestCase)" % path)
			total_failed += 1
			continue

		var test_case: GdTestCase = instance as GdTestCase
		test_case.setup_context(self)
		var methods: Array[String] = _collect_test_methods(test_case)
		var short_name: String = path.get_file()

		for method_name: String in methods:
			test_case.reset_failures()
			test_case.before_each()
			await test_case.call(method_name)
			test_case.after_each()

			if test_case.has_failures():
				total_failed += 1
				print("[FAIL] %s::%s" % [short_name, method_name])
				for reason: String in test_case.get_failures():
					print("       -> %s" % reason)
			else:
				total_passed += 1
				print("[PASS] %s::%s" % [short_name, method_name])

	await process_frame
	await process_frame
	print("=== TEST SUMMARY: %d passed, %d failed, %d suites ===" % [total_passed, total_failed, total_suites])
	quit(0 if total_failed == 0 else 1)
