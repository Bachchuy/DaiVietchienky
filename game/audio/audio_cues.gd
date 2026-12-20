class_name AudioCues
extends Resource
## Read-only event bindings. Missing dev audio must not prevent the UI or battle from loading.

@export_group("Battle")
@export_file("*.mp3", "*.ogg", "*.wav", "*.tres") var battle_music: String
@export var battle_sfx: Dictionary[StringName, String] = {}
@export var tactic_sounds: Dictionary[int, String] = {}

@export_group("UI")
@export var ui_sfx: Dictionary[StringName, String] = {}


func battle_stream(event_key: StringName) -> AudioStream:
	# Preserve the legacy sword fallback for unrecognized events.
	return load_stream(battle_sfx.get(event_key, battle_sfx.get(&"attack_sword", "")))


func ui_stream(event_key: StringName) -> AudioStream:
	return load_stream(ui_sfx.get(event_key, ""))


static func load_stream(path: String) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path, "AudioStream"):
		return null
	# Randomizer resources may still exist when one of their local clips is missing.
	if path.get_extension() in ["tres", "res"]:
		for dependency: String in ResourceLoader.get_dependencies(path):
			if not ResourceLoader.exists(dependency.split("::")[-1]):
				return null
	return ResourceLoader.load(path, "AudioStream") as AudioStream
