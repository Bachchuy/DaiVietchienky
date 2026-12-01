extends GdTestCase
## Release Export & Asset IP Auditor tests (--suite=release_export).

const AssetIpAuditorScript := preload("res://tools/asset_ip_auditor.gd")


func test_asset_ip_auditor_dev_mode_clean_and_strict_flags_placeholders() -> void:
	var dev_res: Dictionary = AssetIpAuditorScript.audit_project(false)
	assert_true(bool(dev_res.get("ok", false)), "Dev IP audit errors: %s" % str(dev_res.get("errors", [])))
	assert_gt(int(dev_res.get("checked_paths", 0)), 50, "Must scan runtime res:// paths")

	# Strict mode must flag active placeholder usage while gc_rome placeholders are intentionally retained
	var strict_res: Dictionary = AssetIpAuditorScript.audit_project(true)
	assert_false(bool(strict_res.get("ok", true)), "Strict release audit must block while assets_placeholder is referenced")
	assert_gt(int(strict_res.get("placeholder_ref_count", 0)), 0)
