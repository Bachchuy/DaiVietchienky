class_name DialogueLineDef
extends Resource
## Narrative dialogue line triggered in briefing or battle events.

@export var dialogue_id: StringName = &""
@export var speaker_general_id: int = 0
@export var speaker_name: String = ""
@export_multiline var text: String = ""
