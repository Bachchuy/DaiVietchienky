class_name StageFactionDef
extends Resource
## Faction configuration and AI archetype link inside a StageDef (GDD v4.0 §12.2).

@export var faction_id: int = 1
@export var display_name: String = ""
@export var is_player: bool = false
@export var ai_archetype_id: StringName = &""
@export var start_coin: int = 0
@export var start_food: int = 0
@export var start_tech: int = 0
@export var start_mana: int = 0
