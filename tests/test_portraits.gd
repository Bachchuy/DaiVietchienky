extends GdTestCase

# Bindings captured from the B2 definitions.
const GENERAL_PATHS := {
	1001: "res://assets_clean/daiviet/portraits/tran_quoc_tuan.png",
	1002: "res://assets_clean/daiviet/portraits/tran_quang_khai.png",
	1003: "res://assets_clean/daiviet/portraits/tran_nhat_duat.png",
	1004: "res://assets_clean/daiviet/portraits/tran_khanh_du.png",
	1008: "res://assets_clean/daiviet/portraits/tran_thai_tong.png",
	1009: "res://assets_clean/daiviet/portraits/le_phu_tran.png",
	9001: "res://assets_placeholder/gc_rome/portraits/portrait_05.webp",
	9002: "res://assets_placeholder/gc_rome/portraits/portrait_03.webp",
	9003: "res://assets_placeholder/gc_rome/portraits/portrait_06.webp",
	9004: "res://assets_placeholder/gc_rome/portraits/portrait_02.webp",
	9005: "res://assets_placeholder/gc_rome/portraits/portrait_08.webp",
}

const CODEX_PATHS := {
	&"bach_dang_1288": "res://assets_clean/daiviet/portraits/tran_quoc_tuan.png",
	&"bach_dang_938": "res://assets_placeholder/gc_rome/portraits/portrait_01.webp",
	&"bach_dang_981": "res://assets_placeholder/gc_rome/portraits/portrait_01.webp",
	&"binh_le_nguyen_1258": "res://assets_clean/daiviet/portraits/tran_thai_tong.png",
	&"dong_bo_dau_1258": "res://assets_clean/daiviet/portraits/tran_thai_tong.png",
	&"phu_lo_1258": "res://assets_clean/daiviet/portraits/le_phu_tran.png",
	&"quy_hoa_1258": "res://assets_clean/daiviet/portraits/le_phu_tran.png",
}


func test_catalog_survives_between_badge_updates() -> void:
	var previous: WeakRef = weakref(Portraits.defaults())
	assert_not_null(previous.get_ref(), "Releasing the caller must not unload the catalog")
	assert_eq(Portraits.defaults(), previous.get_ref())


func test_portrait_bindings_and_independent_ids() -> void:
	var portraits := Portraits.defaults()
	var registry := load("res://data/registry.tres") as DataRegistry
	assert_eq(portraits.generals.size(), GENERAL_PATHS.size())
	assert_eq(portraits.codex.size(), CODEX_PATHS.size())
	assert_not_null(portraits.general(1002), "1002 portrait bound")
	for gen: GeneralDef in registry.generals:
		assert_null(gen.portrait, "Portrait belongs to presentation")
		assert_eq(portraits.generals.get(gen.general_id), GENERAL_PATHS[gen.general_id])
		_check_portrait(portraits.general(gen.general_id), GENERAL_PATHS[gen.general_id])
	for item: CodexEntryDef in registry.codex_entries:
		assert_null(item.portrait, "Portrait belongs to presentation")
		assert_eq(portraits.codex.get(item.entry_id), CODEX_PATHS[item.entry_id])
		_check_portrait(portraits.entry(item.entry_id), CODEX_PATHS[item.entry_id])


func _check_portrait(texture: Texture2D, path: String) -> void:
	if path.begins_with("res://assets_placeholder/") and not expects_dev_pack():
		assert_null(texture, path)
		return
	assert_not_null(texture, path)
	if texture != null:
		assert_eq(texture.resource_path, path)


func test_missing_portrait_does_not_change_other_ids() -> void:
	var trial := Portraits.new()
	trial.generals[1001] = "res://missing_portrait.png"
	trial.generals[1002] = GENERAL_PATHS[1002]
	trial.codex[&"bach_dang_1288"] = GENERAL_PATHS[1001]
	assert_null(trial.general(1001))
	assert_null(trial.general(99999))
	assert_not_null(trial.general(1002))
	assert_not_null(trial.entry(&"bach_dang_1288"))
	assert_null(trial.entry(&"missing"))
	assert_not_null(Portraits.defaults().general(1001))


func test_briefing_replaces_and_clears_portraits_when_speaker_changes() -> void:
	var scene := load("res://ui/campaign/stage_briefing_screen.tscn") as PackedScene
	assert_not_null(scene)
	if scene == null:
		return
	var brief := scene.instantiate() as StageBriefingScreen
	brief.auto_load_stage = false
	track_node(brief)
	brief._registry = DataRegistry.new()
	var source := load("res://data/registry.tres") as DataRegistry
	brief._registry.generals.append(source.get_general(1001))
	brief._registry.generals.append(source.get_general(1008))
	var unknown := GeneralDef.new()
	unknown.general_id = 99999
	brief._registry.generals.append(unknown)
	brief._stage = StageDef.new()
	var line := DialogueLineDef.new()
	brief._stage.dialogues.append(line)
	for id: int in [1001, 99999, 0, 1001]:
		line.speaker_general_id = id
		brief._populate_ui_texts()
		if id == 99999:
			assert_null(brief.portrait_rect.texture, "Do not show the previous speaker")
		else:
			var expected: String = GENERAL_PATHS[1008 if id == 0 else id]
			assert_not_null(brief.portrait_rect.texture, "Missing portrait %s" % expected)
			if brief.portrait_rect.texture != null:
				assert_eq(brief.portrait_rect.texture.resource_path, expected, "Portrait for %d" % id)
