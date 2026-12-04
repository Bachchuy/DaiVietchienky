class_name CourtBuildingVisuals
extends RefCounted
## Maps logical building/branch keys from CourtProfile (sim/) to presentation textures in ui/court/.

const BUILDING_TEXTURE_MAP: Dictionary = {
	&"tac_phong": "res://assets_clean/daiviet/props/dv_kinh_thien_hall.png",
	&"doanh_trai": "res://assets_clean/icons/token_infantry.svg",
	&"thuy_trai": "res://assets_clean/icons/token_naval.svg",
	&"dien_vo_truong": "res://assets_clean/icons/token_archer.svg",
	&"chinh_dien": "res://assets_clean/daiviet/props/dv_kinh_thien_hall.png",
	&"thai_mieu": "res://assets_clean/daiviet/props/dv_hue_citadel.png",
	&"tang_thu_cac": "res://assets_clean/emblems/dai_viet_emblem.png",
	&"vo_truong": "res://assets_clean/icons/token_cavalry.svg",
	&"doan_mon": "res://assets_clean/daiviet/props/dv_hue_citadel.png",
	&"giang_vo_duong": "res://assets_clean/emblems/dai_viet_emblem.png",
}

const BRANCH_TEXTURE_MAP: Dictionary = {
	&"infantry": "res://assets_clean/icons/token_infantry.svg",
	&"naval": "res://assets_clean/icons/token_naval.svg",
	&"archery": "res://assets_clean/icons/token_archer.svg",
	&"cavalry": "res://assets_clean/icons/token_cavalry.svg",
}


static func get_building_texture(key: StringName) -> Texture2D:
	var path: String = str(BUILDING_TEXTURE_MAP.get(key, ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		return ResourceLoader.load(path) as Texture2D
	return null


static func get_branch_texture(branch_key: StringName) -> Texture2D:
	var path: String = str(BRANCH_TEXTURE_MAP.get(branch_key, ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		return ResourceLoader.load(path) as Texture2D
	return null
