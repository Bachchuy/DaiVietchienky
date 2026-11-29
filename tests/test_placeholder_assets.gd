extends GdTestCase
## Verification tests for P0-T2 converted GC Rome placeholder Godot resources.

const PLACEHOLDER_ROOT := "res://assets_placeholder/gc_rome"

const UNIT_SLUGS: PackedStringArray = [
	"infantry_spearman",
	"infantry_swordsman",
	"infantry_heavy",
	"archer_bow",
	"archer_crossbow",
	"cavalry_light",
	"cavalry_heavy",
	"cavalry_archer",
	"cavalry_elephant",
	"navy_light_boat",
	"navy_galley",
	"navy_heavy_ship",
	"siege_ballista",
	"siege_catapult",
]

const REQUIRED_ANIMS: PackedStringArray = ["idle", "move", "attack", "hurt", "die"]


func test_no_raw_binary_or_xml_and_snake_case_only() -> void:
	assert_true(DirAccess.dir_exists_absolute(PLACEHOLDER_ROOT), "Missing placeholder root")
	var file_count: int = 0
	var queue: Array[String] = [PLACEHOLDER_ROOT]
	var regex := RegEx.new()
	regex.compile("^[a-z0-9_.-]+$")

	while not queue.is_empty():
		var dir_path: String = queue.pop_front()
		var dir := DirAccess.open(dir_path)
		assert_not_null(dir, "Cannot open dir: %s" % dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var entry: String = dir.get_next()
		while not entry.is_empty():
			if entry == "." or entry == "..":
				entry = dir.get_next()
				continue
			assert_true(regex.search(entry) != null, "Non-snake_case entry: %s/%s" % [dir_path, entry])
			var full_path: String = dir_path + "/" + entry
			if dir.current_is_dir():
				queue.append(full_path)
			else:
				file_count += 1
				var lower: String = entry.to_lower()
				assert_false(lower.ends_with(".bin"), "Forbidden .bin in placeholders: %s" % full_path)
				assert_false(lower.ends_with(".xml"), "Forbidden .xml in placeholders: %s" % full_path)
				assert_false(lower.ends_with(".json"), "Forbidden .json in placeholders: %s" % full_path)
			entry = dir.get_next()
		dir.list_dir_end()

	assert_ge(float(file_count), 100.0, "Expected converted placeholder files in assets_placeholder/gc_rome")


func test_unit_sprite_frames_and_animation_library() -> void:
	for slug: String in UNIT_SLUGS:
		var path: String = "%s/units/%s_frames.tres" % [PLACEHOLDER_ROOT, slug]
		var sf: SpriteFrames = ResourceLoader.load(path) as SpriteFrames
		assert_not_null(sf, "Failed to load SpriteFrames: %s" % path)
		if sf == null:
			continue
		for anim_name: String in REQUIRED_ANIMS:
			var sn := StringName(anim_name)
			assert_true(sf.has_animation(sn), "%s missing animation '%s'" % [slug, anim_name])
			var fc: int = sf.get_frame_count(sn)
			assert_ge(float(fc), 1.0, "%s.%s must have >= 1 frame" % [slug, anim_name])
			if fc > 0:
				var tex: Texture2D = sf.get_frame_texture(sn, 0)
				assert_true(tex is AtlasTexture, "%s.%s frame 0 must be AtlasTexture" % [slug, anim_name])
				if tex is AtlasTexture:
					var at := tex as AtlasTexture
					assert_not_null(at.atlas, "%s.%s frame 0 atlas null" % [slug, anim_name])
					assert_gt(at.region.size.x, 0.0, "%s.%s region width" % [slug, anim_name])
					assert_gt(at.region.size.y, 0.0, "%s.%s region height" % [slug, anim_name])

	var lib_path: String = "%s/units/unit_common_anims.tres" % PLACEHOLDER_ROOT
	var lib: AnimationLibrary = ResourceLoader.load(lib_path) as AnimationLibrary
	assert_not_null(lib, "Failed to load AnimationLibrary: %s" % lib_path)
	if lib != null:
		for anim_key: StringName in [&"attack_lunge", &"hurt_flash", &"die_fade"]:
			assert_true(lib.has_animation(anim_key), "Missing common animation: %s" % str(anim_key))


func test_terrain_facilities_and_portraits_load() -> void:
	var atlas_paths: PackedStringArray = [
		"%s/terrain/hill_high_1.tres" % PLACEHOLDER_ROOT,
		"%s/terrain/forest_1.tres" % PLACEHOLDER_ROOT,
		"%s/terrain/swamp_1.tres" % PLACEHOLDER_ROOT,
		"%s/terrain/reef_1.tres" % PLACEHOLDER_ROOT,
		"%s/facilities/city_tier_1.tres" % PLACEHOLDER_ROOT,
		"%s/facilities/fort_tier_1.tres" % PLACEHOLDER_ROOT,
		"%s/facilities/dock_ship_1.tres" % PLACEHOLDER_ROOT,
		"%s/facilities/camp_east_asian.tres" % PLACEHOLDER_ROOT,
		"%s/facilities/camp_nomad.tres" % PLACEHOLDER_ROOT,
	]
	for p: String in atlas_paths:
		var at: AtlasTexture = ResourceLoader.load(p) as AtlasTexture
		assert_not_null(at, "Missing AtlasTexture: %s" % p)
		if at != null:
			assert_not_null(at.atlas, "Null underlying atlas: %s" % p)
			assert_gt(at.region.size.x, 0.0, "Atlas region w: %s" % p)
			assert_gt(at.region.size.y, 0.0, "Atlas region h: %s" % p)

	var fog: Texture2D = ResourceLoader.load("%s/terrain/fog_overlay.webp" % PLACEHOLDER_ROOT) as Texture2D
	assert_not_null(fog, "Missing fog_overlay.webp")
	if fog != null:
		assert_gt(float(fog.get_width()), 0.0)

	for idx: int in range(1, 13):
		var port_path: String = "%s/portraits/portrait_%02d.webp" % [PLACEHOLDER_ROOT, idx]
		var port: Texture2D = ResourceLoader.load(port_path) as Texture2D
		assert_not_null(port, "Missing portrait: %s" % port_path)
		if port != null:
			assert_gt(float(port.get_width()), 0.0, "Portrait width: %s" % port_path)


func test_ui_nine_slice_and_icons_load() -> void:
	var boxes: PackedStringArray = ["panel_modal", "panel_hud", "panel_unit_info", "button_primary", "button_action"]
	for name_stem: String in boxes:
		var p: String = "%s/ui/%s.tres" % [PLACEHOLDER_ROOT, name_stem]
		var sb: StyleBoxTexture = ResourceLoader.load(p) as StyleBoxTexture
		assert_not_null(sb, "Missing StyleBoxTexture: %s" % p)
		if sb != null:
			assert_true(sb.texture is AtlasTexture, "%s texture must be AtlasTexture" % name_stem)
			assert_gt(sb.texture_margin_left, 0.0, "%s left 9-slice margin" % name_stem)
			assert_gt(sb.texture_margin_right, 0.0, "%s right 9-slice margin" % name_stem)

	for icon_path: String in [
		"%s/ui/skill_01.tres" % PLACEHOLDER_ROOT,
		"%s/ui/tactic_01.tres" % PLACEHOLDER_ROOT,
		"%s/ui/status_01.tres" % PLACEHOLDER_ROOT,
	]:
		var icon: AtlasTexture = ResourceLoader.load(icon_path) as AtlasTexture
		assert_not_null(icon, "Missing UI icon: %s" % icon_path)
		if icon != null:
			assert_gt(icon.region.size.x, 0.0, "Icon width: %s" % icon_path)


func test_audio_and_randomizers_load() -> void:
	for audio_path: String in [
		"%s/audio/bgm_battle.mp3" % PLACEHOLDER_ROOT,
		"%s/audio/sfx_ui_click.wav" % PLACEHOLDER_ROOT,
		"%s/audio/sfx_horn.wav" % PLACEHOLDER_ROOT,
		"%s/audio/sfx_ship_hit.wav" % PLACEHOLDER_ROOT,
	]:
		var stream: AudioStream = ResourceLoader.load(audio_path) as AudioStream
		assert_not_null(stream, "Missing AudioStream: %s" % audio_path)

	for rand_name: String in ["sfx_melee_sword_rand", "sfx_melee_spear_rand", "sfx_ranged_bow_rand"]:
		var rand_path: String = "%s/audio/%s.tres" % [PLACEHOLDER_ROOT, rand_name]
		var rand_stream: AudioStreamRandomizer = ResourceLoader.load(rand_path) as AudioStreamRandomizer
		assert_not_null(rand_stream, "Missing AudioStreamRandomizer: %s" % rand_path)
		if rand_stream != null:
			assert_eq(rand_stream.streams_count, 3, "%s streams_count" % rand_name)


func test_assets_md_declares_dev_placeholder() -> void:
	var text: String = FileAccess.get_file_as_string("res://ASSETS.md")
	assert_true(text.contains("DEV_PLACEHOLDER"), "ASSETS.md must declare DEV_PLACEHOLDER")
	assert_true(text.contains("res://assets_placeholder/gc_rome/"), "ASSETS.md must list res://assets_placeholder/gc_rome/")
