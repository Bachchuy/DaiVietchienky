class_name CodexEntryDef
extends Resource
## Historical codex dossier entry separating historical claims from abstractions (GDD v4.0 §8.1).

@export_group("Identity")
@export var entry_id: StringName = &""
@export var title: String = ""
@export var historical_era: String = "Tran_Nguyen"
@export var year_label: String = ""
@export_enum("A", "B", "C", "D") var evidence_grade: String = "A"
@export_enum("historical_claim", "abstraction", "fixture", "what_if") var modeling_type: String = "historical_claim"

@export_group("Content")
@export_multiline var summary: String = ""
@export_multiline var gameplay_note: String = ""
@export var source_refs: PackedStringArray = PackedStringArray()
@export var portrait: Texture2D = null
