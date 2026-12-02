class_name TutorialStepDef
extends Resource
## Declarative guided step entry inside StageDef for Chapter 0 soft tutorial.

@export var step_id: StringName = &""
@export var title: String = ""
@export_multiline var instruction: String = ""
@export_enum(
	"unit_selected",
	"unit_inspected",
	"march_executed",
	"march_undone",
	"attack_executed",
	"ranged_attack_executed",
	"terrain_move",
	"flank_or_chaos",
	"skill_cast",
	"recruit_or_replenish",
	"tactic_applied",
	"facility_captured",
	"end_turn",
	"battle_won"
) var completion_trigger: String = "unit_selected"
@export var target_hex_odd_r: Vector2i = Vector2i(-1, -1)
@export var destination_hex_odd_r: Vector2i = Vector2i(-1, -1)
@export var beacon_label: String = ""
@export var highlight_button_id: StringName = &""
