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


func test_portrait_bindings_and_independent_ids() -> void:
	var portraits := Portraits.defaults()
	var registry := load("res://data/registry.tres") as DataRegistry
	assert_eq(portraits.generals.size(), GENERAL_PATHS.size())
	assert_eq(portraits.codex.size(), CODEX_PATHS.size())
	for gen: GeneralDef in registry.generals:
		assert_null(gen.portrait, "Portrait belongs to presentation")
		var texture := portraits.general(gen.general_id)
		assert_not_null(texture)
		if texture != null:
			assert_eq(texture.resource_path, GENERAL_PATHS[gen.general_id])
	for item: CodexEntryDef in registry.codex_entries:
		assert_null(item.portrait, "Portrait belongs to presentation")
		var texture := portraits.entry(item.entry_id)
		assert_not_null(texture)
		if texture != null:
			assert_eq(texture.resource_path, CODEX_PATHS[item.entry_id])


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
