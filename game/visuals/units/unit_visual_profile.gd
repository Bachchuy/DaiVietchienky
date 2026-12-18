class_name UnitVisualProfile
extends Resource
## Dev media is optional. An ExtResource here would make the whole catalog depend on it.

@export var troop_id: int
@export_file("*.tres") var frames_path: String
@export_file("*.tres", "*.wav") var attack_path: String
@export_file("*.tres", "*.wav") var move_path: String
@export var thumbnail: Texture2D

var sprite_frames: SpriteFrames
var attack_sound: AudioStream
var move_sound: AudioStream
var _loaded := false


func load_media() -> void:
	if _loaded:
		return
	_loaded = true
	sprite_frames = _load_optional(frames_path) as SpriteFrames
	attack_sound = _load_optional(attack_path) as AudioStream
	move_sound = _load_optional(move_path) as AudioStream
	if sprite_frames == null:
		push_warning("Troop %d missing SpriteFrames: %s" % [troop_id, frames_path])
	if attack_sound == null or move_sound == null:
		push_warning("Troop %d missing audio: %s" % [troop_id, attack_path if attack_sound == null else move_path])


static func _load_optional(path: String) -> Resource:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	# The local sheets and randomizer clips are direct dependencies of the .tres.
	if path.ends_with(".tres"):
		for dependency: String in ResourceLoader.get_dependencies(path):
			if not ResourceLoader.exists(dependency.split("::")[-1]):
				return null
	return ResourceLoader.load(path)
