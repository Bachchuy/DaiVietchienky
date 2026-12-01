extends SceneTree
## Read-only audit script: scans res:// resources, verifies ResourceLoader.load(),
## and checks ext_resource paths and UIDs in .tscn/.tres files.

const SKIP_DIRS := [".godot", ".git", "Assets", ".agents", "docs", ".repomix", "export_templates"]

var _scanned_count: int = 0
var _load_errors: Array[String] = []
var _ext_errors: Array[String] = []
var _uid_warnings: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var files: Array[String] = []
	_collect_files("res://", files)
	files.sort()

	for path: String in files:
		var ext: String = path.get_extension().to_lower()
		if ext in ["tscn", "tres", "gd", "gdshader"]:
			_scanned_count += 1
			var res: Resource = ResourceLoader.load(path)
			if res == null:
				_load_errors.append("LOAD_FAIL: %s" % path)
			if ext in ["tscn", "tres"]:
				_check_text_ext_resources(path)

	var out_lines: Array[String] = []
	out_lines.append("=== AUDIT RESOURCE SCAN ===")
	out_lines.append("scanned_files=%d" % _scanned_count)
	out_lines.append("load_errors=%d" % _load_errors.size())
	out_lines.append("ext_errors=%d" % _ext_errors.size())
	out_lines.append("uid_warnings=%d" % _uid_warnings.size())
	out_lines.append("")
	out_lines.append("--- LOAD ERRORS ---")
	for e: String in _load_errors:
		out_lines.append(e)
	out_lines.append("")
	out_lines.append("--- EXT_RESOURCE ERRORS ---")
	for e: String in _ext_errors:
		out_lines.append(e)
	out_lines.append("")
	out_lines.append("--- UID WARNINGS ---")
	for w: String in _uid_warnings:
		out_lines.append(w)

	var abs_out: String = ProjectSettings.globalize_path("res://docs/audit/evidence/04_resource_scan.txt")
	var fa: FileAccess = FileAccess.open(abs_out, FileAccess.WRITE)
	if fa != null:
		fa.store_string("\n".join(out_lines) + "\n")
		fa.close()
		print("AUDIT_RESOURCE_SCAN_DONE scanned=%d load_err=%d ext_err=%d uid_warn=%d" % [
			_scanned_count, _load_errors.size(), _ext_errors.size(), _uid_warnings.size()
		])
	else:
		push_error("Failed to write " + abs_out)

	quit(0)


func _collect_files(dir_path: String, out: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while not name.is_empty():
		if not name.begins_with("."):
			if dir.current_is_dir():
				if not SKIP_DIRS.has(name):
					var sub: String = dir_path.path_join(name)
					_collect_files(sub, out)
			else:
				out.append(dir_path.path_join(name))
		name = dir.get_next()
	dir.list_dir_end()


func _check_text_ext_resources(path: String) -> void:
	var fa: FileAccess = FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return
	var text: String = fa.get_as_text()
	fa.close()

	var lines: PackedStringArray = text.split("\n")
	var line_no: int = 0
	for raw_line: String in lines:
		line_no += 1
		if not raw_line.begins_with("[ext_resource "):
			continue
		var ext_path: String = _extract_attr(raw_line, "path")
		var ext_uid: String = _extract_attr(raw_line, "uid")
		if not ext_path.is_empty() and not ResourceLoader.exists(ext_path):
			_ext_errors.append("%s:%d MISSING_PATH %s" % [path, line_no, ext_path])
		if not ext_uid.is_empty():
			var uid_int: int = ResourceUID.text_to_id(ext_uid)
			if uid_int == ResourceUID.INVALID_ID or not ResourceUID.has_id(uid_int):
				_uid_warnings.append("%s:%d UNREGISTERED_UID %s (path=%s)" % [path, line_no, ext_uid, ext_path])


func _extract_attr(line: String, attr: String) -> String:
	var token: String = attr + "=\""
	var idx: int = line.find(token)
	if idx == -1:
		return ""
	var start: int = idx + token.length()
	var end_idx: int = line.find("\"", start)
	if end_idx == -1:
		return ""
	return line.substr(start, end_idx - start)
