class_name StageConditionDef
extends Resource
## Declarative victory, defeat, or star rating condition entry inside StageDef.

@export var condition_type: StringName = &""
@export var target_id: StringName = &""
@export var threshold: int = 0
@export var description: String = ""
