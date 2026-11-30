class_name TacticDef
extends Resource
## Faction-wide tactical stratagem definition (ApplyTactic, GDD v4.0 §4.3).

@export_group("Identity")
@export var tactic_id: int = 0
@export var code: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""

@export_group("Effects & Cost")
@export var mana_cost: int = 1
@export var cooldown_rounds: int = 2
@export var target_scope: StringName = &"ally_all"
@export var morale_delta: int = 1
@export var atk_bonus_pct: int = 0
@export var def_bonus_pct: int = 0
@export var duration_turns: int = 1

@export_group("Visual & Audio")
@export var icon_texture: Texture2D = null
@export var cast_sound: AudioStream = null
