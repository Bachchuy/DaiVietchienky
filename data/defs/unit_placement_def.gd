class_name UnitPlacementDef
extends Resource
## Initial unit spawn entry inside StageDef (odd-r map coords).

@export var unit_id: int = 101
@export var faction_id: int = 1
@export var troop_id: int = 40101
@export var general_id: int = 0
@export var hex_odd_r: Vector2i = Vector2i.ZERO
@export_range(1, 3) var num_stacks: int = 3
@export_range(1, 6) var initial_level: int = 1
@export_range(0, 3) var initial_morale: int = 2
@export_enum("Right:1", "Left:-1") var facing_dir: int = 1
@export var is_invisible: bool = false
