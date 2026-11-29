extends SceneTree
## Generates native Godot .tres resources (AtlasTexture, StyleBoxTexture,
## SpriteFrames, AnimationLibrary, AudioStreamRandomizer) from the temporary
## manifest created by tools/import_rome_placeholders.py.

const MANIFEST_PATH := "res://tools/_build_placeholder_manifest.json"

var _tex_cache: Dictionary = {}


func _initialize() -> void:
	var err_code: int = _run()
	quit(err_code)


func _run() -> int:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("Missing manifest: %s" % MANIFEST_PATH)
		return 1

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not (parsed is Dictionary):
		push_error("Invalid JSON manifest: %s" % MANIFEST_PATH)
		return 1

	var manifest: Dictionary = parsed as Dictionary
	if not _build_atlases(manifest.get("atlases", [])):
		return 1
	if not _build_styleboxes(manifest.get("styleboxes", [])):
		return 1
	if not _build_units(manifest.get("units", {})):
		return 1
	if not _build_common_anims(str(manifest.get("common_anims_out", ""))):
		return 1
	if not _build_randomizers(manifest.get("randomizers", [])):
		return 1

	print("BUILD_PLACEHOLDER_TRES_OK")
	return 0


func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = ResourceLoader.load(path) as Texture2D
	if tex != null:
		_tex_cache[path] = tex
	return tex


func _save_res(res: Resource, out_path: String) -> bool:
	var err: Error = ResourceSaver.save(res, out_path)
	if err != OK:
		push_error("Failed to save %s (err=%d)" % [out_path, err])
		return false
	return true


func _build_atlases(items: Array) -> bool:
	for raw: Variant in items:
		var item: Dictionary = raw as Dictionary
		var tex: Texture2D = _load_tex(str(item["atlas"]))
		if tex == null:
			push_error("Cannot load atlas texture: %s" % str(item["atlas"]))
			return false
		var r: Array = item["rect"]
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		if not _save_res(at, str(item["out"])):
			return false
	return true


func _build_styleboxes(items: Array) -> bool:
	for raw: Variant in items:
		var item: Dictionary = raw as Dictionary
		var tex: Texture2D = _load_tex(str(item["atlas"]))
		if tex == null:
			push_error("Cannot load stylebox atlas: %s" % str(item["atlas"]))
			return false
		var r: Array = item["rect"]
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))

		var m: float = float(item["margin"])
		var sb := StyleBoxTexture.new()
		sb.texture = at
		sb.texture_margin_left = m
		sb.texture_margin_top = m
		sb.texture_margin_right = m
		sb.texture_margin_bottom = m
		sb.content_margin_left = m * 0.6
		sb.content_margin_top = m * 0.6
		sb.content_margin_right = m * 0.6
		sb.content_margin_bottom = m * 0.6
		if not _save_res(sb, str(item["out"])):
			return false
	return true


func _build_units(units: Dictionary) -> bool:
	for slug: String in units.keys():
		var udata: Dictionary = units[slug] as Dictionary
		var sheet_path: String = str(udata["sheet"])
		var sheet_tex: Texture2D = _load_tex(sheet_path)
		if sheet_tex == null:
			push_error("Cannot load unit sheet: %s" % sheet_path)
			return false

		var sf := SpriteFrames.new()
		if sf.has_animation(&"default"):
			sf.remove_animation(&"default")

		var anims: Dictionary = udata["anims"] as Dictionary
		for anim_name: String in anims.keys():
			var adata: Dictionary = anims[anim_name] as Dictionary
			var sn := StringName(anim_name)
			sf.add_animation(sn)
			sf.set_animation_loop(sn, bool(adata["loop"]))
			sf.set_animation_speed(sn, float(adata["fps"]))
			for fr_raw: Variant in adata["frames"]:
				var fr: Dictionary = fr_raw as Dictionary
				var at := AtlasTexture.new()
				at.atlas = sheet_tex
				at.region = Rect2(float(fr["x"]), float(fr["y"]), float(fr["w"]), float(fr["h"]))
				sf.add_frame(sn, at)

		if not _save_res(sf, str(udata["frames_tres"])):
			return false
	return true


func _build_common_anims(out_path: String) -> bool:
	if out_path.is_empty():
		return false
	var lib := AnimationLibrary.new()

	var lunge := Animation.new()
	lunge.length = 0.25
	var tx_idx: int = lunge.add_track(Animation.TYPE_VALUE)
	lunge.track_set_path(tx_idx, ^".:position:x")
	lunge.track_insert_key(tx_idx, 0.0, 0.0)
	lunge.track_insert_key(tx_idx, 0.08, 14.0)
	lunge.track_insert_key(tx_idx, 0.25, 0.0)
	var ts_idx: int = lunge.add_track(Animation.TYPE_VALUE)
	lunge.track_set_path(ts_idx, ^".:scale")
	lunge.track_insert_key(ts_idx, 0.0, Vector2.ONE)
	lunge.track_insert_key(ts_idx, 0.08, Vector2(1.12, 0.9))
	lunge.track_insert_key(ts_idx, 0.25, Vector2.ONE)
	lib.add_animation(&"attack_lunge", lunge)

	var hurt := Animation.new()
	hurt.length = 0.20
	var hm_idx: int = hurt.add_track(Animation.TYPE_VALUE)
	hurt.track_set_path(hm_idx, ^".:modulate")
	hurt.track_insert_key(hm_idx, 0.0, Color(2.0, 0.5, 0.5, 1.0))
	hurt.track_insert_key(hm_idx, 0.10, Color(1.0, 0.7, 0.7, 1.0))
	hurt.track_insert_key(hm_idx, 0.20, Color.WHITE)
	lib.add_animation(&"hurt_flash", hurt)

	var die := Animation.new()
	die.length = 0.45
	var da_idx: int = die.add_track(Animation.TYPE_VALUE)
	die.track_set_path(da_idx, ^".:modulate:a")
	die.track_insert_key(da_idx, 0.0, 1.0)
	die.track_insert_key(da_idx, 0.45, 0.0)
	var dy_idx: int = die.add_track(Animation.TYPE_VALUE)
	die.track_set_path(dy_idx, ^".:position:y")
	die.track_insert_key(dy_idx, 0.0, 0.0)
	die.track_insert_key(dy_idx, 0.45, 10.0)
	lib.add_animation(&"die_fade", die)

	return _save_res(lib, out_path)


func _build_randomizers(items: Array) -> bool:
	for raw: Variant in items:
		var item: Dictionary = raw as Dictionary
		var rand := AudioStreamRandomizer.new()
		rand.random_pitch = float(item.get("random_pitch", 1.05))
		for s_raw: Variant in item.get("streams", []):
			var s_path: String = str(s_raw)
			var stream: AudioStream = ResourceLoader.load(s_path) as AudioStream
			if stream == null:
				push_error("Cannot load audio stream: %s" % s_path)
				return false
			rand.add_stream(-1, stream, 1.0)
		if not _save_res(rand, str(item["out"])):
			return false
	return true
