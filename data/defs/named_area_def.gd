class_name NamedAreaDef
extends Resource
## Named region of hex cells (odd-r) referenced by victory/defeat or scenario events.

@export var area_id: StringName = &""
@export var display_name: String = ""
@export var cells_odd_r: Array[Vector2i] = []
