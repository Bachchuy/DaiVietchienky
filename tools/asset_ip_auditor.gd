class_name AssetIpAuditor
extends RefCounted
## Automated IP, case-sensitivity, ASSETS.md sync, and export_presets.cfg filter auditor.

const RUNTIME_SCAN_ROOTS: PackedStringArray = [
	"res://autoload",
	"res://data",
	"res://game",
	"res://scenes",
	"res://sim",
	"res://ui",
]
const REQUIRED_EXPORT_EXCLUDES: PackedStringArray = [
	"Assets/*",
	"tests/*",
	"docs/*",
	"tools/*",
	"assets_clean/gpt_bach_dang/source_ai/*",
]
const REQUIRED_CLEAN_ASSETS: PackedStringArray = [
	"res://assets_clean/daiviet/portraits/tran_thai_tong.png",
	"res://assets_clean/daiviet/portraits/le_phu_tran.png",
	"res://assets_clean/daiviet/portraits/tran_quang_khai.png",
	"res://assets_clean/daiviet/portraits/tran_quoc_tuan.png",
	"res://assets_clean/daiviet/portraits/tran_khanh_du.png",
	"res://assets_clean/daiviet/props/dv_hue_citadel.png",
	"res://assets_clean/daiviet/props/dv_kinh_thien_hall.png",
	"res://assets_clean/shaders/faction_tint.gdshader",
]


static func audit_project(strict_release: bool = false) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var placeholder_refs: Array[String] = []
	var checked_paths: int = 0

	var res_regex := RegEx.new()
	res_regex.compile("res://[A-Za-z0-9_./-]+")

	var runtime_files: Array[String] = []
	for root_dir: String in RUNTIME_SCAN_ROOTS:
		_collect_files(root_dir, runtime_files)

	for file_path: String in runtime_files:
		var ext: String = file_path.get_extension().to_lower()
		if not (ext in ["gd", "tscn", "tres", "gdshader"]):
			continue
		var content: String = FileAccess.get_file_as_string(file_path)
		if content.is_empty():
			continue
		for m: RegExMatch in res_regex.search_all(content):
			var ref_path: String = m.get_string()
			checked_paths += 1
			if not _exists_case_sensitive(ref_path):
				errors.append("CASE_OR_MISSING_REF %s -> %s" % [file_path, ref_path])
			if ref_path.begins_with("res://Assets/"):
				errors.append("FORBIDDEN_LEGACY_ASSETS_REF %s -> %s" % [file_path, ref_path])
			if ref_path.begins_with("res://assets_placeholder/"):
				placeholder_refs.append("%s -> %s" % [file_path, ref_path])

	if strict_release and not placeholder_refs.is_empty():
		errors.append("STRICT_RELEASE_PLACEHOLDER_LEAK count=%d (first: %s)" % [placeholder_refs.size(), placeholder_refs[0]])

	var assets_md: String = FileAccess.get_file_as_string("res://ASSETS.md")
	if assets_md.is_empty():
		errors.append("MISSING_ASSETS_MD")
	else:
		if not assets_md.contains("DEV_PLACEHOLDER"):
			errors.append("ASSETS_MD_MISSING_DEV_PLACEHOLDER_LABEL")
		for clean_path: String in REQUIRED_CLEAN_ASSETS:
			if not assets_md.contains(clean_path):
				errors.append("ASSETS_MD_MISSING_CLEAN_ENTRY %s" % clean_path)

	var cfg := ConfigFile.new()
	if cfg.load("res://export_presets.cfg") != OK:
		errors.append("CANNOT_LOAD_EXPORT_PRESETS")
	else:
		for sec: String in cfg.get_sections():
			if sec.ends_with(".options"):
				continue
			var excl: String = str(cfg.get_value(sec, "exclude_filter", ""))
			for req: String in REQUIRED_EXPORT_EXCLUDES:
				if not excl.contains(req):
					errors.append("EXPORT_FILTER_MISSING %s in [%s]" % [req, sec])
			if strict_release and not excl.contains("assets_placeholder/*"):
				errors.append("STRICT_RELEASE_EXPORT_MISSING_PLACEHOLDER_EXCLUDE [%s]" % sec)

	return {
		"ok": errors.is_empty(),
		"strict_release": strict_release,
		"checked_paths": checked_paths,
		"placeholder_ref_count": placeholder_refs.size(),
		"errors": errors,
		"warnings": warnings,
	}


static func _collect_files(dir_path: String, out: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			var full: String = dir_path.path_join(entry)
			if dir.current_is_dir():
				_collect_files(full, out)
			else:
				out.append(full)
		entry = dir.get_next()
	dir.list_dir_end()


static func _exists_case_sensitive(res_path: String) -> bool:
	if not ResourceLoader.exists(res_path) and not FileAccess.file_exists(res_path) and not DirAccess.dir_exists_absolute(res_path):
		return false
	var rel: String = res_path.trim_prefix("res://")
	if rel.is_empty():
		return true
	var parts: PackedStringArray = rel.split("/", false)
	var cur: String = "res://"
	for i: int in range(parts.size()):
		var part: String = parts[i]
		var dir: DirAccess = DirAccess.open(cur)
		if dir == null:
			return false
		var matched: bool = false
		dir.list_dir_begin()
		var item: String = dir.get_next()
		while not item.is_empty():
			if item == part:
				matched = true
				break
			item = dir.get_next()
		dir.list_dir_end()
		if not matched:
			return false
		cur = (cur + part) if cur == "res://" else cur.path_join(part)
	return true
