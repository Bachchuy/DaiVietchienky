class_name MapPropLayer
extends Node2D
## EasyTech-style 2.5D terrain props using only clean Biome 1 & 2 olive/moss assets.
## Packs all sprites into a single 4px-padded Texture Atlas (with bottom alpha feathering)
## and renders large maps as Y-sorted chunked ArrayMesh MeshInstance2D batches (gl_compatibility safe).

const PH := "res://assets_placeholder/gc_rome/terrain/"
const SPRITE_LIMIT: int = 600
const CHUNK_SIZE: float = 3000.0
const ATLAS_W: int = 1024
const ATLAS_PAD: int = 4

const PROP_KINDS: Dictionary = {
	&"high_mountain": {"files": ["mountain_range_1.tres", "mountain_range_2.tres", "hill_high_1.tres", "mountain_peak_2.tres"], "scale": 1.00},
	&"mountain_range": {"files": ["mountain_range_1.tres", "mountain_range_2.tres", "hill_high_1.tres", "mountain_peak_2.tres"], "scale": 0.94},
	&"mountain": {"files": ["hill_high_2.tres", "mountain_cluster_2.tres", "hill_high_1.tres", "mountain_peak_2.tres"], "scale": 0.88},
	&"karst_range": {"files": ["mountain_range_2.tres", "mountain_cluster_2.tres", "hill_high_2.tres"], "scale": 0.96},
	&"karst_peak": {"files": ["mountain_cluster_2.tres", "hill_high_2.tres", "hill_bowl_green_1.tres", "hill_bowl_1.tres"], "scale": 0.90},
	&"escarpment": {"files": ["escarpment_1.tres", "hill_bowl_2.tres", "hill_bowl_green_1.tres"], "scale": 0.96},
	&"hill_bowl": {"files": ["hill_med_1.tres", "hill_med_2.tres", "hill_med_green_1.tres", "hill_med_green_2.tres", "hill_bowl_1.tres", "hill_bowl_green_1.tres"], "scale": 0.94},
	&"hill": {"files": ["hill_med_1.tres", "hill_med_2.tres", "hill_med_green_1.tres", "hill_med_green_2.tres"], "scale": 0.92},
	&"foothill": {"files": ["foothill_1.tres", "foothill_2.tres", "foothill_3.tres", "foothill_green_1.tres", "foothill_green_2.tres"], "scale": 0.90},
	&"forest_core": {"files": ["forest_1.tres", "forest_2.tres", "forest_canopy_1.tres", "forest_canopy_2.tres", "forest_tall_1.tres", "forest_tall_2.tres", "forest_belt_1.tres", "forest_belt_2.tres"], "scale": 1.00},
	&"forest_belt": {"files": ["forest_belt_1.tres", "forest_belt_2.tres", "forest_canopy_1.tres", "forest_canopy_2.tres"], "scale": 0.98},
	&"forest": {"files": ["forest_1.tres", "forest_2.tres", "forest_canopy_1.tres", "forest_canopy_2.tres", "forest_tall_1.tres", "forest_tall_2.tres", "grove_1.tres", "grove_green_1.tres"], "scale": 0.96},
	&"grove": {"files": ["grove_1.tres", "grove_green_1.tres", "grove_3.tres", "grove_4.tres", "grove_5.tres", "grove_6.tres"], "scale": 0.92},
	&"tuft": {"files": ["tuft_1.tres", "tuft_2.tres", "tuft_3.tres", "tuft_4.tres", "tree_single_1.tres", "tree_single_2.tres", "tree_single_3.tres"], "scale": 0.88},
	&"swamp": {"files": ["swamp_1.tres", "swamp_2.tres", "swamp_3.tres"], "scale": 0.94},
	&"reef": {"files": ["reef_1.tres", "reef_2.tres", "reef_3.tres", "reef_4.tres"], "scale": 0.92},
}

## Distance (px) below the hex centre where a prop's base line sits (128x148 hex).
@export var base_offset_y: float = 30.0

var _packed_atlas_tex: ImageTexture = null
var _packed_entries: Dictionary = {}   # path -> {pixel_rect: Rect2, uv_rect: Rect2, size: Vector2}
var _sprite_tex_cache: Dictionary = {} # path -> AtlasTexture
var _prop_count: int = 0
var _relief_prop_count: int = 0


func _init() -> void:
	y_sort_enabled = true


func get_prop_count() -> int:
	return _prop_count


func get_relief_prop_count() -> int:
	return _relief_prop_count


func clear_props() -> void:
	_prop_count = 0
	_relief_prop_count = 0
	for ch: Node in get_children():
		remove_child(ch)
		ch.queue_free()


