class_name AIArchetypeDef
extends Resource
## 5-axis AI tactical personality weights & behavior inertia (GDD v4.0 §6.2).

@export_group("Identity")
@export var archetype_id: StringName = &""
@export var display_name: String = ""

@export_group("Utility Multipliers")
@export var aggression_mult: float = 1.0
@export var capture_mult: float = 1.0
@export var march_mult: float = 1.0
@export var caution_mult: float = 1.0
@export var protect_leader_mult: float = 1.0
@export var inertia_bonus: float = 8.0
