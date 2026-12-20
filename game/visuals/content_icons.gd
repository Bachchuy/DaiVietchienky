class_name ContentIcons
extends Resource
## Optional content art. Map sprites and HUD button icons keep their own bindings.

@export var facilities: Dictionary[StringName, String] = {}
@export var tactics: Dictionary[int, String] = {}


static func defaults() -> ContentIcons:
	return load("res://game/visuals/content_icons.tres") as ContentIcons


func facility(facility_type: StringName) -> Texture2D:
	return _icon(facilities.get(facility_type, ""))


func tactic(tactic_id: int) -> Texture2D:
	return _icon(tactics.get(tactic_id, ""))


static func _icon(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path, "Texture2D"):
		return null
	# A legacy AtlasTexture can exist without its sheet.
	if path.ends_with(".tres"):
		for dependency: String in ResourceLoader.get_dependencies(path):
			if not ResourceLoader.exists(dependency.split("::")[-1]):
				return null
	return ResourceLoader.load(path, "Texture2D") as Texture2D