static func _prepare_clean_sprite_image(src_atlas: AtlasTexture) -> Image:
	var img: Image = src_atlas.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var transparent := Color(0.0, 0.0, 0.0, 0.0)
	for y: int in range(h):
		img.set_pixel(0, y, transparent)
		if w > 1:
			img.set_pixel(w - 1, y, transparent)
	for x: int in range(w):
		img.set_pixel(x, 0, transparent)

	var fade_h: int = clampi(int(round(float(h) * 0.18)), 5, 22)
	var start_y: int = maxi(0, h - fade_h)
	for y: int in range(start_y, h):
		var t: float = clampf(float(h - y) / float(fade_h), 0.0, 1.0)
		var alpha_mul: float = t * t * (3.0 - 2.0 * t)
		for x: int in range(w):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.001:
				c.a *= alpha_mul
				img.set_pixel(x, y, c)
	return img


func _ensure_packed_atlas() -> void:
	if _packed_atlas_tex != null:
		return
	var unique_paths: Array[String] = []
	var seen: Dictionary = {}
	for kind_var: Variant in PROP_KINDS.keys():
		var info: Dictionary = PROP_KINDS[kind_var] as Dictionary
		for f_var: Variant in (info["files"] as Array):
			var p: String = PH + str(f_var)
			if not seen.has(p):
				seen[p] = true
				unique_paths.append(p)

	var images: Dictionary = {}
	var placements: Array[Dictionary] = []
	var cursor_x: int = 0
	var cursor_y: int = 0
	var row_h: int = 0

	for p: String in unique_paths:
		if not ResourceLoader.exists(p):
			continue
		var at: AtlasTexture = ResourceLoader.load(p) as AtlasTexture
		if at == null:
			continue
		var img: Image = _prepare_clean_sprite_image(at)
		if img == null:
			continue
		var w: int = img.get_width()
		var h: int = img.get_height()
		var slot_w: int = w + ATLAS_PAD * 2
		var slot_h: int = h + ATLAS_PAD * 2
		if cursor_x + slot_w > ATLAS_W and cursor_x > 0:
			cursor_x = 0
			cursor_y += row_h
			row_h = 0
		images[p] = img
		placements.append({"path": p, "x": cursor_x + ATLAS_PAD, "y": cursor_y + ATLAS_PAD, "w": w, "h": h})
		cursor_x += slot_w
		row_h = maxi(row_h, slot_h)

	var atlas_h: int = maxi(16, cursor_y + row_h)
	var atlas_img := Image.create(ATLAS_W, atlas_h, false, Image.FORMAT_RGBA8)
	for pl: Dictionary in placements:
		var p: String = str(pl["path"])
		var dx: int = int(pl["x"])
		var dy: int = int(pl["y"])
		var w: int = int(pl["w"])
		var h: int = int(pl["h"])
		atlas_img.blit_rect(images[p] as Image, Rect2i(0, 0, w, h), Vector2i(dx, dy))
		_packed_entries[p] = {
			"pixel_rect": Rect2(dx, dy, w, h),
			"uv_rect": Rect2(float(dx) / float(ATLAS_W), float(dy) / float(atlas_h), float(w) / float(ATLAS_W), float(h) / float(atlas_h)),
			"size": Vector2(w, h),
		}
	_packed_atlas_tex = ImageTexture.create_from_image(atlas_img)


func _resolve_path(kind: StringName, variant: int) -> String:
	var info: Dictionary = PROP_KINDS.get(kind, {}) as Dictionary
	if info.is_empty():
		return ""
	var files: Array = info["files"] as Array
	return PH + str(files[posmod(variant, files.size())])


func _get_sprite_sub_tex(path: String) -> AtlasTexture:
	if _sprite_tex_cache.has(path):
		return _sprite_tex_cache[path] as AtlasTexture
	if not _packed_entries.has(path):
		return null
	var sub := AtlasTexture.new()
	sub.atlas = _packed_atlas_tex
	sub.region = (_packed_entries[path] as Dictionary)["pixel_rect"] as Rect2
	_sprite_tex_cache[path] = sub
	return sub


static func _sort_entries(a: Dictionary, b: Dictionary) -> bool:
	var ya: float = (a["pos"] as Vector2).y + float(a.get("layer", 1)) * 2.0
	var yb: float = (b["pos"] as Vector2).y + float(b.get("layer", 1)) * 2.0
	if not is_equal_approx(ya, yb):
		return ya < yb
	return (a["pos"] as Vector2).x < (b["pos"] as Vector2).x


