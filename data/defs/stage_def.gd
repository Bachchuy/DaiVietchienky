class_name StageDef
extends Resource
## Complete tactical stage configuration edited in Godot Inspector (GDD v4.0 §8.3 & §12.2).

@export_group("Identity")
@export var stage_id: int = 10101
@export var campaign_id: StringName = &"tran_1258"
@export var campaign_name: String = "Kháng Nguyên Lần I (1258)"
@export var stage_order: int = 1
@export_enum("land", "hybrid", "naval") var theater: String = "land"
@export var code: StringName = &"binh_le_nguyen_1258"
@export var stage_name: String = ""
@export var historical_era: String = "Tran_Nguyen"
@export_enum("historical_claim", "abstraction", "fixture", "what_if") var modeling_type: String = "fixture"
@export_multiline var briefing_summary: String = ""

@export_group("Map & Rules")
@export var map_width: int = 12
@export var map_height: int = 10
@export var default_terrain: int = 0
@export var max_rounds: int = 10
@export var enable_economy: bool = false
@export var enable_fog: bool = true
@export var player_faction_id: int = 1
@export_enum("easy", "normal", "hard", "challenge") var ai_difficulty: String = "normal"

@export_group("Master Map Crop")
@export var use_master_map_base: bool = false
@export var master_map_path: String = ""
@export var crop_origin_odd_r: Vector2i = Vector2i.ZERO

@export_group("Forces & Map Layout")
@export var factions: Array[StageFactionDef] = []
@export var terrain_overrides: Array[TerrainOverrideDef] = []
@export var facilities: Array[StageFacilityDef] = []
@export var placements: Array[UnitPlacementDef] = []
@export var named_areas: Array[NamedAreaDef] = []

@export_group("Conditions & Narrative")
@export var victory_conditions: Array[StageConditionDef] = []
@export var defeat_conditions: Array[StageConditionDef] = []
@export var star_conditions: Array[StageConditionDef] = []
@export var scripted_events: Array[ScenarioEventDef] = []
@export var dialogues: Array[DialogueLineDef] = []

@export_group("Tutorial")
@export var tutorial_steps: Array[TutorialStepDef] = []


func is_tutorial() -> bool:
	return campaign_id == &"tutorial" or not tutorial_steps.is_empty()
