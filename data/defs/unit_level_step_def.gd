class_name UnitLevelStepDef
extends Resource
## Single level step (Level 1..6) in UnitLevelTableDef (GDD v4.0 §4.2).

@export_range(1, 6) var level: int = 1
@export var add_attack: int = 0
@export var add_defense: int = 0
@export var add_hp: int = 0
@export var need_exp_standard: int = 0
@export var need_exp_heavy: int = 0
