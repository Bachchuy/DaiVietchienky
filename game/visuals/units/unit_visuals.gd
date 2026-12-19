class_name UnitVisuals
extends Resource
## Shared presentation bindings. Unmigrated troops still use their existing TroopDef.

@export var profiles: Array[UnitVisualProfile] = []
@export var default_profile: UnitVisualProfile
@export_file("*.tres") var embark_frames_path: String
@export_file("*.tres") var common_animations_path: String

var _thumbnails: Dictionary[SpriteFrames, Texture2D] = {}
var _transport: SpriteFrames
var _common: AnimationLibrary
var _shared_loaded := false


static func defaults() -> UnitVisuals:
	return load("res://game/visuals/units/unit_visuals.tres") as UnitVisuals


func profile_for(troop: TroopDef) -> UnitVisualProfile:
	if troop != null:
		for profile: UnitVisualProfile in profiles:
			if profile != null and profile.troop_id == troop.troop_id:
				profile.load_media()
				return profile
	return null


func _load_shared() -> void:
	if _shared_loaded:
		return
	_shared_loaded = true
	_transport = UnitVisualProfile.load_optional(embark_frames_path) as SpriteFrames
	_common = UnitVisualProfile.load_optional(common_animations_path) as AnimationLibrary
	if _transport == null and not embark_frames_path.is_empty():
		push_warning("Missing transport SpriteFrames: %s" % embark_frames_path)
	if _common == null and not common_animations_path.is_empty():
		push_warning("Missing common AnimationLibrary: %s" % common_animations_path)


func common_animations() -> AnimationLibrary:
	_load_shared()
	return _common


func frames_for(troop: TroopDef, embarked: bool = false) -> SpriteFrames:
	if embarked and (troop == null or troop.domain != TroopDef.Domain.NAVAL):
		_load_shared()
		if _transport != null:
			return _transport
	var profile := profile_for(troop)
	if profile != null:
		return profile.sprite_frames
	if troop != null and troop.sprite_frames != null:
		return troop.sprite_frames
	if default_profile != null:
		default_profile.load_media()
		return default_profile.sprite_frames
	return null


func attack_for(troop: TroopDef) -> AudioStream:
	var profile := profile_for(troop)
	return profile.attack_sound if profile != null else troop.attack_sound


func move_for(troop: TroopDef) -> AudioStream:
	var profile := profile_for(troop)
	return profile.move_sound if profile != null else troop.move_sound


func thumbnail_for(troop: TroopDef) -> Texture2D:
	if troop == null:
		return null
	var profile := profile_for(troop)
	if profile != null and profile.thumbnail != null:
		return profile.thumbnail
	var frames := profile.sprite_frames if profile != null else troop.sprite_frames
	if frames == null:
		return null
	if not _thumbnails.has(frames):
		_thumbnails[frames] = _crop_thumbnail(frames)
	return _thumbnails[frames]


static func _crop_thumbnail(frames: SpriteFrames) -> Texture2D:
	var names := frames.get_animation_names()
	if names.is_empty():
		return null
	var anim := &"idle" if frames.has_animation(&"idle") else StringName(names[0])
	if frames.get_frame_count(anim) == 0:
		return null
	var texture := frames.get_frame_texture(anim, 0)
	var image := texture.get_image() if texture != null else null
	if image == null or image.is_empty():
		return texture
	var used := image.get_used_rect()
	if not used.has_area():
		return texture
	var tight := used.grow(4).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if texture is AtlasTexture:
		var source := texture as AtlasTexture
		var cropped := AtlasTexture.new()
		cropped.atlas = source.atlas
		cropped.region = Rect2(source.region.position + Vector2(tight.position), Vector2(tight.size))
		return cropped
	return ImageTexture.create_from_image(image.get_region(tight))
