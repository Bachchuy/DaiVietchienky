class_name Portraits
extends Resource
## Presentation bindings keyed by logical IDs. Local media is optional.

@export var generals: Dictionary[int, String] = {}
@export var codex: Dictionary[StringName, String] = {}

static var _default_catalog: Portraits


static func defaults() -> Portraits:
	if _default_catalog == null:
		_default_catalog = load("res://game/visuals/portraits.tres") as Portraits
	return _default_catalog


func general(id: int) -> Texture2D:
	return _texture(generals.get(id, ""))


func entry(id: StringName) -> Texture2D:
	return _texture(codex.get(id, ""))


static func _texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path, "Texture2D"):
		return null
	return ResourceLoader.load(path, "Texture2D") as Texture2D
