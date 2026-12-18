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
			if sb.texture is AtlasTexture:
				var at := sb.texture as AtlasTexture
				assert_lt(2.0 * sb.texture_margin_left, at.region.size.x, "%s horizontal 9-slice margin fits width" % name_stem)
				assert_lt(2.0 * sb.texture_margin_top, at.region.size.y, "%s vertical 9-slice margin fits height" % name_stem)

	for icon_path: String in [
		"%s/ui/skill_01.tres" % PLACEHOLDER_ROOT,
		"%s/ui/tactic_01.tres" % PLACEHOLDER_ROOT,
		"%s/ui/status_01.tres" % PLACEHOLDER_ROOT,
	]:
		var icon: AtlasTexture = ResourceLoader.load(icon_path) as AtlasTexture
		assert_not_null(icon, "Missing UI icon: %s" % icon_path)
		if icon != null:
			assert_gt(icon.region.size.x, 0.0, "Icon width: %s" % icon_path)


func test_facility_transparency_and_unit_z_order() -> void:
	var facility_names: PackedStringArray = [
		"city_tier_1", "city_tier_2", "city_tier_3", "city_tier_4", "city_landmark",
		"camp_east_asian", "camp_nomad",
		"fort_tier_1", "fort_tier_2", "fort_tier_3", "dock_ship_1",
		"facility_farm", "facility_market", "facility_mine", "facility_academy",
	]
	for fname: String in facility_names:
		var p: String = "%s/facilities/%s.tres" % [PLACEHOLDER_ROOT, fname]
		var at: AtlasTexture = ResourceLoader.load(p) as AtlasTexture
		assert_not_null(at, "Missing facility AtlasTexture: %s" % p)
		if at == null or at.atlas == null:
			continue
		var img: Image = at.atlas.get_image()
		assert_not_null(img, "Cannot read atlas image for %s" % p)
		if img == null:
			continue
		var rx: int = int(at.region.position.x)
		var ry: int = int(at.region.position.y)
		var rw: int = int(at.region.size.x)
		var rh: int = int(at.region.size.y)
		assert_gt(float(rw), 0.0, "%s width" % fname)
		assert_gt(float(rh), 0.0, "%s height" % fname)
		for corner: Vector2i in [
			Vector2i(rx, ry),
			Vector2i(rx + rw - 1, ry),
			Vector2i(rx, ry + rh - 1),
			Vector2i(rx + rw - 1, ry + rh - 1),
		]:
			assert_lt(img.get_pixelv(corner).a, 0.05, "%s corner %s must be transparent" % [fname, str(corner)])

	var landmark := ResourceLoader.load("%s/facilities/city_landmark.tres" % PLACEHOLDER_ROOT) as AtlasTexture
	var farm := ResourceLoader.load("%s/facilities/facility_farm.tres" % PLACEHOLDER_ROOT) as AtlasTexture
	if landmark != null and farm != null:
		assert_ne(landmark.region, farm.region, "city_landmark must not alias facility_farm")

	var elephant_sf := ResourceLoader.load("%s/units/cavalry_elephant_frames.tres" % PLACEHOLDER_ROOT) as SpriteFrames
	assert_not_null(elephant_sf, "Missing cavalry_elephant_frames.tres")
	if elephant_sf != null and elephant_sf.has_animation(&"idle"):
		var frame_tex := elephant_sf.get_frame_texture(&"idle", 0) as AtlasTexture
		assert_not_null(frame_tex, "cavalry_elephant idle frame 0 must be AtlasTexture")
		if frame_tex != null and frame_tex.atlas != null:
			var eimg: Image = frame_tex.atlas.get_image()
			assert_not_null(eimg, "Cannot read elephant sheet image")
			if eimg != null:
				var ex0: int = int(frame_tex.region.position.x)
				var ey0: int = int(frame_tex.region.position.y)
				var ew: int = int(frame_tex.region.size.x)
				var eh: int = int(frame_tex.region.size.y)
				var warm_armor_pixels: int = 0
				for py: int in range(ey0, ey0 + eh, 2):
					for px: int in range(ex0, ex0 + ew, 2):
						var col: Color = eimg.get_pixel(px, py)
						if col.a > 0.5 and col.r > 0.55 and (col.r - col.b) > 0.25:
							warm_armor_pixels += 1
				assert_ge(float(warm_armor_pixels), 150.0, "Elephant gold/red armor must draw in front of skin")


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