func rebuild(entries: Array[Dictionary]) -> void:
	clear_props()
	_ensure_packed_atlas()
	var sorted: Array[Dictionary] = entries.duplicate()
	sorted.sort_custom(_sort_entries)
	for e: Dictionary in sorted:
		if e.get("category", &"") == &"relief":
			_relief_prop_count += 1
	if sorted.size() <= SPRITE_LIMIT:
		_build_sprites(sorted)
	else:
		_build_chunked_meshes(sorted)


func _build_sprites(entries: Array[Dictionary]) -> void:
	for e: Dictionary in entries:
		var kind: StringName = e["kind"] as StringName
		var path: String = _resolve_path(kind, int(e.get("variant", 0)))
		var sub: AtlasTexture = _get_sprite_sub_tex(path)
		if sub == null:
			continue
		var base_sc: float = float((PROP_KINDS[kind] as Dictionary)["scale"])
		var sc: float = base_sc * float(e.get("scale", 1.0))
		var base_pos: Vector2 = e["pos"] as Vector2
		var sp := Sprite2D.new()
		sp.texture = sub
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		sp.centered = true
		sp.flip_h = bool(e.get("flip_h", false))
		sp.scale = Vector2(sc, sc)
		sp.z_index = int(e.get("layer", 1))
		sp.modulate = e.get("tint", Color.WHITE) as Color
		sp.offset = Vector2(0.0, -sub.region.size.y * 0.5)
		sp.position = base_pos + Vector2(0.0, base_offset_y)
		add_child(sp)
		_prop_count += 1


func _build_chunked_meshes(entries: Array[Dictionary]) -> void:
	var chunks: Dictionary = {}
	var chunk_order: Array[String] = []
	for e: Dictionary in entries:
		var kind: StringName = e["kind"] as StringName
		var path: String = _resolve_path(kind, int(e.get("variant", 0)))
		if not _packed_entries.has(path):
			continue
		var pos: Vector2 = e["pos"] as Vector2
		var cx: int = int(floor(pos.x / CHUNK_SIZE))
		var cy: int = int(floor(pos.y / CHUNK_SIZE))
		var ckey: String = "%d_%d" % [cx, cy]
		if not chunks.has(ckey):
			chunks[ckey] = []
			chunk_order.append(ckey)
		(chunks[ckey] as Array).append({"entry": e, "path": path})

	for ckey: String in chunk_order:
		var items: Array = chunks[ckey] as Array
		var verts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var indices := PackedInt32Array()
		verts.resize(items.size() * 4)
		uvs.resize(items.size() * 4)
		cols.resize(items.size() * 4)
		indices.resize(items.size() * 6)

		for i: int in range(items.size()):
			var item: Dictionary = items[i] as Dictionary
			var e: Dictionary = item["entry"] as Dictionary
			var info: Dictionary = _packed_entries[str(item["path"])] as Dictionary
			var kind: StringName = e["kind"] as StringName
			var base_sc: float = float((PROP_KINDS[kind] as Dictionary)["scale"])
			var sc: float = base_sc * float(e.get("scale", 1.0))
			var sz: Vector2 = (info["size"] as Vector2) * sc
			var p: Vector2 = e["pos"] as Vector2
			var bottom_y: float = p.y + base_offset_y
			var top_y: float = bottom_y - sz.y
			var hw: float = sz.x * 0.5
			var uv_r: Rect2 = info["uv_rect"] as Rect2
			var u0: float = uv_r.position.x
			var u1: float = uv_r.end.x
			if bool(e.get("flip_h", false)):
				var tmp: float = u0; u0 = u1; u1 = tmp
			var v0: float = uv_r.position.y
			var v1: float = uv_r.end.y
			var tint: Color = e.get("tint", Color.WHITE) as Color

			var vb: int = i * 4
			verts[vb] = Vector2(p.x - hw, top_y)
			verts[vb + 1] = Vector2(p.x + hw, top_y)
			verts[vb + 2] = Vector2(p.x + hw, bottom_y)
			verts[vb + 3] = Vector2(p.x - hw, bottom_y)
			uvs[vb] = Vector2(u0, v0)
			uvs[vb + 1] = Vector2(u1, v0)
			uvs[vb + 2] = Vector2(u1, v1)
			uvs[vb + 3] = Vector2(u0, v1)
			cols[vb] = tint; cols[vb + 1] = tint; cols[vb + 2] = tint; cols[vb + 3] = tint

			var ib: int = i * 6
			indices[ib] = vb; indices[ib + 1] = vb + 1; indices[ib + 2] = vb + 2
			indices[ib + 3] = vb; indices[ib + 4] = vb + 2; indices[ib + 5] = vb + 3

		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance2D.new()
		mi.mesh = mesh
		mi.texture = _packed_atlas_tex
		mi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		mi.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		add_child(mi)
		_prop_count += items.size()
