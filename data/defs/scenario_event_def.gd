class_name ScenarioEventDef
extends Resource
## Scripted scenario trigger & actions executed by ScenarioEventManager (GDD v4.0 §8.3).

@export var event_id: StringName = &""
@export var trigger_round: int = 1
@export var trigger_phase: StringName = &"RoundStart"
@export var once: bool = true
@export_enum("AND", "OR") var condition_logic: String = "AND"
@export var conditions: Array[String] = []
@export var actions: Array[Dictionary] = []
