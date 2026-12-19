class_name MapVisuals
extends Resource
## Shared read-only map art. Optional local paths keep the scene loadable without the dev pack.

@export var facilities: Dictionary[StringName, Dictionary] = {}
@export var props: Dictionary[StringName, Dictionary] = {}
@export var prop_base_offset_y: float = 30.0


static func defaults() -> MapVisuals:
	return load("res://game/battle/map/map_visuals.tres") as MapVisuals


func prop_path(kind: StringName, variant: int) -> String:
	var spec: Dictionary = props.get(kind, {})
	var files: Array = spec.get("files", [])
	return "" if files.is_empty() else str(files[posmod(variant, files.size())])


static func texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path, "Texture2D"):
		return null
	# The AtlasTexture descriptor can survive removal of its backing sheet.
	if path.get_extension() in ["tres", "res"]:
		for dependency: String in ResourceLoader.get_dependencies(path):
			if not ResourceLoader.exists(dependency.split("::")[-1]):
				return null
	return ResourceLoader.load(path, "Texture2D") as Texture2D
