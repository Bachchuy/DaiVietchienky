class_name TerrainOverrideDef
extends Resource
## Explicit terrain type override for a single hex cell (odd-r).

@export var hex_odd_r: Vector2i = Vector2i.ZERO
@export_range(0, 8) var terrain_type: int = 0
