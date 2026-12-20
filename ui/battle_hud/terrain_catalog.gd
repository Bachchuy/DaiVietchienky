class_name TerrainCatalog
extends Resource
## Shared HUD previews keyed by BattleMapState.TerrainType, independent of the map TileSet.

const CATALOG_PATH := "res://ui/battle_hud/terrain_catalog.tres"
const TERRAIN_NAMES: Dictionary = {
	BattleMapState.TerrainType.PLAINS: "Đồng bằng",
	BattleMapState.TerrainType.FOREST: "Rừng rậm",
	BattleMapState.TerrainType.HILLS: "Đồi núi",
	BattleMapState.TerrainType.SWAMP: "Đầm lầy",
	BattleMapState.TerrainType.SHALLOW_RIVER: "Sông nông",
	BattleMapState.TerrainType.DEEP_WATER: "Sông sâu",
	BattleMapState.TerrainType.FORT: "Thành lũy",
	BattleMapState.TerrainType.ROAD_PORT: "Đường / Bến",
	BattleMapState.TerrainType.STAKED_WATER: "Bãi cọc",
	BattleMapState.TerrainType.HIGH_MOUNTAIN: "Núi cao",
}
const TERRAIN_EFFECTS: Dictionary = {
	BattleMapState.TerrainType.PLAINS: "Địa hình quang đãng, thuận lợi cho kỵ binh xung kích.",
	BattleMapState.TerrainType.FOREST: "Giảm 20% sát thương nhận; quân Phục kích đánh không bị phản kích.",
	BattleMapState.TerrainType.HILLS: "Giảm 15% sát thương nhận; Cung/Nỏ trên đồi tăng +10% Công.",
	BattleMapState.TerrainType.SWAMP: "Nhận thêm +10% sát thương; Kỵ binh & Công thành giảm -15% Công.",
	BattleMapState.TerrainType.SHALLOW_RIVER: "Xuống nước hoặc lên bờ đều phải đứng sẵn sát mép và dừng di chuyển (-50% Công, -10% thủ khi trên sông).",
	BattleMapState.TerrainType.DEEP_WATER: "Vùng nước sâu cho Thủy quân; Bộ/Kỵ không đi thẳng vào từ bờ.",
	BattleMapState.TerrainType.FORT: "Giảm 25% sát thương nhận; cứ điểm phòng ngự vững chắc.",
	BattleMapState.TerrainType.ROAD_PORT: "Đường giao thông / bến bãi, hành quân cực nhanh (1 MP).",
	BattleMapState.TerrainType.STAKED_WATER: "Bãi cọc cản thuyền địch (tốn 4 MP, nhận thêm +15% sát thương).",
	BattleMapState.TerrainType.HIGH_MOUNTAIN: "Núi cao hiểm trở, chặn hoàn toàn mọi binh chủng.",
}

@export var previews: Dictionary[int, Texture2D] = {}

static var _default_catalog: TerrainCatalog


static func defaults() -> TerrainCatalog:
	if _default_catalog != null:
		return _default_catalog
	# Keep text and fog handling available if the HUD sheet is absent.
	if not ResourceLoader.exists(CATALOG_PATH):
		return null
	for dependency: String in ResourceLoader.get_dependencies(CATALOG_PATH):
		if not ResourceLoader.exists(dependency.split("::")[-1]):
			return null
	_default_catalog = load(CATALOG_PATH) as TerrainCatalog
	return _default_catalog


func preview(terrain_id: int) -> Texture2D:
	if terrain_id < 0:
		return null
	# Only unknown positive IDs used the plains preview in the original HUD.
	var key := terrain_id if TERRAIN_NAMES.has(terrain_id) else BattleMapState.TerrainType.PLAINS
	var texture := previews.get(key) as Texture2D
	if texture is AtlasTexture:
		var tile := texture as AtlasTexture
		if tile.atlas == null or not tile.region.has_area():
			return null
		if not Rect2(Vector2.ZERO, tile.atlas.get_size()).encloses(tile.region):
			return null
	return texture


static func get_terrain_tile_texture(terrain_id: int) -> Texture2D:
	if terrain_id < 0:
		return null
	var catalog := defaults()
	return catalog.preview(terrain_id) if catalog != null else null


static func get_terrain_details(terrain_id: int, landform_name: String = "", explored: bool = true) -> Dictionary:
	if not explored or terrain_id < 0:
		return {
			"explored": false, "title": "Vùng sương mù", "subtitle": "Chưa thám hiểm",
			"defense_text": "Chưa rõ địa hình", "defense_tone": "neutral",
			"move_text": "Cử quân trinh sát tới gần để mở tầm nhìn.",
			"effect_text": "Sương mù che phủ thông tin địa hình, công trình và quân địch.",
			"tile_icon": null,
		}
	var base_name: String = str(TERRAIN_NAMES.get(terrain_id, "Địa hình"))
	var title_txt: String = landform_name if not landform_name.is_empty() else base_name
	var land_red: int = BattleMapState.get_terrain_reduction_pct(terrain_id, TroopDef.Domain.LAND)
	var def_txt: String = "Trung tính (0%)"
	var def_tone: String = "neutral"
	if terrain_id == BattleMapState.TerrainType.HIGH_MOUNTAIN:
		def_txt = "Không thể vượt qua"
		def_tone = "hazard"
	elif land_red > 0:
		def_txt = "Giảm %d%% ST nhận" % land_red
		def_tone = "good"
	elif land_red < 0:
		def_txt = "Nhận thêm %d%% ST" % absi(land_red)
		def_tone = "hazard"

	var inf_cost: int = int(BattleMapState.INF_MOVE_COSTS.get(terrain_id, BattleMapState.IMPASSABLE))
	var cav_cost: int = int(BattleMapState.CAV_MOVE_COSTS.get(terrain_id, BattleMapState.IMPASSABLE))
	var move_parts: PackedStringArray = []
	if terrain_id == BattleMapState.TerrainType.HIGH_MOUNTAIN:
		move_parts.append("Không thể đi qua")
	elif terrain_id == BattleMapState.TerrainType.DEEP_WATER or terrain_id == BattleMapState.TerrainType.STAKED_WATER:
		move_parts.append("Thủy quân: 2 MP%s" % (" (địch 4)" if terrain_id == BattleMapState.TerrainType.STAKED_WATER else ""))
		move_parts.append("Thuyền chở: %d MP" % (3 if terrain_id == BattleMapState.TerrainType.DEEP_WATER else 4))
	else:
		if inf_cost != BattleMapState.IMPASSABLE:
			move_parts.append("Bộ/Cung: %d MP" % inf_cost)
		if cav_cost != BattleMapState.IMPASSABLE:
			move_parts.append("Kỵ/Pháo: %d MP" % cav_cost)
		if terrain_id == BattleMapState.TerrainType.SWAMP:
			move_parts.append("Thủy: 4 MP")
		elif terrain_id == BattleMapState.TerrainType.SHALLOW_RIVER:
			move_parts.append("Thủy: 2-3 MP")
		elif terrain_id == BattleMapState.TerrainType.ROAD_PORT:
			move_parts.append("Thủy: 2 MP")
	var move_txt: String = " · ".join(move_parts) if not move_parts.is_empty() else "Hạn chế di chuyển"
	return {
		"explored": true, "title": title_txt,
		"subtitle": base_name if title_txt != base_name else "Địa hình chiến thuật",
		"defense_text": def_txt, "defense_tone": def_tone,
		"move_text": move_txt, "effect_text": str(TERRAIN_EFFECTS.get(terrain_id, "")),
		"tile_icon": get_terrain_tile_texture(terrain_id),
	}
