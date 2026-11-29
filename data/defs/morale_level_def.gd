class_name MoraleLevelDef
extends Resource
## Single row in the 4-tier MoraleTableDef (CHAOS=0..HIGH=3, GDD v4.0 §3.7).

@export var level_code: int = 2
@export var code: StringName = &"NORMAL"
@export var display_name: String = ""
@export var attack_rate: int = 100
@export var morale_def_pct: int = 0
@export var morale_crit_mod: int = 0
@export var mp_mod: int = 0
@export var locks_all_actions: bool = false