func test_spearman_40101_pack_matches_baseline() -> void:
	var reg := ResourceLoader.load("res://data/registry.tres") as DataRegistry
	var scene := ResourceLoader.load("res://game/battle/units/unit_view.tscn") as PackedScene
	assert_not_null(reg, "40101 registry")
	assert_not_null(scene, "40101 scene")
	if reg == null or scene == null:
		return
	var troop := reg.get_troop(40101)
	assert_not_null(troop, "40101 missing")
	if troop == null:
		return
	var visuals := UnitVisuals.defaults()
	var profile := visuals.profile_for(troop)
	assert_not_null(profile, "40101 profile")
	if profile == null:
		return
	assert_eq(visuals.profiles.size(), 1, "Only 40101 is migrated")
	assert_eq(visuals.default_profile, profile)
	assert_eq(profile.troop_id, 40101)
	var frames := visuals.frames_for(troop)
	var attack := visuals.attack_for(troop)
	var movement := visuals.move_for(troop)
	_assert_binding(frames, "units/infantry_spearman_frames.tres", "uid://cppt12ewunx3t")
	_assert_binding(attack, "audio/sfx_melee_spear_rand.tres", "uid://caghr803slb6u")
	_assert_binding(movement, "audio/sfx_infantry_move.wav", "uid://d0mj85s28f8fh")
	if frames == null:
		return
	var icon := visuals.thumbnail_for(troop) as AtlasTexture
	assert_not_null(icon, "40101 HUD")
	if icon != null:
		assert_eq(icon.region, Rect2(164, 49, 76, 149), "40101 inspector and recruit crop")
		_assert_binding(icon.atlas, "units/infantry_spearman_sheet.webp", "uid://djt0ucy3m4vew")
	var unit := BattleUnit.new()
	unit.setup(103, 1, troop, Vector2i.ZERO, 3, null, reg.unit_level_table)
	var view := track_node(scene.instantiate()) as UnitView
	view.sync_from_unit(unit)
	assert_eq(view.sprite.sprite_frames, frames, "40101 bound frames")
	assert_eq(view.sprite.animation, &"idle")
	assert_true(view.visual_pivot.visible and not view.strategic_token.visible)
	for clip: StringName in [&"idle", &"move", &"attack", &"hurt", &"die"]:
		assert_true(frames.has_animation(clip), "40101 missing %s" % clip)
		if not frames.has_animation(clip):
			continue
		var looping := clip == &"idle" or clip == &"move"
		assert_eq(frames.get_animation_loop_mode(clip), SpriteFrames.LOOP_LINEAR if looping else SpriteFrames.LOOP_NONE)
		assert_eq(frames.get_animation_speed(clip), 10.0 if looping else 12.0)
		assert_eq(frames.get_frame_count(clip), 8, "40101 %s" % clip)
		for index: int in range(frames.get_frame_count(clip)):
			var frame := frames.get_frame_texture(clip, index) as AtlasTexture
			assert_not_null(frame, "40101 %s frame %d" % [clip, index])
			if frame != null:
				assert_eq(frames.get_frame_duration(clip, index), 1.0)
				_assert_binding(frame.atlas, "units/infantry_spearman_sheet.webp", "uid://djt0ucy3m4vew")


func _assert_binding(resource: Resource, relative_path: String, uid: String) -> void:
	assert_not_null(resource, "40101 missing %s" % relative_path)
	if resource != null:
		assert_eq(resource.resource_path, PLACEHOLDER_ROOT.path_join(relative_path), "40101 path")
		assert_eq(ResourceLoader.get_resource_uid(resource.resource_path), ResourceUID.text_to_id(uid), "40101 UID")


func test_composed_asset_paths_resolve_with_exact_case() -> void:
	var props := MapPropLayer.new()
	for kind: StringName in MapPropLayer.PROP_KINDS:
		var files: Array = MapPropLayer.PROP_KINDS[kind]["files"]
		for index: int in range(files.size()):
			var path := props._resolve_path(kind, index)
			assert_true(AssetIpAuditor._exists_case_sensitive(path), "Missing prop %s" % path)
	props.free()
	for spec: Dictionary in BattleMapView.FACILITY_SPRITE_SPECS.values():
		assert_true(AssetIpAuditor._exists_case_sensitive(spec["path"]), "Missing facility %s" % spec["path"])
	for key: StringName in UiIcons.ALL_KEYS:
		var icon := UiIcons.get_icon(key)
		assert_true(icon != null and AssetIpAuditor._exists_case_sensitive(icon.resource_path), "Missing icon %s" % key)
